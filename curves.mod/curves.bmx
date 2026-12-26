SuperStrict

Rem
bbdoc: Math/Curves
about: Use #Ease for built-in progress functions, #SBezierEasing for custom timing, #SCubicBezier
for paths and #TKeyframeCurve for values at specific times. Import Math.CurveIO to save or load
curves.
End Rem
Module Math.Curves

ModuleInfo "Version: 1.05"
ModuleInfo "License: zlib"

Import BRL.Math
Import Math.Vector
Import "fit_path.cpp"

Rem
bbdoc: Shape of an easing function. Back and Elastic can go beyond the endpoints.
End Rem
Enum EEasing
	Rem
	bbdoc: Changes progress at a constant rate.
	End Rem
	Linear
	Rem
	bbdoc: Uses a cubic with zero slope at both ends, independent of direction.
	End Rem
	SmoothStep
	Rem
	bbdoc: Uses the second power of time for EaseIn.
	End Rem
	Quadratic
	Rem
	bbdoc: Uses the third power of time for EaseIn.
	End Rem
	Cubic
	Rem
	bbdoc: Uses the fourth power of time for EaseIn.
	End Rem
	Quartic
	Rem
	bbdoc: Uses the fifth power of time for EaseIn.
	End Rem
	Quintic
	Rem
	bbdoc: Follows a quarter of a sinusoidal wave.
	End Rem
	Sine
	Rem
	bbdoc: Uses exponential growth normalised to meet both endpoints.
	End Rem
	Exponential
	Rem
	bbdoc: Follows a quarter-circle arc.
	End Rem
	Circular
	Rem
	bbdoc: Moves beyond an endpoint before returning to the interval.
	End Rem
	Back
	Rem
	bbdoc: Uses a sequence of parabolic rebounds that diminish in EaseOut.
	End Rem
	Bounce
	Rem
	bbdoc: Oscillates around an endpoint with an exponential envelope.
	End Rem
	Elastic
End Enum

Rem
bbdoc: Apply a shape at the start, end or both ends of the interval.
End Rem
Enum EEaseDirection
	Rem
	bbdoc: Applies the shape as defined, easing the beginning of the interval.
	End Rem
	EaseIn
	Rem
	bbdoc: Mirrors the shape in time and value to ease the end.
	End Rem
	EaseOut
	Rem
	bbdoc: Uses EaseIn for the first half and EaseOut for the second.
	End Rem
	EaseInOut
End Enum

Private
Function RequireFinite(value:Double)
	If IsNan(value) Or IsInf(value) Then Throw "Expected a finite curve coordinate"
End Function

Function BounceOut:Double(t:Double)
	' Four parabolic arcs, each rebound half as long as its predecessor.
	Local u:Double = t * 2.75
	If u < 1 Then Return u * u
	If u < 2 Then Return (u - 1.5) ^ 2 + 0.75
	If u < 2.5 Then Return (u - 2.25) ^ 2 + 0.9375
	Return (u - 2.625) ^ 2 + 0.984375
End Function

Function EaseStart:Double(t:Double, shape:EEasing)
	Select shape
		Case EEasing.Quadratic
			Return t * t
		Case EEasing.Cubic
			Return t * t * t
		Case EEasing.Quartic
			Return t * t * t * t
		Case EEasing.Quintic
			Return t * t * t * t * t
		Case EEasing.Sine
			Return 1 - Cos(90 * t)
		Case EEasing.Exponential
			Return (2.0 ^ (10 * t) - 1) / 1023
		Case EEasing.Circular
			Return 1 - Sqr(1 - t * t)
		Case EEasing.Back
			Return t * t * (2.70158 * t - 1.70158)
		Case EEasing.Bounce
			Return 1 - BounceOut(1 - t)
		Case EEasing.Elastic
			' BlitzMax trigonometry uses degrees. Normalise the envelope
			' so both endpoints meet the surrounding constant values.
			Return ((2.0 ^ (10 * t) - 1) / 1023) * Cos(1200 * (1 - t))
	End Select
	Return t
End Function
Public

