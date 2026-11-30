## What the aft window shows (#182): the Tail's chamber beyond the Tail end
## cap, the Column's end melting in it, the spinner winding that melt onto the
## tunnel wall as a glowing spiral bead, and the tunnel behind lined with it,
## orange at the Tail fading to dark glass; in a Glide, the jet leaving the
## Tail with its shock diamonds. What each looks like is AftLook's, from the
## simulation and its dive time alone, so a staged moment repeats.
##
## Nothing of the Column stands behind the Tail: it ends in the chamber,
## slumping into melt, and the tunnel beyond is hollow, lined with bead where
## the Crawl left glass, rough where a Glide ran, filled where dense rock
## sealed it.
##
## The light: the bead's and the melting Column's orange and a Glide's jet come
## in through the window and colour the room (room_light()), cut by the
## window's filter in a Glide (EndWindow.passes()).
##
## The node sits at the Habitat's origin, its axes the Habitat's; the chamber
## runs from the Tail end cap toward the Tail. Stepped by the Habitat after
## advance().
class_name AftWindow
extends Node3D

## The Tail's chamber: how far beyond the end cap the spinner turns, at the
## mouth of the tunnel; how far the Column runs into it before its end slumps
## into melt, and how far the slump hangs on.
const CHAMBER_M := 0.9
const STUB_M := 0.4
const SLUMP_M := 0.22
## How much wider than the vessel the tunnel is: the Head cuts a little wider
## than the hull.
const TUNNEL_GAP_M := 0.12
## How bright the bead and the melt are drawn at AftLook.LAY_K (the screens'
## white is 1).
const MELT_BRIGHT := 1.1
## The melt flung out from the Column's end to the wall: how far round it
## trails behind the spinner by the time it reaches the wall, radians.
const SHEET_TRAIL := 1.4
## The jet's radius as it leaves the Tail, and how much it spreads a metre.
const JET_RADIUS_M := 0.7
const JET_SPREAD := 0.07
## How far the melt's lumps flow for each metre the Tail advances (pinned to
## its place, so they stop when it stops), and the jet's flicker a second.
const FLOW_RATE := 6.0
const JET_FLICKER_RATE := 9.0
## The lights: at the Column's end in the chamber, down the tunnel for the
## jet, and in the room just over the window; their reach (metres) and energy
## at a brightness of 1.
const END_RANGE_M := 3.0
const END_ENERGY := 1.6
const JET_RANGE_M := 14.0
const JET_ENERGY := 6.0
const JET_LIGHT_BEHIND_M := 3.0
const ROOM_RANGE_M := 7.0
const ROOM_ENERGY := 0.9
const ROOM_LIGHT_ABOVE_M := 0.7
## How much of the jet's light reaches the room beside the melt's.
const ROOM_JET_SHARE := 0.5
## The dark rock of the Column, the metal of the chamber and the spinner, and
## the dark glass the bead cools to.
const ROCK_COLOUR := Color(0.11, 0.09, 0.08)
const METAL_COLOUR := Color(0.2, 0.21, 0.23)
const GLASS_COLOUR := Color(0.035, 0.04, 0.035)
## Where the patterns' clocks wrap, to keep the shaders' numbers small.
const PHASE_WRAP := 4096.0

const STUB_SHADER := """
shader_type spatial;
render_mode unshaded;

// The Column's rock, and its skin's glow toward the melting end, brightness
// folded in; the stub's length.
uniform vec3 rock;
uniform vec3 hot;
uniform float stub_m;

varying vec3 at;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	float grain = hash(floor(at * 18.0));
	float heat = exp(-(stub_m - at.z) / 0.12);
	ALBEDO = rock * (0.6 + 0.6 * grain) + hot * heat * (0.8 + 0.4 * grain);
}
"""

const SLUMP_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;

// The melt the Column's end slumps into, brightness folded in, and how far its
// lumps have flowed.
uniform vec3 hot;
uniform vec3 warm;
uniform float flow;

varying vec3 at;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
			mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
			mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	at = VERTEX;
	VERTEX += NORMAL * 0.05 * (noise(VERTEX * 7.0 + vec3(0.0, 0.0, -flow)) - 0.5);
}

