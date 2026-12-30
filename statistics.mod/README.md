# Math.Statistics

Use `THistogram` to summarise a `Double[]` without sorting or retaining it. The module depends only on the BlitzMax runtime and BRL.Math. A histogram can be reused across reports, charts or calculations.

```blitzmax
SuperStrict
Framework BRL.StandardIO
Import Math.Statistics

Local times:Double[] = [5.0, 7.5, 8.0, 9.0, 12.0, 14.0, 16.0]
Local h:THistogram = THistogram.WithEdges(times, [0.0, 8.0, 12.0, 16.0])
For Local i:Int = 0 Until h.BinCount()
    Print h.Edge(i) + " to " + h.Edge(i+1) + "   " + h.Count(i)
Next
```

The counts are 2, 2 and 3. A value on an internal boundary goes into the interval to its right. The final interval includes its upper boundary, so 16 is counted. Use `FindBin(value)` for the same lookup. It returns -1 for excluded values.

## Choosing boundaries

| Call | Behaviour |
|---|---|
| `THistogram.Create(times)` | Covers the observed range using Sturges’ rule, 1 + ceil(log₂ n) bins for n finite observations. |
| `THistogram.Create(times, 8)` | Divides the observed range into eight equal intervals. |
| `THistogram.WithRange(times, 0, 40, 20)` | Uses fixed bounds for comparisons between samples. Omit the count for automatic binning of the observations in range. |
| `THistogram.WithWidth(times, 2)` | Starts at the smallest finite observation and extends the last bin as needed to keep all widths equal. |
| `THistogram.WithEdges(times, edges)` | Uses explicit increasing boundaries, including unequal intervals. |

Automatic binning uses one interval for constant data and can reduce the count when adjacent boundaries would coincide at double precision. Without finite data, observed-range methods return zero bins. Explicit bounds or edges still produce bins with zero counts. Invalid configurations, including requests above `THistogram.MaxBins` (1,048,576), throw a string exception.

## Interpreting counts

`SampleCount()` counts included observations. `Underflow()`, `Overflow()` and `InvalidCount()` report values below the range, above it and non-finite respectively. Together the four counts equal the input length.

`RelativeFrequency(i)` divides the count by the included sample size. `Density(i)` additionally divides by bin width. For unequal intervals, plot density so that each bar’s area represents its share of observations. Both methods return zero for empty bins.

Run [the standalone checks](tests/histogram.bmx) to see boundary, precision and invalid-input examples.