Rem
bbdoc: Maps elapsed time to eased progress.
param: Elapsed time divided by duration, clamped to 0 through 1.
param: Easing shape, linear by default.
param: End of the interval to ease. The default is EaseIn.
returns: Progress at @t. Back and Elastic can produce values below zero or above one.
about: Linear and SmoothStep ignore @direction. To animate a value, multiply the result by the
change in value and add the starting value.
End Rem
Function Ease:Double(t:Double, shape:EEasing = EEasing.Linear, direction:EEaseDirection = EEaseDirection.EaseIn)
	If t <= 0 Then Return 0
	If t >= 1 Then Return 1
	If shape = EEasing.Linear Then Return t
	If shape = EEasing.SmoothStep Then Return t * t * (3 - 2 * t)
	Select direction
		Case EEaseDirection.EaseOut
			Return 1 - EaseStart(1 - t, shape)
		Case EEaseDirection.EaseInOut
			If t < 0.5 Then Return EaseStart(2 * t, shape) * 0.5
			Return 1 - EaseStart(2 - 2 * t, shape) * 0.5
	End Select
	Return EaseStart(t, shape)
End Function

Rem
bbdoc: A parametric cubic Bézier segment. Its control points may be anywhere in the plane.
End Rem
Struct SCubicBezier
	Rem
	bbdoc: Start point p0, outgoing control p1, incoming control p2 and end point p3.
	End Rem
	Field ReadOnly p0:SVec2D, p1:SVec2D, p2:SVec2D, p3:SVec2D

	Rem
	bbdoc: Creates a cubic segment in the coordinate system of the supplied points.
	param: Starting point.
	param: Control point setting the initial tangent.
	param: Control point setting the final tangent.
	param: Ending point.
	End Rem
	Method New(p0:SVec2D, p1:SVec2D, p2:SVec2D, p3:SVec2D)
		Self.p0 = p0
		Self.p1 = p1
		Self.p2 = p2
		Self.p3 = p3
	End Method

	Rem
	bbdoc: Samples the cubic directly.
	param: Bézier parameter, normally between zero and one. Values outside this interval extrapolate.
	returns: Position on the curve, from p0 at zero to p3 at one.
	about: Equal parameter steps need not correspond to equal distances along the path.
	End Rem
	Method Point:SVec2D(t:Double)
		If t = 0 Then Return p0
		If t = 1 Then Return p3
		Local u:Double = 1 - t
		Return p0 * (u*u*u) + p1 * (3*u*u*t) + p2 * (3*u*t*t) + p3 * (t*t*t)
	End Method

	Rem
	bbdoc: Computes the change in position per unit of the curve parameter.
	param: Parameter at which to evaluate the derivative.
	returns: Tangent vector including magnitude. It can be zero at a stationary point.
	End Rem
	Method Derivative:SVec2D(t:Double)
		Local u:Double = 1 - t
		Return (p1-p0) * (3*u*u) + (p2-p1) * (6*u*t) + (p3-p2) * (3*t*t)
	End Method

	Rem
	bbdoc: Splits the segment without changing its shape.
	param: Parameter between zero and one at which the pieces meet.
	param: Receives the part from p0 to the split point.
	param: Receives the part from the split point to p3.
	about: Each result has its own parameter interval from zero to one.
	End Rem
	Method Split(t:Double, first:SCubicBezier Var, second:SCubicBezier Var)
		Local a:SVec2D = p0.Interpolate(p1, t)
		Local b:SVec2D = p1.Interpolate(p2, t)
		Local c:SVec2D = p2.Interpolate(p3, t)
		Local d:SVec2D = a.Interpolate(b, t)
		Local e:SVec2D = b.Interpolate(c, t)
		Local middle:SVec2D = d.Interpolate(e, t)
		first = New SCubicBezier(p0, a, d, middle)
		second = New SCubicBezier(middle, e, c, p3)
	End Method
End Struct

Private
Extern "C"
	Function bmx_curves_fit_path:Int(points:SVec2D Ptr, count:Int, tolerance:Double, closed:Int, output:SCubicBezier Ptr)
End Extern
Public

