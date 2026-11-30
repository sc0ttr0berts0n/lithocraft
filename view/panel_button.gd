## A control on a Station's panels (#184): clicked from the Arm with the
## centre dot, it does what its key does, and it shows that key, so the keys
## stay as shortcuts and the panel is the key list. Shared by every Station's
## pair of panels.
##
## Its `command` says what a click does: {action, index}, one of the key
## map's actions and which of its keys (the Habitat runs `_key_<action>(index)`,
## as the key would), or {select_channel}, the Shift dial's lane picked
## outright (a lane of the Reactor's). Framed, it is drawn as a button: its
## words, then its key in the legend's grey; cyan and filled while `lit` (what
## it picks is the one selected), dim while not `enabled` (it would do
## nothing now; a click is ignored). Unframed it draws nothing, a place on
## the panel to click (a lane).
##
## It names itself as a reading (readings()), so the centre dot finds it and
## a click lands on it (GimballedStation.button_at()). Its colours are
## StationTheme's.
class_name PanelButton
extends Control

## The gap between its words and its key, and its margins, in pixels.
const _PAD_PX := 8.0
const _KEY_GAP_PX := 6.0

var command := {}
var framed := true
var enabled := true
var lit := false
## Its name as a reading.
var reading_name := &""

var _words := Label.new()
var _key := Label.new()


## A framed button saying `words`, doing what key `index` of `action` does,
## and showing that key; its reading's name is the action's (with the index
## for a pair of keys).
static func for_key(words: String, action: StringName, index := 0, font_size := StationTheme.FONT_SIZE_SMALL) -> PanelButton:
	var button := PanelButton.new()
	button.command = {action = action, index = index}
	var keys: Array = KeyMap.binding(action).get("keys", [])
	button.reading_name = StringName("%s_%d" % [action, index]) if keys.size() > 1 else action
	button.set_words(words, KeyMap.label(action, index) if keys.size() > 1 else KeyMap.label(action))
	button.set_font_size(font_size)
	return button


## An unframed place on a panel that picks a lane of the Shift dial.
static func for_channel(channel: StringName) -> PanelButton:
	var button := PanelButton.new()
	button.command = {select_channel = channel}
	button.framed = false
	button.reading_name = StringName("pick_%s" % channel)
	return button


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for label: Label in [_words, _key]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
	_words.theme_type_variation = StationTheme.variation(StationTheme.NOW)
	_key.theme_type_variation = StationTheme.variation(StationTheme.LEGEND)


func set_words(words: String, key: String) -> void:
	_words.text = words
	_key.text = key
	_place()


func set_font_size(font_size: int) -> void:
	for label: Label in [_words, _key]:
		label.add_theme_font_size_override(&"font_size", font_size)
	_place()


## Its words and its key as shown.
func words() -> String:
	return _words.text


func key_text() -> String:
	return _key.text


## Lit (cyan: what it picks is selected) and enabled (else dim, and a click
## does nothing); redrawn only when either changes.
func set_state(is_enabled: bool, is_lit: bool) -> void:
	if is_enabled == enabled and is_lit == lit:
		return
	enabled = is_enabled
	lit = is_lit
	_words.theme_type_variation = StationTheme.variation(
			StationTheme.SELECTED if lit else StationTheme.NOW if enabled else StationTheme.LEGEND)
	queue_redraw()


## The least size that shows its words and its key whole.
func _get_minimum_size() -> Vector2:
	if not framed:
		return Vector2.ZERO
	var words_size := _words.get_minimum_size()
	var key_size := _key.get_minimum_size()
	return Vector2(2.0 * _PAD_PX + words_size.x + _KEY_GAP_PX + key_size.x,
			maxf(words_size.y, key_size.y) + 4.0)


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
	_words.visible = framed
	_key.visible = framed
	if not framed:
		return
	var words_size := _words.get_minimum_size()
	var key_size := _key.get_minimum_size()
	var whole := words_size.x + _KEY_GAP_PX + key_size.x
	var from := maxf(_PAD_PX, (size.x - whole) / 2.0)
	_words.position = Vector2(from, (size.y - words_size.y) / 2.0)
	_key.position = Vector2(from + words_size.x + _KEY_GAP_PX, (size.y - key_size.y) / 2.0)
	update_minimum_size()


func _draw() -> void:
	if not framed:
		return
	var box := Rect2(Vector2.ZERO, size)
	if lit:
		draw_rect(box, StationTheme.faded(StationTheme.SELECTED_COLOUR, 0.18))
	var edge := StationTheme.SELECTED_COLOUR if lit else StationTheme.RULE_COLOUR if not enabled \
			else StationTheme.LEGEND_COLOUR
	draw_rect(box.grow(-1.0), edge, false, 2.0)
