SuperStrict
Framework BRL.StandardIO
Import Math.Curves

Function Check(ok:Int, message:String)
	If Not ok Then Throw message
End Function

Function Near(actual:Double, expected:Double, tolerance:Double = 1.0e-11)
	Check(Abs(actual-expected) <= tolerance, "Expected " + expected + ", got " + actual)
End Function

Function CheckEasing()
	For Local shape:EEasing = EachIn EEasing.Values()
		For Local direction:EEaseDirection = EachIn EEaseDirection.Values()
			Near(Ease(-1,shape,direction), 0)
			Near(Ease(0,shape,direction), 0)
			Near(Ease(1,shape,direction), 1)
			Near(Ease(2,shape,direction), 1)
			Local previous:Double
			For Local i:Int = 0 To 100
				Local t:Double = i / 100.0
				Local value:Double = Ease(t,shape,direction)
				Check(Not IsNan(value) And Not IsInf(value), "Finite easing")
				If shape <> EEasing.Back And shape <> EEasing.Elastic And shape <> EEasing.Bounce Then
					Check(value >= previous And value <= 1, "Monotone easing")
				End If
				previous = value
				If direction = EEaseDirection.EaseIn Then Near(value, 1-Ease(1-t,shape,EEaseDirection.EaseOut))
				If direction = EEaseDirection.EaseInOut Then Near(value, 1-Ease(1-t,shape,direction))
			Next
		Next
	Next
	Near(Ease(0.25), 0.25)
	Near(Ease(0.25,EEasing.SmoothStep), 0.15625)
	Near(Ease(0.5,EEasing.Cubic,EEaseDirection.EaseOut), 0.875)
	Near(Ease(0.25,EEasing.Quadratic,EEaseDirection.EaseInOut), 0.125)
	Near(Ease(0.5,EEasing.Quartic), 0.0625)
	Near(Ease(0.5,EEasing.Quintic), 0.03125)
	Near(Ease(0.5,EEasing.Sine), 1-Sqr(0.5))
	Near(Ease(0.5,EEasing.Exponential), 31.0/1023)
	Near(Ease(0.6,EEasing.Circular), 0.2)
	Near(Ease(1.0/2.75,EEasing.Bounce,EEaseDirection.EaseOut), 1)
	Near(Ease(1.5/2.75,EEasing.Bounce,EEaseDirection.EaseOut), 0.75)
	Check(Ease(0.8,EEasing.Back,EEaseDirection.EaseOut) > 1, "Back overshoot")
	Check(Ease(0.15,EEasing.Elastic,EEaseDirection.EaseOut) > 1, "Elastic overshoot")
End Function

Function CheckBezier()
	Local timing:SBezierEasing = New SBezierEasing(0.25,0.1,0.25,1)
	Near(timing.Evaluate(0.5), 0.8024033875848537)
	Near(timing.Evaluate(-1), 0)
	Near(timing.Evaluate(2), 1)
	Local path:SCubicBezier = timing.Segment()
	Local leftPart:SCubicBezier, rightPart:SCubicBezier
	path.Split(0.3,leftPart,rightPart)
	Near(path.Derivative(0).x, 0.75)
	Near(path.Derivative(1).y, 0)
	For Local i:Int = 0 To 100
		Local t:Double = i / 100.0
		Near((leftPart.Point(t) - path.Point(0.3*t)).Length(), 0)
		Near((rightPart.Point(t) - path.Point(0.3+0.7*t)).Length(), 0)
	Next
	For Local a:Int = 0 To 10
		For Local b:Int = 0 To 10
			Local curve:SBezierEasing = New SBezierEasing(a/10.0,-1,b/10.0,2)
			For Local i:Int = 0 To 100
				Local x:Double = i/100.0
				Local point:SVec2D = curve.Segment().Point(curve.Parameter(x))
				Near(point.x, x)
				Near(point.y, curve.Evaluate(x))
			Next
		Next
	Next
	Local flat:SBezierEasing = New SBezierEasing(0,0,0,1)
	Near(flat.Parameter(1.0e-15), 1.0e-5)
	Local crossed:SBezierEasing = New SBezierEasing(1,0,0,1)
	Near(crossed.Parameter(0.5), 0.5)
	Near(crossed.Parameter(0.5625), 0.75)
	Local over:SBezierEasing = New SBezierEasing(0.3,-1,0.7,2)
	Check(over.Evaluate(0.1) < 0 And over.Evaluate(0.9) > 1, "Bézier overshoot")
	Local rejected:Int
	Try
		Local invalid:SBezierEasing = New SBezierEasing(-0.01,0,1,1)
	Catch problem:String
		rejected = True
	End Try
	Check(rejected, "Reject handles outside time interval")
End Function