Rem
bbdoc: Fits connected cubic Bézier segments to ordered samples.
param: Finite points from a single contour, in drawing order.
param: Positive finite distance in the same units as the points.
param: True to join the last sample to the first. The first sample may be repeated at the end.
returns: Segments in traversal order, or an empty array for fewer than two open or three closed samples after cleaning.
about: Consecutive duplicates are ignored. Open endpoints are preserved. Higher tolerances can
remove small features. Invalid input or excessive path complexity raises a String exception.
End Rem
Function FitBezierPath:SCubicBezier[](points:SVec2D[], tolerance:Double, closed:Int=False)
	Local output:SCubicBezier[] = New SCubicBezier[points.Length]
	Local n:Int = bmx_curves_fit_path(points, points.Length, tolerance, closed, output)
	If n < 0 Then Throw "Cannot fit path. Check finite samples, positive tolerance and path complexity."
	Return output[..n]
End Function

Rem
bbdoc: A cubic Bézier timing function with endpoints (0,0) and (1,1).
about: Each handle's x coordinate must lie in 0..1. The y coordinates may overshoot.
End Rem
Struct SBezierEasing
	Rem
	bbdoc: Normalised time and progress coordinates of the first and second control points.
	End Rem
	Field ReadOnly x1:Double, y1:Double, x2:Double, y2:Double

	Rem
	bbdoc: Creates a timing curve in CSS cubic-bezier argument order.
	param: Time coordinate of the first handle, from zero to one.
	param: Progress coordinate of the first handle.
	param: Time coordinate of the second handle, from zero to one.
	param: Progress coordinate of the second handle.
	about: All coordinates must be finite. Invalid coordinates raise a String exception. The progress
	coordinates may lie outside the unit interval.
	End Rem
	Method New(x1:Double, y1:Double, x2:Double, y2:Double)
		RequireFinite(x1)
		RequireFinite(y1)
		RequireFinite(x2)
		RequireFinite(y2)
		If x1 < 0 Or x1 > 1 Or x2 < 0 Or x2 > 1 Then Throw "Bézier timing handles require x in 0..1"
		Self.x1 = x1
		Self.y1 = y1
		Self.x2 = x2
		Self.y2 = y2
	End Method

	Rem
	bbdoc: Builds the underlying geometric curve.
	returns: A cubic from (0,0) to (1,1) with the specified control points.
	End Rem
	Method Segment:SCubicBezier()
		Return New SCubicBezier(New SVec2D(0,0), New SVec2D(x1,y1), New SVec2D(x2,y2), New SVec2D(1,1))
	End Method

	Rem
	bbdoc: Finds the Bézier parameter for an elapsed time.
	param: Normalised elapsed time, clamped to zero through one.
	returns: Parameter whose point on the segment has the requested clamped x coordinate.
	End Rem
	Method Parameter:Double(time:Double)
		If IsNan(time) Then Return time
		If time <= 0 Then Return 0
		If time >= 1 Then Return 1
		' The crossed extreme handles give x = 0.5 + 4*(t-0.5)^3.
		' Invert directly to avoid cancellation at the stationary point.
		If x1 = 1 And x2 = 0 Then
			If time < 0.5 Then Return 0.5 - ((0.5-time)*0.25) ^ (1.0/3)
			Return 0.5 + ((time-0.5)*0.25) ^ (1.0/3)
		End If
		' Reflect the upper half before solving so a flat final handle does
		' not lose precision when x is very close to one.
		If time > 0.5 Then Return 1 - Solve(1-time, 1-x2, 1-x1)
		Return Solve(time, x1, x2)
	End Method

	Private
	Function Solve:Double(time:Double, a:Double, b:Double)
		Local low:Double, high:Double = 1, t:Double = time
		' Keep a bracket around the root. Switch to bisection whenever
		' Newton leaves it, or after eight iterations near flat handles.
		For Local i:Int = 0 Until 60
			Local u:Double = 1 - t
			Local delta:Double = t * (3*u*u*a + 3*u*t*b + t*t) - time
			If delta = 0 Then Return t
			If delta < 0 Then
				low = t
			Else
				high = t
			End If
			If high - low < 1.0e-14 Then Exit
			If i < 8 Then
				Local slope:Double = 3 * (u*u*a + 2*u*t*(b-a) + t*t*(1-b))
				If slope > 0 Then
					Local candidate:Double = t - delta / slope
					If candidate > low And candidate < high Then
						t = candidate
						Continue
					End If
				End If
			End If
			t = (low + high) * 0.5
		Next
		Return (low + high) * 0.5
	End Function

	Public
	Rem
	bbdoc: Evaluates progress at the requested elapsed time.
	param: Elapsed time divided by duration. Times at or below zero return zero and times at or above one return one.
	returns: The y coordinate at the clamped time. Overshoot is preserved.
	End Rem
	Method Evaluate:Double(time:Double)
		If time <= 0 Then Return 0
		If time >= 1 Then Return 1
		If x1 = y1 And x2 = y2 Then Return time
		Local t:Double = Parameter(time), u:Double = 1 - t
		Return (3*u*u*t)*y1 + (3*u*t*t)*y2 + t*t*t
	End Method
