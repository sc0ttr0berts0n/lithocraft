## Self-destruct as a guarded switch (#196), at the foot of Thermal's left
## panel (ThermalStrips), as the prototype draws it: a toggle under a striped
## cover, and beside it what the switch is doing and how to work it.
##
## The cover must be raised (a click on it, PanelButton `self_destruct_cover`)
## before the switch can be held: closed, it lies over the switch and takes
## the click, and the switch is dimmed. Raised, it stands open as a striped
## lip above the switch (a click there closes it again). The switch
## (`self_destruct`, its key K printed beside it) is held three seconds to
## start self-destruct, the hold counted in the simulation
## (self_destruct_hold()): a red ring round the toggle brightens and the
## toggle travels down as it fills. Running, the toggle stands red and
## thrown; a click on it, or K, cancels. K is the shortcut: it raises the
## cover itself and holds (ThermalStation).
##
## Whether the cover is up is the view's (ThermalStation.cover_open, handed
## in as `open`); everything else is read from the simulation. Its colours
## are StationTheme's.
class_name SelfDestructGuard
extends Control

## Its height, in the panel's pixels.
const HEIGHT_PX := 96.0
## The switch's place inside it: its padding, and the switch's size.
const _PAD_PX := 10.0
const _SWITCH := Vector2(64.0, 76.0)
## The stripes on the cover: their width.
const _STRIPE_PX := 8.0

var sim: DiveSimulation
## Whether the cover is raised (ThermalStation.cover_open).
var open := false

var _status := Label.new()
var _how := Label.new()
var _switch := PanelButton.for_key("SELF-DESTRUCT", &"self_destruct")
var _cover := PanelButton.new()


## What the switch is doing, as [words, meaning]: running and how to cancel,
## the hold filling, the cover up, or covered; or why it would do nothing
## (stranded with the store empty: nothing to dump into the hull).
func status() -> Array:
	if sim.self_destructing():
		return ["SELF-DESTRUCT RUNNING · flip the switch back or press %s to cancel" % KeyMap.label(&"self_destruct"),
				StationTheme.WARNING]
	if not sim.can_self_destruct():
		return ["SELF-DESTRUCT · %s" % ("store empty, nothing to dump into the hull"
				if sim.stranded() else "the dive is over"), StationTheme.LEGEND]
	var held := sim.self_destruct_hold()
	if held > 0.0:
		return ["HOLDING %.1f / %.0f s" % [held * sim.self_destruct_hold_length(), sim.self_destruct_hold_length()],
				StationTheme.WARNING]
	if open:
		return ["COVER UP · SELF-DESTRUCT", StationTheme.CAUTION]
	return ["SELF-DESTRUCT · covered", StationTheme.LEGEND]


## The cover's place to click: over the whole switch while closed, its lip
## above the switch while raised.
func cover_rect() -> Rect2:
	var at := _switch_rect()
	if open or (sim != null and sim.self_destructing()):
		return Rect2(at.position.x + 4.0, at.position.y - 4.0, at.size.x - 8.0, 12.0)
	return Rect2(at.position.x + 4.0, at.position.y - 4.0, at.size.x - 8.0, at.size.y + 4.0)


## The switch's base, where a click holds it.
func base_rect() -> Rect2:
	var at := _switch_rect()
	return Rect2(at.position.x + 8.0, at.position.y + 10.0, at.size.x - 16.0, at.size.y - 10.0)


func buttons() -> Array[PanelButton]:
	var all: Array[PanelButton] = [_switch, _cover]
	return all


func labels() -> Array[Label]:
	var all: Array[Label] = [_status, _how]
	return all


