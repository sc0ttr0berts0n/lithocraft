## The right panel of a Station's pair (#184): the selected thing's close-up
## and its controls, one Control drawn in this SubViewport under the one
## StationTheme and shown beside the Station's screen, which is the left panel
## (GimballedStation.show_pair()). Shared by every Station's pair of panels.
##
## It has no frame of its own: the header strip, the status lines and the
## footer are the left panel's (StationScreen). Like the screen, it reads no
## simulation; its instrument does.
class_name StationPanel
extends SubViewport

var _instrument: Control


func _init(pixels: Vector2i) -> void:
	size = pixels
	disable_3d = true
	transparent_bg = false
	render_target_update_mode = SubViewport.UPDATE_ALWAYS


## Puts the panel's instrument on it, filling it: any Control, laid out by
## its own size. Replaces what was there.
func set_instrument(instrument: Control) -> void:
	if _instrument:
		remove_child(_instrument)
		_instrument.queue_free()
	_instrument = instrument
	instrument.theme = StationTheme.theme()
	add_child(instrument)
	instrument.position = Vector2.ZERO
	instrument.size = Vector2(size)


func instrument() -> Control:
	return _instrument


## The readings on the panel, each {name, rect} in its pixels, as
## StationScreen.instrument_readings() gives a screen's: each Control on it
## with a `readings() -> Dictionary` names its own.
func instrument_readings() -> Array[Dictionary]:
	return StationPanel.readings_in(_instrument)


## The controls on the panel that a click presses.
func buttons() -> Array[PanelButton]:
	return StationPanel.buttons_in(_instrument)


## The readings named by `root` and every Control inside it that has a
## `readings()`, in tree order (a later one lies over an earlier), each
## {name, rect} in the viewport's pixels.
static func readings_in(root: Control) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if root == null:
		return found
	var controls: Array = [root]
	controls.append_array(root.find_children("*", "Control", true, false))
	for control: Control in controls:
		if not control.has_method(&"readings") or not control.is_visible_in_tree():
			continue
		var named: Dictionary = control.call(&"readings")
		var from := control.get_global_rect().position
		for reading: StringName in named:
			var rect: Rect2 = named[reading]
			found.append({name = reading, rect = Rect2(from + rect.position, rect.size)})
	return found


## Every PanelButton showing inside `root`, in tree order.
static func buttons_in(root: Node) -> Array[PanelButton]:
	var found: Array[PanelButton] = []
	if root == null:
		return found
	for node in root.find_children("*", "Control", true, false):
		if node is PanelButton and (node as Control).is_visible_in_tree():
			found.append(node)
	return found
