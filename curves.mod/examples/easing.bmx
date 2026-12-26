SuperStrict
Framework BRL.StandardIO
Import Math.Curves

Local timing:SBezierEasing = New SBezierEasing(0.25, 0.1, 0.25, 1)
Print "Time    Cubic out    Custom"
For Local i:Int = 0 To 10
	Local t:Double = i / 10.0
	Print t + "~t" + Ease(t, EEasing.Cubic, EEaseDirection.EaseOut) + "~t" + timing.Evaluate(t)
Next
