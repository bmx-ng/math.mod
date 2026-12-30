SuperStrict
Framework BRL.StandardIO
Import Math.Statistics
Import BRL.Math

Function Check(ok:Int,message:String)
	If Not ok Then Throw message
End Function

Local values:Double[]=[8.0,4.0,1.0,3.0,7.0,5.0,2.0,6.0]
Local h:THistogram=THistogram.Create(values)
Check(h.BinCount()=4 And h.SampleCount()=8 And values[0]=8,"automatic count and unchanged input")
For Local i:Int=0 Until 4
	Check(h.Count(i)=2,"uniform bins")
Next
h=THistogram.Create([5.0,5.0])
Check(h.BinCount()=1 And h.Count(0)=2 And h.FindBin(5)=0,"constant data")
h=THistogram.Create(Null)
Check(Not h.BinCount() And h.FindBin(0)=-1,"empty")
Local zero:Double
Local nanValue:Double=Sqr(-1.0),infinity:Double=1.0/zero
h=THistogram.Create([nanValue,infinity])
Check(h.InvalidCount()=2 And Not h.BinCount(),"non-finite only")
h=THistogram.WithRange([-2.0,-1.0,0.0,1.0,2.0,nanValue,infinity],-1,1,2)
Check(h.InvalidCount()=2 And h.Underflow()=1 And h.Overflow()=1 And h.SampleCount()=3,"discard counts")
Check(h.Count(0)=1 And h.Count(1)=2 And h.FindBin(0)=1 And h.FindBin(1)=1 And h.FindBin(nanValue)=-1,"edge membership")
h=THistogram.WithRange([7.0,29.0],0,100,100)
Check(h.Count(7)=1 And h.Count(29)=1,"integer boundaries")
h=THistogram.WithRange(Null,0,1,4)
Check(h.BinCount()=4 And h.Density(2)=0,"empty fixed range")
h=THistogram.WithWidth([-1.0,0.0,0.5],0.5)
Check(h.BinCount()=3 And h.Edge(3)=0.5 And h.Count(2)=2,"exact width")
h=THistogram.WithWidth([1.0,2.1],0.5)
Check(h.BinCount()=3 And h.Edge(3)=2.5,"partial width")
Local edges:Double[]=[0.0,1.0,3.0]
h=THistogram.WithEdges([0.0,0.5,1.0,3.0],edges)
edges[1]=2
Check(h.Edge(1)=1 And h.RelativeFrequency(1)=0.5 And h.Density(0)=0.5 And h.Density(1)=0.25,"variable width density and copy")
Local rejected:Int
For Local test:Int=0 Until 6
	Try
		Select test
			Case 0
				h=THistogram.WithEdges(values,[0.0,0.0])
			Case 1
				h=THistogram.Create(values,-1)
			Case 2
				h=THistogram.WithWidth(values,0)
			Case 3
				h=THistogram.WithRange(values,1,0)
			Case 4
				h=THistogram.WithWidth(values,0.000000001)
			Case 5
				h=THistogram.WithEdges(values,[0.0,infinity])
		End Select
	Catch problem:String
		rejected:+1
	End Try
Next
Check(rejected=6,"invalid configurations")
Print "Histogram statistics checks passed"