void fragment() {
	float lumps = noise(at * 9.0 + vec3(0.0, 0.0, -flow * 1.7));
	ALBEDO = mix(warm, hot, lumps) * (0.7 + 0.6 * lumps);
}
"""

const SHEET_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

// The melt flung from the Column's end out to the spinner at the wall: where
// round the Bore the spinner is, how far the stream trails it at the wall,
// between which radii, and its colour with brightness folded in.
uniform float spinner_angle;
uniform float trail;
uniform float inner_r;
uniform float outer_r;
uniform vec3 hot;
uniform float flow;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float r = length(at.xy);
	float out_share = clamp((r - inner_r) / (outer_r - inner_r), 0.0, 1.0);
	float stream_at = spinner_angle - trail * (1.0 - out_share);
	float a = atan(at.y, at.x);
	float off = abs(mod(a - stream_at + 3.1415927, 6.2831853) - 3.1415927) * r;
	float width = 0.06 + 0.05 * (1.0 - out_share);
	float pulse = 0.8 + 0.2 * sin(r * 30.0 - flow * 6.0);
	ALBEDO = hot * exp(-off * off / (width * width)) * pulse;
}
"""

const TUNNEL_SHADER := """
shader_type spatial;
render_mode cull_disabled;

// The bead's width along the tunnel and how far round the spinner is (in
// turns, so a bead's centre-line runs through it); the bead's glow at each of
// the places behind the Tail (place i of n at seen_m * (i / (n - 1))^2), and
// the wall there: 1 glass (lined with bead), 0 not.
uniform float bead_m;
uniform float tail_turns;
uniform float seen_m;
uniform vec3 bead_glow[16];
uniform float glass[16];
uniform float rough[16];
uniform vec3 rock;
uniform vec3 dark_glass;

varying vec3 at;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
			mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
			mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// The place's index this far behind the Tail, as a float.
float place(float behind) {
	return sqrt(clamp(behind / seen_m, 0.0, 1.0)) * 15.0;
}

vec3 glow_at(float behind) {
	float f = place(behind);
	int i = int(floor(f));
	int j = min(i + 1, 15);
	return mix(bead_glow[i], bead_glow[j], f - float(i));
}

float wall_at(float behind, int which) {
	float f = place(behind);
	int i = int(floor(f + 0.5));
	return which == 0 ? glass[i] : rough[i];
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	float behind = at.z;
	float turns = atan(at.y, at.x) / 6.2831853;
	// The bead's centre-lines are a helix fixed to the rock, wound one bead
	// width a turn; the nearest one through this angle, and how far behind
	// the Tail it was laid.
	float w = tail_turns - behind / bead_m + turns;
	float centre = floor(w) + 0.5;
	float laid_behind = (tail_turns - centre + turns) * bead_m;
	float across = fract(w) - 0.5;
	float bump = sqrt(max(0.0, 1.0 - 4.0 * across * across));
	float grit = noise(at * 6.0);
	vec3 bare = rock * (0.5 + 0.7 * grit);
	if (wall_at(behind, 0) > 0.5 && laid_behind >= 0.0) {
		ALBEDO = dark_glass * (0.6 + 0.4 * bump);
		ROUGHNESS = mix(0.5, 0.12, bump);
		SPECULAR = 0.7;
		EMISSION = glow_at(laid_behind) * (0.3 + 0.7 * bump) * (0.85 + 0.3 * grit);
	} else if (wall_at(behind, 1) > 0.5) {
		// A Glide's rough wall: lumpy dark glass, no bead.
		float lumps = noise(at * 2.5);
		ALBEDO = dark_glass * (0.6 + 1.2 * lumps) + rock * 0.2;
		ROUGHNESS = 0.4 + 0.4 * lumps;
	} else {
		ALBEDO = bare;
		ROUGHNESS = 0.9;
	}
}
"""

const FILL_SHADER := """
shader_type spatial;
render_mode cull_disabled;

// The melt filling the tunnel where dense rock sealed it, its glow folded in,
// and how far its lumps have flowed.
uniform vec3 glow;
uniform vec3 dark_glass;
uniform float flow;

varying vec3 at;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
			mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
			mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	// Folds of melt swirled by the spinner, cooler in their creases.
	float r = length(at.xy);
	float a = atan(at.y, at.x);
	float folds = noise(vec3(cos(a + r * 1.5) * 3.0, sin(a + r * 1.5) * 3.0, r * 2.0 - flow * 0.2));
	ALBEDO = dark_glass * (0.7 + 0.6 * folds);
	ROUGHNESS = 0.3;
	EMISSION = glow * (0.45 + 0.8 * folds);
}
"""

const JET_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

// The jet: its colour with brightness folded in, metres between its shock
// diamonds (0: none), how hard it thrusts, and the clock its flicker runs on.
uniform vec3 colour;
uniform float cell_m;
uniform float thrust;
uniform float flicker;
uniform float spread;

varying vec3 at;

