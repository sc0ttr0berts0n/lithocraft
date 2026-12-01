## Navigation's one screen (#246, the pick in design 41): one 16:9 panel
## round one big scope, its controls docked round the scope's edges, as an
## airliner's navigation display is its instrument. In its screen's frame:
##
##   top     QUIET SHIP and GLIDE lamps; SPEED, DEPTH, NEXT BOUNDARY (metres
##           and time, "—" until listening or an echo has found it, amber
##           under 30 s, red under 5 s), NEXT PULSE, GLIDE ENDS.
##   left    the Beam (its width, WID · MID · NAR with the current lit;
##           AHEAD, PULSE, EVERY 15 m, the transducer's heat), the Sweep,
##           QUIET SHIP, the Glide plot (its length, - and +, its reach; it
##           never pends, so no EXEC).
##   middle  the plan (ScanDisplay's picture, its left pane), and beside it
##           the section, or the 3D view in its place.
##   under the section  the HEADING and PITCH dials (CourseDial), COURSE TO
##           TARGET and EXEC (lit only while a Course is pending).
##   bottom  the zoom (- and +), ARC / ROSE, 3D VIEW; the Target picked
##           (‹ ›), its range and how far it lies off the heading.
##
## The scope's own clicks (the Beam's cone dragged, a Target picked, the 3D
## view orbited) and the dials' are NavigationStation's, through the places
## named here. It reads only the simulation and the view state handed in,
## and keeps nothing else but its pace. Its writing is Labels under the
## pair's Theme; its colours are StationTheme's.
class_name NavigationScreen
extends Control

## The scope's pictures a click lands on (the plan, the section) or drags
## (the 3D view), by reading name.
const PICTURES: Array[StringName] = [&"scope_plan", &"scope_section", &"scope_3d"]
## The dials as places the centre dot finds: HEADING, PITCH.
const DIALS: Array[StringName] = [&"dial_heading", &"dial_pitch"]
## The top row's figures, in order.
const READOUTS: Array[String] = ["SPEED", "DEPTH", "NEXT BOUNDARY", "NEXT PULSE", "GLIDE ENDS"]
## What a figure reads while it has nothing to say.
const NONE := "—"
## The Beam's widths as its one control writes them, widest first
## (DiveSimulation.BEAM_WIDTHS).
const WIDTH_WORDS: Array[String] = ["WID", "MID", "NAR"]

## The layout, in the screen's pixels: the top row, the left column, the
## gap between parts, the bottom row, the dials' row under the section.
const _TOP_PX := 46.0
const _LEFT_PX := 132.0
const _GAP_PX := 12.0
const _BOTTOM_PX := 40.0
const _DIALS_PX := 118.0
const _DIAL_PX := 78.0
const _READOUT_PX := 150.0
const _ROW_PX := 40.0
const _GROUP_PX := 18.0

var sim: DiveSimulation
## The point cloud, whose picture is the scope.
var scan: ScanDisplay
## The view state, as NavigationStation hands it.
var target: TargetRegion
var three_d := false

var _plan := TextureRect.new()
var _section := TextureRect.new()
var _heading := CourseDial.new()
var _pitch := CourseDial.new()
## The places to click on the scope's pictures, and over the dials.
var _on_plan := PanelButton.new()
var _on_section := PanelButton.new()
var _on_3d := PanelButton.new()
var _on_dials: Array[PanelButton] = [PanelButton.new(), PanelButton.new()]
## The controls, by name.
var _controls := {}
## The writing, by name: group names, readouts' legends and figures, lamps.
var _words := {}
## The current width written over the width control, lit.
var _width_lit := Label.new()
## Where the transducer's heat bar lies.
var _transducer := Rect2()
## Drawn every frame while the crew is at Navigation, a few times a second
## while not.
var _pace := ScreenPace.new()


# --- What it shows -------------------------------------------------------------

## Brings the writing up to the simulation and redraws: at its pace.
func refresh() -> void:
	if sim == null:
		return
	_write()
	_place()
	queue_redraw()
	_heading.queue_redraw()
	_pitch.queue_redraw()


## The figure under one of READOUTS, as written now.
func readout(name: String) -> String:
	return (_words[name] as Label).text


## The Beam's width as its control lights it: one of WIDTH_WORDS.
func width_lit() -> String:
	return _width_lit.text


