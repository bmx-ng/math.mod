SuperStrict
Framework BRL.StandardIO
Import Math.CurveIO

If AppArgs.Length <> 2 Then
	Print "Supply an output path for the example animation."
	End
End If

Local x:TKeyframeCurve = New TKeyframeCurve([New SCurveKey(0,10),New SCurveKey(2,90)])
Local y:TKeyframeCurve = New TKeyframeCurve([New SCurveKey(1,0,ECurveInterpolation.Hermite,0,80),New SCurveKey(2,40)])
SaveAnimationSet([New TCurveChannel("X",x,$dc5353),New TCurveChannel("Y",y,$169676)],AppArgs[1])

Local tracks:TCurveChannel[] = LoadAnimationSet(AppArgs[1])
For Local channel:TCurveChannel = EachIn tracks
	Print channel.name + " at 1.5 = " + channel.curve.Evaluate(1.5)
Next
