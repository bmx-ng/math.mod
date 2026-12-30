Public
Rem
bbdoc: Equal weighting over the latest window, or exponential smoothing with alpha 2/(period+1).
End Rem
Enum EMovingAverage
	Simple
	Exponential
End Enum

Rem
bbdoc: Streaming moving average. Supply observations in chronological order.
about: Both modes begin with the arithmetic mean of a complete window. A missing observation restarts warm-up.
End Rem
Type TMovingAverage
	Private
	Field window:Double[]
	Field position:Int
	Field count:Int
	Field period:Int
	Field sum:Double
	Field correction:Double
	Field average:Double
	Field mode:EMovingAverage

	Method Accumulate(value:Double)
		Local total:Double = sum + value
		If Abs(sum) >= Abs(value) Then
			correction :+ (sum - total) + value
		Else
			correction :+ (value - total) + sum
		End If

		sum = total
	End Method

	Public
	Rem
	bbdoc: Creates an empty moving average.
	param: Positive number of observations in the initial window of the moving average.
	param: Weighting scheme, either simple or exponential.
	End Rem
	Method New(period:Int, mode:EMovingAverage = EMovingAverage.Simple)
		If period < 1 Then
			Throw "Expected a positive moving average period"
		End If

		Self.period = period
		Self.mode = mode
	End Method

	Rem
	bbdoc: Discards previous observations and starts a fresh window.
	End Rem
	Method Reset()
		count = 0
		position = 0
		sum = 0
		correction = 0
		average = 0
	End Method

	Rem
	bbdoc: Consumes the next observation.
	param: Next observation, or NaN or infinity to break the sequence.
	returns: The current average, or NaN until a full window is available.
	End Rem
	Method Push:Double(value:Double)
		If IsNan(value) Or IsInf(value) Then
			Reset()
			Return Sqr(-1.0)
		End If

		If count = period Then
			If mode = EMovingAverage.Exponential Then
				Local alpha:Double = 2.0 / (period + 1.0)
				average = (1 - alpha) * average + alpha * value
				Return average
			End If

			Accumulate(-window[position])
		Else
			count :+ 1
		End If

		Local term:Double = value / period
		If mode = EMovingAverage.Simple Then
			If position = window.Length Then
				window = window[..Min(period, Max(16, window.Length * 2))]
			End If

			window[position] = term
			position = (position + 1) Mod period
		End If

		Accumulate(term)
		If count < period Then
			Return Sqr(-1.0)
		End If

		average = sum + correction
		Return average
	End Method
End Type

Rem
bbdoc: Computes a trailing moving average aligned with the original observations.
param: Observations in chronological order of the time series.
param: Positive number of observations per window.
param: Weighting scheme, either simple or exponential.
returns: One value per input, with NaN during warm-up and at gaps.
End Rem
Function MovingAverage:Double[](values:Double[], period:Int, mode:EMovingAverage = EMovingAverage.Simple)
	Local result:Double[] = New Double[values.Length]
	If period > values.Length Then
		For Local i:Int = 0 Until result.Length
			result[i] = Sqr(-1.0)
		Next

		Return result
	End If

	Local state:TMovingAverage = New TMovingAverage(period, mode)
	For Local i:Int = 0 Until values.Length
		result[i] = state.Push(values[i])
	Next

	Return result
End Function

Rem
bbdoc: Immutable open, high, low, close and volume measurements for one interval.
End Rem
Type TOHLCBar
	Rem
	bbdoc: Start of the interval in Unix milliseconds.
	End Rem
	Field ReadOnly timestamp:Long
	Rem
	bbdoc: First price of the interval.
	End Rem
	Field ReadOnly openPrice:Double
	Rem
	bbdoc: Highest price of the interval.
	End Rem
	Field ReadOnly high:Double
	Rem
	bbdoc: Lowest price of the interval.
	End Rem
	Field ReadOnly low:Double
	Rem
	bbdoc: Last price of the interval.
	End Rem
	Field ReadOnly closePrice:Double
	Rem
	bbdoc: Total traded quantity of the interval.
	End Rem
	Field ReadOnly volume:Double

	Rem
	bbdoc: Creates a bar with finite prices and non-negative volume.
	param: Interval start in Unix milliseconds.
	param: First price of the interval.
	param: Maximum price, at least as large as the open and close.
	param: Minimum price, at most as large as the open and close.
	param: Last price of the interval.
	param: Total quantity traded, default zero.
	End Rem
	Method New(timestamp:Long, openPrice:Double, high:Double, low:Double, closePrice:Double, volume:Double = 0)
		If Not (low <= openPrice And openPrice <= high And low <= closePrice And closePrice <= high) Or IsInf(low) Or IsInf(high) Then
			Throw "Invalid OHLC price bounds"
		End If

		If Not (volume >= 0) Or IsInf(volume) Then
			Throw "Expected finite non-negative volume"
		End If

		Self.timestamp = timestamp
		Self.openPrice = openPrice
		Self.high = high
		Self.low = low
		Self.closePrice = closePrice
		Self.volume = volume
	End Method
End Type

Rem
bbdoc: Groups timestamped trades into fixed-duration OHLC bars aligned to the Unix epoch.
param: Non-negative Unix milliseconds of each trade in non-decreasing order.
param: One finite price per trade.
param: Positive bucket duration in milliseconds.
param: Optional non-negative volume per trade. Each trade counts as one if omitted.
returns: One bar per occupied interval. Empty intervals are skipped.
about: A trade exactly on a boundary opens the next interval. Equal timestamps retain input order.
End Rem
Function AggregateOHLC:TOHLCBar[](times:Long[], prices:Double[], intervalMs:Long, quantities:Double[] = Null)
	If intervalMs <= 0 Or times.Length <> prices.Length Or (quantities.Length And quantities.Length <> times.Length) Then
		Throw "Invalid trade arrays or interval"
	End If

	Local bars:TOHLCBar[] = New TOHLCBar[times.Length]
	Local start:Long = -1, n:Int, first:Double, high:Double, low:Double, volume:Double
	For Local i:Int = 0 Until times.Length
		If times[i] < 0 Or (i And times[i] < times[i - 1]) Or IsNan(prices[i]) Or IsInf(prices[i]) Then
			Throw "Expected chronological trades with finite prices"
		End If

		Local bucket:Long = times[i] - times[i] Mod intervalMs
		If bucket <> start Then
			If i Then
				bars[n] = New TOHLCBar(start, first, high, low, prices[i - 1], volume)
				n :+ 1
			End If

			start = bucket
			first = prices[i]
			high = first
			low = first
			volume = 0
		End If

		high = Max(high, prices[i])
		low = Min(low, prices[i])
		If quantities.Length Then
			If quantities[i] < 0 Then
				Throw "Negative trade quantity"
			End If

			volume :+ quantities[i]
		Else
			volume :+ 1
		End If
	Next

	If times.Length Then
		bars[n] = New TOHLCBar(start, first, high, low, prices[times.Length - 1], volume)
		n :+ 1
	End If

	Return bars[..n]
End Function
