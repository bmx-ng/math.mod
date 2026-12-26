SuperStrict
Framework BRL.StandardIO
Import Math.Polygon

Function Check(ok:Int, message:String)
	If Not ok Then Throw message
End Function

Local a:SVec2D = New SVec2D(0,0)
Local b:SVec2D = New SVec2D(4,0)
Local c:SVec2D = New SVec2D(4,4)
Local d:SVec2D = New SVec2D(0,4)
Local samples:SVec2D[] = [a,a,New SVec2D(2,0.1),b,c]
Local line:SVec2D[] = SimplifyPath(samples,0.2)
Check(line.Length=3 And line[0]=a And line[1]=b And line[2]=c,"Open endpoints and corner")
Check(SimplifyPath(samples,0.01).Length=4 And samples[2].y=0.1,"Tolerance and original samples")
Check(SimplifyPath([a,b,New SVec2D(2,0)],0.01).Length=3,"Reversal on a line")
Local ring:SVec2D[] = SimplifyPath([a,b,c,d,a,a],0.1,True)
Check(ring.Length=4 And ring[0]=a And ring[3]=d,"Closed seam")
Check(SimplifyPath([a,b,c,d],100,True).Length>=3,"Keep closed triangle")
Check(SimplifyPath([a,a],1).Length=1 And SimplifyPath(Null,1).Length=0,"Short inputs")
Local rejected:Int
Try
	SimplifyPath(samples,0)
Catch problem:String
	rejected=True
End Try
Check(rejected,"Reject invalid tolerance")
Print "Math.Polygon simplification passed"