## Where the centre dot is on the point cloud's own picture, its pixels,
## from where it is on a picture of the scope (`dot`: {reading, share}, as
## NavigationStation finds it), with the pane it is on: {at, pane}; {} off
## them.
func scan_point(dot: Dictionary) -> Dictionary:
	var reading: StringName = dot.get(&"reading", &"")
	var button: PanelButton = {&"scope_plan": _on_plan, &"scope_section": _on_section,
			&"scope_3d": _on_3d}.get(reading, null)
	if button == null or not button.is_visible_in_tree() or scan == null:
		return {}
	var pane := 0 if reading == &"scope_plan" else 1
	var rect: Rect2 = scan.panes_at[pane] if pane < scan.panes_at.size() else Rect2()
	return {at = dot.share * rect.size, pane = pane}


## Every word on the screen that is showing, its controls' among them.
func texts() -> PackedStringArray:
	var words := PackedStringArray()
	for label in labels():
		if label.is_visible_in_tree() and not label.text.is_empty():
			words.append(label.text)
	return words


func labels() -> Array[Label]:
	var all: Array[Label] = [_width_lit]
	for label: Label in _words.values():
		all.append(label)
	for button in buttons():
		all.append_array(button.labels())
	return all


## Every control of the screen, showing or not.
func buttons() -> Array[PanelButton]:
	var all: Array[PanelButton] = [_on_plan, _on_section, _on_3d]
	all.append_array(_on_dials)
	for button: PanelButton in _controls.values():
		all.append(button)
	return all


## One of the controls by name (_init()), for tests.
func control(name: StringName) -> PanelButton:
	return _controls.get(name, null)


func dials() -> Array[CourseDial]:
	var both: Array[CourseDial] = [_heading, _pitch]
	return both


## A dial's size on the screen, its pixels, by its place's name (DIALS):
## what a drag over it is measured in.
func dial_px(dial: StringName) -> Vector2:
	return _on_dials[DIALS.find(dial)].size


## A figure of metres as the screen writes it: "38 m", "1.7 km".
static func metres_words(metres: float) -> String:
	return "%d m" % roundi(metres) if metres < 1000.0 else "%.1f km" % (metres / 1000.0)


## A time to go as the screen writes it: "0:23", "12:05".
static func time_words(seconds: float) -> String:
	var whole := maxi(ceili(seconds), 0)
	return "%d:%02d" % [whole / 60, whole % 60]


## Metres and the time to cover them at `speed`, or NONE: "38 m  0:23".
static func distance_words(metres: float, speed: float) -> String:
	if not is_finite(metres):
		return NONE
	if speed <= 0.01:
		return metres_words(metres)
	return "%s  %s" % [metres_words(metres), time_words(metres / speed)]


# --- Inside -------------------------------------------------------------------

