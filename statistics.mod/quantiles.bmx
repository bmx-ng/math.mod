Public

Rem
bbdoc: Sorted finite observations for repeated percentile, quartile and box plot queries.
about: Sorting occurs once on a private copy. Non-finite values are counted and skipped.
Percentiles use linear interpolation at zero-based rank (n - 1) * p / 100 (type 7).
End Rem
Type TSampleStatistics
	Private
	Field sorted:Double[]
	Field invalid:Int
	Field average:Double
	Field deviation:Double
	Field measured:Int

	' Work relative to the middle sample to preserve small deviations at a large offset.
	Method Measure()
		If measured Then
			Return
		End If

		If Not sorted.Length Then
			Throw "A mean requires a finite observation"
		End If

		Local origin:Double = sorted[sorted.Length / 2]
		If sorted[0] < 0 And sorted[sorted.Length - 1] > 0 Then
			origin = 0
		End If

		Local scale:Double = Max(Abs(sorted[0] - origin), Abs(sorted[sorted.Length - 1] - origin))
		average = origin
		If scale > 0 Then
			' Scale before squaring. Compensate the sum across mixed signs.
			Local total:Double, correction:Double
			For Local x:Double = EachIn sorted
				Local term:Double = (x - origin) / scale
				Local combined:Double = total + term
				If Abs(total) >= Abs(term) Then
					correction :+ (total - combined) + term
				Else
					correction :+ (term - combined) + total
				End If

				total = combined
			Next

			Local offset:Double = (total + correction) / sorted.Length
			average = origin + scale * offset
			Local squares:Double
			For Local x:Double = EachIn sorted
				Local delta:Double = (x - origin) / scale - offset
				squares :+ delta * delta
			Next

			deviation = scale * Sqr(squares / (sorted.Length - 1))
		End If

		measured = True
	End Method

	Public
	Rem
	bbdoc: Copies the finite observations and sorts them in ascending order.
	param: Observations in any order. Repeated values are retained.
	End Rem
	Method New(samples:Double[])
		sorted = New Double[samples.Length]
		Local count:Int
		For Local value:Double = EachIn samples
			If IsNan(value) Or IsInf(value) Then
				Continue
			End If

			sorted[count] = value
			count :+ 1
		Next

		invalid = samples.Length - count
		If invalid Then
			sorted = sorted[..count]
		End If

		sorted.Sort()
	End Method

	Rem
	bbdoc: Number of finite observations.
	End Rem
	Method SampleCount:Int()
		Return sorted.Length
	End Method

	Rem
	bbdoc: Number of discarded NaN and infinite observations.
	End Rem
	Method InvalidCount:Int()
		Return invalid
	End Method

	Rem
	bbdoc: Arithmetic mean of the finite observations. Requires at least one.
	End Rem
	Method Mean:Double()
		Measure()
		Return average
	End Method

	Rem
	bbdoc: Sample variance using n minus one degrees of freedom. Requires two or more finite observations.
	End Rem
	Method SampleVariance:Double()
		Local sd:Double = StandardDeviation()
		Return sd * sd
	End Method

	Rem
	bbdoc: Sample standard deviation using n minus one degrees of freedom.
	End Rem
	Method StandardDeviation:Double()
		If sorted.Length < 2 Then
			Throw "Sample deviation requires two finite observations"
		End If

		Measure()
		Return deviation
	End Method

	Rem
	bbdoc: Standard error of the mean for independent observations.
	End Rem
	Method StandardError:Double()
		Return StandardDeviation() / Sqr(sorted.Length)
	End Method

	Rem
	bbdoc: Two-sided Student's t confidence interval for the population mean.
	param: Central probability between zero and one, default 0.95.
	returns: A mean and its bounds, or Null for fewer than two finite observations.
	about: Assumes independent observations from a normal population. Each interval is pointwise.
	End Rem
	Method ConfidenceInterval:TStatInterval(confidence:Double = 0.95)
		If Not (confidence > 0 And confidence < 1) Then
			Throw "Invalid confidence level"
		End If

		If sorted.Length < 2 Then
			Return Null
		End If

		Return TStatInterval.FromErrors(Mean(), StandardError() * StudentTCritical(sorted.Length - 1, confidence))
	End Method

	Rem
	bbdoc: Computes an interpolated sample percentile.
	param: Percentage from 0 (minimum) to 100 (maximum).
	returns: The requested percentile. Throws a string for an invalid percentage or no finite observations.
	End Rem
	Method Percentile:Double(p:Double)
		If IsNan(p) Or p < 0 Or p > 100 Then
			Throw "Expected a percentile between 0 and 100"
		End If

		If Not sorted.Length Then
			Throw "A percentile requires a finite observation"
		End If

		Local rank:Double = (sorted.Length - 1) * p / 100.0
		Local i:Int = Int(rank), t:Double = rank - i
		If Not t Then
			Return sorted[i]
		End If

		Local a:Double = sorted[i], b:Double = sorted[i + 1]
		' Avoid overflowing the difference when the observations have opposite signs.
		If a < 0 And b > 0 Then
			Return a * (1 - t) + b * t
		End If

		Return a + (b - a) * t
	End Method

	Rem
	bbdoc: Returns a quartile or endpoint of the sorted sample.
	param: 0 for minimum, 1 for Q1, 2 for median, 3 for Q3 or 4 for maximum.
	returns: The corresponding percentile. Empty samples have no quartiles.
	End Rem
	Method Quartile:Double(index:Int)
		If index < 0 Or index > 4 Then
			Throw "Expected a quartile from 0 to 4"
		End If

		Return Percentile(index * 25)
	End Method

	Rem
	bbdoc: Returns the middle observation or the average of the middle pair.
	End Rem
	Method Median:Double()
		Return Percentile(50)
	End Method

	Rem
	bbdoc: Returns the difference between the upper and lower quartiles.
	End Rem
	Method InterquartileRange:Double()
		Return Quartile(3) - Quartile(1)
	End Method

	Rem
	bbdoc: Summarises the sample using inclusive fences around the quartiles.
	param: Non-negative number of interquartile ranges beyond each quartile. Defaults to 1.5.
	returns: A compact summary with sorted outliers, or Null when all observations are missing.
	End Rem
	Method BoxPlot:TBoxPlotSummary(multiplier:Double = 1.5)
		If multiplier < 0 Or IsNan(multiplier) Or IsInf(multiplier) Then
			Throw "Expected a finite non-negative fence multiplier"
		End If

		If Not sorted.Length Then
			Return Null
		End If

		Return New TBoxPlotSummary(sorted, Quartile(1), Median(), Quartile(3), multiplier)
	End Method
