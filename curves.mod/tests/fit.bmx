SuperStrict
Framework BRL.StandardIO
Import Math.Curves

Function Check(ok:Int, message:String)
	If Not ok Then Throw message
End Function

Local a:SVec2D = New SVec2D(0,0), b:SVec2D = New SVec2D(3,6)
Local line:SCubicBezier[] = FitBezierPath([a,a,b,b],0.1)
Check(line.Length=1 And line[0].p0=a And line[0].p3=b,"Open endpoints")
Check(line[0].p1=New SVec2D(1,2) And line[0].p2=New SVec2D(2,4),"Linear controls")
Check(line[0].Derivative(0.5)=b And line[0].Point(0.5)=New SVec2D(1.5,3),"Cubic methods")
Local samples:SVec2D[] = New SVec2D[121]
For Local i:Int=0 Until 120
	samples[i]=New SVec2D(100*Cos(i*3),100*Sin(i*3))
Next
samples[120]=samples[0]
Local ring:SCubicBezier[] = FitBezierPath(samples,1,True)
Check(ring.Length>=3 And ring.Length<20,"Reduce sampled circle")
Check(FitBezierPath(samples[..120],1,True).Length=ring.Length,"Implicit closing sample")
For Local i:Int=0 Until ring.Length
	Local curve:SCubicBezier=ring[i], following:SCubicBezier=ring[(i+1) Mod ring.Length]
	Check(curve.p3=following.p0,"Connected segments")
	For Local stepIndex:Int=0 To 20
		Local p:SVec2D=curve.Point(stepIndex/20.0)
		Check(Abs(Sqr(p.x*p.x+p.y*p.y)-100)<1.05,"Circle radius")
	Next
Next
Local corner:SCubicBezier[] = FitBezierPath([a,New SVec2D(1,0),New SVec2D(3,0),b],0.01)
Check(corner.Length=2 And corner[0].p3=New SVec2D(3,0),"Sharp corner")
Check(FitBezierPath([a,a],1).Length=0 And FitBezierPath(Null,1).Length=0,"Short inputs")
Local rejected:Int
Try
	FitBezierPath(samples,-1)
Catch problem:String
	rejected=True
End Try
Check(rejected,"Reject negative tolerance")
Print "Math.Curves fitting passed"
