## The settings menu over the dive (#230): Esc opens it wherever the crew
## are, and the dive pauses while it is open (the tree pauses, and the Habitat
## takes no step); Esc again or Resume closes it and the mouse looks again.
## One section per setting, each kept between runs by PlayerSettings: for now
## the mouse's sensitivity, applied to the look as the slider moves. Below
## them, back to the start menu. A menu, not a reading: drawn over the crew's
## view only while the dive is paused.
class_name SettingsMenu
extends PanelContainer

const TITLE_FONT_SIZE := 28
const HEADING_FONT_SIZE := 18
const FONT_SIZE := 17
const WIDTH := 560.0
## Size of the Esc key's prompt beside Resume, in pixels.
const KEY_PX := 28

## The crew member whose look the sensitivity turns. Set before _ready.
var crew: CrewMember
## The file the settings are kept in (PlayerSettings): a test keeps its own.
var settings_path := PlayerSettings.PATH
## Back to the start menu, the Habitat's to do; the menu closes first.
var leave := Callable()

var _slider: HSlider
var _shown: Label


func _ready() -> void:
	# Heard and clicked while the tree is paused, which is when it shows.
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size.x = WIDTH
	var backing := StyleBoxFlat.new()
	backing.bg_color = Color(0.03, 0.02, 0.02, 0.94)
	backing.set_content_margin_all(24)
	add_theme_stylebox_override(&"panel", backing)
	var list := VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 14)
	add_child(list)
	list.add_child(_words("Paused", TITLE_FONT_SIZE, Color("ffd0b0")))
	# One section per setting.
	list.add_child(_words("Mouse", HEADING_FONT_SIZE, Color("ffd0b0")))
	list.add_child(_sensitivity_row())
	list.add_child(HSeparator.new())
	list.add_child(_resume_row())
	var back := _button("Back to the start menu")
	back.pressed.connect(_back_to_start)
	list.add_child(back)


## Opens the menu over the dive: the dive pauses and the mouse is let go.
func open() -> void:
	if crew != null:
		_show_sensitivity(crew.sensitivity)
	visible = true
	_pause(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Closes the menu: the dive runs on and the mouse looks again.
func resume() -> void:
	visible = false
	_pause(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func is_open() -> bool:
	return visible


## Sets the mouse's sensitivity, as the slider does: kept (PlayerSettings)
## and given to the look at once.
func set_sensitivity(sensitivity: float) -> void:
	var kept := PlayerSettings.set_mouse_sensitivity(sensitivity, settings_path)
	if crew != null:
		crew.sensitivity = kept
	if _slider != null:
		_show_sensitivity(kept)


## While open the menu hears keys first, since the paused Habitat hears none:
## Esc closes it.
func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_ESCAPE or key.keycode == KEY_ESCAPE:
		resume()
		if is_inside_tree():
			get_viewport().set_input_as_handled()


## The mouse's sensitivity slider over PlayerSettings' whole range, kept in
## `path` as it starts. Its steps go by ratio (exp_edit), so each part of it
## changes the feel by as much, and the default sits near its middle.
## Clicked and dragged only: the arrow keys stay off it.
static func sensitivity_slider(path := PlayerSettings.PATH) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = PlayerSettings.SENSITIVITY_LEAST
	slider.max_value = PlayerSettings.SENSITIVITY_MOST
	slider.exp_edit = true
	slider.step = PlayerSettings.SENSITIVITY_STEP
	slider.value = PlayerSettings.mouse_sensitivity(path)
	slider.focus_mode = Control.FOCUS_NONE
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return slider


## The mouse's sensitivity as a row: its name, the slider and the value it is
## at, kept in `path` as the slider moves; `kept` hears each value kept. The
## start menu's row and this menu's are the one row.
static func sensitivity_row(font_size: int, path := PlayerSettings.PATH,
		kept := Callable()) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	var called := Label.new()
	called.text = "Mouse sensitivity"
	called.add_theme_font_size_override(&"font_size", font_size)
	row.add_child(called)
	var slider := sensitivity_slider(path)
	row.add_child(slider)
	var shown := Label.new()
	shown.text = sensitivity_words(slider.value)
	shown.add_theme_font_size_override(&"font_size", font_size)
	row.add_child(shown)
	slider.value_changed.connect(func(value: float) -> void:
		var held := PlayerSettings.set_mouse_sensitivity(value, path)
		shown.text = sensitivity_words(held)
		if kept.is_valid():
			kept.call(held))
	return row


## The sensitivity as the menus write it: "x1.00".
static func sensitivity_words(sensitivity: float) -> String:
	return "x%.2f" % sensitivity


func _sensitivity_row() -> HBoxContainer:
	var row := sensitivity_row(FONT_SIZE, settings_path, func(held: float) -> void:
		if crew != null:
			crew.sensitivity = held)
	_slider = row.get_child(1) as HSlider
	_shown = row.get_child(2) as Label
	return row


## Puts the slider and its value at this sensitivity, keeping nothing.
func _show_sensitivity(sensitivity: float) -> void:
	_slider.set_value_no_signal(sensitivity)
	_shown.text = sensitivity_words(sensitivity)


## Resume, with the Esc key's prompt beside it: the same as Esc.
func _resume_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	var resume_button := _button("Resume")
	resume_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resume_button.pressed.connect(resume)
	row.add_child(resume_button)
	var code: int = KeyMap.binding(&"settings_menu").keys[0]
	row.add_child(KeyPrompt.rect(code, Vector2.ONE * KEY_PX, FONT_SIZE))
	return row


func _back_to_start() -> void:
	visible = false
	_pause(false)
	if leave.is_valid():
		leave.call()


func _pause(paused: bool) -> void:
	if is_inside_tree():
		get_tree().paused = paused


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override(&"font_size", FONT_SIZE)
	return button


func _words(text: String, size: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", colour)
	return label
