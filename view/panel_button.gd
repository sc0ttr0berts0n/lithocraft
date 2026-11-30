## A control on a Station's panels (#184): clicked from the Arm with the
## centre dot, it does what its key does, and it shows that key, so the keys
## stay as shortcuts and the panel is the key list. Shared by every Station's
## pair of panels.
##
## Its `command` says what a click does: {action, index}, one of the key
## map's actions and which of its keys (the Habitat runs `_key_<action>(index)`,
## as the key would), or {select_channel}, the Shift dial's lane picked
## outright (a lane of the Reactor's). Framed, it is drawn as the panel
## prototypes draw a button (#218): a dark face with a faint edge, its words
## in white, then its key small and dim in a key's box; while `lit` its edge
## and words take the colour of what lights it (cyan: what it picks is the one
## selected; amber: it is wanted now), never filled, so a control stays quieter
## than the instruments; dim while not `enabled` (it would do nothing now; a
## click is ignored). One `in_group` is drawn inside a group's box
## (draw_group()), parted from the one before it by a rule. Unframed it draws
## nothing, a place on the panel to click (a lane). One for an arrow key
## (for_arrow(), #194) draws the arrow as its face, which is its key.
##
## It names itself as a reading (readings()), so the centre dot finds it and
## a click lands on it (GimballedStation.button_at()). Its colours are
## StationTheme's.
class_name PanelButton
extends Control

## Its margins beside its words, the gap between its words and its key, and
## its key's margins inside the key's box, in the panel's pixels.
const _PAD_PX := 10.0
const _KEY_GAP_PX := 5.0
const _KEY_PAD_PX := 3.0
## Its height: its words' line and the prototypes' 7 px above and below.
const HEIGHT_PX := 31.0
## How much a disabled control shows: the prototypes' 0.4.
const _DISABLED := 0.4
## An arrow's button: its width, and the arrow's length and head.
const _ARROW_BOX_PX := 30.0
const _ARROW_PX := 9.0
const _ARROW_HEAD_PX := 3.5

var command := {}
var framed := true
## Drawn inside a group's box (draw_group()), with a rule on its left.
var in_group := false
var enabled := true
var lit := false
## What lights it while `lit`: StationTheme.SELECTED or CAUTION.
var lit_meaning := StationTheme.SELECTED
## Its name as a reading.
var reading_name := &""
## The arrow it draws as its face, pointing this way on the panel (y down),
## its key an arrow key; Vector2.ZERO (the default) for words and a key.
var arrow := Vector2.ZERO

var _words := Label.new()
var _key := Label.new()
## Its key as the key map names it ("[C]"); shown without the brackets, in
## a key's box instead.
var _key_name := ""


## A framed button saying `words`, doing what key `index` of `action` does,
## and showing that key; its reading's name is the action's (with the index
## for a pair of keys).
static func for_key(words: String, action: StringName, index := 0, font_size := StationTheme.PANEL_FONT_SIZE) -> PanelButton:
	var button := PanelButton.new()
	button.command = {action = action, index = index}
	var keys: Array = KeyMap.binding(action).get("keys", [])
	button.reading_name = StringName("%s_%d" % [action, index]) if keys.size() > 1 else action
	button.set_words(words, KeyMap.label(action, index) if keys.size() > 1 else KeyMap.label(action))
	button.set_font_size(font_size)
	return button


## A framed button whose face is an arrow pointing `direction` (on the panel,
## y down), doing what key `index` of `action` does: for an arrow key, whose
## arrow is its key, as the prototypes draw FREQ ← → and AMP ↓ ↑ (#194).
static func for_arrow(direction: Vector2, action: StringName, index := 0) -> PanelButton:
	var button := for_key("", action, index)
	button.arrow = direction.normalized()
	button._place()
	return button


## An unframed place on a panel that picks a lane of the Shift dial.
static func for_channel(channel: StringName) -> PanelButton:
	var button := PanelButton.new()
	button.command = {select_channel = channel}
	button.framed = false
	button.reading_name = StringName("pick_%s" % channel)
	return button


## A group's box on `canvas` round `rect` (a name, then its controls, each
## `in_group`), as the prototypes draw FREQ and AMP: one edge round them all.
static func draw_group(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.BUTTON_COLOUR, 0.0),
			StationTheme.BUTTON_EDGE_COLOUR), rect)


