## What the front window shows (#181): the Head's chamber beyond the Head end
## cap, its plasma ring round the Bore and the funnel the rim cuts at the face,
## and the light they throw up through the glass into the Habitat.
##
## Looking through the window toward the Head: the plasma, a ring round the
## Bore whose hot middle is invisible and whose cooler edge glows pink-violet,
## shimmering with the Wobble; the chamber's wall of dark tiles round it; and
## at the far end the funnel, a ring of white-hot melt pumped outward round the
## dark face of the uncut Column, whose skin glows orange near the face and
## cools to plain rock toward the Habitat. In a Glide the whole face is melt,
## streaking in toward the Bore. What each looks like is PlasmaLook's, from
## the simulation and its dive time alone, so a staged moment repeats.
##
## The light: the plasma's pink-violet and the melt's orange come up through
## the window and colour the room (room_light()), so the room tells the state
## at a glance; the window's filter (EndWindow.passes()) cuts it in a Glide.
##
## The node sits at the Habitat's origin, its axes the Habitat's; the chamber
## runs from the Head end cap toward the Head. Stepped by the Habitat after
## advance().
class_name FrontWindow
extends Node3D

## The plasma ring: how far beyond the end cap its middle is, its radius from
## the Bore's axis and its thickness, as shares of the room's: it fills the
## chamber from near the Bore glass almost to the wall.
const PLASMA_AHEAD_SHARE := 0.42
const PLASMA_RADIUS_SHARE := 0.56
const PLASMA_THICKNESS_SHARE := 0.21
## How far the Wobble's shimmer moves the edge at an amplitude of 1, metres.
const SHIMMER_M := 0.05
## Flares a second at full flares, and how far round the ring each spreads.
const FLARE_RATE := 2.5
## The funnel: how much nearer the window its outer edge is than the face.
const FUNNEL_DEPTH_M := 0.9
## The melt's patterns: how many of their lengths the outward streaks move a
## second while the Head cuts, and the inrush's in a Glide.
const MELT_OUT_RATE := 0.35
const MELT_IN_RATE := 3.5
## How bright the funnel's melt is drawn at PlasmaLook.MELT_K (the screens'
## white is 1).
const MELT_BRIGHT := 0.8
## The Column's skin: how far toward the Habitat its glow runs from the face
## before falling to about a third, and how much cooler it is than the melt.
const SKIN_M := 0.7
const SKIN_BELOW_MELT_K := 500.0
## The dark rock of the uncut Column.
const ROCK_COLOUR := Color(0.11, 0.09, 0.08)
## The lights: inside the chamber at the plasma, by the face for the melt, and
## in the room just over the window; their reach (metres) and energy at a
## steady plasma's glow (or the melt's full radiance).
const CHAMBER_RANGE_M := 5.0
const CHAMBER_ENERGY := 2.2
const FACE_RANGE_M := 3.5
const FACE_ENERGY := 2.0
const ROOM_RANGE_M := 8.0
const ROOM_ENERGY := 1.6
const ROOM_LIGHT_ABOVE_M := 0.7
## How much of the melt's light reaches the room beside the plasma's.
const ROOM_MELT_SHARE := 0.6
## Where the patterns' clocks wrap, to keep the shaders' numbers small.
const PHASE_WRAP := 4096.0

const PLASMA_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;

// The edge's colour with its glow folded in; a flash filling the whole body.
uniform vec3 edge;
uniform vec3 fill;
// The Wobble's shimmer: how far round its wave, and how far it moves the edge.
uniform float shimmer_phase;
uniform float shimmer_m;
// The flares: how hard (0 to 1), the clock they run on, and how many a second.
uniform float flares;
uniform float flare_time;
uniform float flare_rate;

varying vec3 at;

