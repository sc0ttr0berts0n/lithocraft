## What the Habitat's room is built of, owned by the Habitat: the outer wall
## and its ribs, the Bore's glass and the Column drawn in it (ColumnStrip),
## the ring that marks a feature observed, the end caps and their windows
## (EndWindow, FrontWindow, AftWindow), the lamps and ambient light
## (HabitatLights) and the Glide's melt in the Bore (BoreMelt). The room's
## shape is the Habitat's (its constants, handed in before build()); the
## Habitat steps the windows and the melt through step().
class_name HabitatRoom
extends RefCounted

## The room's ribs round the outer wall are this far apart along the Bore, and
## its lamps on the Bore's axis this far apart.
const RIB_SPACING := 0.8
const LAMP_SPACING := 2.4
## The end caps' lettering is on the metal rim outside the window, this far
## out from the Bore's axis.
const LETTERING_RADIUS := 3.05
## Resolution of the Column's surface texture. The room's length times this
## should be a whole number of pixels so the texture spans the Bore exactly.
const COLUMN_PIXELS_PER_METRE := 125.0

var sim: DiveSimulation
## The room's shape (the Habitat's OUTER_RADIUS, BORE_RADIUS, COLUMN_RADIUS,
## LENGTH, WINDOW_INNER, WINDOW_OUTER and HABITAT_BEHIND_HEAD_M), where the
## first lamp hangs along the Bore (level with the ring of Stations by the
## Head end), and Habitat.behind_head_at().
var outer_radius := 0.0
var bore_radius := 0.0
var column_radius := 0.0
var length := 0.0
var window_inner := 0.0
var window_outer := 0.0
var behind_head_m := 0.0
var first_lamp_z := 0.0
var behind_head_at: Callable
## The room's lamps and ambient light, dimming to blue as Quiet Ship sheds
## them; the Habitat adds it to the tree before build() hangs the lamps.
var lights := HabitatLights.new()
## The strip that draws the Column in the Bore.
var column_strip: ColumnStrip
## A ring on the Bore glass that rides along with the feature being observed.
var feature_ring: MeshInstance3D
## The melt a Glide leaves in the Column's place.
var bore_melt := BoreMelt.new()
## The view through the Head end cap's window (#181), the view through the
## Tail end cap's (#182), and each end cap's ring of glass, the Head's first.
var front_window := FrontWindow.new()
var aft_window := AftWindow.new()
var end_windows: Array[EndWindow] = []
## The Column tube's material.
var _column_look: ShaderMaterial
var _room: Node3D


## Each step after the simulation's: the melt, and what each window shows.
func step() -> void:
	bore_melt.step()
	front_window.step()
	aft_window.step()
	for window in end_windows:
		window.step()


