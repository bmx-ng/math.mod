' ISC License
' 
' Copyright (c) 2023-2026, Bruce A Henderson
' 
' Permission to use, copy, modify, and/or distribute this software for any purpose
' with or without fee is hereby granted, provided that the above copyright notice
' and this permission notice appear in all copies.
' 
' THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH
' REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND
' FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT,
' INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS
' OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER
' TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF
' THIS SOFTWARE.
'
SuperStrict

Rem
bbdoc: Math/Polygons
End Rem
Module Math.Polygon

ModuleInfo "Version: 1.04"
ModuleInfo "Author: Bruce A Henderson"
ModuleInfo "License: ISC"
ModuleInfo "earcut - Copyright: 2015 mapbox"
ModuleInfo "Copyright: 2023-2026 Bruce A Henderson"

ModuleInfo "History: 1.04"
ModuleInfo "History: Add open and closed path simplification"
ModuleInfo "History: 1.03"
ModuleInfo "History: Update to earcut 2.2.x.f36ced7"
ModuleInfo "History: 1.02"
ModuleInfo "History: Update to Clipper 1.3.0.a4ae9e4"
ModuleInfo "History: 1.01"
ModuleInfo "History: Moved to Math.Polygon"
ModuleInfo "History: 1.00"
ModuleInfo "History: Initial Release"

ModuleInfo "CPP_OPTS: -std=c++17"

Import "common.bmx"
Import "path_reduce.cpp"

Private
Extern "C"
	Function bmx_polygon_simplify_path:Int(points:SVec2D Ptr, count:Int, tolerance:Double, closed:Int, output:SVec2D Ptr)
End Extern
Public

Rem
bbdoc: Reduces an ordered polyline or polygon using a positive distance tolerance.
param: Finite vertices of one contour in traversal order.
param: Positive finite distance in the same units as the vertices.
param: True to include the closing edge from the last sample back to the first.
returns: An ordered subset of the input vertices, without a repeated closing point for a closed path.
about: Keeps the first point and open endpoints. Consecutive duplicate samples are
removed. A closed path accepts a repeated start and returns it only once.
Each returned vertex is an input sample. Process separate contours individually.
End Rem
Function SimplifyPath:SVec2D[](points:SVec2D[], tolerance:Double, closed:Int=False)
	Local output:SVec2D[] = New SVec2D[points.Length]
	Local n:Int = bmx_polygon_simplify_path(points, points.Length, tolerance, closed, output)
	If n < 0 Then Throw "Cannot simplify path. Check finite samples, positive tolerance and path complexity."
	Return output[..n]
End Function

Type TPolygonI

	Field path:Byte Ptr

End Type

Rem
bbdoc: Runs a tesselation against a polygon #SVec2I array, returning a list of triangle indices.
returns: An array of indices that refer to the vertices of the input polygon. Three subsequent indices form a triangle.
End Rem
Function TriangulatePoly:Int[](poly:SVec2I[])
	Return bmx_polygon_tri_svec2i(poly, poly.Length)
End Function

Rem
bbdoc: Runs a tesselation against a polygon #SVec2F array, returning a list of triangle indices.
returns: An array of indices that refer to the vertices of the input polygon. Three subsequent indices form a triangle.
End Rem
Function TriangulatePoly:Int[](poly:SVec2F[])
	Return bmx_polygon_tri_svec2f(poly, poly.Length)
End Function

Rem
bbdoc: Runs a tesselation against a polygon #Float array, returning a list of triangle indices.
returns: An array of indices that refer to the vertices of the input polygon. Three subsequent indices form a triangle.
about: The array consists of pairs of x, y vertices.  Output triangles are clockwise.
End Rem
Function TriangulatePoly:Int[](poly:Float[])
	Return bmx_polygon_tri_svec2f(poly, poly.Length / 2)
End Function