func _init() -> void:
	clip_contents = true
	for picture: TextureRect in [_plan, _section]:
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_SCALE
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.texture = AtlasTexture.new()
		add_child(picture)
	_heading.kind = CourseDial.HEADING
	_pitch.kind = CourseDial.PITCH
	add_child(_heading)
	add_child(_pitch)
	for each: Array in [[&"scope_plan", _on_plan, &"scope_click", 0], [&"scope_section", _on_section, &"scope_click", 1],
			[&"scope_3d", _on_3d, &"scope_orbit", 0]]:
		var button: PanelButton = each[1]
		button.framed = false
		button.reading_name = each[0]
		button.command = {action = each[2], index = each[3]}
		add_child(button)
	for i in DIALS.size():
		var button := _on_dials[i]
		button.framed = false
		button.reading_name = DIALS[i]
		button.command = {action = &"dial_drag", index = i}
		add_child(button)
	var small := StationTheme.PANEL_FONT_SMALL
	# name, words, action, index
	for each: Array in [
			[&"width", "WID · MID · NAR", &"beam_width", 0], [&"ahead", "AHEAD", &"beam_aim_ahead", 0],
			[&"pulse", "PULSE", &"pulse", 0], [&"every", "EVERY", &"beam_pulsing", 0],
			[&"sweep", "SWEEP", &"sweep", 0], [&"quiet_ship", "QUIET SHIP", &"quiet_ship", 0],
			[&"shorter", "−", &"plot_glide_step", 0], [&"plotted", "", &"plot_glide_all", 0],
			[&"longer", "+", &"plot_glide_step", 1],
			[&"zoom_out", "−", &"scope_zoom", 0], [&"zoom_in", "+", &"scope_zoom", 1],
			[&"arc", "ARC", &"scope_arc", 0], [&"three_d", "3D VIEW", &"scope_3d", 0],
			[&"previous_target", "‹", &"next_target", 1], [&"next_target", "›", &"next_target", 0],
			[&"course_to_target", "COURSE TO TARGET", &"course_to_target", 0], [&"exec", "EXEC", &"exec_navigation", 0],
			[&"heading_down", "", &"plot_heading_step", 0], [&"heading_up", "", &"plot_heading_step", 1],
			[&"pitch_down", "", &"plot_pitch_step", 0], [&"pitch_up", "", &"plot_pitch_step", 1]]:
		var button := _button(each[1], each[2], each[3], small)
		add_child(button)
		_controls[each[0]] = button
	for each: Array in [[&"heading_left", Vector2.LEFT, &"plot_heading_fine", 0],
			[&"heading_right", Vector2.RIGHT, &"plot_heading_fine", 1],
			[&"pitch_climb", Vector2.UP, &"plot_pitch_fine", 0], [&"pitch_dive", Vector2.DOWN, &"plot_pitch_fine", 1]]:
		var button := PanelButton.for_arrow(each[1], each[2], each[3])
		add_child(button)
		_controls[each[0]] = button
	for name: String in ["BEAM", "TRANSDUCER", "PROSPECT", "GLIDE PLOT", "REACH", "HEADING", "PITCH",
			"TARGET", "RANGE", "OFF HEADING"]:
		var label := PanelButton.group_name(name)
		add_child(label)
		_words["legend " + name] = label
	for name in READOUTS:
		var legend := PanelButton.group_name(name)
		add_child(legend)
		_words["legend " + name] = legend
		_own(name, StationTheme.PANEL_FONT_SIZE + 3)
	for name: String in ["reach", "span", "target", "range", "off heading"]:
		_own(name, StationTheme.PANEL_FONT_SIZE)
	for name: String in ["QUIET SHIP", "GLIDE"]:
		_own("lamp " + name, StationTheme.PANEL_FONT_TAG)
		(_words["lamp " + name] as Label).text = name
	_width_lit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	StationTheme.dress(_width_lit, StationTheme.SELECTED, small, false, StationTheme.TRACKING)
	add_child(_width_lit)


## A framed control doing what key `index` of `action` does, showing that
## key, or no key where the action has none at `index` (the keyless ‹, or a
## key the key map has yet to give).
static func _button(words: String, action: StringName, index: int, font_size: int) -> PanelButton:
	var keys: Array = KeyMap.binding(action).get("keys", [])
	if index < keys.size():
		return PanelButton.for_key(words, action, index, font_size)
	var button := PanelButton.new()
	button.command = {action = action, index = index}
	button.reading_name = StringName("%s_%d" % [action, index])
	button.set_words(words, "")
	button.set_font_size(font_size)
	return button


func _own(name: String, font_size: int) -> void:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	StationTheme.dress(label, StationTheme.NOW, font_size)
	_words[name] = label


func _mean(name: String, meaning: StringName) -> void:
	(_words[name] as Label).theme_type_variation = StationTheme.variation(meaning)


func _process(delta: float) -> void:
	if _pace.due_at(delta, sim, DiveSimulation.STATION_NAVIGATION):
		refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_pace.hurry()


