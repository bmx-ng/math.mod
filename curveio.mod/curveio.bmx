SuperStrict

Rem
bbdoc: Math/CurveIO
about: Store an easing, a scalar curve or an ordered set of channels as JSON. Use Encode and
Decode for strings, or Save and Load for files and streams.
End Rem
Module Math.CurveIO

ModuleInfo "Version: 1.02"
ModuleInfo "License: zlib"

Import Math.Curves
Import Text.JSON
Import BRL.Stream
Import BRL.Map

Rem
bbdoc: One named track in an ordered animation set, with an optional display colour.
End Rem
Type TCurveChannel
	Rem
	bbdoc: Case-sensitive channel name, scalar curve and display colour stored with the track.
	End Rem
	Field ReadOnly name:String, curve:TKeyframeCurve, color:Int

	Rem
	bbdoc: Creates a channel for an animation set.
	param: Non-blank name without NUL. Names must be unique within a set.
	param: Curve to sample using the shared animation time.
	param: Display colour stored as a signed 32-bit integer. Defaults to $5584df.
	about: Invalid names and missing curves raise a String exception. Channels can have different key
	times and extrapolation modes.
	End Rem
	Method New(name:String, curve:TKeyframeCurve, color:Int = $5584df)
		If Not name.Trim() Or name.Contains(Chr(0)) Or Not curve Then Throw "Expected a named curve"
		Self.name = name
		Self.curve = curve
		Self.color = color
	End Method
End Type

Private

' The format stores symbolic names so enum ordinals never appear on disk.
Global infinityNames:String[] = ["constant","linear","cycle","cycleWithOffset","oscillate"]
Global interpolations:String[] = ["linear","step","hermite","stepNext"]
Global tangents:String[] = ["free","linked","flat","auto","clampedAuto"]

Function ModeIndex:Int(names:String[], name:String)
	For Local i:Int = 0 Until names.Length
		If name = names[i] Then Return i
	Next
	Throw "Unknown curve mode '" + name + "'"
End Function

Function Document:TJSONObject(kind:String)
	Local root:TJSONObject = New TJSONObject.Create()
	root.Set("format","Math.Curves")
	If kind = "easing" Then root.Set("version",1) Else root.Set("version",3)
	root.Set("kind",kind)
	Return root
End Function

Function RenderDocument:String(root:TJSONObject)
	Local result:String = root.SaveString(JSON_ENSURE_ASCII,2,17)
	If Not result Then Throw "Could not encode curve document"
	Return result
End Function

Function ParseDocument:TJSONObject(source:String, kind:String)
	If source.Contains(Chr(0)) Then Throw "Unexpected NUL in curve document"
	Local problem:TJSONError
	Local root:TJSONObject = TJSONObject(TJSON.Load(source, JSON_REJECT_DUPLICATES, problem))
	If problem Then Throw "Invalid curve JSON at line " + problem.line + " - " + problem.Text
	If Not root Or root.GetString("format") <> "Math.Curves" Or root.GetString("kind") <> kind Then Throw "Expected a Math.Curves " + kind
	Local version:Long = root.GetInteger("version")
	If version <> 1 And ((version <> 2 And version <> 3) Or kind = "easing") Then Throw "Unsupported curve format version"
	Return root
End Function

Function NumberField:Double(item:TJSONObject, fieldName:String)
	Local n:TJSON = item.Get(fieldName)
	If TJSONReal(n) Then Return TJSONReal(n).Value()
	If TJSONInteger(n) Then Return Double(TJSONInteger(n).Value())
	Throw "Expected a number for " + fieldName
End Function

Function EncodeKeys:TJSONArray(curve:TKeyframeCurve)
	If Not curve Then Throw "Expected a curve"
	Local rows:TJSONArray = New TJSONArray.Create()
	For Local key:SCurveKey = EachIn curve.Keys()
		Local item:TJSONObject = New TJSONObject.Create()
		item.Set("time",key.time)
		item.Set("value",key.value)
		item.Set("interpolation",interpolations[Int(key.interpolation)])
		item.Set("inSlope",key.inSlope)
		item.Set("outSlope",key.outSlope)
		item.Set("inWeight",key.inWeight)
		item.Set("outWeight",key.outWeight)
		item.Set("tangent",tangents[Int(key.tangentMode)])
		rows.Append(item)
	Next
	Return rows
End Function

Function EncodeTrack(parent:TJSONObject,curve:TKeyframeCurve)
	parent.Set("keys",EncodeKeys(curve))
	parent.Set("preInfinity",infinityNames[Int(curve.preInfinity)])
	parent.Set("postInfinity",infinityNames[Int(curve.postInfinity)])