void vertex() {
	at = VERTEX;
	float pinch = cell_m > 0.0 ? 0.16 * thrust * cos(6.2831853 * VERTEX.z / cell_m) : 0.0;
	VERTEX.xy *= 1.0 + spread * VERTEX.z + pinch;
}

void fragment() {
	float fade = exp(-at.z / 16.0);
	float diamond = 0.0;
	if (cell_m > 0.0) {
		float cell = fract(at.z / cell_m + 0.5) - 0.5;
		diamond = exp(-cell * cell * 40.0) * exp(-at.z / (cell_m * 6.0));
	}
	float shimmer = 0.9 + 0.1 * sin(at.z * 3.0 - flicker);
	vec3 c = colour * (0.45 * fade * shimmer) + mix(colour, vec3(1.0, 0.95, 0.85), 0.6) * diamond * 1.6;
	// Drawn from both sides, so the middle, seen through twice, is brighter.
	ALBEDO = c;
}
"""

var sim: DiveSimulation

var _look := AftLook.new()
var _tunnel := TunnelLook.new()
var _stub: ShaderMaterial
var _slump: ShaderMaterial
var _sheet: ShaderMaterial
var _wall: ShaderMaterial
var _fill_look: ShaderMaterial
var _jet: ShaderMaterial
var _tip: StandardMaterial3D
var _stub_node: MeshInstance3D
var _slump_node: MeshInstance3D
var _sheet_node: MeshInstance3D
var _fill_node: MeshInstance3D
var _jet_node: MeshInstance3D
var _spinner: Node3D
var _end_light: OmniLight3D
var _jet_light: OmniLight3D
var _room_light: OmniLight3D
var _mouth_z := 0.0


## The Tail's look (AftLook), stepped here.
func look() -> AftLook:
	return _look


## Builds the chamber beyond the Tail end cap at `cap_z` (Habitat frame) and
## the tunnel behind it, round a Column of this radius, inside a hull of
## `outer_radius`.
func build(cap_z: float, column_radius: float, outer_radius: float) -> void:
	_mouth_z = cap_z + CHAMBER_M
	var tunnel_r := outer_radius + TUNNEL_GAP_M
	var metal := StandardMaterial3D.new()
	metal.albedo_color = METAL_COLOUR
	metal.roughness = 0.6
	metal.cull_mode = BaseMaterial3D.CULL_DISABLED

	# The chamber's wall, and the hull's rim at its mouth out to the tunnel.
	_add(_shell(outer_radius, CHAMBER_M), metal, cap_z)
	_add(EndWindow.ring(outer_radius, tunnel_r), metal, _mouth_z)

	# The Column's end: the stub of it that reaches into the chamber, and the
	# melt it slumps into.
	_stub = _shader(STUB_SHADER)
	_stub.set_shader_parameter(&"rock", _vector(ROCK_COLOUR))
	_stub.set_shader_parameter(&"stub_m", STUB_M)
	_stub_node = _add(_shell(column_radius, STUB_M), _stub, cap_z)
	_slump = _shader(SLUMP_SHADER)
	_slump_node = _add(_slump_mesh(column_radius, SLUMP_M), _slump, cap_z + STUB_M)

	# The melt flung out to the wall, and the spinner that lays it.
	_sheet = _shader(SHEET_SHADER)
	_sheet.set_shader_parameter(&"trail", SHEET_TRAIL)
	_sheet.set_shader_parameter(&"inner_r", column_radius * 0.5)
	_sheet.set_shader_parameter(&"outer_r", tunnel_r)
	_sheet_node = _add(EndWindow.ring(column_radius * 0.5, tunnel_r), _sheet, _mouth_z - 0.08)
	_spinner = Node3D.new()
	_spinner.position.z = _mouth_z - 0.04
	add_child(_spinner)
	var hoop := MeshInstance3D.new()
	hoop.mesh = EndWindow.ring(outer_radius - 0.12, outer_radius - 0.04)
	hoop.material_override = metal
	_spinner.add_child(hoop)
	var spoke := MeshInstance3D.new()
	var spoke_box := BoxMesh.new()
	spoke_box.size = Vector3(tunnel_r - column_radius, 0.05, 0.05)
	spoke.mesh = spoke_box
	spoke.material_override = metal
	spoke.position.x = (tunnel_r + column_radius) / 2.0
	_spinner.add_child(spoke)
	var tip := MeshInstance3D.new()
	var tip_box := BoxMesh.new()
	tip_box.size = Vector3(0.1, 0.12, 0.16)
	tip.mesh = tip_box
	_tip = StandardMaterial3D.new()
	_tip.albedo_color = METAL_COLOUR
	_tip.emission_enabled = true
	tip.material_override = _tip
	tip.position = Vector3(tunnel_r - 0.07, 0, 0.04)
	_spinner.add_child(tip)

	# The tunnel behind, lined with bead, and where dense rock sealed it the
	# melt filling it.
	_wall = _shader(TUNNEL_SHADER)
	_wall.set_shader_parameter(&"bead_m", AftLook.BEAD_M)
	_wall.set_shader_parameter(&"seen_m", AftLook.SEEN_M)
	_wall.set_shader_parameter(&"rock", _vector(ROCK_COLOUR))
	_wall.set_shader_parameter(&"dark_glass", _vector(GLASS_COLOUR))
	_add(_shell(tunnel_r, AftLook.SEEN_M, 96, 96, false), _wall, _mouth_z)
	_fill_look = _shader(FILL_SHADER)
	_fill_look.set_shader_parameter(&"dark_glass", _vector(GLASS_COLOUR))
	_fill_node = _add(EndWindow.ring(0.0, tunnel_r), _fill_look, _mouth_z)

	# A Glide's jet, leaving the Tail.
	_jet = _shader(JET_SHADER)
	_jet.set_shader_parameter(&"spread", JET_SPREAD)
	_jet_node = _add(_shell(JET_RADIUS_M, AftLook.SEEN_M, 48, 96), _jet, _mouth_z)

	_end_light = _light(Vector3(0, 0, cap_z + STUB_M + SLUMP_M), END_RANGE_M)
	_jet_light = _light(Vector3(0, 0, _mouth_z + JET_LIGHT_BEHIND_M), JET_RANGE_M)
	_room_light = _light(Vector3(0, 0, cap_z - ROOM_LIGHT_ABOVE_M), ROOM_RANGE_M)
	step()


## Whether any Column is drawn behind the Tail: never. The Column's end is in
## the chamber, in front of the spinner at the tunnel's mouth; the tunnel and
## the jet behind are hollow.
func column_behind_tail() -> bool:
	return _stub_node.position.z + STUB_M + SLUMP_M > _mouth_z


## Whether the Column's end shows in the chamber now.
func column_shown() -> bool:
	return _stub_node.visible


## Whether the jet shows now.
func jet_shown() -> bool:
	return _jet_node.visible


## The light the window throws into the room now: the melt's and the jet's
## through the glass, its colour with its brightness folded in.
func room_light() -> Color:
	var melt := AftLook.light(_look.column_end_kelvin(sim)) + AftLook.light(_look.bead_kelvin(sim, 0.0))
	var light := melt * 0.5 + AftLook.jet_light(sim) * ROOM_JET_SHARE
	return Color(light.r, light.g, light.b) * EndWindow.passes(sim)


## Draws the Column's end, the spinner, the bead, the tunnel and the jet, and
## sets the lights, from the simulation now. Called each step by the Habitat
## after advance().
func step() -> void:
	if sim == null or _wall == null:
		return
	_look.step(sim)
	var clock := fmod(maxf(sim.dive_time(), 0.0), PHASE_WRAP)
	var flow := fmod(maxf(AftLook.tail_at(sim), 0.0) * FLOW_RATE, PHASE_WRAP)

	var end_k := _look.column_end_kelvin(sim)
	var end_light := AftLook.light(end_k) * MELT_BRIGHT
	_stub_node.visible = AftLook.column_at_tail(sim)
	_slump_node.visible = _stub_node.visible
	_stub.set_shader_parameter(&"hot", _vector(end_light * 0.8))
	_slump.set_shader_parameter(&"hot", _vector(AftLook.light(end_k + 150.0) * MELT_BRIGHT))
	_slump.set_shader_parameter(&"warm", _vector(AftLook.light(end_k - 250.0) * MELT_BRIGHT * 0.6
			+ ROCK_COLOUR * 0.5))
	_slump.set_shader_parameter(&"flow", flow)

	var spinner_angle := TAU * (0.5 - AftLook.spinner_turns(sim))
	_spinner.basis = Basis(Vector3.BACK, spinner_angle)
	var laying := AftLook.column_leaving(sim)
	_sheet_node.visible = laying
	_sheet.set_shader_parameter(&"spinner_angle", spinner_angle)
	_sheet.set_shader_parameter(&"hot", _vector(end_light))
	_sheet.set_shader_parameter(&"flow", flow)
	_tip.emission = end_light if laying else Color.BLACK

	var walls := AftLook.walls(sim, _tunnel)
	var glows := PackedVector3Array()
	var glass := PackedFloat32Array()
	var rough := PackedFloat32Array()
	for i in AftLook.PLACES:
		glows.append(_vector(AftLook.light(_look.bead_kelvin(sim, AftLook.place_behind(i))) * MELT_BRIGHT))
		glass.append(1.0 if walls[i] == DiveSimulation.TUNNEL_GLASS else 0.0)
		rough.append(1.0 if walls[i] == DiveSimulation.TUNNEL_ROUGH else 0.0)
	_wall.set_shader_parameter(&"tail_turns", AftLook.spinner_turns(sim))
	_wall.set_shader_parameter(&"bead_glow", glows)
	_wall.set_shader_parameter(&"glass", glass)
	_wall.set_shader_parameter(&"rough", rough)
	var fill := AftLook.fill_behind(walls)
	_fill_node.visible = fill < INF
	if _fill_node.visible:
		_fill_node.position.z = _mouth_z + maxf(fill, 0.3)
		_fill_look.set_shader_parameter(&"glow", _vector(AftLook.light(_look.bead_kelvin(sim, fill)) * MELT_BRIGHT))
		_fill_look.set_shader_parameter(&"flow", flow)

	var jet := AftLook.jet_light(sim)
	_jet_node.visible = _brightness(jet) > 0.0
	_jet.set_shader_parameter(&"colour", _vector(jet))
	_jet.set_shader_parameter(&"cell_m", AftLook.shock_cell_m(sim))
	_jet.set_shader_parameter(&"thrust", sim.glide_thrust())
	_jet.set_shader_parameter(&"flicker", fmod(clock * JET_FLICKER_RATE, PHASE_WRAP))

	_show_light(_end_light, end_light / MELT_BRIGHT, END_ENERGY)
	_show_light(_jet_light, jet, JET_ENERGY)
	_show_light(_room_light, room_light(), ROOM_ENERGY)


## A light of this colour (brightness folded in) at this energy for a
## brightness of 1; dark at none.
static func _show_light(light: OmniLight3D, colour: Color, energy: float) -> void:
	var brightness := _brightness(colour)
	light.visible = brightness > 0.001
	if light.visible:
		light.light_color = Color(colour.r, colour.g, colour.b) / brightness
	light.light_energy = energy * brightness


static func _brightness(c: Color) -> float:
	return maxf(c.r, maxf(c.g, c.b))


func _light(at: Vector3, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.omni_range = reach
	light.position = at
	light.light_energy = 0.0
	add_child(light)
	return light


## A shell round the Bore's axis of this radius, from z = 0 to `length_m`,
## facing out (or in, `outward` false); normals radial.
static func _shell(radius: float, length_m: float, segments := 64, rings := 1, outward := true) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in rings:
		var z0 := length_m * k / rings
		var z1 := length_m * (k + 1) / rings
		for i in segments:
			var a0 := TAU * i / segments
			var a1 := TAU * (i + 1) / segments
			var d0 := Vector3(cos(a0), sin(a0), 0)
			var d1 := Vector3(cos(a1), sin(a1), 0)
			var quad := [[d0, z0], [d1, z0], [d1, z1], [d0, z0], [d1, z1], [d0, z1]]
			if not outward:
				quad.reverse()
			for corner: Array in quad:
				var d: Vector3 = corner[0]
				tool.set_normal(d if outward else -d)
				tool.add_vertex(d * radius + Vector3(0, 0, corner[1]))
	return tool.commit()


## The Column's slumping end: a sagging dome of this radius hanging `sag`
## beyond the stub, facing out.
static func _slump_mesh(radius: float, sag: float, segments := 48, rings := 8) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in rings:
		var t0 := PI / 2.0 * k / rings
		var t1 := PI / 2.0 * (k + 1) / rings
		for i in segments:
			var a0 := TAU * i / segments
			var a1 := TAU * (i + 1) / segments
			var p := [_dome(a0, t0, radius, sag), _dome(a1, t0, radius, sag),
					_dome(a1, t1, radius, sag), _dome(a0, t1, radius, sag)]
			for v: Vector3 in [p[0], p[1], p[2], p[0], p[2], p[3]]:
				tool.add_vertex(v)
	tool.generate_normals()
	return tool.commit()


static func _dome(a: float, t: float, radius: float, sag: float) -> Vector3:
	return Vector3(cos(a) * cos(t) * radius, sin(a) * cos(t) * radius, sin(t) * sag)


func _add(mesh: Mesh, material: Material, z: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position.z = z
	add_child(node)
	return node


static func _shader(code: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code
	var m := ShaderMaterial.new()
	m.shader = shader
	return m


static func _vector(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)