func _write() -> void:
	_heading.sim = sim
	_pitch.sim = sim
	var speed := sim.speed()
	_figure("SPEED", "%.1f m/s" % speed)
	_figure("DEPTH", metres_words(sim.depth()))
	var ahead := sim.boundary_ahead_m()
	_figure("NEXT BOUNDARY", distance_words(ahead, speed))
	_mean("NEXT BOUNDARY", ScanDisplay.boundary_meaning(sim.boundary_countdown()) if is_finite(ahead)
			else StationTheme.LEGEND)
	_figure("NEXT PULSE", distance_words(sim.beam_next_pulse_in(), speed))
	_figure("GLIDE ENDS", distance_words(sim.glide_range_left(), speed) if sim.gliding() else NONE)
	_mean("lamp QUIET SHIP", StationTheme.PLANNED if sim.quiet_ship() else StationTheme.LEGEND)
	_mean("lamp GLIDE", StationTheme.ENGAGED if sim.gliding() else StationTheme.LEGEND)
	var widths := DiveSimulation.BEAM_WIDTHS
	_width_lit.text = WIDTH_WORDS[clampi(widths.find(sim.beam_width()), 0, WIDTH_WORDS.size() - 1)]
	_controls[&"ahead"].set_state(sim.beam_aim() != Vector2.ZERO, false)
	_controls[&"pulse"].set_state(not sim.transducer_locked(), false)
	_relabel(&"every", "EVERY %d m" % roundi(sim.beam_pulse_every()))
	_controls[&"every"].set_state(true, sim.beam_pulsing(), StationTheme.ENGAGED)
	_relabel(&"sweep", "SWEEP %d%%" % floori(sim.sweep_progress() * 100.0) if sim.sweep_running() else "SWEEP")
	_controls[&"sweep"].set_state(true, sim.sweep_running(), StationTheme.ENGAGED)
	_controls[&"quiet_ship"].set_state(true, sim.quiet_ship(), StationTheme.PLANNED)
	_relabel(&"plotted", metres_words(sim.glide_plotted()) if sim.glide_plotted() > 0.0 else NONE)
	_controls[&"plotted"].set_state(not sim.gliding(), sim.glide_plotted() > 0.0, StationTheme.SELECTED)
	_controls[&"shorter"].set_state(not sim.gliding() and sim.glide_plotted() > 0.0, false)
	_controls[&"longer"].set_state(not sim.gliding() and sim.glide_reach() > sim.glide_plotted(), false)
	(_words["reach"] as Label).text = metres_words(sim.glide_reach())
	var span := scan.span_m if scan else ScanDisplay.ZOOM_STEPS_M[1]
	(_words["span"] as Label).text = ScanDisplay.span_words(span)
	_controls[&"zoom_out"].set_state(span < ScanDisplay.ZOOM_STEPS_M[-1], false)
	_controls[&"zoom_in"].set_state(span > ScanDisplay.ZOOM_STEPS_M[0], false)
	_relabel(&"arc", "ARC" if scan == null or scan.arc else "ROSE")
	_controls[&"three_d"].set_state(true, three_d, StationTheme.ENGAGED)
	var many := sim.target_regions().size() > 1
	_controls[&"previous_target"].set_state(many, false)
	_controls[&"next_target"].set_state(many, false)
	_controls[&"course_to_target"].set_state(target != null, true)
	_controls[&"exec"].set_state(sim.has_pending(), sim.has_pending(), StationTheme.CAUTION)
	(_words["target"] as Label).text = target.label if target else NONE
	if target:
		var off := target.centre - sim.head_position()
		(_words["range"] as Label).text = metres_words(off.length())
		(_words["off heading"] as Label).text = "%d°" % roundi(rad_to_deg(sim.heading().angle_to(off)))
	else:
		(_words["range"] as Label).text = NONE
		(_words["off heading"] as Label).text = NONE
	var on_scope := not three_d
	_on_plan.visible = true
	_on_section.visible = on_scope
	_on_3d.visible = three_d
	_show_scope()


func _figure(name: String, text: String) -> void:
	(_words[name] as Label).text = text


func _relabel(name: StringName, words: String) -> void:
	var button: PanelButton = _controls[name]
	if button.words() != words:
		button.set_words(words, button.key_text())


## The scope's two pictures: the point cloud's plan pane and its section
## (or 3D) pane, each its region of the cloud's viewport.
func _show_scope() -> void:
	if scan == null:
		return
	var texture := scan.get_texture()
	for i in 2:
		var picture: TextureRect = [_plan, _section][i]
		var atlas: AtlasTexture = picture.texture
		if atlas.atlas != texture:
			atlas.atlas = texture
		if i < scan.panes_at.size():
			var region := Rect2(scan.panes_at[i].position * StationPanel.RENDER_SCALE,
					scan.panes_at[i].size * StationPanel.RENDER_SCALE)
			if atlas.region != region:
				atlas.region = region
				picture.queue_redraw()


