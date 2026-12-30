SuperStrict
Framework BRL.StandardIO
Import Math.Statistics
Import BRL.Math

Function Check(ok:Int,why:String)
	If Not ok Then Throw why
End Function

Local values:Double[]=[2.0,4.0,6.0,10.0,2.0,Sqr(-1.0),9.0,8.0,7.0]
Local sma:Double[]=MovingAverage(values,3)
Local ema:Double[]=MovingAverage(values,3,EMovingAverage.Exponential)
Check(IsNan(sma[1]) And sma[2]=4 And Abs(sma[3]-20.0/3)<1e-12 And sma[4]=6,"SMA")
Check(IsNan(ema[1]) And ema[2]=4 And ema[3]=7 And ema[4]=4.5,"EMA")
Check(IsNan(ema[5]) And IsNan(sma[7]) And ema[8]=8 And sma[8]=8,"restart at gaps")
Check(IsNan(MovingAverage(values,10)[8]) And MovingAverage(values,1)[3]=10,"window size")
Local bars:TOHLCBar[]=AggregateOHLC([0:Long,10,10,60,180],[2.0,5,1,4,7],60,[2.0,1,5,4,2])
Check(bars.Length=3 And bars[0].openPrice=2 And bars[0].high=5 And bars[0].low=1 And bars[0].closePrice=1 And bars[0].volume=8,"OHLC")
Check(bars[1].timestamp=60 And bars[2].timestamp=180 And bars[2].volume=2,"gaps and boundaries")
Check(AggregateOHLC([1:Long,2],[1.0,4.0],10)[0].volume=2,"trade counts")
Local failures:Int
For Local i:Int=0 Until 5
	Try
		Select i
			Case 0
				MovingAverage(values,0)
			Case 1
				AggregateOHLC([2:Long,1],[1.0,2.0],10)
			Case 2
				AggregateOHLC([1:Long],[1.0],10,[-1.0])
			Case 3
				Local bad:TOHLCBar=New TOHLCBar(0,10,8,2,5)
			Case 4
				AggregateOHLC([1:Long],[1.0],0)
		End Select
	Catch failure:String
		failures:+1
	End Try
Next
Check(failures=5,"invalid inputs")
Local stream:TMovingAverage=New TMovingAverage(37)
For Local pass:Int=1 To 2
	stream.Reset()
	For Local i:Int=1 To 1000
		Local observation:Double=1.0e10+i*0.25
		Local mean:Double=stream.Push(observation)
		If i<37 Then
			Check(IsNan(mean),"streaming warm-up")
		Else
			Check(Abs(mean-(observation-4.5))<0.00001,"rolling mean after window wrap")
		End If
	Next
Next
Print "Financial statistics checks passed"