## A group's name, as the prototypes write it inside the group's box: small,
## dim and tracked.
static func group_name(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	StationTheme.dress(label, StationTheme.LEGEND, StationTheme.PANEL_FONT_TINY, false, StationTheme.TRACKING)
	return label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for label: Label in [_words, _key]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
	StationTheme.dress(_words, StationTheme.NOW, StationTheme.PANEL_FONT_SIZE, false, StationTheme.TRACKING)
	StationTheme.dress(_key, StationTheme.LEGEND, StationTheme.PANEL_FONT_TINY)


func set_words(words: String, key: String) -> void:
	_words.text = words
	_key_name = key
	_key.text = key.trim_prefix("[").trim_suffix("]")
	_place()


## Its words' size; its key stays the prototypes' small size beneath them.
func set_font_size(font_size: int) -> void:
	_words.add_theme_font_size_override(&"font_size", font_size)
	_key.add_theme_font_size_override(&"font_size", mini(font_size, StationTheme.PANEL_FONT_TINY))
	_place()


## Its words and its key as shown.
func words() -> String:
	return _words.text


func key_text() -> String:
	return _key_name


## Lit (its edge and words in `meaning`'s colour: cyan, what it picks is
## selected; amber, it is wanted now) and enabled (else dim, and a click
## does nothing); redrawn only when any changes.
func set_state(is_enabled: bool, is_lit: bool, meaning := StationTheme.SELECTED) -> void:
	if is_enabled == enabled and is_lit == lit and meaning == lit_meaning:
		return
	enabled = is_enabled
	lit = is_lit
	lit_meaning = meaning
	_words.theme_type_variation = StationTheme.variation(lit_meaning if lit else StationTheme.NOW)
	modulate.a = 1.0 if enabled else _DISABLED
	queue_redraw()


## The least size that shows its words and its key whole.
func _get_minimum_size() -> Vector2:
	if not framed:
		return Vector2.ZERO
	if arrow != Vector2.ZERO:
		return Vector2(_ARROW_BOX_PX, HEIGHT_PX)
	var words_size := _words.get_minimum_size()
	var key_size := _key.get_minimum_size()
	return Vector2(2.0 * _PAD_PX + words_size.x + _KEY_GAP_PX + key_size.x + 2.0 * _KEY_PAD_PX,
			maxf(HEIGHT_PX, words_size.y + 4.0))


## What the crew can point at: the whole button.
func readings() -> Dictionary:
	return {reading_name: Rect2(Vector2.ZERO, size)}


## Its labels, for checks that walk the panel's writing.
func labels() -> Array[Label]:
	var all: Array[Label] = [_words, _key]
	return all


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place()


func _place() -> void:
	_words.visible = framed and arrow == Vector2.ZERO
	_key.visible = _words.visible
	if not _words.visible:
		update_minimum_size()
		queue_redraw()
		return
	var words_size := _words.get_minimum_size()
	var key_size := _key.get_minimum_size()
	var whole := words_size.x + _KEY_GAP_PX + key_size.x + 2.0 * _KEY_PAD_PX
	var from := maxf(_PAD_PX, (size.x - whole) / 2.0)
	_words.position = Vector2(from, (size.y - words_size.y) / 2.0)
	_key.position = Vector2(from + words_size.x + _KEY_GAP_PX + _KEY_PAD_PX, (size.y - key_size.y) / 2.0)
	update_minimum_size()
	queue_redraw()


func _draw() -> void:
	if not framed:
		return
	var box := Rect2(Vector2.ZERO, size)
	var edge := StationTheme.colour(lit_meaning) if lit else StationTheme.BUTTON_EDGE_COLOUR
	if in_group:
		draw_line(Vector2(0.5, 0.0), Vector2(0.5, size.y), StationTheme.BUTTON_EDGE_COLOUR, 1.0)
	else:
		# Its shadow under it, its face, a lit edge along its top.
		draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.SCREEN_COLOUR, 0.6),
				StationTheme.faded(StationTheme.SCREEN_COLOUR, 0.0), 0), Rect2(box.position + Vector2(0.0, 2.0), box.size))
		draw_style_box(StationTheme.panel_box(StationTheme.BUTTON_COLOUR, edge), box)
		draw_line(Vector2(4.0, 1.5), Vector2(size.x - 4.0, 1.5), StationTheme.BUTTON_TOP_COLOUR, 1.0)
	if arrow != Vector2.ZERO:
		_draw_arrow(StationTheme.colour(lit_meaning) if lit else StationTheme.NOW_COLOUR)
		return
	# The key in a key's box.
	var key := Rect2(_key.position, _key.get_minimum_size()).grow_individual(_KEY_PAD_PX, -1.0, _KEY_PAD_PX, -1.0)
	draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.BUTTON_COLOUR, 0.0),
			StationTheme.RULE_COLOUR, 1, 2), key)


## Its arrow, centred: a shaft and an open head, in the words' colour.
func _draw_arrow(colour: Color) -> void:
	var middle := size / 2.0
	var tip := middle + arrow * _ARROW_PX / 2.0
	var tail := middle - arrow * _ARROW_PX / 2.0
	var across := Vector2(-arrow.y, arrow.x) * _ARROW_HEAD_PX
	draw_line(tail, tip, colour, 1.5, true)
	draw_polyline(PackedVector2Array([tip - arrow * _ARROW_HEAD_PX + across, tip,
			tip - arrow * _ARROW_HEAD_PX - across]), colour, 1.5, true)