End Type

Rem
bbdoc: A box-and-whisker summary created by TSampleStatistics.BoxPlot.
about: Whiskers reach the outermost observations within the fences, stopping at the
corresponding quartile when no observation extends beyond that side of the box.
Only outlying observations are retained individually.
End Rem
Type TBoxPlotSummary
	Rem
	bbdoc: Number of finite observations, including outliers.
	End Rem
	Field ReadOnly sampleCount:Int
	Rem
	bbdoc: Smallest observation, including outliers.
	End Rem
	Field ReadOnly minimum:Double
	Rem
	bbdoc: Largest observation, including outliers.
	End Rem
	Field ReadOnly maximum:Double
	Rem
	bbdoc: Lower quartile (25th percentile).
	End Rem
	Field ReadOnly q1:Double
	Rem
	bbdoc: Median (50th percentile).
	End Rem
	Field ReadOnly median:Double
	Rem
	bbdoc: Upper quartile (75th percentile).
	End Rem
	Field ReadOnly q3:Double
	Rem
	bbdoc: Observations strictly below this threshold are outliers.
	End Rem
	Field ReadOnly lowerFence:Double
	Rem
	bbdoc: Observations strictly above this threshold are outliers.
	End Rem
	Field ReadOnly upperFence:Double
	Rem
	bbdoc: Lower whisker endpoint, extending from the lower quartile towards the smallest non-outlying observation.
	End Rem
	Field ReadOnly lowerWhisker:Double
	Rem
	bbdoc: Upper whisker endpoint, extending from the upper quartile towards the largest non-outlying observation.
	End Rem
	Field ReadOnly upperWhisker:Double

	Private
	Field extremes:Double[]

	Internal
	Method New(sorted:Double[], first:Double, middle:Double, third:Double, multiplier:Double)
		sampleCount = sorted.Length
		minimum = sorted[0]
		maximum = sorted[sampleCount - 1]
		q1 = first
		median = middle
		q3 = third
		Local margin:Double
		If multiplier Then
			margin = (q3 - q1) * multiplier
		End If

		lowerFence = q1 - margin
		upperFence = q3 + margin
		Local lo:Int, hi:Int = sampleCount
		While lo < hi And sorted[lo] < lowerFence
			lo :+ 1
		Wend

		While hi > lo And sorted[hi - 1] > upperFence
			hi :- 1
		Wend

		lowerWhisker = q1
		upperWhisker = q3
		If lo < hi Then
			lowerWhisker = Min(q1, sorted[lo])
			upperWhisker = Max(q3, sorted[hi - 1])
		End If

		extremes = sorted[..lo] + sorted[hi..]
	End Method

	Public
	Rem
	bbdoc: Checks a finite value against this sample's outlier fences.
	param: Observation to classify.
	returns: True strictly outside either fence. Non-finite values return False.
	End Rem
	Method IsOutlier:Int(value:Double)
		Return Not IsNan(value) And Not IsInf(value) And (value < lowerFence Or value > upperFence)
	End Method

	Rem
	bbdoc: Number of outlying observations, counting duplicates.
	End Rem
	Method OutlierCount:Int()
		Return extremes.Length
	End Method

	Rem
	bbdoc: Reads an outlier without copying the outlier array.
	param: Zero-based position in ascending order.
	returns: The observation at that position.
	End Rem
	Method Outlier:Double(index:Int)
		If index < 0 Or index >= extremes.Length Then
			Throw "Invalid outlier index"
		End If

		Return extremes[index]
	End Method

	Rem
	bbdoc: Returns a sorted copy of the outlying observations.
	End Rem
	Method Outliers:Double[]()
		Return extremes[..]
	End Method
End Type
