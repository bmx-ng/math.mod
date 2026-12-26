# Math.Curves

Animate a value, sample a path or fit a curve to recorded points. All
calculations use double precision. You supply the time or the samples,
so the same code works in an update loop or an offline tool.

## Animate a value

Divide elapsed time by duration to get normalised time. Multiply the eased
progress by the distance to travel, then add the starting value.

```blitzmax
SuperStrict
Framework BRL.StandardIO
Import Math.Curves

Local elapsed:Double = 0.5
Local duration:Double = 2.0
Local progress:Double = Ease(elapsed / duration, EEasing.Quadratic, EEaseDirection.EaseOut)
Print 20 + (100 - 20) * progress  ' 55
```

`Ease` clamps the input to 0 through 1. Back and Elastic can overshoot,
so choose a different shape if the result must stay within a fixed range.
For custom timing, `SBezierEasing.Evaluate` takes normalised time and
finds the corresponding progress on a cubic Bézier curve.

## Build a track and edit a key

Use `TKeyframeCurve` when you have explicit times and values. The example
moves to 80 in two seconds, then holds there until the last key.

```blitzmax
SuperStrict
Framework BRL.StandardIO
Import Math.Curves

Local track:TKeyframeCurve = New TKeyframeCurve([ ..
    New SCurveKey(0, 0, ECurveInterpolation.Hermite), ..
    New SCurveKey(2, 80, ECurveInterpolation.Step), ..
    New SCurveKey(3, 0)])
Print track.Evaluate(1)    ' 40
Print track.Evaluate(2.5)  ' 80

Local keys:SCurveKey[] = track.Keys()
keys[1] = New SCurveKey(2, 100, ECurveInterpolation.Step)
Local edited:TKeyframeCurve = track.WithKeys(keys)
Print edited.Evaluate(1)   ' 50
Print track.Evaluate(1)    ' 40
```

Key times must increase strictly. Each key controls interpolation to its
right. Hermite segments use slopes in value units per time unit and handle
weights expressed as fractions of the interval. Use `ClampedAuto` on both
ends to smooth a transition while avoiding overshoot. By default a track
holds its endpoint values outside the key range.

## Work with paths

`SCubicBezier.Point(t)` samples a geometric segment by parameter. A value
of 0.5 need not be halfway along the path by distance. To turn sampled
points into connected segments, use `FitBezierPath`. Its tolerance is a
distance in the coordinate system of the samples.

* [Guide](doc/intro.bbdoc) covers subdivision, fitting, weighted tangents and looping.
* [Easing example](examples/easing.bmx) compares built-in and custom timing.
* [Path example](examples/fit_path.bmx) compares Bézier fitting with polyline simplification.
* [Math.CurveIO](../curveio.mod/README.md) adds JSON persistence for timing functions and keyframes.

When building from source, keep `polygon.mod/path_reduce.h` alongside
`curves.mod` in the math.mod tree. The native fitter shares that header
with Math.Polygon. Applications can import Math.Curves alone.