## Builds the room under `room` (the Habitat), in this order: the outer wall,
## the Column in the Bore and its glass, the feature ring, the ribs, the end
## caps with their windows, the lamps and the environment, the melt's lights
## and the views through the two end windows.
func build(room: Node3D) -> void:
	_room = room
	var outer := CylinderMesh.new()
	outer.top_radius = outer_radius
	outer.bottom_radius = outer_radius
	outer.height = length
	outer.radial_segments = 64
	outer.cap_top = false
	outer.cap_bottom = false
	outer.flip_faces = true
	_add_along_axis(outer, surface(Color(0.17, 0.2, 0.22)), 0.0)

	# The Bore: glass round the Column, which stays in view from anywhere. The
	# glass is clear over the Column (BoreGlass), so its colours are as painted.
	var column := MeshInstance3D.new()
	column.mesh = _column_tube()
	_column_look = _column_material()
	column.material_override = _column_look
	_room.add_child(column)
	var glass := CylinderMesh.new()
	glass.top_radius = bore_radius
	glass.bottom_radius = bore_radius
	glass.height = length
	glass.cap_top = false
	glass.cap_bottom = false
	_add_along_axis(glass, BoreGlass.material(column_radius, bore_radius), 0.0)
	var ring := TorusMesh.new()
	ring.inner_radius = bore_radius + 0.005
	ring.outer_radius = bore_radius + 0.035
	var ring_material := surface(FeatureLook.OBSERVING_COLOUR)
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_add_along_axis(ring, ring_material, 0.0)
	feature_ring = _room.get_child(_room.get_child_count() - 1)
	feature_ring.visible = false

	# Ribs round the outer wall and along it, so walking and turning show.
	for i in roundi(length / RIB_SPACING):
		var z := -length / 2.0 + (i + 0.5) * RIB_SPACING
		var rib := TorusMesh.new()
		rib.inner_radius = outer_radius - 0.04
		rib.outer_radius = outer_radius
		_add_along_axis(rib, surface(Color(0.36, 0.45, 0.5)), z)
	for i in 12:
		var a := TAU * i / 12.0
		var strip := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.05, 0.02, length)
		strip.mesh = box
		strip.material_override = surface(Color(0.36, 0.45, 0.5))
		strip.position = Vector3(cos(a), sin(a), 0) * (outer_radius - 0.01)
		strip.basis = Basis(Vector3.BACK, a + PI / 2.0)
		_room.add_child(strip)

	# End caps: the Head is warm, the Tail cool; each a ring of window round
	# the Bore in a metal rim.
	_add_cap(-length / 2.0, Color(0.36, 0.22, 0.1), "HEAD", Color("e0964a"))
	_add_cap(length / 2.0, Color(0.09, 0.16, 0.24), "TAIL", Color("5aa2e0"))

	# Lamps along the Bore's axis, the first at the ring of Stations.
	var lamp_z := first_lamp_z
	while lamp_z < length / 2.0:
		var light := OmniLight3D.new()
		light.omni_range = 8.0
		light.position = Vector3(0, 0, lamp_z)
		_room.add_child(light)
		lights.add_lamp(light)
		lamp_z += LAMP_SPACING
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color.BLACK
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.5, 0.55, 0.6)
	lights.set_environment(environment)
	# Glow only while a Glide's melt is lit (BoreMelt): it blooms only what is
	# brighter than the screens' white, which only the melt is.
	environment.glow_hdr_threshold = 1.1
	environment.glow_intensity = 0.9
	environment.glow_bloom = 0.05
	var world := WorldEnvironment.new()
	world.environment = environment
	_room.add_child(world)
	# The melt's lights along the Bore's axis, one in each quarter of it.
	var melt_z: Array[float] = []
	var melt_behind: Array[float] = []
	for i in BoreMelt.LIGHTS:
		var z := -length / 2.0 + (i + 0.5) * length / BoreMelt.LIGHTS
		melt_z.append(z)
		melt_behind.append(behind_head_at.call(z))
	bore_melt.sim = sim
	_room.add_child(bore_melt)
	bore_melt.attach(_column_look, environment, melt_z, melt_behind)
	# Through the Head end cap's window: the Head's chamber out to the face.
	front_window.sim = sim
	_room.add_child(front_window)
	front_window.build(-length / 2.0, behind_head_m, bore_radius, column_radius,
			outer_radius, behind_head_at)
	# Through the Tail end cap's window: the Tail's chamber and the tunnel behind.
	aft_window.sim = sim
	_room.add_child(aft_window)
	aft_window.build(length / 2.0, column_radius, outer_radius)


