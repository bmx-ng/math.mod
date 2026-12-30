SuperStrict
Framework BRL.StandardIO
Import Math.Statistics
Import BRL.Math

Function Check(ok:Int,why:String)
	If Not ok Then Throw why
End Function

Function Near(actual:Double,expected:Double)
	Check(Abs(actual-expected)<1.0e-8,"Expected "+expected+" got "+actual)
End Function

Near(StudentTCritical(1),12.706204736)
Near(StudentTCritical(2),4.30265273)
Near(StudentTCritical(4),2.776445105)
Near(StudentTCritical(10,0.99),3.169272673)
Near(StudentTCritical(30,0.9),1.697260887)
Near(StudentTCritical(1,0.25),0.41421356237)
Near(StudentTCritical(1000),1.962339081)
Near(StudentTCritical(1000000),1.959966356814107)
Near(StudentTCritical(1000000000,0.99999),4.417173436120633)
Local stats:TSampleStatistics=New TSampleStatistics([1.0,2.0,3.0,4.0,5.0,Sqr(-1.0)])
Near(stats.Mean(),3)
Near(stats.SampleVariance(),2.5)
Near(stats.StandardDeviation(),Sqr(2.5))
Near(stats.StandardError(),Sqr(0.5))
Local interval:TStatInterval=stats.ConfidenceInterval()
Near(interval.estimate,3)
Near(interval.lower,1.0367568385)
Near(interval.upper,4.9632431615)
interval=TStatInterval.FromErrors(3,2,4)
Check(interval.lower=1 And interval.upper=7,"asymmetric errors")
stats=New TSampleStatistics([5.0,5.0])
Near(stats.ConfidenceInterval().lower,5)
stats=New TSampleStatistics([1.0])
Check(Not stats.ConfidenceInterval(),"singleton interval")
Local failures:Int
For Local i:Int=0 Until 4
	Try
		Select i
			Case 0
				stats.StandardError()
			Case 1
				stats.ConfidenceInterval(1)
			Case 2
				StudentTCritical(0)
			Case 3
				TStatInterval.FromErrors(1,-1)
		End Select
	Catch problem:String
		failures:+1
	End Try
Next
Check(failures=4,"invalid inputs")
stats=New TSampleStatistics([-1.0e308,1.0e308])
Near(stats.Mean(),0)
Near(stats.StandardDeviation()/1.0e308,Sqr(2.0))
stats=New TSampleStatistics([1.0e14,1.0e14+1,1.0e14+2])
Near(stats.StandardDeviation(),1)
Local groups:TStatInterval[]=MeanConfidenceIntervals([[1.0,3.0],[4.0],[1.0,2.0,3.0],[5.0,7.0,9.0]])
Check(groups.Length=4 And Not groups[1] And groups[0].estimate=2,"pointwise gaps")
Near(groups[3].upper-7,2*(groups[2].upper-2))
Print "Interval checks passed"