End Function

Function DecodeTrack:TKeyframeCurve(parent:TJSONObject,version:Long)
	Local rows:TJSONArray = TJSONArray(parent.Get("keys"))
	If Not rows Or Not rows.Size() Then Throw "Expected a non-empty keys array"
	Local keys:SCurveKey[] = New SCurveKey[rows.Size()]
	Local modes:ECurveInterpolation[] = ECurveInterpolation.Values()
	Local tangentModes:ECurveTangentMode[] = ECurveTangentMode.Values()
	For Local i:Int = 0 Until keys.Length
		Local item:TJSONObject = TJSONObject(rows.Get(i))
		If Not item Then Throw "Invalid key at index " + i
		Local mode:ECurveInterpolation = modes[ModeIndex(interpolations,item.GetString("interpolation"))]
		Local tangent:ECurveTangentMode = tangentModes[ModeIndex(tangents,item.GetString("tangent"))]
		Local iw:Double = CURVE_DEFAULT_WEIGHT, ow:Double = CURVE_DEFAULT_WEIGHT
		If version >= 3 Then
			iw = NumberField(item,"inWeight")
			ow = NumberField(item,"outWeight")
		End If
		keys[i] = New SCurveKey(NumberField(item,"time"),NumberField(item,"value"),mode, ..
			NumberField(item,"inSlope"),NumberField(item,"outSlope"),tangent,iw,ow)
	Next
	If version = 1 Then Return New TKeyframeCurve(keys)
	Local modesOutside:ECurveInfinity[] = ECurveInfinity.Values()
	Return New TKeyframeCurve(keys,modesOutside[ModeIndex(infinityNames,parent.GetString("preInfinity"))], ..
		modesOutside[ModeIndex(infinityNames,parent.GetString("postInfinity"))])
End Function

Function CheckName(seen:TMap, name:String)
	If seen.Contains(name) Then Throw "Duplicate curve channel '" + name + "'"
	seen.Insert(name,name)
End Function

Public

Rem
bbdoc: Encodes a complete scalar keyframe curve as versioned JSON.
param: Scalar curve with at least one key.
returns: A version 3 JSON document of kind curve.
End Rem
Function EncodeKeyframeCurve:String(curve:TKeyframeCurve)
	Local root:TJSONObject = Document("curve")
	EncodeTrack(root,curve)
	Return RenderDocument(root)
End Function

Rem
bbdoc: Decodes a complete scalar keyframe curve from versioned JSON.
param: Complete JSON document of kind curve.
returns: A new curve with resolved tangent slopes and both extrapolation modes.
about: Versions 1 through 3 are accepted. Version 1 holds both endpoints. Versions 1 and 2 use
default tangent weights. An invalid document raises a String exception.
End Rem
Function DecodeKeyframeCurve:TKeyframeCurve(source:String)
	Local root:TJSONObject = ParseDocument(source,"curve")
	Return DecodeTrack(root,root.GetInteger("version"))
End Function

Rem
bbdoc: Saves a complete scalar keyframe curve to a path or stream.
param: Scalar curve with at least one key.
param: Destination file path or writable stream.
about: Encoding completes before the destination is opened. Saving to a path replaces its
contents directly. A write failure can leave a partial file.
End Rem
Function SaveKeyframeCurve(curve:TKeyframeCurve, url:Object)
	SaveString(EncodeKeyframeCurve(curve),url)
End Function

Rem
bbdoc: Loads a complete scalar keyframe curve from a path or stream.
param: File path or readable stream containing a JSON document of kind curve.
returns: A new curve with resolved tangent slopes and both extrapolation modes.
about: Invalid documents raise a String exception. Read failures propagate as stream exceptions.
End Rem
Function LoadKeyframeCurve:TKeyframeCurve(url:Object)
	Return DecodeKeyframeCurve(LoadString(url,True))
End Function

Rem
bbdoc: Encodes an ordered set of named curves as versioned JSON.
param: One or more channels in playback order with unique, case-sensitive names.
returns: A version 3 JSON document of kind animation.
End Rem
Function EncodeAnimationSet:String(channels:TCurveChannel[])
	If Not channels.Length Then Throw "Expected at least one animation channel"
	Local root:TJSONObject = Document("animation")
	Local rows:TJSONArray = New TJSONArray.Create()
	Local seen:TMap = New TMap
	For Local i:Int = 0 Until channels.Length
		Local channel:TCurveChannel = channels[i]
		If Not channel Then Throw "Missing animation channel"
		CheckName(seen,channel.name)
		Local item:TJSONObject = New TJSONObject.Create()
		item.Set("name",channel.name)
		item.Set("color",channel.color)
		EncodeTrack(item,channel.curve)
		rows.Append(item)
	Next
	root.Set("channels",rows)
	Return RenderDocument(root)
