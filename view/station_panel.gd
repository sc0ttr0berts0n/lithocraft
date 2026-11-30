## The right panel of a Station's pair (#184): the selected thing's close-up
## and its controls, one Control drawn in this SubViewport under the one
## StationTheme and shown beside the Station's screen, which is the left panel
## (GimballedStation.show_pair()). Shared by every Station's pair of panels.
##
## It has no header strip of its own: that, and the footer, are the left
## panel's (StationScreen). It has the pair's frame (StationTheme.PAIR_FRAME:
## the panel's ground, its edge and margin) and the pair's look
## (StationTheme.pair_theme()). Like the screen, it reads no simulation; its
## instrument does.
##
## Both panels of a pair are drawn sharp (sharpen()): laid out in their own
## pixels, the size of the prototypes' CSS pixels, and drawn at RENDER_SCALE
## times as many, so small type and hairlines stay crisp on the panel in the
## room and in a flat render (tools/screenshot/flat.sh).
class_name StationPanel
extends SubViewport

## How many pixels a pair's panels are drawn at for each of their own: twice,
## like the prototypes on a high-density display.
const RENDER_SCALE := 2.0

var _frame := PanelContainer.new()
var _instrument: Control


func _init(pixels: Vector2i) -> void:
	sharpen(self, pixels)
	disable_3d = true
	transparent_bg = false
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	backdrop(self)
	_frame.theme = StationTheme.pair_theme()
	_frame.theme_type_variation = StationTheme.PAIR_FRAME
	_frame.position = Vector2.ZERO
	_frame.size = Vector2(pixels)
	add_child(_frame)


## Lays a pair's panel out in `pixels` of its own (its Controls' coordinates)
## and draws it at RENDER_SCALE times as many, the text oversampled to match.
static func sharpen(panel: SubViewport, pixels: Vector2i) -> void:
	panel.size_2d_override = pixels
	panel.size_2d_override_stretch = true
	panel.size = Vector2i((Vector2(pixels) * RENDER_SCALE).round())


## The dark behind a pair's panel, under everything on it, so its frame's
## rounded corners show the screen's ground, not the viewport's clear colour.
static func backdrop(panel: SubViewport) -> void:
	var ground := ColorRect.new()
	ground.color = StationTheme.SCREEN_COLOUR
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(ground)
	panel.move_child(ground, 0)


## A viewport's size in its own pixels, where its Controls are laid out: as
## sharpen() set it, else its size.
static func layout_size(panel: SubViewport) -> Vector2:
	return Vector2(panel.size_2d_override if panel.size_2d_override != Vector2i.ZERO else panel.size)


## Puts the panel's instrument on it, filling it inside its frame: any
## Control, laid out by its own size. Replaces what was there.
func set_instrument(instrument: Control) -> void:
	if _instrument:
		_frame.remove_child(_instrument)
		_instrument.queue_free()
	_instrument = instrument
	instrument.theme = StationTheme.pair_theme()
	_frame.add_child(instrument)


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