func _place() -> void:
	var x := 0.0
	# The top row: the lamps at the left, the figures at the right.
	for name: String in ["QUIET SHIP", "GLIDE"]:
		var lamp: Label = _words["lamp " + name]
		lamp.position = Vector2(x + 6.0, 12.0)
		x += lamp.get_minimum_size().x + 24.0
	x = size.x - READOUTS.size() * _READOUT_PX
	for name in READOUTS:
		(_words["legend " + name] as Label).position = Vector2(x, 2.0)
		(_words[name] as Label).position = Vector2(x, 16.0)
		x += _READOUT_PX
	# The scope: the plan square, the section beside it, the dials under it.
	var top := _TOP_PX
	var scope_bottom := size.y - _BOTTOM_PX - _GAP_PX
	var plan_x := _LEFT_PX + _GAP_PX
	var side := minf(scope_bottom - top, (size.x - plan_x) * 0.55)
	var plan := Rect2(plan_x, top, side, scope_bottom - top)
	var section_x := plan.end.x + _GAP_PX
	var section := Rect2(section_x, top, size.x - section_x, scope_bottom - top - _DIALS_PX)
	# Before its first layout the scope has no area: the cloud is handed no
	# panes until it has (a pane of negative size errors where it is drawn).
	if scan and plan.size.x > 0.0 and plan.size.y > 0.0 and section.size.x > 0.0 and section.size.y > 0.0:
		var laid := Vector2i(roundi(plan.size.x + _GAP_PX + section.size.x), roundi(plan.size.y))
		scan.set_pixels(laid)
		var panes: Array[Rect2] = [Rect2(Vector2.ZERO, plan.size), Rect2(Vector2(plan.size.x + _GAP_PX, 0.0), section.size)]
		if scan.panes_at != panes:
			scan.panes_at = panes
	_plan.position = plan.position
	_plan.size = plan.size
	_section.position = section.position
	_section.size = section.size
	_on_plan.position = plan.position
	_on_plan.size = plan.size
	for button: PanelButton in [_on_section, _on_3d]:
		button.position = section.position
		button.size = section.size
	_place_left(top)
	_place_dials(Vector2(section_x, section.end.y + _GAP_PX))
	_place_bottom(scope_bottom + _GAP_PX, plan, section)