float hash1(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// Round the Bore, radians: the ring's mesh stands on its own Y, turned onto
// the Habitat's axis, so the Habitat's y is the mesh's -z.
float round_angle(vec3 p) {
	return atan(-p.z, p.x);
}

void vertex() {
	at = VERTEX;
	VERTEX += NORMAL * shimmer_m * sin(round_angle(VERTEX) * 7.0 + shimmer_phase);
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	// The hot middle gives no light: only the edge, seen edge-on, glows.
	float rim = pow(1.0 - facing, 2.0) * 1.4;
	float a = round_angle(at);
	float ripple = 0.8 + 0.2 * sin(a * 11.0 - shimmer_phase * 1.3);
	vec3 c = edge * rim * ripple + fill * (0.4 + 0.6 * rim);
	float epoch = floor(flare_time * flare_rate);
	float age = fract(flare_time * flare_rate);
	float flick = 0.0;
	for (int k = 0; k < 3; k++) {
		float centre = hash1(epoch * 3.0 + float(k)) * 6.2831853;
		float d = abs(mod(a - centre + 3.1415927, 6.2831853) - 3.1415927);
		flick += exp(-d * d * 40.0);
	}
	c += vec3(1.0, 0.8, 0.95) * flick * exp(-age * 4.0) * flares * (0.5 + rim) * 1.6;
	ALBEDO = c;
}
"""

const WALL_SHADER := """
shader_type spatial;
render_mode cull_disabled;

// How many tiles burn as hot spots (the Head's wear), and how bright.
uniform float hot_spots;
uniform vec3 spot_colour;
// The flares landing on the wall, on the plasma's clock (PLASMA_SHADER's).
uniform float flares;
uniform float flare_time;
uniform float flare_rate;
uniform vec3 flare_colour;
// Where along the wall's own y the plasma ring is.
uniform float plasma_y;
uniform float tile_m = 0.32;

varying vec3 at;

float hash1(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float round_angle(vec3 p) {
	return atan(-p.z, p.x);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	float a = round_angle(at);
	float radius = length(at.xz);
	vec2 cell = vec2((a + 3.1415927) * radius / tile_m, at.y / tile_m);
	vec2 id = floor(cell);
	vec2 f = fract(cell);
	float inside = step(0.05, f.x) * step(0.05, f.y) * step(f.x, 0.95) * step(f.y, 0.95);
	float h = hash2(id);
	ALBEDO = mix(vec3(0.02), vec3(0.09, 0.09, 0.1) + 0.05 * h, inside);
	ROUGHNESS = 0.7;
	float spot = step(h, hot_spots * 0.4) * inside * max(0.0, 1.0 - 2.0 * length(f - 0.5));
	vec3 glow = spot_colour * spot * (0.6 + 0.4 * hash1(h * 91.0));
	float epoch = floor(flare_time * flare_rate);
	float age = fract(flare_time * flare_rate);
	float splash = 0.0;
	for (int k = 0; k < 3; k++) {
		float centre = hash1(epoch * 3.0 + float(k)) * 6.2831853;
		float d = abs(mod(a - centre + 3.1415927, 6.2831853) - 3.1415927) * radius;
		float along = at.y - plasma_y;
		splash += exp(-(d * d + along * along) * 6.0);
	}
	glow += flare_colour * splash * exp(-age * 3.0) * flares * 1.5;
	EMISSION = glow;
}
"""

const FUNNEL_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;

// The melt where the rim cuts, and cooler outward, brightness folded in; the
// uncut Column's face, and the skin's glow at its edge.
uniform vec3 hot;
uniform vec3 warm;
uniform vec3 rock;
uniform vec3 skin;
uniform float column_r;
uniform float outer_r;
// How far the outward streaks have moved, and the Glide's inrush, in their
// own lengths; how much the Glide shows (the whole face melt, rushing in).
uniform float out_phase;
uniform float in_phase;
uniform float glide;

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
	float r = length(at.xy);
	vec2 round_at = normalize(at.xy + vec2(1e-5)) * 3.0;
	float out_from_rim = clamp((r - column_r) / (outer_r - column_r), 0.0, 1.0);
	// Streaks drawn out along the radius, moving outward as the melt is pumped.
	float streaks = noise(vec3(round_at * 4.0, r * 1.5 - out_phase));
	vec3 melt = mix(hot, warm, smoothstep(0.0, 0.9, out_from_rim)) * (0.65 + 0.6 * streaks);
	// In a Glide the whole face is melt, rushing in toward the Bore.
	float rush = noise(vec3(round_at * 6.0, r * 0.8 + in_phase));
	vec3 inrush = mix(hot, warm, 0.35 + 0.5 * rush) * (0.5 + 0.8 * rush);
	vec3 face = rock * (0.7 + 0.5 * noise(vec3(at.xy * 9.0, 1.0)));
	face += skin * smoothstep(column_r - 0.1, column_r, r);
	vec3 c = r < column_r ? face : melt;
	ALBEDO = mix(c, inrush, glide);
}
"""

const SKIN_SHADER := """
shader_type spatial;
render_mode unshaded;

// The uncut rock, and the skin's glow at the face and as it cools.
uniform vec3 rock;
uniform vec3 hot;
uniform vec3 dull;
// How far from the face the glow falls to a third, and the chamber's length.
uniform float skin_m;
uniform float length_m;
// Where along it there is no Column (a Glide melted it), by quarter from the face.
uniform vec4 absent;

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
	// The mesh stands on its own Y, turned onto the Habitat's axis: its -y end
	// is at the face.
	float from_face = at.y + length_m * 0.5;
	int quarter = clamp(int(from_face / length_m * 4.0), 0, 3);
	if (absent[quarter] > 0.5) {
		discard;
	}
	float grain = hash(floor(vec3(at.x, at.y, at.z) * 18.0));
	float heat = exp(-from_face / skin_m);
	ALBEDO = rock * (0.6 + 0.6 * grain) + mix(dull, hot, heat) * heat * (0.8 + 0.4 * grain);
}
"""

var sim: DiveSimulation

var _look := PlasmaLook.new()
var _plasma: ShaderMaterial
var _wall: ShaderMaterial
var _funnel: ShaderMaterial
var _skin: ShaderMaterial
var _plasma_ring: MeshInstance3D
var _chamber_light: OmniLight3D
var _face_light: OmniLight3D
var _room_light: OmniLight3D
var _absent_at: Array[float] = []


## The plasma's and the funnel's look (PlasmaLook), stepped here.
func look() -> PlasmaLook:
	return _look


## Builds the chamber beyond the Head end cap at `cap_z` (Habitat frame), out
## to the face `length_m` beyond it, round a Bore and a Column of these radii,
## inside a wall of `outer_radius`; `behind_head` turns a place along the Bore
## into metres behind the Head (Habitat.behind_head_at()).
func build(cap_z: float, length_m: float, bore_radius: float, column_radius: float,
		outer_radius: float, behind_head: Callable) -> void:
	var face_z := cap_z - length_m
	var middle_z := cap_z - length_m / 2.0
	var plasma_z := cap_z - PLASMA_AHEAD_SHARE * length_m
	var plasma_r := PLASMA_RADIUS_SHARE * outer_radius
	var thickness := PLASMA_THICKNESS_SHARE * outer_radius

	var wall := CylinderMesh.new()
	wall.top_radius = outer_radius
	wall.bottom_radius = outer_radius
	wall.height = length_m
	wall.radial_segments = 64
	wall.cap_top = false
	wall.cap_bottom = false
	wall.flip_faces = true
	_wall = _shader(WALL_SHADER)
	_wall.set_shader_parameter(&"plasma_y", plasma_z - middle_z)
	_wall.set_shader_parameter(&"flare_rate", FLARE_RATE)
	_wall.set_shader_parameter(&"spot_colour", Vector3(1.6, 0.7, 0.25))
	_add_along_axis(wall, _wall, middle_z)

	var glass := CylinderMesh.new()
	glass.top_radius = bore_radius
	glass.bottom_radius = bore_radius
	glass.height = length_m
	glass.cap_top = false
	glass.cap_bottom = false
	_add_along_axis(glass, BoreGlass.material(column_radius, bore_radius), middle_z)

	var column := CylinderMesh.new()
	column.top_radius = column_radius
	column.bottom_radius = column_radius
	column.height = length_m
	column.cap_top = false
	column.cap_bottom = false
	_skin = _shader(SKIN_SHADER)
	_skin.set_shader_parameter(&"rock", _vector(ROCK_COLOUR))
	_skin.set_shader_parameter(&"skin_m", SKIN_M)
	_skin.set_shader_parameter(&"length_m", length_m)
	_add_along_axis(column, _skin, middle_z)
	for quarter in 4:
		_absent_at.append(behind_head.call(face_z + (quarter + 0.5) * length_m / 4.0))

	_funnel = _shader(FUNNEL_SHADER)
	_funnel.set_shader_parameter(&"rock", _vector(ROCK_COLOUR))
	_funnel.set_shader_parameter(&"column_r", column_radius)
	_funnel.set_shader_parameter(&"outer_r", outer_radius)
	var face := MeshInstance3D.new()
	face.mesh = _funnel_mesh(column_radius, outer_radius)
	face.material_override = _funnel
	face.position.z = face_z
	add_child(face)

	var ring := TorusMesh.new()
	ring.inner_radius = plasma_r - thickness
	ring.outer_radius = plasma_r + thickness
	ring.rings = 96
	ring.ring_segments = 32
	_plasma = _shader(PLASMA_SHADER)
	_plasma.set_shader_parameter(&"flare_rate", FLARE_RATE)
	_plasma_ring = _add_along_axis(ring, _plasma, plasma_z)

	_chamber_light = _light(Vector3(0, 0, plasma_z), CHAMBER_RANGE_M)
	_face_light = _light(Vector3(0, 0, face_z + FUNNEL_DEPTH_M), FACE_RANGE_M)
	_room_light = _light(Vector3(0, 0, cap_z + ROOM_LIGHT_ABOVE_M), ROOM_RANGE_M)
	step()


## The light the window throws into the room now: the plasma's and the melt's
## through the glass, its colour with its brightness folded in.
func room_light() -> Color:
	return _room_light_now(sim, _look)


static func _room_light_now(of: DiveSimulation, look: PlasmaLook) -> Color:
	var melt := BoreMelt.colour(look.melt_kelvin(of)) * look.melt_radiance(of) * ROOM_MELT_SHARE
	var light := look.plasma_light(of) + melt
	return Color(light.r, light.g, light.b) * EndWindow.passes(of)


## Draws the chamber, the plasma and the funnel, and sets the lights, from the
## simulation now. Called each step by the Habitat after advance().
func step() -> void:
	if sim == null or _plasma == null:
		return
	_look.step(sim)
	var now := sim.dive_time()
	var clock := fmod(maxf(now, 0.0), PHASE_WRAP)
	var plasma := _look.plasma_light(sim)
	var shimmer := PlasmaLook.shimmer(sim)
	var flares := PlasmaLook.flares(sim)
	var flash := PlasmaLook.LOST_FLASH_COLOUR * _look.lost_flash(sim) \
			+ PlasmaLook.RELIGHT_COLOUR * _look.relight_flash(sim)
	_plasma.set_shader_parameter(&"edge", _vector(PlasmaLook.EDGE_COLOUR * _look.glow(sim)))
	_plasma.set_shader_parameter(&"fill", _vector(flash))
	_plasma.set_shader_parameter(&"shimmer_phase", shimmer.x)
	_plasma.set_shader_parameter(&"shimmer_m", SHIMMER_M * shimmer.y)
	_plasma.set_shader_parameter(&"flares", flares)
	_plasma.set_shader_parameter(&"flare_time", clock)
	_plasma_ring.visible = not sim.plasma_lost() or _look.lost_flash(sim) > 0.01
	_wall.set_shader_parameter(&"hot_spots", PlasmaLook.hot_spots(sim))
	_wall.set_shader_parameter(&"flares", flares)
	_wall.set_shader_parameter(&"flare_time", clock)
	_wall.set_shader_parameter(&"flare_colour", _vector(PlasmaLook.EDGE_COLOUR))

	var kelvin := _look.melt_kelvin(sim)
	var bright := _look.melt_radiance(sim) * MELT_BRIGHT
	_funnel.set_shader_parameter(&"hot", _vector(BoreMelt.colour(kelvin + 300.0) * bright))
	_funnel.set_shader_parameter(&"warm", _vector(BoreMelt.colour(kelvin - 500.0) * bright * 0.3))
	var skin_k := kelvin - SKIN_BELOW_MELT_K
	var skin_bright := pow(maxf(skin_k, 0.0) / PlasmaLook.MELT_K, 4.0) * MELT_BRIGHT * 2.0
	_funnel.set_shader_parameter(&"skin", _vector(BoreMelt.colour(skin_k) * skin_bright))
	_funnel.set_shader_parameter(&"out_phase", fmod(_look.melt_flow_time(sim) * MELT_OUT_RATE, PHASE_WRAP))
	_funnel.set_shader_parameter(&"in_phase", fmod(clock * MELT_IN_RATE, PHASE_WRAP))
	_funnel.set_shader_parameter(&"glide", 1.0 if sim.gliding() else 0.0)
	_skin.set_shader_parameter(&"hot", _vector(BoreMelt.colour(skin_k) * skin_bright))
	_skin.set_shader_parameter(&"dull", _vector(BoreMelt.colour(skin_k - 600.0) * skin_bright * 0.25))
	var absent := Vector4.ZERO
	for quarter in _absent_at.size():
		absent[quarter] = 1.0 if sim.column_absent(_absent_at[quarter]) else 0.0
	_skin.set_shader_parameter(&"absent", absent)

	_show_light(_chamber_light, plasma, CHAMBER_ENERGY)
	var melt_light := BoreMelt.colour(kelvin) * (bright / MELT_BRIGHT)
	_show_light(_face_light, melt_light, FACE_ENERGY)
	_show_light(_room_light, room_light(), ROOM_ENERGY)


## A light of this colour (brightness folded in) at this energy for a
## brightness of 1; dark at none.
static func _show_light(light: OmniLight3D, colour: Color, energy: float) -> void:
	var brightness := maxf(colour.r, maxf(colour.g, colour.b))
	light.visible = brightness > 0.001
	if light.visible:
		light.light_color = Color(colour.r, colour.g, colour.b) / brightness
	light.light_energy = energy * brightness


func _light(at: Vector3, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.omni_range = reach
	light.position = at
	light.light_energy = 0.0
	add_child(light)
	return light


## The face: a disc of the Column's radius, then a shallow cone out to the
## wall, its outer edge FUNNEL_DEPTH_M nearer the window, facing the window.
static func _funnel_mesh(column_radius: float, outer_radius: float, segments := 96) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [[0.0, 0.0], [column_radius, 0.0], [outer_radius, FUNNEL_DEPTH_M]]
	for band in rings.size() - 1:
		var near: Array = rings[band]
		var far: Array = rings[band + 1]
		for i in segments:
			var a0 := TAU * i / segments
			var a1 := TAU * (i + 1) / segments
			var d0 := Vector3(cos(a0), sin(a0), 0)
			var d1 := Vector3(cos(a1), sin(a1), 0)
			var p := [d0 * near[0] + Vector3(0, 0, near[1]), d1 * near[0] + Vector3(0, 0, near[1]),
					d0 * far[0] + Vector3(0, 0, far[1]), d1 * far[0] + Vector3(0, 0, far[1])]
			for v in [p[0], p[2], p[3], p[0], p[3], p[1]]:
				tool.add_vertex(v)
	tool.generate_normals()
	return tool.commit()


func _add_along_axis(mesh: Mesh, material: Material, z: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	# Godot's meshes of revolution stand on Y; the Habitat's axis is Z.
	node.basis = Basis(Vector3.RIGHT, PI / 2.0)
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
