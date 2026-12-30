Private

Function FinitePair:Int(x:Double, y:Double)
	Return Not (IsNan(x) Or IsNan(y) Or IsInf(x) Or IsInf(y))
End Function

' Shift before scaling to retain variations on top of a large common offset.
Function CorrelationScale:Double(lo:Double, hi:Double, origin:Double Var)
	If lo < 0 And hi > 0 Then
		origin = 0
		Return Max(-lo, hi)
	End If

	origin = lo
	Return hi - lo
End Function

Public
Rem
bbdoc: Measures linear association between paired observations.
param: First variable.
param: Second variable with the same number of observations.
returns: Pearson's r in [-1,1], or NaN for constant inputs or fewer than two finite pairs.
about: Pairs containing NaN or infinity are omitted together. Unequal lengths throw a string.
End Rem
Function PearsonCorrelation:Double(x:Double[], y:Double[])
	If x.Length <> y.Length Then
		Throw "Expected equally sized variables"
	End If

	Local n:Int, x0:Double, x1:Double, y0:Double, y1:Double
	For Local i:Int = 0 Until x.Length
		If Not FinitePair(x[i], y[i]) Then
			Continue
		End If

		If Not n Then
			x0 = x[i]
			x1 = x[i]
			y0 = y[i]
			y1 = y[i]
		End If

		x0 = Min(x0, x[i])
		x1 = Max(x1, x[i])
		y0 = Min(y0, y[i])
		y1 = Max(y1, y[i])
		n :+ 1
	Next

	If n < 2 Or x0 = x1 Or y0 = y1 Then
		Return Sqr(-1.0)
	End If

	Local ox:Double, oy:Double
	Local sx:Double = CorrelationScale(x0, x1, ox), sy:Double = CorrelationScale(y0, y1, oy)
	Local mx:Double, my:Double, xx:Double, yy:Double, xy:Double
	n = 0
	For Local i:Int = 0 Until x.Length
		If Not FinitePair(x[i], y[i]) Then
			Continue
		End If

		Local a:Double = (x[i] - ox) / sx, b:Double = (y[i] - oy) / sy
		Local dx:Double = a - mx, dy:Double = b - my
		n :+ 1
		mx :+ dx / n
		my :+ dy / n
		xx :+ dx * (a - mx)
		yy :+ dy * (b - my)
		xy :+ dx * (b - my)
	Next

	Return Max(-1.0, Min(1.0, xy / Sqr(xx * yy)))
End Function

Rem
bbdoc: Builds a symmetric matrix of Pearson correlations.
param: One equally sized array of observations per variable.
returns: A square array indexed by variable, then variable. Undefined correlations are NaN.
about: Each pair uses its own finite observations. Different cells can therefore have different sample sizes.
End Rem
Function CorrelationMatrix:Double[][](variables:Double[][])
	Local result:Double[][] = New Double[][variables.Length]
	For Local i:Int = 0 Until variables.Length
		result[i] = New Double[variables.Length]
		For Local j:Int = 0 To i
			result[i][j] = PearsonCorrelation(variables[i], variables[j])
			result[j][i] = result[i][j]
		Next
	Next

	Return result
End Function

Rem
bbdoc: Counts paired observations in a rectangular grid of bins.
param: Horizontal coordinates.
param: Vertical coordinates paired with the horizontal coordinates.
param: Strictly increasing column boundaries.
param: Strictly increasing row boundaries.
returns: Counts as doubles indexed by ascending Y bin, then ascending X bin.
about: Each bin includes its lower boundary. Only the final bin includes its upper boundary. Pairs outside the grid or containing non-finite coordinates are ignored. The grid may contain up to THistogram.MaxBins cells.
End Rem
Function Histogram2D:Double[][](x:Double[], y:Double[], xEdges:Double[], yEdges:Double[])
	If x.Length <> y.Length Then
		Throw "Expected matching coordinates"
	End If

	Local columns:THistogram = THistogram.WithEdges(Null, xEdges)
	Local rows:THistogram = THistogram.WithEdges(Null, yEdges)
	If Long(columns.BinCount()) * rows.BinCount() > THistogram.MaxBins Then
		Throw "Too many histogram cells"
	End If

	Local result:Double[][] = New Double[][rows.BinCount()]
	For Local i:Int = 0 Until result.Length
		result[i] = New Double[columns.BinCount()]
	Next

	For Local i:Int = 0 Until x.Length
		Local col:Int = columns.FindBin(x[i]), row:Int = rows.FindBin(y[i])
		If col >= 0 And row >= 0 Then
			result[row][col] :+ 1
		End If
	Next

	Return result
End Function
