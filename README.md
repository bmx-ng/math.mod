# math.mod
Mathematics modules for BlitzMax NG.

## Statistics

[Math.Statistics](statistics.mod/README.md) builds histograms with automatic or
explicit bins and calculates counts, relative frequencies and probability densities.
It also computes sample percentiles, medians, quartiles and box plots with outlier detection. Use it for sample means, variance, standard errors and Student’s t confidence intervals too.

For paired measurements, use Pearson correlations, correlation matrices and two-dimensional histograms.

For time series, compute simple or exponential moving averages and group trades into open-high-low-close (OHLC) bars with volume.

## Curves and animation

* [Math.Curves](curves.mod/README.md) evaluates easing functions, fits cubic
  Bézier paths and samples keyframe tracks.
* [Math.CurveIO](curveio.mod/README.md) saves and loads those timing curves
  and keyframe tracks as JSON, including named animation channels.

## Reducing sampled paths

Pass one contour at a time as an ordered array of `SVec2D` points. Both functions
take a positive finite distance tolerance in the units of those points. A higher
tolerance permits more deviation. Both leave the input unchanged.

- Import `Math.Polygon` for `SimplifyPath(samples, tolerance, closed)`. It returns a
  subset of the original vertices, preserving the first point and open endpoints.
  A closed result omits the repeated start.
- Import `Math.Curves` for `FitBezierPath(samples, tolerance, closed)`. It returns
  connected `SCubicBezier[]` segments, including the closing segment for a loop.
  Straight runs have evenly spaced controls.

The optional `closed` flag defaults to False. Consecutive duplicate points are
ignored. Closed inputs can include or omit the repeated start. The operations
do not guarantee preservation of topology at large tolerances.

See the [console example](curves.mod/examples/fit_path.bmx). Neither function
requires a renderer. Keep both modules in the same source tree when building
Math.Curves because its native fitter includes Math.Polygon's subdivision header.
