SuperStrict
Framework BRL.StandardIO
Import Math.Curves
Import Math.Polygon

' Compare both approximations against the same open sequence of samples.
Local samples:SVec2D[] = New SVec2D[181]
For Local i:Int = 0 Until samples.Length
	samples[i] = New SVec2D(i, 50 * Sin(i * 2))
Next

Local tolerance:Double = 0.5
Local vertices:SVec2D[] = SimplifyPath(samples, tolerance)
Local curves:SCubicBezier[] = FitBezierPath(samples, tolerance)
Print samples.Length + " samples"
Print (vertices.Length - 1) + " straight segments"
Print curves.Length + " cubic segments"
For Local curve:SCubicBezier = EachIn curves
	Local midpoint:SVec2D = curve.Point(0.5)
	Print "Midpoint (" + midpoint.x + ", " + midpoint.y + ")"
Next