## Brings the words and the controls up to the simulation; the parent redraws.
func refresh() -> void:
	if sim == null:
		return
	var said := status()
	_status.text = said[0]
	_status.theme_type_variation = StationTheme.variation(said[1])
	var running := sim.self_destructing()
	_switch.set_state(running or (open and sim.can_self_destruct()), running, StationTheme.WARNING)
	# While it runs the cover stays up: the switch must be reachable to cancel.
	_cover.set_state(not running, false)
	_place()
	queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for label: Label in [_status, _how]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
	StationTheme.dress(_status, StationTheme.LEGEND, StationTheme.PANEL_FONT_SMALL, false, StationTheme.TRACKING)
	StationTheme.dress(_how, StationTheme.LEGEND, StationTheme.PANEL_FONT_SMALL)
	_status.clip_text = true
	_how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_switch.framed = false
	_cover.framed = false
	_cover.command = {action = &"self_destruct_cover", index = 0}
	_cover.reading_name = &"self_destruct_cover"
	# The cover after the switch: closed, it lies over it and takes the click.
	add_child(_switch)
	add_child(_cover)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place()


func _switch_rect() -> Rect2:
	return Rect2(Vector2(_PAD_PX, (size.y - _SWITCH.y) / 2.0 + 4.0), _SWITCH)


func _place() -> void:
	var held := sim.self_destruct_hold_length() if sim != null else 3.0
	_how.text = "raise the cover, then hold the switch %.0f seconds · shortcut: hold %s" % [held,
			KeyMap.label(&"self_destruct")]
	var x := _PAD_PX + _SWITCH.x + 12.0
	var wide := maxf(0.0, size.x - x - _PAD_PX)
	_status.position = Vector2(x, size.y / 2.0 - 22.0)
	_status.size = Vector2(wide, _status.get_minimum_size().y)
	_how.position = Vector2(x, size.y / 2.0 - 2.0)
	_how.size = Vector2(wide, 0.0)
	var base := base_rect()
	_switch.position = base.position
	_switch.size = base.size
	var cover := cover_rect()
	_cover.position = cover.position
	_cover.size = cover.size


func _draw() -> void:
	draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.PANEL_COLOUR, 0.0),
			StationTheme.GRID_STRONG_COLOUR, 1, 4), Rect2(Vector2.ZERO, size))
	if sim == null:
		return
	var base := base_rect()
	draw_style_box(StationTheme.panel_box(StationTheme.SCREEN_COLOUR, StationTheme.BUTTON_EDGE_COLOUR, 1, 4), base)
	var running := sim.self_destructing()
	var held := sim.self_destruct_hold()
	var toggle := Rect2(base.get_center() - Vector2(9.0, 20.0), Vector2(18.0, 40.0))
	toggle.position.y += 10.0 if running else held * 8.0
	if held > 0.0 and not running:
		draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.WARNING_COLOUR, 0.0),
				StationTheme.faded(StationTheme.WARNING_COLOUR, 0.3 + 0.7 * held), 2, 12), toggle.grow(6.0))
	draw_style_box(StationTheme.panel_box(StationTheme.WARNING_COLOUR if running else StationTheme.NOW_COLOUR,
			StationTheme.SCREEN_COLOUR, 1, 9), toggle)
	if not running:
		draw_rect(Rect2(toggle.position.x + 3.0, toggle.get_center().y, toggle.size.x - 6.0, toggle.size.y / 2.0 - 3.0),
				StationTheme.faded(StationTheme.LEGEND_COLOUR, 0.6))
	_draw_cover(cover_rect())


## The cover: red and dark stripes across, the whole switch while closed, a
## lip above it while raised.
func _draw_cover(at: Rect2) -> void:
	draw_rect(at, StationTheme.faded(StationTheme.WARNING_COLOUR, 0.92))
	var dark := StationTheme.faded(StationTheme.SCREEN_COLOUR, 0.9)
	var whole := PackedVector2Array([at.position, Vector2(at.end.x, at.position.y), at.end,
			Vector2(at.position.x, at.end.y)])
	var x := at.position.x - at.size.y
	while x < at.end.x:
		var band := PackedVector2Array([Vector2(x, at.end.y), Vector2(x + _STRIPE_PX, at.end.y),
				Vector2(x + _STRIPE_PX + at.size.y, at.position.y), Vector2(x + at.size.y, at.position.y)])
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(band, whole):
			draw_colored_polygon(piece, dark)
		x += 2.0 * _STRIPE_PX
