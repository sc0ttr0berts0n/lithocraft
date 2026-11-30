## The Bore Station's analysis head (#193): a small instrument riding the
## Arm's rail over the Bore glass, which fires a laser spot through the glass
## at the feature the crew locked on to and reads its flash (the Assay).
##
## It rides the rail where the Arm has it (Arm.rail_z()), a little round from
## where every feature is turned (ColumnStrip.features_face), so it never
## stands between the crew and what they read. While the crew are alongside
## the feature it aims at it: a red aiming dot on the Column, a little round
## the feature toward the head's side and up it (ArmRiding.spot_z) so the crew
## see it past the Arm's carriage and chain in front of them (#214), and a white-violet
## spark at each shot, lighting the glass round it. Its lamp is the observing
## ring's cyan while it reads and green once the reading is whole; with nothing
## locked on to it is dark and the spot is off.
##
## Stepped from the Habitat's physics step (step()), so two screenshots of one
## moment show the same flash. Reads; sends nothing to the simulation.
## Real basis: laser-induced breakdown spectroscopy, as Curiosity's ChemCam,
## whose infrared pulses spark a plasma on the rock a few times a second;
## a visible aiming laser marks where the invisible one will fire.
class_name AnalysisHead
extends Node3D

## Shots a second: ChemCam fires at up to 10, usually 3.
const SHOT_RATE := 3.0
## How long a shot's spark is seen to fade, seconds. The real spark lasts
## microseconds; tuned for play (ADR 0001) so the eye catches it.
const SPARK_FADE_S := 0.06
## How far round the rail from the features' face the head rides, radians.
const ROUND_FROM_FACE := 0.3
## How far round the Column from the feature's middle the spot lies, toward
## the head, metres; never past SPOT_INSIDE of the way to the feature's side
## (or, up it, its end: ArmRiding.spot_z).
## The Arm's carriage and chain stand straight between the crew and the
## middle (#214).
const SPOT_ROUND_M := 0.2
const SPOT_INSIDE := 0.8
## The spot's light at the height of a spark, and how far it reaches, metres.
const SPARK_ENERGY := 1.6
const SPARK_RANGE_M := 0.45
## The aiming dot's radius, metres, and how many times that again the spark
## swells it at a shot: far larger than a real aiming laser's few millimetres,
## tuned (ADR 0001) so both are seen from the rail across the Bore (#214).
const SPOT_RADIUS_M := 0.016
const SPARK_GROWTH := 2.0
const AIM_COLOUR := Color(1.0, 0.15, 0.1)
const SPARK_COLOUR := Color(0.85, 0.8, 1.0)
const BODY_COLOUR := Color(0.32, 0.34, 0.37)
const LAMP_OFF := Color(0.12, 0.12, 0.12)

var rail_radius := 0.95
var column_radius := 0.72

var _body := MeshInstance3D.new()
var _lens := MeshInstance3D.new()
var _lamp := MeshInstance3D.new()
var _spot := MeshInstance3D.new()
var _light := OmniLight3D.new()
## Seconds since the spot began firing at this feature, or -1 while it is off.
var _firing_s := -1.0
var _spot_shown := false


func _ready() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(0.09, 0.07, 0.12)
	_body.mesh = box
	_body.material_override = _unshaded(BODY_COLOUR, false)
	add_child(_body)
	var lens := CylinderMesh.new()
	lens.top_radius = 0.018
	lens.bottom_radius = 0.022
	lens.height = 0.03
	_lens.mesh = lens
	_lens.material_override = _unshaded(Color(0.1, 0.12, 0.16), false)
	# Its axis along the body's -Z, the way it fires.
	_lens.basis = Basis(Vector3.RIGHT, PI / 2.0)
	_lens.position = Vector3(0.0, 0.0, -0.07)
	_body.add_child(_lens)
	var lamp := SphereMesh.new()
	lamp.radius = 0.012
	lamp.height = 0.024
	_lamp.mesh = lamp
	_lamp.material_override = _unshaded(LAMP_OFF, true)
	_lamp.position = Vector3(0.0, 0.04, 0.03)
	_body.add_child(_lamp)
	var dot := SphereMesh.new()
	dot.radius = SPOT_RADIUS_M
	dot.height = SPOT_RADIUS_M * 2.0
	_spot.mesh = dot
	_spot.material_override = _unshaded(AIM_COLOUR, true)
	_spot.visible = false
	add_child(_spot)
	_light.light_color = SPARK_COLOUR
	_light.omni_range = SPARK_RANGE_M
	_light.light_energy = 0.0
	_light.shadow_enabled = false
	add_child(_light)