## The left column: the Beam, the Sweep, Quiet Ship, the Glide plot.
func _place_left(y: float) -> void:
	var wide := _LEFT_PX
	y = _legend("BEAM", y)
	y = _full(&"width", y, wide)
	var words: Label = _controls[&"width"].labels()[0]
	_width_lit.add_theme_font_override(&"font", words.get_theme_font(&"font"))
	var at := WIDTH_WORDS.find(_width_lit.text)
	var font := words.get_theme_font(&"font")
	var font_size := words.get_theme_font_size(&"font_size")
	var before := "WID · MID · NAR".substr(0, at * 6)
	_width_lit.position = _controls[&"width"].position + words.position \
			+ Vector2(font.get_string_size(before, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, 0.0)
	_width_lit.size = Vector2.ZERO
	for name: StringName in [&"ahead", &"pulse", &"every"]:
		y = _full(name, y, wide)
	y = _legend("TRANSDUCER", y + 4.0)
	_transducer = Rect2(0.0, y, wide, 5.0)
	y += 18.0
	y = _legend("PROSPECT", y)
	y = _full(&"sweep", y, wide)
	y = _full(&"quiet_ship", y + 6.0, wide)
	y = _legend("GLIDE PLOT", y + 6.0)
	var small := maxf(_controls[&"shorter"].get_minimum_size().x, _controls[&"longer"].get_minimum_size().x)
	_controls[&"shorter"].position = Vector2(0.0, y)
	_controls[&"shorter"].size = Vector2(small, PanelButton.HEIGHT_PX)
	_controls[&"plotted"].position = Vector2(small + 4.0, y)
	_controls[&"plotted"].size = Vector2(wide - 2.0 * small - 8.0, PanelButton.HEIGHT_PX)
	_controls[&"longer"].position = Vector2(wide - small, y)
	_controls[&"longer"].size = Vector2(small, PanelButton.HEIGHT_PX)
	y += PanelButton.HEIGHT_PX + 6.0
	(_words["legend REACH"] as Label).position = Vector2(0.0, y)
	var reach: Label = _words["reach"]
	reach.position = Vector2(wide - reach.get_minimum_size().x, y - 2.0)


func _legend(name: String, y: float) -> float:
	(_words["legend " + name] as Label).position = Vector2(0.0, y)
	return y + _GROUP_PX


func _full(name: StringName, y: float, wide: float) -> float:
	var button: PanelButton = _controls[name]
	button.position = Vector2(0.0, y)
	button.size = Vector2(wide, PanelButton.HEIGHT_PX)
	return y + PanelButton.HEIGHT_PX + 8.0


## Under the section: the two dials, each with its keys, then COURSE TO
## TARGET over EXEC.
func _place_dials(at: Vector2) -> void:
	var x := at.x
	for each: Array in [[_heading, "HEADING", [&"heading_down", &"heading_up", &"heading_left", &"heading_right"]],
			[_pitch, "PITCH", [&"pitch_down", &"pitch_up", &"pitch_climb", &"pitch_dive"]]]:
		var dial: CourseDial = each[0]
		dial.position = Vector2(x, at.y)
		dial.size = Vector2(_DIAL_PX * 1.6, _DIAL_PX)
		var place := _on_dials[0 if dial == _heading else 1]
		place.position = dial.position
		place.size = dial.size
		var legend: Label = _words["legend " + each[1]]
		legend.position = Vector2(x, at.y + _DIAL_PX + 4.0)
		var key_x := x + legend.get_minimum_size().x + 6.0
		for name: StringName in each[2]:
			var button: PanelButton = _controls[name]
			var wide := maxf(button.get_minimum_size().x, 22.0)
			button.position = Vector2(key_x, at.y + _DIAL_PX)
			button.size = Vector2(wide, 22.0)
			key_x += wide + 3.0
		x += maxf(_DIAL_PX * 1.6, key_x - x) + _GAP_PX
	var wide := size.x - x
	_controls[&"course_to_target"].position = Vector2(x, at.y + 6.0)
	_controls[&"course_to_target"].size = Vector2(wide, PanelButton.HEIGHT_PX + 6.0)
	_controls[&"exec"].position = Vector2(x, at.y + PanelButton.HEIGHT_PX + 18.0)
	_controls[&"exec"].size = Vector2(wide, PanelButton.HEIGHT_PX + 6.0)


## The bottom row: under the plan the zoom, ARC / ROSE and 3D VIEW; under
## the section the Target, its range and how far it lies off the heading.
func _place_bottom(y: float, plan: Rect2, section: Rect2) -> void:
	var x := plan.position.x
	for name: StringName in [&"zoom_out"]:
		x = _in_row(name, x, y)
	var span: Label = _words["span"]
	span.position = Vector2(x + 6.0, y + 7.0)
	x += 72.0
	for name: StringName in [&"zoom_in", &"arc", &"three_d"]:
		x = _in_row(name, x, y) + (12.0 if name == &"zoom_in" else 0.0)
	x = section.end.x - 220.0
	for name: String in ["RANGE", "OFF HEADING"]:
		(_words["legend " + name] as Label).position = Vector2(x, y)
		(_words[name.to_lower()] as Label).position = Vector2(x, y + 14.0)
		x += 110.0
	x = section.end.x - 220.0 - 190.0
	(_words["legend TARGET"] as Label).position = Vector2(x, y + 10.0)
	x += 54.0
	x = _in_row(&"previous_target", x, y)
	(_words["target"] as Label).position = Vector2(x + 4.0, y + 7.0)
	x += 26.0
	_in_row(&"next_target", x, y)


func _in_row(name: StringName, x: float, y: float) -> float:
	var button: PanelButton = _controls[name]
	var wide := maxf(button.get_minimum_size().x, 30.0)
	button.position = Vector2(x, y)
	button.size = Vector2(wide, PanelButton.HEIGHT_PX)
	return x + wide + 8.0


## The scope's frames, the transducer's heat as a bar with its mark, the
## lamps' boxes, and the width control's lit word's place.
func _draw() -> void:
	if sim == null:
		return
	for picture: TextureRect in [_plan, _section]:
		draw_rect(Rect2(picture.position, picture.size).grow(1.0), StationTheme.PANEL_EDGE_COLOUR, false, 1.0)
	for name: String in ["QUIET SHIP", "GLIDE"]:
		var lamp: Label = _words["lamp " + name]
		var lit := lamp.theme_type_variation != StationTheme.variation(StationTheme.LEGEND)
		var colour := lamp.get_theme_color(&"font_color") if lit else StationTheme.RULE_COLOUR
		draw_rect(Rect2(lamp.position - Vector2(6.0, 3.0), lamp.get_minimum_size() + Vector2(12.0, 6.0)), colour,
				false, 1.0)
	if _transducer.has_area():
		var bar := _transducer
		var meaning := StationTheme.CAUTION if sim.transducer_heat() > sim.transducer_mark() else StationTheme.SELECTED
		draw_rect(bar, StationTheme.GRID_STRONG_COLOUR)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(sim.transducer_heat(), 0.0, 1.0), bar.size.y)),
				StationTheme.colour(meaning))
		var mark := bar.position.x + bar.size.x * sim.transducer_mark()
		draw_line(Vector2(mark, bar.position.y - 2.0), Vector2(mark, bar.end.y + 2.0), StationTheme.CAUTION_COLOUR, 1.0)