End Struct

Rem
bbdoc: Interpolation from one key to the next. Step holds the left value. StepNext uses the right value strictly between keys.
End Rem
Enum ECurveInterpolation
	Rem
	bbdoc: Interpolates at a constant rate between the key values.
	End Rem
	Linear
	Rem
	bbdoc: Holds the left value until the next key is reached.
	End Rem
	Step
	Rem
	bbdoc: Uses the outgoing and incoming slopes and weights to form a cubic.
	End Rem
	Hermite
	Rem
	bbdoc: Uses the right value immediately after leaving the left key.
	End Rem
	StepNext
End Enum

Rem
bbdoc: How a key's incoming and outgoing slopes are determined.
End Rem
Enum ECurveTangentMode
	Rem
	bbdoc: Keeps the supplied slopes independent.
	End Rem
	Free
	Rem
	bbdoc: Uses the outgoing slope on both sides of the key.
	End Rem
	Linked
	Rem
	bbdoc: Sets both slopes to zero.
	End Rem
	Flat
	Rem
	bbdoc: Uses the slope between the neighbouring keys, or the nearest interval at an endpoint.
	End Rem
	Auto
	Rem
	bbdoc: Flattens extrema and plateaus and limits tangents to reduce overshoot.
	End Rem
	ClampedAuto
End Enum

Rem
bbdoc: Default handle reach of one third of the adjacent time interval. Two default weights give an ordinary cubic Hermite segment.
End Rem
Const CURVE_DEFAULT_WEIGHT:Double = 1.0/3.0

