## A ring of window round the Bore in one of the Habitat's end caps (#181):
## whichever end is the floor, the crew stand on it, over the Head's plasma
## diving, over the Tail's jet climbing. Clear glass, a little blue, with a
## frame at each edge.
##
## In a Glide it darkens by itself, as a welding filter does over an arc: an
## auto-darkening filter answers the light it is hit by, here the jet's thrust,
## and clears again as the jet dies. Nothing else darkens it: at Quiet Ship the
## windows stay open (glass makes no noise), and only an emergency would shut
## them, which none yet does.
##
## The node sits on the end cap's plane, the Bore's axis its z. Reads
## gliding() and glide_thrust() only.
class_name EndWindow
extends Node3D

## How much of the light behind it the glass lets through, clear and with the
## filter fully dark (a welding filter's shade passes about a hundredth; this
## keeps more, so the view stays readable through it).
const CLEAR_PASSES := 0.94
const DARK_PASSES := 0.12
## The filter's own dark green, and the clear glass's faint blue.
const FILTER_COLOUR := Color(0.01, 0.05, 0.02)
const GLASS_COLOUR := Color(0.55, 0.7, 0.8)
## The frame round each edge of the glass: its width and colour.
const FRAME_M := 0.05
const FRAME_COLOUR := Color(0.3, 0.34, 0.37)
## Darkest at this thrust and over; the jet's light below it darkens it less.
const FULL_DARK_THRUST := 0.5

var sim: DiveSimulation

var _glass: StandardMaterial3D
var _inner := 0.0
var _outer := 0.0


## Builds the ring of glass between these radii from the Bore's axis.
func build(inner_radius: float, outer_radius: float) -> void:
	_inner = inner_radius
	_outer = outer_radius
	_glass = StandardMaterial3D.new()
	_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glass.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var glass := MeshInstance3D.new()
	glass.mesh = ring(inner_radius, outer_radius)
	glass.material_override = _glass
	add_child(glass)
	var frame := StandardMaterial3D.new()
	frame.albedo_color = FRAME_COLOUR
	frame.cull_mode = BaseMaterial3D.CULL_DISABLED
	for edge in [[inner_radius - FRAME_M, inner_radius], [outer_radius, outer_radius + FRAME_M]]:
		var rim := MeshInstance3D.new()
		rim.mesh = ring(edge[0], edge[1])
		rim.material_override = frame
		rim.position.z = 0.002
		add_child(rim)
	_show(0.0)


## The radii the glass spans, from the Bore's axis.
func inner_radius() -> float:
	return _inner


func outer_radius() -> float:
	return _outer


## How dark the filter is now, 0 (clear) to 1 (as dark as it goes): with the
## jet's thrust in a Glide, clear outside one.
static func filter(of: DiveSimulation) -> float:
	if not of.gliding():
		return 0.0
	return clampf(of.glide_thrust() / FULL_DARK_THRUST, 0.0, 1.0)


## The share of the light behind it the glass lets through now.
static func passes(of: DiveSimulation) -> float:
	return lerpf(CLEAR_PASSES, DARK_PASSES, filter(of))


## Darkens or clears the glass from the simulation now. Called each step by
## the Habitat after advance().
func step() -> void:
	if sim != null:
		_show(filter(sim))


func _show(dark: float) -> void:
	if _glass == null:
		return
	var colour := GLASS_COLOUR.lerp(FILTER_COLOUR, dark)
	colour.a = 1.0 - lerpf(CLEAR_PASSES, DARK_PASSES, dark)
	_glass.albedo_color = colour


## A flat ring in the xy plane between two radii, facing +z (and drawn from
## both sides by its materials).
static func ring(inner_radius: float, outer_radius: float, segments := 96) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.BACK)
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		var d0 := Vector3(cos(a0), sin(a0), 0)
		var d1 := Vector3(cos(a1), sin(a1), 0)
		for v in [d0 * inner_radius, d1 * outer_radius, d0 * outer_radius,
				d0 * inner_radius, d1 * inner_radius, d1 * outer_radius]:
			tool.add_vertex(v)
	return tool.commit()
