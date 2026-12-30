' Copyright (c) 2026 Bruce A Henderson
'
' This software is provided 'as-is', without any express or implied
' warranty. In no event will the authors be held liable for any damages
' arising from the use of this software.
' 
' Permission is granted to anyone to use this software for any purpose,
' including commercial applications, and to alter it and redistribute it
' freely, subject to the following restrictions:
' 
'    1. The origin of this software must not be misrepresented; you must not
'    claim that you wrote the original software. If you use this software
'    in a product, an acknowledgment in the product documentation would be
'    appreciated but is not required.
' 
'    2. Altered source versions must be plainly marked as such, and must not be
'    misrepresented as being the original software.
' 
'    3. This notice may not be removed or altered from any source
'    distribution.
' 
SuperStrict

Rem
bbdoc: Descriptive statistics for numerical samples.
End Rem
Module Math.Statistics

ModuleInfo "Version: 1.00"
ModuleInfo "License: zlib/libpng"
ModuleInfo "Copyright: 2026 Bruce A Henderson"

ModuleInfo "History: 1.00"
ModuleInfo "History: Initial Release"

Import BRL.Math

Rem
bbdoc: A frequency distribution over adjacent numeric intervals.
about: Use Create, WithRange, WithWidth or WithEdges. Bins include their lower edge
and exclude their upper edge, except that the last bin includes both edges.
Counts exclude non-finite values and samples outside the requested range.
The histogram retains neither the samples nor caller-owned edge arrays.
End Rem
Type THistogram
	Rem
	bbdoc: Maximum number of intervals in one histogram.
	End Rem
	Const MaxBins:Int = 1048576

	Private
	Field bounds:Double[]
	Field frequencies:Int[]
	Field included:Int
	Field below:Int
	Field above:Int
	Field invalid:Int

	Method New()
	End Method

	Function Valid:Int(x:Double)
		Return Not IsNan(x) And Not IsInf(x)
	End Function

	Function Extrema:Int(samples:Double[], lo:Double Var, hi:Double Var)
		Local n:Int
		For Local x:Double = EachIn samples
			If Not Valid(x) Then
				Continue
			End If

			If Not n Or x < lo Then
				lo = x
			End If

			If Not n Or x > hi Then
				hi = x
			End If

			n :+ 1
		Next

		Return n
	End Function

	' Sturges' rule, computed exactly at powers of two.
	Function Automatic:Int(n:Int)
		Local bins:Int = 1
		n :- 1
		While n > 0
			bins :+ 1
			n = n Shr 1
		Wend

		Return bins
	End Function

	Function Uniform:THistogram(samples:Double[], lo:Double, hi:Double, bins:Int, autoCount:Int)
		If Not Valid(lo) Or Not Valid(hi) Or hi <= lo Or Not Valid(hi - lo) Then
			Throw "Expected a finite increasing histogram range"
		End If

		If bins < 0 Or bins > MaxBins Then
			Throw "Invalid histogram bin count"
		End If

		Local count:Int = bins
		If Not count Then
			count = Automatic(autoCount)
		End If

		Repeat
			Local edges:Double[] = New Double[count + 1]
			edges[0] = lo
			Local distinct:Int = True
			For Local i:Int = 1 To count
				If i = count Then
					edges[i] = hi
				Else
					' Multiply first so integer boundaries such as 7/100 of 100 stay exact.
					Local offset:Double = (hi - lo) * i
					If Valid(offset) Then
						offset :/ count
					Else
						offset = (hi - lo) * (Double(i) / count)
					End If

					edges[i] = lo + offset
				End If

				If edges[i] <= edges[i - 1] Then
					distinct = False
					Exit
				End If
			Next

			If distinct Then
				Return Accumulate(samples, edges)
			End If

			If bins Then
				Throw "Histogram bins are too narrow for this range"
			End If

			count :- 1
		Forever
	End Function

	Function Accumulate:THistogram(samples:Double[], edges:Double[])
		Local result:THistogram = New THistogram
		result.bounds = edges
		result.frequencies = New Int[Max(0, edges.Length - 1)]
		If Not edges.Length Then
			result.invalid = samples.Length
			Return result
		End If

		For Local x:Double = EachIn samples
			If Not Valid(x) Then
				result.invalid :+ 1
			Else If x < edges[0] Then
				result.below :+ 1
			Else If x > edges[edges.Length - 1] Then
				result.above :+ 1
			Else
				result.frequencies[result.Locate(x)] :+ 1
				result.included :+ 1
			End If
		Next

		Return result
	End Function

	Method Locate:Int(x:Double)
		Local lo:Int, hi:Int = frequencies.Length
		While hi - lo > 1
			Local mid:Int = (lo + hi) / 2
			If x < bounds[mid] Then
				hi = mid
			Else
				lo = mid
			End If
		Wend

		Return lo
	End Method

	Public
	Rem
	bbdoc: Bins finite values over their observed range.
	param: Observations in any order.
	param: Number of equal intervals, or zero for Sturges' rule.
	returns: A histogram with no intervals if there are no finite observations.
	about: Automatic binning gives constant data one bin. Its range is expanded around the common value.
	End Rem
	Function Create:THistogram(samples:Double[], bins:Int = 0)
		If bins < 0 Or bins > MaxBins Then
			Throw "Invalid histogram bin count"
		End If

		Local lo:Double, hi:Double
		Local n:Int = Extrema(samples, lo, hi)
		If Not n Then
			Return Accumulate(samples, Null)
		End If

		If lo = hi Then
			Local pad:Double = Max(0.5, Abs(lo) * 0.01)
			If Valid(lo - pad) Then
				lo :- pad
			End If

			If Valid(hi + pad) Then
				hi :+ pad
			End If

			n = 1
		End If

		Return Uniform(samples, lo, hi, bins, n)
	End Function

	Rem
	bbdoc: Bins observations over a fixed range, useful when comparing datasets.
	param: Observations in any order.
	param: Inclusive first edge.
	param: Inclusive last edge.
	param: Equal intervals, or zero to choose using the number of observations in range.
	returns: A histogram including any empty bins in the range.
	End Rem
	Function WithRange:THistogram(samples:Double[], minimum:Double, maximum:Double, bins:Int = 0)
		Local n:Int
		If Not bins Then
			For Local x:Double = EachIn samples
				If x >= minimum And x <= maximum Then
					n :+ 1
				End If
			Next
		End If

		Return Uniform(samples, minimum, maximum, bins, n)
	End Function

	Rem
	bbdoc: Creates equal-width bins beginning at the smallest finite sample.
	param: Observations in any order.
	param: Positive interval size in sample units.
	returns: The fewest whole intervals covering the data, or no bins if no samples are finite.
	End Rem
	Function WithWidth:THistogram(samples:Double[], width:Double)
		If Not Valid(width) Or width <= 0 Then
			Throw "Expected a positive finite histogram width"
		End If

		Local lo:Double, hi:Double
		If Not Extrema(samples, lo, hi) Then
			Return Accumulate(samples, Null)
		End If

		Local steps:Double = (hi - lo) / width
		If Not Valid(steps) Or steps > MaxBins Then
			Throw "Too many histogram bins"
		End If

		Local bins:Int = Max(1, Int(Ceil(steps)))
		If bins > 1 And lo + (bins - 1) * width >= hi Then
			bins :- 1
		End If

		If lo + bins * width < hi Then
			bins :+ 1
		End If

		If bins > MaxBins Then
			Throw "Too many histogram bins"
		End If

		Local edges:Double[] = New Double[bins + 1]
		For Local i:Int = 0 To bins
			edges[i] = lo + i * width
		Next

		Return WithEdges(samples, edges)
	End Function

	Rem
	bbdoc: Counts observations in user-defined intervals, which may differ in width.
	param: Observations in any order.
	param: At least two strictly increasing finite boundaries.
	returns: One bin for each consecutive pair of edges.
	End Rem
	Function WithEdges:THistogram(samples:Double[], edges:Double[])
		If edges.Length < 2 Or edges.Length > MaxBins + 1 Then
			Throw "Invalid histogram edge count"
		End If

		For Local i:Int = 0 Until edges.Length
			If Not Valid(edges[i]) Or (i And edges[i] <= edges[i - 1]) Then
				Throw "Expected finite increasing histogram edges"
			End If
		Next

		If Not Valid(edges[edges.Length - 1] - edges[0]) Then
			Throw "Histogram range is too wide"
		End If

		Return Accumulate(samples, edges[..])
	End Function

	Rem
	bbdoc: Number of intervals, including empty ones.
	End Rem
	Method BinCount:Int()
		Return frequencies.Length
	End Method

	Rem
	bbdoc: Number of observations assigned to bins.
	End Rem
	Method SampleCount:Int()
		Return included
	End Method

	Rem
	bbdoc: Number of finite observations below the first edge.
	End Rem
	Method Underflow:Int()
		Return below
	End Method

	Rem
	bbdoc: Number of finite observations above the last edge.
	End Rem
	Method Overflow:Int()
		Return above
	End Method

	Rem
	bbdoc: Number of ignored NaN and infinite observations.
	End Rem
	Method InvalidCount:Int()
		Return invalid
	End Method

	Rem
	bbdoc: Finds the interval containing a value.
	param: Sample coordinate.
	returns: Zero-based bin number, or -1 for a non-finite or out-of-range value.
	End Rem
	Method FindBin:Int(value:Double)
		If Not bounds.Length Or Not Valid(value) Or value < bounds[0] Or value > bounds[bounds.Length - 1] Then
			Return -1
		End If

		Return Locate(value)
	End Method

	Rem
	bbdoc: Gets a bin boundary.
	param: Boundary number from zero through BinCount, for a non-empty histogram.
	returns: The edge at that position.
	End Rem
	Method Edge:Double(index:Int)
		If index < 0 Or index >= bounds.Length Then
			Throw "Invalid histogram boundary"
		End If

		Return bounds[index]
	End Method

	Rem
	bbdoc: Gets the number of observations in a bin.
	param: Zero-based bin number.
	returns: Absolute frequency.
	End Rem
	Method Count:Int(index:Int)
		If index < 0 Or index >= frequencies.Length Then
			Throw "Invalid histogram bin"
		End If

		Return frequencies[index]
	End Method

	Rem
	bbdoc: Calculates the fraction of included observations in a bin.
	param: Zero-based bin number.
	returns: Count divided by SampleCount, or zero when no observations were included.
	End Rem
	Method RelativeFrequency:Double(index:Int)
		Local n:Int = Count(index)
		If included Then
			Return Double(n) / included
		End If

		Return 0
	End Method

	Rem
	bbdoc: Calculates probability density so that total bar area is one for non-empty data.
	param: Zero-based bin number.
	returns: Relative frequency divided by the interval width.
	End Rem
	Method Density:Double(index:Int)
		Return RelativeFrequency(index) / (Edge(index + 1) - Edge(index))
	End Method
End Type

Include "intervals.bmx"
Include "quantiles.bmx"
Include "matrix.bmx"
Include "financial.bmx"
