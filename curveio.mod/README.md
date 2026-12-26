# Math.CurveIO

Save [Math.Curves](../curves.mod/README.md) data as versioned JSON.
Importing Math.CurveIO brings in Math.Curves and Text.JSON. Applications
that only evaluate curves can import Math.Curves on its own.

## Keep several tracks together

Give each channel a unique name and sample all channels at the same
playback time. Different channels can have different key times. Here the
vertical movement starts one second after the horizontal movement.

```blitzmax
SuperStrict
Framework BRL.StandardIO
Import Math.CurveIO

Local x:TKeyframeCurve = New TKeyframeCurve([New SCurveKey(0, 0), New SCurveKey(2, 80)])
Local y:TKeyframeCurve = New TKeyframeCurve([New SCurveKey(1, 0), New SCurveKey(2, 20)])
Local channels:TCurveChannel[] = [New TCurveChannel("X", x), New TCurveChannel("Y", y)]
Local json:String = EncodeAnimationSet(channels)
Local loaded:TCurveChannel[] = DecodeAnimationSet(json)
For Local channel:TCurveChannel = EachIn loaded
    Print channel.name + " = " + channel.curve.Evaluate(1.5)
Next
```

This prints X = 60 and Y = 10. Channel order, names, colours, keys,
tangents, weights and extrapolation settings survive the round trip.
Editor state such as zoom and selection stays with the application.

## Choose a storage format

| Data | JSON string | File path or stream |
| --- | --- | --- |
| `SBezierEasing` | `EncodeBezierEasing` / `DecodeBezierEasing` | `SaveBezierEasing` / `LoadBezierEasing` |
| `TKeyframeCurve` | `EncodeKeyframeCurve` / `DecodeKeyframeCurve` | `SaveKeyframeCurve` / `LoadKeyframeCurve` |
| `TCurveChannel[]` | `EncodeAnimationSet` / `DecodeAnimationSet` | `SaveAnimationSet` / `LoadAnimationSet` |

Save functions take the data first and the destination second. They write
directly to the destination. Run the [file example](examples/animation.bmx)
with a disposable output path as its only argument.

A decoder expects the matching document kind. Catch a `String` for invalid
JSON or an incompatible document. Handle stream errors separately when
reading or writing files. The [format guide](doc/intro.bbdoc) describes
required fields and how older versions load.