Function RejectKeys(keys:SCurveKey[])
	Try
		Local curve:TKeyframeCurve = New TKeyframeCurve(keys)
	Catch problem:String
		Return
	End Try
	Throw "Expected invalid key sequence"
End Function

Function CheckKeys()
	Local keys:SCurveKey[] = [New SCurveKey(-2,4), New SCurveKey(0,8,ECurveInterpolation.Step), New SCurveKey(1,3,ECurveInterpolation.Hermite,0,2), New SCurveKey(5,7,ECurveInterpolation.Linear,-1)]
	Local curve:TKeyframeCurve = New TKeyframeCurve(keys)
	keys[0] = New SCurveKey(-1,0)
	Local copy:SCurveKey[] = curve.Keys()
	copy[1] = New SCurveKey(0,0)
	Near(curve.Evaluate(-10),4)
	Near(curve.Evaluate(-1),6)
	Near(curve.Evaluate(0),8)
	Near(curve.Evaluate(0.999),8)
	Near(curve.Evaluate(1),3)
	Near(curve.Evaluate(3),6.5)
	Near(curve.Evaluate(9),7)
	Local jump:TKeyframeCurve = New TKeyframeCurve([New SCurveKey(-1,4),New SCurveKey(0,8,ECurveInterpolation.StepNext),New SCurveKey(1,3)])
	Near(jump.Evaluate(0),8)
	Near(jump.Evaluate(0.001),3)
	Near(jump.Evaluate(1),3)
	Local single:TKeyframeCurve = New TKeyframeCurve([keys[2]])
	Near(single.Evaluate(-5),3)
	Near(single.Evaluate(5),3)
	RejectKeys(New SCurveKey[0])
	RejectKeys([keys[1],keys[1]])
	RejectKeys([keys[2],keys[1]])
End Function

Function CheckTangents()
	Local cubic:ECurveInterpolation = ECurveInterpolation.Hermite
	Local free:SCurveKey = New SCurveKey(0,0,cubic,2,-3)
	Check(free.tangentMode = ECurveTangentMode.Free And free.inSlope = 2 And free.outSlope = -3,"Default independent slopes")
	Local linked:SCurveKey = New SCurveKey(0,0,cubic,2,-3,ECurveTangentMode.Linked)
	Check(linked.inSlope = -3 And linked.outSlope = -3,"Linked uses outgoing slope")
	Local flat:SCurveKey = New SCurveKey(0,0,cubic,2,-3,ECurveTangentMode.Flat)
	Check(flat.inSlope = 0 And flat.outSlope = 0,"Flat slopes")
	Local autoMode:ECurveTangentMode = ECurveTangentMode.Auto
	Local items:SCurveKey[] = [New SCurveKey(-1,0,cubic,0,0,autoMode),New SCurveKey(1,4,cubic,0,0,autoMode),New SCurveKey(4,5,cubic,0,0,autoMode)]
	Local curve:TKeyframeCurve = New TKeyframeCurve(items)
	Local keys:SCurveKey[] = curve.Keys()
	Near(keys[0].outSlope,2)
	Near(keys[1].inSlope,1)
	Near(keys[1].outSlope,1)
	Near(keys[2].inSlope,1.0/3)
	Near(items[1].inSlope,0)
	Local single:TKeyframeCurve = New TKeyframeCurve([keys[1]])
	Near(single.Keys()[0].outSlope,0)

	Local mode:ECurveTangentMode = ECurveTangentMode.ClampedAuto
	For Local i:Int = 0 Until items.Length
		items[i] = New SCurveKey(items[i].time,items[i].value,cubic,0,0,mode)
	Next
	curve = New TKeyframeCurve(items)
	Near(curve.Keys()[1].outSlope,15.0/(8.0/2+7.0*3))
	Local times:Double[] = [-3.0,-2.99,0.0,1.0,1.1,5.0,9.0,9.01]
	Local values:Double[] = [0.0,1.0,1.01,10.0,5.0,5.0,4.99,-1.0]
	items = New SCurveKey[times.Length]
	For Local i:Int = 0 Until items.Length
		items[i] = New SCurveKey(times[i],values[i],cubic,12,13,mode)
	Next
	curve = New TKeyframeCurve(items)
	keys = curve.Keys()
	For Local i:Int = 3 To 5
		Near(keys[i].outSlope,0)
		Near(keys[i].inSlope,0)
	Next
	For Local i:Int = 0 Until items.Length-1
		Local previous:Double = values[i]
		For Local n:Int = 1 To 100
			Local sample:Double = curve.Evaluate(times[i]+(times[i+1]-times[i])*n/100.0)
			Check(sample >= Min(values[i],values[i+1])-1e-10 And sample <= Max(values[i],values[i+1])+1e-10,"No clamped overshoot")
			Check((sample-previous)*Sgn(values[i+1]-values[i]) >= -1e-10,"Monotone clamped segment")
			previous = sample
		Next
	Next
