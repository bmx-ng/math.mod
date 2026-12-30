SuperStrict
Framework BRL.StandardIO
Import Math.Statistics
Import BRL.Math

Function Check(ok:Int,message:String)
	If Not ok Then Throw message
End Function

Local zero:Double
Local nanValue:Double=Sqr(-1.0),infinity:Double=1.0/zero
Local sample:TSampleStatistics=New TSampleStatistics([4.0,1.0,3.0,2.0,infinity,nanValue])
Check(sample.SampleCount()=4 And sample.InvalidCount()=2,"finite sample")
Check(sample.Median()=2.5 And sample.Quartile(1)=1.75 And sample.Quartile(3)=3.25,"interpolated quartiles")
Check(sample.InterquartileRange()=1.5 And Abs(sample.Percentile(90)-3.7)<1e-10,"IQR and P90")
Check(sample.Percentile(0)=1 And sample.Percentile(100)=4,"endpoints")
Local observations:Double[]=[100.0,4.0,5.0,3.0,2.0,1.0,0.0,-1.0,-20.0]
sample=New TSampleStatistics(observations)
Local box:TBoxPlotSummary=sample.BoxPlot()
Check(observations[0]=100 And box.median=2 And box.q1=0 And box.q3=4,"odd quartiles without mutation")
Check(box.lowerFence=-6 And box.upperFence=10 And Not box.IsOutlier(10) And box.IsOutlier(-7),"inclusive fences")
Check(box.lowerWhisker=-1 And box.upperWhisker=5 And box.OutlierCount()=2,"observed whiskers")
Check(box.Outlier(0)=-20 And box.Outlier(1)=100 And sample.BoxPlot(5).OutlierCount()=1,"adjustable fence")
Local copy:Double[]=box.Outliers()
copy[0]=200
Check(box.Outlier(0)=-20,"outlier ownership")
sample=New TSampleStatistics([1.0,1.0,1.0,1.0,1.0,1.0,1.0,2.0,2.0])
Check(sample.BoxPlot().OutlierCount()=2,"zero IQR and repeated outliers")
sample=New TSampleStatistics([-1.0e308,1.0e308])
Check(sample.Median()=0 And sample.BoxPlot(0).OutlierCount()=2,"extreme endpoints")
sample=New TSampleStatistics([7.0])
Check(sample.Median()=7 And sample.BoxPlot().upperWhisker=7,"singleton")
sample=New TSampleStatistics(Null)
Check(Not sample.BoxPlot(),"empty group")
Local rejected:Int
For Local test:Int=0 Until 4
	Try
		Select test
			Case 0
				sample.Median()
			Case 1
				sample=New TSampleStatistics([1.0,2.0])
				sample.Percentile(101)
			Case 2
				sample.Quartile(-1)
			Case 3
				sample.BoxPlot(-1)
		End Select
	Catch problem:String
		rejected:+1
	End Try
Next
Check(rejected=4,"invalid statistical queries")
Print "Box plot statistics checks passed"
