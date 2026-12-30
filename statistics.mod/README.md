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

## Percentiles, quartiles and outliers

Create a `TSampleStatistics` once when you need several statistics for the same observations. It sorts a private copy of the finite values. `SampleCount()` counts those values and `InvalidCount()` counts the excluded ones.

```blitzmax
SuperStrict
Framework BRL.StandardIO
Import Math.Statistics

Local times:Double[] = [1.0, 2.0, 3.0, 4.0, 10.0]
Local stats:TSampleStatistics = New TSampleStatistics(times)
If stats.SampleCount() Then
    Print stats.Median()                 ' 3
    Print stats.Quartile(1)              ' 2
    Print stats.InterquartileRange()     ' 2
    Print stats.Percentile(90)           ' 7.6
    Local box:TBoxPlotSummary = stats.BoxPlot()
    Print box.upperFence                 ' 7
    Print box.upperWhisker               ' 4
    For Local value:Double = EachIn box.Outliers()
        Print value                      ' 10
    Next
End If
```

Percentiles use linear interpolation at zero-based rank `(n - 1) × p / 100` (type 7).
The argument is a percentage from 0 to 100. Quartiles 0 through 4 correspond to the minimum, Q1, median, Q3 and maximum. Direct percentile and quartile queries throw a string exception if no finite values remain. `BoxPlot()` returns Null in that case, so a missing group can be skipped.

The interquartile range (IQR) is Q3 − Q1. The default fences lie 1.5 IQR below Q1 and above Q3. Values on a fence are included. Use `BoxPlot(3)` for wider fences, or `box.IsOutlier(value)` to test a new value against the original sample. Whiskers reach the most extreme included observations on either side, stopping at the box if no such observation extends beyond it. If the IQR is zero, all finite values differing from the common quartile are outliers.

The summary retains the five sample statistics, fence and whisker positions, and sorted outliers. Use `OutlierCount()` and `Outlier(index)` for indexed access or `Outliers()` for a separate copy. See the [quantile tests](tests/quantiles.bmx) for additional cases.

## Sample means and uncertainty

Use `TSampleStatistics` for repeated measurements. The standard deviation describes the spread of the observations. The standard error estimates the uncertainty of the mean.

```blitzmax
SuperStrict
Framework BRL.StandardIO
Import Math.Statistics

Local sample:TSampleStatistics = New TSampleStatistics([1.0, 2.0, 3.0, 4.0, 5.0])
Local limits:TStatInterval = sample.ConfidenceInterval(0.95)
If limits Then
    Print "Mean " + limits.estimate
    Print "95% interval from " + limits.lower + " to " + limits.upper
    Print "Standard error " + sample.StandardError()
End If
```

The example gives a mean of 3 and bounds of approximately 1.037 and 4.963. Non-finite observations are skipped. `Mean()` needs at least one observation. `SampleVariance()` divides the sum of squared deviations by n − 1. `StandardDeviation()` gives its square root and `StandardError()` divides that by √n. These three methods require at least two observations and throw a string exception for smaller samples.

`ConfidenceInterval()` uses the mean plus or minus `StudentTCritical(n - 1, confidence)` times the standard error. The default confidence is 0.95. Supply a probability strictly between 0 and 1. The two-sided Student’s t interval assumes independent observations from a normal population. It estimates the population mean, not the range of future observations.

Use `MeanConfidenceIntervals(groups, confidence)` with a `Double[][]` to calculate one interval per group in input order. Each interval has pointwise coverage. There is no adjustment for simultaneous coverage across groups. Both APIs return `Null` for an individual group with fewer than two finite observations.

For externally calculated limits use `New TStatInterval(10, 8, 13)`. The three arguments are the estimate, lower bound and upper bound. Equivalently, `TStatInterval.FromErrors(10, 2, 3)` takes distances below and above the estimate. Omit the last argument for symmetric errors. Bounds must be finite and contain the estimate.

## Paired observations and matrices

Use `PearsonCorrelation(x, y)` to measure linear association. For several variables, pass one array per variable to `CorrelationMatrix`. Position i in each array must refer to the same observation.

```blitzmax
SuperStrict
Framework BRL.StandardIO
Import Math.Statistics

Local x:Double[] = [1.0, 2.0, 3.0, 4.0]
Local y:Double[] = [1.0, 3.0, 2.0, 4.0]
Print PearsonCorrelation(x, y)  ' 0.8
Local matrix:Double[][] = CorrelationMatrix([x, y])
Print matrix[1][0]             ' 0.8

Local edges:Double[] = [0.0, 2.0, 4.0]
Local counts:Double[][] = Histogram2D(x, y, edges, edges)
Print counts[1][1]             ' 3
```

Pearson’s r ranges from −1 to +1. It is undefined (NaN) for fewer than two usable pairs or if either variable is constant among those pairs. The matrix is symmetric. Each cell uses only observations where both variables are finite, so sample sizes can differ across cells. Unequal array lengths throw a string exception.

`Histogram2D(x, y, xEdges, yEdges)` counts pairs by ascending Y bin (row), then ascending X bin (column). Supply strictly increasing boundaries for each axis. Internal boundaries belong to the next bin and the last upper boundary is included. Pairs with a non-finite or out-of-range coordinate are ignored. Each cell holds a raw count as a Double. Unequal bin widths affect the area covered by each count. The grid is limited to 1,048,576 cells.

## Moving averages and trade aggregation

Use `MovingAverage` for a complete series or `TMovingAverage.Push` for observations as they arrive. Both return NaN until a full window is available. A non-finite measurement resets the window. Use `Reset()` to start an independent sequence.

```blitzmax
SuperStrict
Framework BRL.StandardIO
Import Math.Statistics

Local measurements:Double[] = [2.0, 4.0, 6.0, 10.0]
Local simple:Double[] = MovingAverage(measurements, 3)
Print simple[3]  ' 6.666...

Local smooth:TMovingAverage = New TMovingAverage(3, EMovingAverage.Exponential)
For Local value:Double = EachIn measurements
    Print smooth.Push(value)  ' NaN, NaN, 4, 7
Next

Local times:Long[] = [0:Long, 15000, 45000, 60000]
Local prices:Double[] = [10.0, 13.0, 11.0, 12.0]
Local quantities:Double[] = [2.0, 1.0, 5.0, 3.0]
Local bars:TOHLCBar[] = AggregateOHLC(times, prices, 60000, quantities)
Print bars[0].closePrice  ' 11
Print bars[0].volume      ' 8
```

A simple moving average (SMA) weights the last n observations equally. An exponential moving average (EMA) starts with the first n observations’ mean, then uses a weight of 2/(n+1) for each new observation and the remaining weight for the previous average. Both process each observation in constant amortised time. The SMA stores up to n values and the EMA uses constant memory.

`AggregateOHLC` groups trades into equal time intervals aligned to the Unix epoch. Times are non-negative milliseconds in chronological order. Trades with equal timestamps keep input order. The first trade determines the open, the last determines the close, and high and low are the extrema. A trade exactly on a boundary opens the next bar. Empty intervals are skipped. Volume sums the supplied quantities or counts the trades when quantities are omitted.

To consume existing bars, construct `New TOHLCBar(timestamp, openPrice, high, low, closePrice, volume)`. Prices must be finite, with open and close inside the inclusive low-to-high range. Volume defaults to zero and must be finite and non-negative.
