## The Cockpit: the Drive's seat, the only seat aboard, right in front of the
## front window in the Head end cap. It always faces the Head, whatever down is: it turns only
## about the Bore's axis, a gimbal that rolls the seat so the crew's head is
## as far from down as facing the Head allows, and keeps its roll while down
## lies along the Bore (diving or climbing straight), where no roll is better
## than another. The Arm carries the crew into it from the Drive and out again
## (Arm.sit(), Arm.stand()); seated in it, the crew attend the Drive and steer
## with full hands (the key map's COCKPIT bindings).
##
## The node's origin is where the seated crew's eyes are, its basis the seat's:
## -z toward the Head, y the crew's up. The Habitat places it (habitat.gd::
## cockpit_eye()) and turns it each step (follow_up()); low in front of the
## eyes, below the view ahead through the window, it shows the Drive's flight
## display.
class_name Cockpit
extends Node3D

## How fast the seat rolls to a new down, as GimballedStation.SWING_RATE.
const SWING_RATE := 3.0
## Down this nearly along the Bore leaves the roll as it is: share of the up
## that must lie across the Bore for the seat to roll to it.
const ROLL_FREE := 0.05
## How far to look down from straight ahead at the Head, radians, as the Arm
## seats the crew: a little, so the flight display is whole at the foot of
## the view and the window fills the rest.
const LOOK := -0.1
## The flight display in front of the eyes (seat frame, metres), its size, and
## how far it leans back to face the eyes (radians about the seat's x): low,
## so its top edge is well below the view ahead and the window stays clear.
const DISPLAY_CENTRE := Vector3(0, -0.3, -0.52)
const DISPLAY_HEIGHT := 0.26
const DISPLAY_LEAN := -PI / 6.0
const CASING := 0.015
const CASING_COLOUR := Color(0.04, 0.07, 0.09)
const FRAME_COLOUR := Color(0.29, 0.34, 0.37)

var _settled := false
var _display: MeshInstance3D


func _ready() -> void:
	# The seat's frame behind and below the eyes, so the room shows a seat.
	var back := MeshInstance3D.new()
	var back_box := BoxMesh.new()
	back_box.size = Vector3(0.55, 0.8, 0.06)
	back.mesh = back_box
	back.material_override = _material(FRAME_COLOUR)
	back.position = Vector3(0, -0.35, 0.22)
	add_child(back)
	var pan := MeshInstance3D.new()
	var pan_box := BoxMesh.new()
	pan_box.size = Vector3(0.55, 0.06, 0.5)
	pan.mesh = pan_box
	pan.material_override = _material(FRAME_COLOUR)
	pan.position = Vector3(0, -0.75, -0.02)
	add_child(pan)


## Shows a live picture (the Drive's FlightDisplay) in front of the seat,
## keeping its shape.
func show_display(texture: Texture2D) -> void:
	var aspect := float(texture.get_width()) / maxf(1.0, float(texture.get_height()))
	var display_size := Vector2(DISPLAY_HEIGHT * aspect, DISPLAY_HEIGHT)
	var mount := Node3D.new()
	mount.position = DISPLAY_CENTRE
	mount.basis = Basis(Vector3.RIGHT, DISPLAY_LEAN)
	add_child(mount)
	var casing := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(display_size.x + 2.0 * CASING, display_size.y + 2.0 * CASING, 0.02)
	casing.mesh = box
	casing.material_override = _material(CASING_COLOUR)
	casing.position = Vector3(0, 0, -0.012)
	mount.add_child(casing)
	_display = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = display_size
	_display.mesh = quad
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = texture
	_display.material_override = material
	# Facing the eyes (the quad's front is its +z, leant back toward them).
	mount.add_child(_display)


## The flight display's corners in the seat's frame (metres), as shown for a
## picture of this aspect (width over height): top left, top right, bottom
## right, bottom left.
static func display_corners(aspect: float) -> Array[Vector3]:
	var half := Vector2(DISPLAY_HEIGHT * aspect, DISPLAY_HEIGHT) / 2.0
	var lean := Basis(Vector3.RIGHT, DISPLAY_LEAN)
	var corners: Array[Vector3] = []
	for corner in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		corners.append(DISPLAY_CENTRE + lean * Vector3(corner.x * half.x, corner.y * half.y, 0.0))
	return corners


## Where the seated crew's eyes are and which way the seat faces (Habitat
## frame): -z toward the Head, y the crew's up.
func pose() -> Transform3D:
	return transform


## Rolls the seat toward settled() for this up (Habitat frame), at SWING_RATE;
## the first call settles it at once, as a Station's gimbal does.
func follow_up(up: Vector3, dt: float) -> void:
	if up.is_zero_approx():
		return
	var to := settled(up, basis)
	var weight := 1.0 - exp(-dt * SWING_RATE) if _settled else 1.0
	_settled = true
	basis = Basis(basis.get_rotation_quaternion().slerp(to.get_rotation_quaternion(), weight)).orthonormalized()


## The seat's basis for this up (Habitat frame): facing the Head (-z along
## DiveSimulation.TOWARD_HEAD), rolled about the Bore's axis so its y is up's
## part across the Bore. With up along the Bore, or nearly (ROLL_FREE), it
## keeps the roll it had (from).
static func settled(up: Vector3, from: Basis) -> Basis:
	var along := Vector3.BACK
	var across := up - along * up.dot(along)
	var y := across.normalized() if across.length() > ROLL_FREE * up.length() else _across_y(from)
	return Basis(y.cross(along), y, along)


## A basis's up turned square to the Bore, or the Habitat's own up if it has
## none across it.
static func _across_y(from: Basis) -> Vector3:
	var y := Vector3(from.y.x, from.y.y, 0.0)
	return y.normalized() if y.length() > 1e-6 else Vector3.UP


static func _material(colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	return m
