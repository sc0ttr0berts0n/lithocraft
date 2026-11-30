## The centre dot and what a click does (story 52, #184, #179), owned by the
## Habitat: the one mark drawn over the crew's view, brighter over a reading;
## what lies under it; a click that captures the mouse, presses the control
## under the dot at the crew's Station, or else locks on to a feature in the
## Column from the Arm (ArmRiding).
class_name CentreDot
extends RefCounted

## The centre dot's size in pixels, and how bright it is off a reading and on one.
const DOT_PX := 6.0
const DOT_OFF_READING := Color(1, 1, 1, 0.45)
const DOT_ON_READING := Color(1, 1, 1, 0.95)

var sim: DiveSimulation
var crew: CrewMember
## The Stations in use, in order round the ring.
var stations: Array[GimballedStation] = []
## The Column's radius inside the Bore glass, which hides the screens across it.
var column_radius := 0.0
## Habitat._at(): whether the crew can work a Station now.
var at: Callable
## Runs a key's action as its key would: Habitat.run_key(action, index).
var run_key: Callable
## Where a click that presses no control locks on.
var riding: ArmRiding
## The actions whose control, held down under the dot, repeats as its held
## key does (Habitat.REPEATING, #194); none unless given.
var repeating: Array[StringName] = []
var _dot: Panel
## The control a click pressed that repeats while held, or null.
var _held: PanelButton
var _repeat := HoldRepeat.new()


## The dot, a small round mark at the middle of the screen, hidden until the
## mouse is captured, on `overlay`.
func build(overlay: Node) -> void:
	_dot = Panel.new()
	_dot.set_anchors_preset(Control.PRESET_CENTER)
	_dot.offset_left = -DOT_PX / 2.0
	_dot.offset_top = -DOT_PX / 2.0
	_dot.offset_right = DOT_PX / 2.0
	_dot.offset_bottom = DOT_PX / 2.0
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var round := StyleBoxFlat.new()
	round.bg_color = Color.WHITE
	round.set_corner_radius_all(ceili(DOT_PX / 2.0))
	round.anti_aliasing = true
	_dot.add_theme_stylebox_override(&"panel", round)
	_dot.visible = false
	overlay.add_child(_dot)


## Each frame: the dot shows while the mouse is captured, brighter over a
## reading; returns what lies under it then (under()), {} while hidden.
func show() -> Dictionary:
	_dot.visible = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var under_now := under() if _dot.visible else {}
	if _dot.visible:
		_dot.self_modulate = DOT_ON_READING if under_now.get("reading", -1) >= 0 else DOT_OFF_READING
	return under_now


## What lies under the centre dot: {} for no Station screen, else
## {station = the GimballedStation, reading = the index of the reading on
## it in its face().readings (GimballedStation.reading() says what it
## shows), or -1 for the screen between readings}. The Column in the Bore
## hides the screens across the ring.
func under() -> Dictionary:
	var faces: Array[Pointing.Face] = []
	for station in stations:
		faces.append(station.face())
	var view := crew.view()
	var found := Pointing.under(view.origin, -view.basis.z, faces, column_radius)
	if found.is_empty():
		return {}
	return {station = stations[found.face], reading = found.reading}


## A click on a Station's panels (#184): presses the control under the centre
## dot (PanelButton) on the Station the crew is at, as its key would, and
## says whether one was pressed. One that would do nothing now (not enabled)
## takes the click and does nothing.
func press() -> bool:
	var button := _button_under()
	if button == null:
		return false
	if button.enabled:
		_press(button.command)
		_hold(button)
	return true


## Each frame: a control a click pressed whose action is one of `repeating`
## repeats while the mouse stays `held` and the dot stays on it, after a
## moment, as its held key would (HoldRepeat); let go, looked off it, or
## dimmed, it stops.
func repeat_held(delta: float, held: bool) -> void:
	if _held == null:
		return
	if not held or not _held.enabled or _button_under() != _held:
		_held = null
		_repeat.stop()
		return
	for i in _repeat.step(delta, held):
		_press(_held.command)


## Starts counting the hold of a control just pressed, if it repeats.
func _hold(button: PanelButton) -> void:
	_held = button if repeating.has(button.command.get("action", &"")) else null
	if _held:
		_repeat.start()


## The control under the centre dot at the Station the crew is at, or null.
func _button_under() -> PanelButton:
	var under_now := under()
	if under_now.is_empty() or not at.call(under_now.station):
		return null
	var station: GimballedStation = under_now.station
	var view := crew.view()
	return station.button_at(Pointing.on_face(view.origin, -view.basis.z, station.face()))


## What a control's command does: a key's action, as that key would, or a
## lane of the Shift dial picked outright.
func _press(command: Dictionary) -> void:
	if command.has("select_channel"):
		sim.select_channel(command.select_channel)
		return
	run_key.call(command.action, command.index)


## Click: the first captures the mouse to look; once it looks, a click on a
## control of the Station the crew is at presses it (press()), and one from
## the Arm on a feature in the Column locks on to it
## (ArmRiding.lock_on_under_dot()).
func _key_click(_index: int) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if not press():
		riding.lock_on_under_dot()


func _key_release_mouse(_index: int) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
