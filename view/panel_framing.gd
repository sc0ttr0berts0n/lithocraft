## Framing a panel (#239), owned by the Habitat: a right click turns and
## moves the eye until one panel of a Station fills the screen square-on,
## and the mouse then moves the centre dot across it instead of turning the
## head, so the panel is worked as a flat screen. A second right click lets
## go, as does riding the Arm or moving off the Station; nothing frames
## itself.
##
## The crew member's own look is left where it was: the framed view is a
## camera of its own, eased from the crew's eyes to the panel and back.
class_name PanelFraming
extends RefCounted

## How much of the screen the framed panel fills along its tighter way: a
## contain fit with about a 5% margin.
const FILL := 0.95
## How quickly the eye moves to the panel framed, and back, per second.
const EASE_RATE := 12.0
## Below this share of the way back to the crew's eyes, the framed view is
## gone and the crew's own camera draws again.
const EASED_OFF := 0.01
## How far the crew's eyes may move against the panel framed before it lets
## go, metres: carried to another Station, walking off, riding the Arm.
const LET_GO_MOVE_M := 0.15
## How far inside a panel's edge the dot is held, metres, so it is always on
## the panel.
const DOT_INSET_M := 0.002

var crew: CrewMember
var arm: Arm
## Habitat._at(): whether the crew can work a Station now.
var at: Callable

## The Station framed and which of its panels (GimballedStation.panels()),
## or null and -1.
var _station: GimballedStation
var _side := -1
## The centre dot on the panel framed, in face coordinates.
var _dot := Vector2.ZERO
## Where the crew's eyes were, in face coordinates, when the panel was framed.
var _eyes_then := Vector3.ZERO
## How far the view has eased from the crew's eyes to the framed eye, 0 to 1,
## and the framed eye it eases from as it lets go.
var _weight := 0.0
var _last_framed := Transform3D.IDENTITY
var _camera := Camera3D.new()
## The camera that drew the crew's view before framing, made current again
## once the view has eased back.
var _crew_camera: Camera3D


## The framing camera, under `room` (the Habitat, whose frame it moves in).
func build(room: Node3D) -> void:
	room.add_child(_camera)


## Where the eye goes to frame a panel: square-on to it, on its middle,
## just far enough back that it fills FILL of the screen along whichever
## way is the tighter fit. `face` takes face coordinates (x right, y up,
## z out toward the viewer) to the Habitat frame; `rect` is the panel in
## them; `fov` the camera's vertical field of view in degrees and `aspect`
## the window's width over its height.
static func framed_eye(face: Transform3D, rect: Rect2, fov: float, aspect: float) -> Transform3D:
	var half_height := tan(deg_to_rad(fov) / 2.0)
	var back := maxf(rect.size.y, rect.size.x / aspect) / (FILL * 2.0 * half_height)
	var middle := rect.get_center()
	var basis := face.basis.orthonormalized()
	return Transform3D(basis, face * Vector3(middle.x, middle.y, 0.0) + basis.z * back)


## Frames the panel of `station` nearest `point` (face coordinates, where the
## centre dot meets it), the dot starting there. False for a Station with no
## panels.
func frame(station: GimballedStation, point: Vector2) -> bool:
	var panels := station.panels()
	if panels.is_empty() or not point.is_finite():
		return false
	var nearest := INF
	for side in panels.size():
		var off := point.distance_to(_clamped(point, panels[side]))
		if off < nearest:
			nearest = off
			_side = side
	_station = station
	_dot = _clamped(point, panels[_side])
	_eyes_then = station.face_transform().affine_inverse() * crew.view().origin
	if _weight <= 0.0:
		_crew_camera = _camera.get_viewport().get_camera_3d()
		if _crew_camera != null:
			_camera.fov = _crew_camera.fov
			_camera.near = _crew_camera.near
		_camera.transform = crew.view()
		_camera.make_current()
	return true


## Lets go of the panel framed: the view eases back to the crew's eyes.
func let_go() -> void:
	_station = null
	_side = -1


func is_framed() -> bool:
	return _station != null


## The Station framed, or null.
func station() -> GimballedStation:
	return _station


## Each step, after the crew's eyes have moved: lets go if the crew can no
## longer work the Station, rides the Arm or has moved off it, and eases the
## view toward the framed eye or back to the crew's.
func step(delta: float) -> void:
	if is_framed() and _moved_off():
		let_go()
	var ease := 1.0 - exp(-delta * EASE_RATE)
	_weight = lerpf(_weight, 1.0 if is_framed() else 0.0, ease)
	if is_framed():
		_last_framed = _framed_eye()
	elif _weight < EASED_OFF:
		_weight = 0.0
		if _camera.current and _crew_camera != null:
			_crew_camera.make_current()
		return
	_camera.transform = crew.view().interpolate_with(_last_framed, _weight)


## Where the eye looks from and toward the centre dot (Habitat frame), the
## dot along its -Z: framed, from the framing camera to the dot on the panel.
func pointer() -> Transform3D:
	var from := _camera.transform.origin
	var toward := _dot_point() - from
	var face := _station.face_transform()
	return Transform3D(Basis.looking_at(toward, face.basis.y), from)


## Where the centre dot is drawn on the window, in pixels.
func dot_on_screen() -> Vector2:
	return _camera.unproject_position(_dot_point())


## The mouse's travel (pixels) moves the dot across the panel framed, as far
## on it as on the window, held inside the panel.
func move_dot(relative: Vector2) -> void:
	var face := _station.face_transform()
	var back := (face.affine_inverse() * _camera.transform.origin).z
	var window := _camera.get_viewport().get_visible_rect().size.y
	var per_pixel := 2.0 * back * tan(deg_to_rad(_camera.fov) / 2.0) / window
	_dot = _clamped(_dot + Vector2(relative.x, -relative.y) * per_pixel, _panel())


## Puts the dot where a point (Habitat frame) lies on the panel framed, held
## inside it: for a tool or a test that points, as Habitat.look_onto() does.
func dot_onto(point: Vector3) -> void:
	var local := _station.face_transform().affine_inverse() * point
	_dot = _clamped(Vector2(local.x, local.y), _panel())


## The centre dot on the panel framed, Habitat frame.
func _dot_point() -> Vector3:
	return _station.face_transform() * Vector3(_dot.x, _dot.y, 0.0)


func _panel() -> Rect2:
	return _station.panels()[_side]


func _framed_eye() -> Transform3D:
	var window := _camera.get_viewport().get_visible_rect().size
	return framed_eye(_station.face_transform(), _panel(), _camera.fov, window.x / window.y)


## Whether the crew has left the Station framed: can no longer work it,
## rides the Arm, or their eyes have moved against it.
func _moved_off() -> bool:
	if not at.call(_station) or arm.riding():
		return true
	var eyes := _station.face_transform().affine_inverse() * crew.view().origin
	return eyes.distance_to(_eyes_then) > LET_GO_MOVE_M


static func _clamped(point: Vector2, rect: Rect2) -> Vector2:
	var inside := rect.grow(-DOT_INSET_M)
	return point.clamp(inside.position, inside.end)
