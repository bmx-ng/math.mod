Private

' log(Gamma(x+1/2) / Gamma(x)) without subtracting two large log-gamma values.
' Shift small arguments by recurrence, then use the Stirling expansion of the ratio.
Function LogHalfRatio:Double(x:Double)
	Local correction:Double
	While x < 32
		correction :+ Log(x / (x + 0.5))
		x :+ 1
	Wend

	Local q:Double = 1 / (x * x)
	Return correction + 0.5 * Log(x) + (-0.125 + q * (1.0 / 192 + q * (-1.0 / 640 + q * 17.0 / 14336))) / x
End Function

Function NonZero:Double(value:Double)
	If Abs(value) < 1.0e-280 Then
		Return 1.0e-280
	End If

	Return value
End Function

' Continued fraction for the regularised incomplete beta, evaluated on the
' rapidly converging side of the distribution by StudentProbability.
Function BetaFraction:Double(a:Double, b:Double, x:Double)
	Local c:Double = 1, d:Double = 1 / NonZero(1 - (a + b) * x / (a + 1))
	Local result:Double = d
	For Local i:Int = 1 To 512
		Local k:Double = a + 2 * i
		Local term:Double = i * (b - i) * x / ((k - 1) * k)
		d = 1 / NonZero(1 + term * d)
		c = NonZero(1 + term / c)
		result :* d * c
		term = -(a + i) * (a + b + i) * x / (k * (k + 1))
		d = 1 / NonZero(1 + term * d)
		c = NonZero(1 + term / c)
		Local change:Double = d * c
		result :* change
		If Abs(change - 1) < Max(2.0e-15, a * 5.0e-16) Then
			Return result
		End If
	Next

	Throw "Student probability did not converge"
End Function

' For large samples avoid the loss of precision in the beta fraction at
' x close to one. Integrate the normal density near zero and use the
' continued fraction for the Mills ratio in the tails.
Function NormalProbability:Double(z:Double, central:Int)
	Local density:Double = 0.7978845608028654 * Exp(-z * z / 2)
	If z < 2 Then
		Local term:Double = z, total:Double = z
		For Local k:Int = 3 To 101 Step 2
			term :* z * z / k
			total :+ term
			If term <= total * 1.0e-16 Then
				Exit
			End If
		Next

		If central Then
			Return density * total
		End If

		Return 1 - density * total
	End If

	Local ratio:Double
	For Local k:Int = 128 To 1 Step -1
		ratio = k / (z + ratio)
	Next

	If central Then
		Return 1 - density / (z + ratio)
	End If

	Return density / (z + ratio)
End Function

Function StudentProbability:Double(t:Double, df:Int, normalizer:Double, central:Int)
	If df >= 100000 Then
		Return NormalProbability(t, central)
	End If

	Local a:Double = df * 0.5, r:Double = t * t / df
	Local x:Double = 1 / (1 + r), y:Double = r / (1 + r)
	Local logTerm:Double = Log(1 + r)
	If r < 0.0001 Then
		logTerm = r * (1 + r * (-0.5 + r * (1.0 / 3 - r * 0.25)))
	End If

	Local factor:Double = Exp(normalizer - a * logTerm) * (t / Sqr(df + t * t))
	If y < 1.5 / (a + 2.5) Then
		Local mass:Double = 2 * factor * BetaFraction(0.5, a, y)
		If central Then
			Return mass
		End If

		Return 1 - mass
	End If

	Local tail:Double = factor * BetaFraction(a, 0.5, x) / a
	If central Then
		Return 1 - tail
	End If

	Return tail
End Function