## One physics step of `dt` seconds: the head rides to the rail at `rail_z`,
## `face_angle` (radians round the Bore) being where every feature is turned;
## `assay` is the simulation's (null with nothing locked on to) and `spot_z`
## where along the Bore the feature it reads is (NAN when out of the room).
func step(dt: float, assay: Assay, spot_z: float, face_angle: float, rail_z: float) -> void:
	var round_at := face_angle + ROUND_FROM_FACE
	_body.position = Vector3(cos(round_at) * rail_radius, sin(round_at) * rail_radius, rail_z)
	var firing := assay != null and assay.alongside and not is_nan(spot_z)
	_spot_shown = firing
	_spot.visible = firing
	var lamp := LAMP_OFF
	if assay != null:
		lamp = FeatureLook.RECORDED_COLOUR if assay.sureness >= 1.0 else FeatureLook.OBSERVING_COLOUR
	(_lamp.material_override as StandardMaterial3D).albedo_color = lamp
	var spot_angle := face_angle + (spot_round_m(assay.kind) / column_radius if firing else 0.0)
	var aim_at := Vector3(cos(spot_angle) * column_radius, sin(spot_angle) * column_radius,
			spot_z if firing else rail_z)
	var toward := aim_at - _body.position
	if toward.length_squared() > 1e-8:
		_body.basis = Basis.looking_at(toward.normalized(), Vector3(cos(round_at), sin(round_at), 0.0))
	if not firing:
		_firing_s = -1.0
		_light.light_energy = 0.0
		return
	_firing_s = maxf(_firing_s, 0.0) + dt
	_spot.position = aim_at
	_light.position = aim_at + Vector3(cos(spot_angle), sin(spot_angle), 0.0) * 0.04
	var spark := spark_at(_firing_s)
	_light.light_energy = SPARK_ENERGY * spark
	(_spot.material_override as StandardMaterial3D).albedo_color = AIM_COLOUR.lerp(SPARK_COLOUR, spark)
	_spot.scale = Vector3.ONE * (1.0 + SPARK_GROWTH * spark)


## How far round the Column from a feature's middle the spot lies on a
## feature of this kind, metres, toward the head: SPOT_ROUND_M, kept well
## inside a narrow feature's width as the Column draws it (FeatureLook).
static func spot_round_m(kind: StringName) -> float:
	var across: float = FeatureLook.LOOKS[kind].across if FeatureLook.LOOKS.has(kind) else FeatureLook.UNKNOWN_ACROSS_M
	if across <= 0.0:
		return SPOT_ROUND_M
	return minf(SPOT_ROUND_M, SPOT_INSIDE * across / 2.0)


## How bright the spark is, 0 to 1, this many seconds after the spot began
## firing: it flares at each shot, SHOT_RATE a second, and fades between.
static func spark_at(seconds: float) -> float:
	if seconds < 0.0:
		return 0.0
	var since_shot := fposmod(seconds, 1.0 / SHOT_RATE)
	return exp(-since_shot / SPARK_FADE_S)


## Where the head is on the rail (Habitat frame).
func head_position() -> Vector3:
	return _body.position


## Whether the spot is on the Column (the crew alongside what they locked on
## to), and where (Habitat frame).
func spot_shown() -> bool:
	return _spot_shown


func spot_position() -> Vector3:
	return _spot.position


## The way the head points, from it toward what it aims at (Habitat frame).
func aim() -> Vector3:
	return -_body.basis.z


static func _unshaded(colour: Color, glowing: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	if glowing:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
