SuperStrict
Framework BRL.StandardIO
Import Math.CurveIO
Import BRL.BankStream

Function Check(ok:Int, message:String)
	If Not ok Then Throw message
End Function

Function SameCurve(a:TKeyframeCurve,b:TKeyframeCurve)
	Check(a.preInfinity = b.preInfinity And a.postInfinity = b.postInfinity,"Infinity modes")
	Local original:SCurveKey[] = a.Keys(), restored:SCurveKey[] = b.Keys()
	Check(original.Length = restored.Length,"Key count")
	For Local i:Int = 0 Until original.Length
		Local x:SCurveKey = original[i], y:SCurveKey = restored[i]
		Check(x.time = y.time And x.value = y.value,"Time/value " + i)
		Check(x.interpolation = y.interpolation And x.tangentMode = y.tangentMode,"Modes " + i)
		Check(x.inWeight = y.inWeight And x.outWeight = y.outWeight,"Weights " + i)
		Check(x.inSlope = y.inSlope And x.outSlope = y.outSlope,"Slopes " + i)
	Next
	For Local i:Int = -20 To 50
		Check(a.Evaluate(i/5.0) = b.Evaluate(i/5.0),"Sample " + i)
	Next
End Function

Function Reject(source:String, animation:Int = False)
	Try
		If animation Then
			DecodeAnimationSet(source)
		Else
			DecodeKeyframeCurve(source)
		End If
	Catch problem:String
		Return
	End Try
	Throw "Accepted invalid document " + source
End Function

Local track:TKeyframeCurve = New TKeyframeCurve([ ..
	New SCurveKey(-2.25,1.2345678901234567,ECurveInterpolation.Hermite,-0.7,1.0/3,ECurveTangentMode.Free,0.125,0.65), ..
	New SCurveKey(0,-4,ECurveInterpolation.Step,0,2,ECurveTangentMode.Linked,0.2,0.8), ..
	New SCurveKey(1,3,ECurveInterpolation.StepNext,0,0,ECurveTangentMode.Flat), ..
	New SCurveKey(2,5,ECurveInterpolation.Linear,0,0,ECurveTangentMode.Auto), ..
	New SCurveKey(8,8,ECurveInterpolation.Hermite,0,0,ECurveTangentMode.ClampedAuto)],ECurveInfinity.Oscillate,ECurveInfinity.CycleWithOffset)
Local other:TKeyframeCurve = New TKeyframeCurve([New SCurveKey(1.0e-100,-1.0e120)])
Local data:String = EncodeKeyframeCurve(track)
SameCurve(track,DecodeKeyframeCurve(data))
Local bank:TBank = CreateBank(0)
SaveKeyframeCurve(track,CreateBankStream(bank))
SameCurve(track,LoadKeyframeCurve(CreateBankStream(bank)))

Local channels:TCurveChannel[] = [New TCurveChannel("Échelle ~q軸~q~n",track,$abcdef),New TCurveChannel("Y",other,-1)]
Local animation:String = EncodeAnimationSet(channels)
bank = CreateBank(0)
SaveAnimationSet(channels,CreateBankStream(bank))
Local loaded:TCurveChannel[] = LoadAnimationSet(CreateBankStream(bank))
Check(loaded.Length = 2,"Channel count")
For Local i:Int = 0 Until channels.Length
	Check(loaded[i].name = channels[i].name And loaded[i].color = channels[i].color,"Name/colour")
	SameCurve(channels[i].curve,loaded[i].curve)
Next

Local easing:SBezierEasing = New SBezierEasing(0,-0.4,1,1.8)
bank = CreateBank(0)
SaveBezierEasing(easing,CreateBankStream(bank))
Local result:SBezierEasing = LoadBezierEasing(CreateBankStream(bank))
Check(result.x1 = 0 And result.y1 = -0.4 And result.x2 = 1 And result.y2 = 1.8,"Easing")
Local legacy:String = data.Replace("~qversion~q: 3","~qversion~q: 1").Replace(",~n  ~qpreInfinity~q: ~qoscillate~q,~n  ~qpostInfinity~q: ~qcycleWithOffset~q","")
Local old:TKeyframeCurve = DecodeKeyframeCurve(legacy)
Check(old.preInfinity = ECurveInfinity.Constant And old.postInfinity = ECurveInfinity.Constant,"Legacy infinity")
Local v2:TKeyframeCurve = DecodeKeyframeCurve(data.Replace("~qversion~q: 3","~qversion~q: 2").Replace("inWeight","unused").Replace("outWeight","unused2"))
Check(v2.postInfinity = track.postInfinity And v2.Keys()[0].outWeight = CURVE_DEFAULT_WEIGHT And old.Keys()[1].inWeight = CURVE_DEFAULT_WEIGHT,"Legacy default weights")
Reject(data.Replace("outWeight","missing"))
Reject(data.Replace("0.125","1.25"))
Reject(animation.Replace("inWeight","missing"),True)
Reject(data.Replace("oscillate","bad"))
Reject(animation.Replace("postInfinity","missing"),True)
Reject("")
Reject(data[..data.Length-3])
Reject(data+" trailing")
Reject(data.Replace("~qversion~q: 3","~qversion~q: 4"))
Reject(data.Replace("~qversion~q: 3","~qversion~q: 3, ~qversion~q: 3"))
Reject(data.Replace("hermite","bogus"))
Reject(data.Replace("linked","bogus"))
Reject(data.Replace("inSlope","missing"))
Reject(data.Replace("-2.25","0"))
Reject(data.Replace("-2.25","1e999"))
Reject(animation)
Reject(animation.Replace("~qY~q","~q ~q"),True)
Reject(animation.Replace("~qcolor~q: -1","~qcolor~q: 4294967296"),True)
Local pair:String = EncodeAnimationSet([New TCurveChannel("X",track),New TCurveChannel("Y",other)])
Reject(pair.Replace("~qY~q","~qX~q"),True)
Local rejected:Int
Try
	EncodeAnimationSet([channels[0],channels[0]])
Catch problem:String
	rejected = True
End Try
Check(rejected,"Duplicate names on export")
Print "Math.CurveIO tests passed"