Public
Rem
bbdoc: Critical value for a two-sided Student's t interval.
param: Positive degrees of freedom, typically the sample size minus one.
param: Central probability strictly between zero and one, for example 0.95.
returns: Positive t such that the interval from -t to t contains the requested probability.
End Rem
Function StudentTCritical:Double(degreesOfFreedom:Int, confidence:Double = 0.95)
	If degreesOfFreedom < 1 Or Not (confidence > 0 And confidence < 1) Then
		Throw "Invalid Student interval parameters"
	End If

	Local normalizer:Double = LogHalfRatio(degreesOfFreedom * 0.5) - 0.5723649429247001
	Local central:Int = confidence < 0.5
	Local target:Double = 1 - confidence
	If central Then
		target = confidence
	End If

	Local lo:Double, hi:Double = 1
	If central Then
		hi = 4 * confidence
	End If

	While Not central And StudentProbability(hi, degreesOfFreedom, normalizer, False) > 1 - confidence
		hi :* 2
	Wend

	For Local i:Int = 1 To 64
		Local mid:Double = (lo + hi) / 2
		If mid = lo Or mid = hi Then
			Exit
		End If

		Local mass:Double = StudentProbability(mid, degreesOfFreedom, normalizer, central)
		If (central And mass < target) Or (Not central And mass > target) Then
			lo = mid
		Else
			hi = mid
		End If
	Next

	Local z:Double = (lo + hi) / 2
	If degreesOfFreedom < 100000 Then
		Return z
	End If
	' Cornish-Fisher expansion for the Student quantile in powers of 1/df.
	Local q:Double = z * z, h:Double = 1.0 / degreesOfFreedom
	Return z + z * h * ((q + 1) / 4 + h * ((5 * q * q + 16 * q + 3) / 96 + h * (3 * q * q * q + 19 * q * q + 17 * q - 15) / 384))
End Function

Rem
bbdoc: A finite estimate and its lower and upper bounds, in the same units.
End Rem
Type TStatInterval
	Rem
	bbdoc: Central estimate within the interval.
	End Rem
	Field ReadOnly estimate:Double
	Rem
	bbdoc: Inclusive lower endpoint.
	End Rem
	Field ReadOnly lower:Double
	Rem
	bbdoc: Inclusive upper endpoint.
	End Rem
	Field ReadOnly upper:Double

	Rem
	bbdoc: Constructs an interval from absolute endpoints.
	param: Central value, within the interval.
	param: Lower endpoint.
	param: Upper endpoint.
	End Rem
	Method New(estimate:Double, lower:Double, upper:Double)
		If Not (lower <= estimate And estimate <= upper) Or IsInf(lower) Or IsInf(upper) Then
			Throw "Invalid interval endpoints"
		End If

		Self.estimate = estimate
		Self.lower = lower
		Self.upper = upper
	End Method

	Rem
	bbdoc: Builds an interval from symmetric or asymmetric error magnitudes.
	param: Central value.
	param: Non-negative distance below the estimate.
	param: Non-negative distance above the estimate.
	returns: The corresponding absolute interval.
	End Rem
	Function FromErrors:TStatInterval(estimate:Double, minusError:Double, plusError:Double)
		If minusError < 0 Or plusError < 0 Then
			Throw "Error magnitudes cannot be negative"
		End If

		Return New TStatInterval(estimate, estimate - minusError, estimate + plusError)
	End Function

	Rem
	bbdoc: Builds a symmetric interval around an estimate.
	param: Central value.
	param: Non-negative distance on each side.
	returns: The corresponding absolute interval.
	End Rem
	Function FromErrors:TStatInterval(estimate:Double, error:Double)
		Return FromErrors(estimate, error, error)
	End Function
End Type

Rem
bbdoc: Computes pointwise Student's t confidence intervals for several samples.
param: One array of observations per group.
param: Confidence level strictly between zero and one.
returns: One interval per group. Groups with fewer than two finite samples give Null.
about: These are individual intervals, with no adjustment for simultaneous coverage.
End Rem
Function MeanConfidenceIntervals:TStatInterval[](groups:Double[][], confidence:Double = 0.95)
	If Not (confidence > 0 And confidence < 1) Then
		Throw "Invalid confidence level"
	End If

	Local result:TStatInterval[] = New TStatInterval[groups.Length]
	Local previous:Int, critical:Double
	For Local i:Int = 0 Until groups.Length
		Local stats:TSampleStatistics = New TSampleStatistics(groups[i])
		Local n:Int = stats.SampleCount()
		If n < 2 Then
			Continue
		End If

		If n <> previous Then
			critical = StudentTCritical(n - 1, confidence)
			previous = n
		End If

		result[i] = TStatInterval.FromErrors(stats.Mean(), stats.StandardError() * critical)
	Next

	Return result
End Function