Rem
bbdoc: A time and value with incoming and outgoing slopes in value units per time unit.
End Rem
Struct SCurveKey
	Rem
	bbdoc: Key position in application time units and scalar value at that time.
	End Rem
	Field ReadOnly time:Double, value:Double
	Rem
	bbdoc: How the curve travels from this key to the next key.
	End Rem
	Field ReadOnly interpolation:ECurveInterpolation
	Rem
	bbdoc: Incoming and outgoing rates of change in value units per time unit.
	End Rem
	Field ReadOnly inSlope:Double, outSlope:Double
	Rem
	bbdoc: Rule used to determine the two slopes when constructing a curve.
	End Rem
	Field ReadOnly tangentMode:ECurveTangentMode
	Rem
	bbdoc: Incoming and outgoing handle reaches as fractions of their respective time intervals.
	End Rem
	Field ReadOnly inWeight:Double, outWeight:Double

	Rem
	bbdoc: Defines a scalar key and the interpolation to its next neighbour.
	param: Finite time in the units used for playback.
	param: Finite value at the key.
	param: Interpolation for the outgoing segment. Defaults to linear.
	param: Incoming slope, used by the preceding cubic segment.
	param: Outgoing slope, used by the following cubic segment.
	param: How to resolve the slopes. Free keeps both supplied slopes.
	param: Fraction of the preceding interval reached by the incoming handle, from zero to one.
	param: Fraction of the following interval reached by the outgoing handle, from zero to one.
	about: Zero weight collapses a handle. Weights remain independent even with linked slopes.
	Automatic slopes are computed by #TKeyframeCurve once neighbouring keys are available. Non-finite
	values or out-of-range weights raise a String exception.
	End Rem
	Method New(time:Double, value:Double, interpolation:ECurveInterpolation = ECurveInterpolation.Linear, inSlope:Double = 0, outSlope:Double = 0, tangentMode:ECurveTangentMode = ECurveTangentMode.Free, ..
		inWeight:Double = CURVE_DEFAULT_WEIGHT, outWeight:Double = CURVE_DEFAULT_WEIGHT)
		RequireFinite(time)
		RequireFinite(value)
		RequireFinite(inSlope)
		RequireFinite(outSlope)
		If Not (inWeight >= 0 And inWeight <= 1 And outWeight >= 0 And outWeight <= 1) Then Throw "Curve weights must be in 0..1"
		Self.inWeight = inWeight
		Self.outWeight = outWeight
		Self.time = time
		Self.value = value
		Self.interpolation = interpolation
		Self.tangentMode = tangentMode
		If tangentMode = ECurveTangentMode.Linked Then inSlope = outSlope
		If tangentMode = ECurveTangentMode.Flat Then
			inSlope = 0
			outSlope = 0
		End If
		Self.inSlope = inSlope
		Self.outSlope = outSlope
	End Method

	Rem
	bbdoc: Builds a cubic from the outgoing handle of this key and the incoming handle of @b.
	param: Following key in increasing time order.
	returns: Cubic segment with time on the x axis and value on the y axis.
	about: Use resolved keys from #TKeyframeCurve.Keys for automatic tangents. This method always
	builds a cubic, regardless of the interpolation mode.
	End Rem
	Method SegmentTo:SCubicBezier(b:SCurveKey)
		Local span:Double = b.time-time
		Local outgoing:Double = span*outWeight, incoming:Double = span*b.inWeight
		Return New SCubicBezier(New SVec2D(time,value),New SVec2D(time+outgoing,value+outgoing*outSlope), ..
			New SVec2D(b.time-incoming,b.value-incoming*b.inSlope),New SVec2D(b.time,b.value))
	End Method

	Rem
	bbdoc: Converts elapsed time within a weighted cubic segment to its Bézier parameter.
	param: Following key providing the incoming weight.
	param: Elapsed time since this key divided by the interval to the next key, clamped to zero through one.
	returns: Parameter from zero to one for use with the cubic returned by SegmentTo.
	End Rem
	Method ParameterTo:Double(b:SCurveKey,fraction:Double)
		If outWeight = CURVE_DEFAULT_WEIGHT And b.inWeight = CURVE_DEFAULT_WEIGHT Then Return Max(0.0,Min(1.0,fraction))
		Local timing:SBezierEasing = New SBezierEasing(outWeight,0,1-b.inWeight,1)
		Return timing.Parameter(fraction)
	End Method
End Struct

Rem
bbdoc: Behaviour outside the authored key interval, independently for each end.
End Rem
Enum ECurveInfinity
	Rem
	bbdoc: Holds the nearest endpoint value.
	End Rem
	Constant
	Rem
	bbdoc: Extends the adjacent linear rate or cubic endpoint slope. Stepped segments hold their value.
	End Rem
	Linear
	Rem
	bbdoc: Repeats the key interval, starting each new cycle at the first value.
	End Rem
	Cycle
	Rem
	bbdoc: Repeats with the difference between last and first values added for each elapsed cycle.
	End Rem
	CycleWithOffset
	Rem
	bbdoc: Alternates forward and backward playback over successive intervals.
	End Rem
	Oscillate
End Enum