## The Column as an open tube along the Bore, with the whole texture on its
## side: u runs round it, v from 0 at the Tail end (+Z) to 1 at the Head end
## (-Z), matching ColumnStrip, which draws the Head end at the bottom.
## (Godot's CylinderMesh shares its texture with its caps, so it can't.)
func _column_tube() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments := 48
	var tail := length / 2.0
	var head := -length / 2.0
	for i in segments:
		var u0 := float(i) / segments
		var u1 := float(i + 1) / segments
		var r0 := Vector3(cos(u0 * TAU), sin(u0 * TAU), 0)
		var r1 := Vector3(cos(u1 * TAU), sin(u1 * TAU), 0)
		var quad := [
			[r0, tail, Vector2(u0, 0)], [r1, tail, Vector2(u1, 0)], [r1, head, Vector2(u1, 1)],
			[r0, tail, Vector2(u0, 0)], [r1, head, Vector2(u1, 1)], [r0, head, Vector2(u0, 1)],
		]
		for corner in quad:
			tool.set_normal(corner[0])
			tool.set_uv(corner[2])
			tool.add_vertex(corner[0] * column_radius + Vector3(0, 0, corner[1]))
	return tool.commit()


## The Column's surface: a ColumnStrip drawn in a SubViewport and wrapped
## round the Column tube. The strip's height is the Bore's length at the same
## metres as the room, so the Column slides past at exactly the simulation's
## speed(), and its width is the Column's circumference.
func _column_material() -> ShaderMaterial:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(
			roundi(TAU * column_radius * COLUMN_PIXELS_PER_METRE),
			roundi(length * COLUMN_PIXELS_PER_METRE))
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.disable_3d = true
	# Clear where the strip draws no Column: the tube's shader paints the
	# Glide's melt there (BoreMelt).
	viewport.transparent_bg = true
	var strip := ColumnStrip.new()
	column_strip = strip
	strip.sim = sim
	strip.pixels_per_metre = COLUMN_PIXELS_PER_METRE
	strip.cell_m = 0.1
	strip.grain_m = Vector2(0.07, 0.05)
	strip.behind_head_m = behind_head_m
	strip.show_readout = false
	strip.snap_to_pixels = true
	strip.size = Vector2(viewport.size)
	viewport.add_child(strip)
	_room.add_child(viewport)
	# The Bore lights its own Column, so its colours read true from anywhere
	# in the room (the room's lamp sits on the axis, inside the Column): the
	# material is unshaded, and paints melt where the strip is clear.
	var material := BoreMelt.material(viewport.get_texture())
	strip.shifted = material
	return material


## An end cap at `z`: metal round the Bore and in a rim at the wall, a ring of
## window (EndWindow) between, and its name on the rim at four places round it.
func _add_cap(z: float, colour: Color, label: String, ink: Color) -> void:
	var material := surface(colour)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	for edge in [[bore_radius, window_inner - EndWindow.FRAME_M], [window_outer + EndWindow.FRAME_M, outer_radius]]:
		var cap := MeshInstance3D.new()
		cap.mesh = EndWindow.ring(edge[0], edge[1], 64)
		cap.material_override = material
		cap.position.z = z
		_room.add_child(cap)
	var window := EndWindow.new()
	window.sim = sim
	window.position.z = z
	_room.add_child(window)
	window.build(window_inner, window_outer)
	end_windows.append(window)
	# Words on the rim, readable from inside the room, at four places round it,
	# each upright to one standing nearer the Bore looking out at it. None is
	# in the Cockpit's view ahead, which is all window.
	var inward := 1.0 if z < 0.0 else -1.0
	for i in 4:
		var a := TAU * i / 4.0
		var text := Label3D.new()
		text.text = label
		text.modulate = ink
		text.font_size = 96
		text.pixel_size = 0.0035
		text.position = Vector3(cos(a), sin(a), 0) * LETTERING_RADIUS + Vector3(0, 0, z + inward * 0.01)
		text.basis = Basis(Vector3.BACK, a - PI / 2.0)
		if inward < 0.0:
			text.basis = text.basis * Basis(Vector3.UP, PI)
		_room.add_child(text)


func _add_along_axis(mesh: Mesh, material: Material, z: float) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	# Godot's cylinders and tori stand on Y; the Habitat's axis is Z.
	node.basis = Basis(Vector3.RIGHT, PI / 2.0)
	node.position.z = z
	_room.add_child(node)


static func surface(colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	return m