End Function

Function CheckInfinity()
	Local keys:SCurveKey[] = [New SCurveKey(2,10),New SCurveKey(3,14),New SCurveKey(6,20)]
	Local c:TKeyframeCurve = New TKeyframeCurve(keys,ECurveInfinity.Linear,ECurveInfinity.Linear)
	Near(c.Evaluate(1),6)
	Near(c.Evaluate(7),22)
	c = New TKeyframeCurve(keys,ECurveInfinity.Cycle,ECurveInfinity.Cycle)
	Near(c.Evaluate(-1),14)
	Near(c.Evaluate(-2),10)
	Near(c.Evaluate(6),20)
	Near(c.Evaluate(10),10)
	Near(c.Evaluate(11),14)
	c = New TKeyframeCurve(keys,ECurveInfinity.CycleWithOffset,ECurveInfinity.CycleWithOffset)
	Near(c.Evaluate(-5),-6)
	Near(c.Evaluate(10),30)
	Near(c.Evaluate(11),34)
	c = New TKeyframeCurve(keys,ECurveInfinity.Oscillate,ECurveInfinity.Oscillate)
	Near(c.Evaluate(1),14)
	Near(c.Evaluate(-2),20)
	Near(c.Evaluate(7),18)
	Near(c.Evaluate(11),14)
	c = New TKeyframeCurve([New SCurveKey(0,1,ECurveInterpolation.Hermite,10,3), ..
		New SCurveKey(1,2,ECurveInterpolation.Linear,-2,10)],ECurveInfinity.Linear,ECurveInfinity.Linear)
	Near(c.Evaluate(-1),-2)
	Near(c.Evaluate(2),0)
	c = c.WithKeys([New SCurveKey(0,1,ECurveInterpolation.Step),New SCurveKey(2,3)])
	Near(c.Evaluate(-1),1)
	Near(c.Evaluate(3),3)
	For Local mode:ECurveInfinity = EachIn ECurveInfinity.Values()
		c = New TKeyframeCurve([New SCurveKey(2,7)],mode,mode)
		Near(c.Evaluate(-100),7)
		Near(c.Evaluate(100),7)
	Next
End Function

Function CheckWeights()
	Local a:SCurveKey = New SCurveKey(2,1,ECurveInterpolation.Hermite,0,2,ECurveTangentMode.Free,0,0.5)
	Local b:SCurveKey = New SCurveKey(6,3,ECurveInterpolation.Linear,-1,0,ECurveTangentMode.Free,0.25,1)
	Local c:TKeyframeCurve = New TKeyframeCurve([a,b],ECurveInfinity.Linear,ECurveInfinity.Linear)
	Local path:SCubicBezier = a.SegmentTo(b)
	Near(path.p1.x,4)
	Near(path.p1.y,5)
	Near(path.p2.x,5)
	Near(path.p2.y,4)
	Near(c.Evaluate(1),-1)
	Near(c.Evaluate(7),2)
	For Local i:Int = 0 To 100
		Local point:SVec2D = path.Point(i/100.0)
		Near(c.Evaluate(point.x),point.y)
	Next
	For Local w:Double = EachIn [0.0,1.0]
		Local flat:ECurveTangentMode = ECurveTangentMode.Flat
		c = New TKeyframeCurve([New SCurveKey(0,0,ECurveInterpolation.Hermite,0,0,flat,w,w), ..
			New SCurveKey(1,1,ECurveInterpolation.Linear,0,0,flat,w,w)])
		Near(c.Evaluate(0.5),0.5)
		Near(c.Evaluate(0.2)+c.Evaluate(0.8),1)
	Next
	Local mode:ECurveTangentMode = ECurveTangentMode.ClampedAuto
	c = New TKeyframeCurve([New SCurveKey(0,0,ECurveInterpolation.Hermite,0,0,mode,1,1), ..
		New SCurveKey(1,1,ECurveInterpolation.Hermite,0,0,mode,1,1),New SCurveKey(2,100)])
	Check(c.Keys()[1].inWeight = 1 And c.Keys()[1].outWeight = 1,"Retain automatic weights")
	For Local i:Int = 0 To 100
		Local v:Double = c.Evaluate(i/100.0)
		Check(v >= 0 And v <= 1,"Weighted clamped interval")
	Next
	Local rejected:Int
	Try
		Local bad:SCurveKey = New SCurveKey(0,0,ECurveInterpolation.Linear,0,0,mode,-1,0)
	Catch error:String
		rejected = True
	End Try
	Check(rejected,"Invalid weight")
End Function

CheckWeights()
CheckInfinity()
CheckTangents()
CheckEasing()
CheckBezier()
CheckKeys()
Print "Math.Curves easing, Bézier and keyframe tests passed"