End Function

Rem
bbdoc: Decodes an ordered set of named curves from versioned JSON.
param: Complete JSON document of kind animation.
returns: Channels in document order with names, colours and individual curves.
about: Versions 1 through 3 are accepted. Empty sets, duplicate names and invalid channel data
are rejected. An invalid document raises a String exception.
End Rem
Function DecodeAnimationSet:TCurveChannel[](source:String)
	Local root:TJSONObject = ParseDocument(source,"animation")
	Local rows:TJSONArray = TJSONArray(root.Get("channels"))
	If Not rows Or Not rows.Size() Then Throw "Expected a non-empty channels array"
	Local channels:TCurveChannel[] = New TCurveChannel[rows.Size()]
	Local seen:TMap = New TMap
	For Local i:Int = 0 Until channels.Length
		Local item:TJSONObject = TJSONObject(rows.Get(i))
		If Not item Then Throw "Invalid channel at index " + i
		Local name:String = item.GetString("name")
		CheckName(seen,name)
		Local color:TJSONInteger = TJSONInteger(item.Get("color"))
		If Not color Or color.Value() <> Int(color.Value()) Then Throw "Expected a 32-bit channel colour"
		channels[i] = New TCurveChannel(name,DecodeTrack(item,root.GetInteger("version")),Int(color.Value()))
	Next
	Return channels
End Function

Rem
bbdoc: Saves an ordered set of named curves to a path or stream.
param: One or more channels in playback order with unique, case-sensitive names.
param: Destination file path or writable stream.
about: Encoding completes before the destination is opened. Saving to a path replaces its
contents directly. A write failure can leave a partial file.
End Rem
Function SaveAnimationSet(channels:TCurveChannel[], url:Object)
	SaveString(EncodeAnimationSet(channels),url)
End Function

Rem
bbdoc: Loads an ordered set of named curves from a path or stream.
param: File path or readable stream containing a JSON document of kind animation.
returns: Channels in document order with names, colours and individual curves.
about: Invalid documents raise a String exception. Read failures propagate as stream exceptions.
End Rem
Function LoadAnimationSet:TCurveChannel[](url:Object)
	Return DecodeAnimationSet(LoadString(url,True))
End Function

Rem
bbdoc: Encodes a cubic Bézier easing as versioned JSON.
param: Timing function with fixed endpoints (0,0) and (1,1).
returns: A version 1 JSON document of kind easing.
End Rem
Function EncodeBezierEasing:String(easing:SBezierEasing)
	Local root:TJSONObject = Document("easing")
	root.Set("x1",easing.x1)
	root.Set("y1",easing.y1)
	root.Set("x2",easing.x2)
	root.Set("y2",easing.y2)
	Return RenderDocument(root)
End Function

Rem
bbdoc: Decodes a cubic Bézier easing from versioned JSON.
param: Complete JSON document of kind easing.
returns: The timing function reconstructed from its two control points.
about: Only version 1 is supported. Each control point must have an x coordinate in the unit
interval. An invalid document raises a String exception.
End Rem
Function DecodeBezierEasing:SBezierEasing(source:String)
	Local root:TJSONObject = ParseDocument(source,"easing")
	Return New SBezierEasing(NumberField(root,"x1"),NumberField(root,"y1"),NumberField(root,"x2"),NumberField(root,"y2"))
End Function

Rem
bbdoc: Saves a cubic Bézier easing to a path or stream.
param: Timing function with fixed endpoints (0,0) and (1,1).
param: Destination file path or writable stream.
about: Encoding completes before the destination is opened. Saving to a path replaces its
contents directly. A write failure can leave a partial file.
End Rem
Function SaveBezierEasing(easing:SBezierEasing, url:Object)
	SaveString(EncodeBezierEasing(easing),url)
End Function

Rem
bbdoc: Loads a cubic Bézier easing from a path or stream.
param: File path or readable stream containing a JSON document of kind easing.
returns: The timing function reconstructed from its two control points.
about: Invalid documents raise a String exception. Read failures propagate as stream exceptions.
End Rem
Function LoadBezierEasing:SBezierEasing(url:Object)
	Return DecodeBezierEasing(LoadString(url,True))
End Function