Rem
bbdoc: A scalar curve over one or more strictly increasing key times.
about: The curve takes a copy of the keys. Evaluation uses binary search and defaults to holding both endpoints.
End Rem
Type TKeyframeCurve
	Rem
	bbdoc: Extrapolation modes before the first key and after the last key, respectively.
	End Rem
	Field ReadOnly preInfinity:ECurveInfinity, postInfinity:ECurveInfinity
	Private
	Field _keys:SCurveKey[]

	Method AutomaticSlope:Double(i:Int,clamped:Int)
		If _keys.Length = 1 Then Return 0
		Local key:SCurveKey = _keys[i]
		If i = 0 Then Return (_keys[1].value-key.value)/(_keys[1].time-key.time)
		Local a:SCurveKey = _keys[i-1]
		If i = _keys.Length-1 Then Return (key.value-a.value)/(key.time-a.time)
		Local b:SCurveKey = _keys[i+1]
		If Not clamped Then Return (b.value-a.value)/(b.time-a.time)

		' Shape-preserving cubic Hermite (PCHIP). Flatten extrema and plateaus.
		Local h0:Double = key.time-a.time, h1:Double = b.time-key.time
		Local d0:Double = (key.value-a.value)/h0, d1:Double = (b.value-key.value)/h1
		If Not d0 Or Not d1 Or Sgn(d0) <> Sgn(d1) Then Return 0
		' Normalised weights and ratios avoid taking reciprocals of tiny slopes.
		Local scale:Double = Max(h0,h1)
		Local fraction:Double = (h0/scale)/(h0/scale+h1/scale)
		Local w0:Double = (2-fraction)/3, w1:Double = (1+fraction)/3
		If Abs(d0) <= Abs(d1) Then Return d0/(w0+w1*(d0/d1))
		Return d1/(w1+w0*(d1/d0))
	End Method

	Public
	Rem
	bbdoc: Copies the keys and resolves automatic tangents.
	param: One or more keys with strictly increasing times and finite intervals.
	param: Behaviour before the first key. Defaults to holding its value.
	param: Behaviour after the last key. Defaults to holding its value.
	about: An empty array or invalid time interval raises a String exception. A single key gives a
	constant curve for every extrapolation mode.
	End Rem
	Method New(keys:SCurveKey[], preInfinity:ECurveInfinity = ECurveInfinity.Constant, postInfinity:ECurveInfinity = ECurveInfinity.Constant)
		Self.preInfinity = preInfinity
		Self.postInfinity = postInfinity
		If Not keys.Length Then Throw "A curve needs at least one key"
		For Local i:Int = 1 Until keys.Length
			Local span:Double = keys[i].time - keys[i-1].time
			If span <= 0 Or IsInf(span) Then Throw "Curve key times must increase with finite intervals"
		Next
		_keys = keys[..]
		For Local i:Int = 0 Until _keys.Length
			Local key:SCurveKey = _keys[i]
			If key.tangentMode = ECurveTangentMode.Auto Or key.tangentMode = ECurveTangentMode.ClampedAuto Then
				Local slope:Double = AutomaticSlope(i,key.tangentMode = ECurveTangentMode.ClampedAuto)
				' Keep weighted ClampedAuto control values within the adjacent value ranges.
				If key.tangentMode = ECurveTangentMode.ClampedAuto Then
					If i And key.inWeight > CURVE_DEFAULT_WEIGHT Then
						Local prev:SCurveKey = _keys[i-1]
						Local limit:Double = Abs((key.value-prev.value)/(key.time-prev.time))/key.inWeight
						slope = Max(-limit,Min(limit,slope))
					End If
					If i+1 < _keys.Length And key.outWeight > CURVE_DEFAULT_WEIGHT Then
						Local following:SCurveKey = _keys[i+1]
						Local limit:Double = Abs((following.value-key.value)/(following.time-key.time))/key.outWeight
						slope = Max(-limit,Min(limit,slope))
					End If
				End If
				_keys[i] = New SCurveKey(key.time,key.value,key.interpolation,slope,slope,key.tangentMode,key.inWeight,key.outWeight)
			End If
		Next
	End Method

	Rem
	bbdoc: Retrieves the keys for inspection or editing.
	returns: An independent array with resolved slopes and the original tangent modes.
	about: Replace entries in the copy and pass it to WithKeys to construct an edited curve.
	End Rem
	Method Keys:SCurveKey[]()
		Return _keys[..]
	End Method

	Rem
	bbdoc: Builds an edited curve without modifying this one.
	param: Replacement keys in strictly increasing time order.
	returns: A new curve with the same extrapolation modes and recalculated automatic slopes.
	End Rem
	Method WithKeys:TKeyframeCurve(keys:SCurveKey[])
		Return New TKeyframeCurve(keys,preInfinity,postInfinity)
	End Method

	Rem
	bbdoc: Samples the scalar curve.
	param: Playback time in the same units as the keys.
	returns: The exact value at a key, the interpolated value between keys or the extrapolated value outside the key range.
	End Rem
	Method Evaluate:Double(time:Double)
		Local last:Int = _keys.Length-1
		If time < _keys[0].time Then Return Outside(time,preInfinity,0)
		If time > _keys[last].time Then Return Outside(time,postInfinity,last)
		Return Inside(time)
	End Method

	Private
	Method Outside:Double(time:Double,mode:ECurveInfinity,index:Int)
		Local last:Int = _keys.Length-1
		Local endpoint:SCurveKey = _keys[index]
		If Not last Or mode = ECurveInfinity.Constant Or IsInf(time) Then Return endpoint.value
		If mode = ECurveInfinity.Linear Then
			' Continue the derivative of the adjacent segment, including held steps.
			Local i:Int = Max(0,index-1)
			Local a:SCurveKey = _keys[i], b:SCurveKey = _keys[i+1]
			Local slope:Double
			Select a.interpolation
				Case ECurveInterpolation.Linear
					slope = (b.value-a.value)/(b.time-a.time)
				Case ECurveInterpolation.Hermite
					If index Then slope = b.inSlope Else slope = a.outSlope
			End Select
			If Not slope Then Return endpoint.value
			Return endpoint.value+(time-endpoint.time)*slope
		End If

		Local firstTime:Double = _keys[0].time, lastTime:Double = _keys[last].time
		Local span:Double = lastTime-firstTime, elapsed:Double = time-firstTime
		' Signed remainder avoids integer cycle counters and keeps negative times in phase.
		If mode = ECurveInfinity.Oscillate Then
			Local distance:Double = Abs(elapsed) Mod (2*span)
			If distance >= span Then Return Inside(lastTime-(distance-span))
			Return Inside(firstTime+distance)
		End If
		Local phase:Double = elapsed Mod span
		Local mapped:Double = firstTime+phase
		If phase < 0 Then
			mapped = lastTime+phase
			phase :+ span
		End If
		Local value:Double = Inside(mapped)
		If mode = ECurveInfinity.CycleWithOffset Then
			Local delta:Double = _keys[last].value-_keys[0].value
			If delta Then value :+ Round((elapsed-phase)/span)*delta
		End If
		Return value
	End Method

	Method Inside:Double(time:Double)
		Local low:Int, high:Int = _keys.Length - 1
		If time <= _keys[low].time Then Return _keys[low].value
		If time >= _keys[high].time Then Return _keys[high].value
		If IsNan(time) Then Return time
		While high - low > 1
			Local midIndex:Int = low + (high - low) / 2
			If time < _keys[midIndex].time Then
				high = midIndex
			Else
				low = midIndex
			End If
		Wend
		Local a:SCurveKey = _keys[low], b:SCurveKey = _keys[high]
		If time = a.time Or a.interpolation = ECurveInterpolation.Step Then Return a.value
		If a.interpolation = ECurveInterpolation.StepNext Then Return b.value
		Local span:Double = b.time - a.time
		Local t:Double = (time - a.time) / span, u:Double = 1 - t
		If a.interpolation = ECurveInterpolation.Hermite Then
			If a.outWeight <> CURVE_DEFAULT_WEIGHT Or b.inWeight <> CURVE_DEFAULT_WEIGHT Then
				Local path:SCubicBezier = a.SegmentTo(b)
				Return path.Point(a.ParameterTo(b,t)).y
			End If
			' Convert the two slopes to tangents on the unit interval.
			Return u*u*(1+2*t)*a.value + t*t*(1+2*u)*b.value + t*u*span*(u*a.outSlope - t*b.inSlope)
		End If
		Return u*a.value + t*b.value
	End Method
End Type
