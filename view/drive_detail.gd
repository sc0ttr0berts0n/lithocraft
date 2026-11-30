## The Drive Station's right panel (#195): the close-up of the strip
## selected on the left panel (DriveGlance), whose pace it keeps
## (DriveGlance.refresh()), with that strip's controls; the close-up may use
## words where the glance does not.
##
##   COURSE    the nav compass large, and beside it the Course, where the
##             Head points, how far off and whether ahead, the roll, the
##             autopilot and what waits for EXEC; back to the Course, back
##             upright, EXEC and into the Cockpit.
##   SPEED     the speed as a figure, what holds it, and the throttle set;
##             under it the speed's history; the throttle's pair and the
##             autopilot.
##   STEERING  the steering effort set, and the autopilot's own limit; its
##             pair and back to the Course.
##   DEPTH     the depth and how fast it changes; under it the depth's
##             history, deeper lower.
##   GLIDE     the range left in a Glide, else the plot and the reach the
##             Head's heat allows, or why it cannot start; start it or drop
##             out.
##
## Under every close-up, the Drive's status lines (show_lines()): the Course
## as Navigation writes it, whether the Drive follows it, and the Glide.
##
## It reads only the simulation, the glance's selection and the histories
## DriveStation keeps (ReadingHistory), and keeps no state. Its writing is Labels under the pair's Theme; its colours are
## StationTheme's.
class_name DriveDetail
extends Control

## The most status lines it shows (show_lines()).
const LINES_MOST := 4
## The rows of the Course's close-up beside the compass.
const COURSE_ROWS := 6

## The layout, in the panel's pixels (the prototype's CSS pixels): the
## title's row, the gaps, the readout's rows (the figure, the caption), a
## bar's height, a key and value row, a status line, and the big compass.
const _TITLE_PX := 15.0
const _GAP_PX := 8.0
const _FIGURE_ROW_PX := 50.0
const _CAPTION_ROW_PX := 16.0
const _BAR_PX := 10.0
const _ROW_PX := 18.0
const _LINE_PX := 15.0
const _COMPASS_PX := 190.0
const _KEY_COLUMN_PX := 78.0
## The history plots' heights at their most (the prototype's), and the least
## worth drawing.
const _SPEED_PLOT_PX := 120.0
const _DEPTH_PLOT_PX := 140.0
const _PLOT_LEAST_PX := 40.0
## The speed plot's top is at least the glance's crawl scale; the depth
## plot spans at least this many metres, so a halt is not drawn as noise.
const DEPTH_SPAN_LEAST_M := 1.0

var sim: DiveSimulation
## The left panel, whose selection this one shows.
var glance: DriveGlance
## The speed and the depth over the last minutes (DriveStation's); none, no
## plot.
var speed_history: ReadingHistory
var depth_history: ReadingHistory

var _title := Label.new()
var _subtitle := Label.new()
var _figure := Label.new()
var _unit := Label.new()
var _caption := Label.new()
var _bar_legend := Label.new()
var _rows: Array[Label] = []
var _values: Array[Label] = []
var _lines: Array[Label] = []
var _back := PanelButton.for_key("BACK TO THE COURSE", &"end_override")
var _upright := PanelButton.for_key("UPRIGHT", &"hold_upright")
var _exec := PanelButton.for_key("EXEC", &"exec_drive")
var _cockpit := PanelButton.for_key("INTO THE COCKPIT", &"enter_cockpit")
var _throttle_name := PanelButton.group_name("THROTTLE")
var _throttle_down := PanelButton.for_key("−", &"power_step", 1)
var _throttle_up := PanelButton.for_key("+", &"power_step", 0)
var _effort_name := PanelButton.group_name("EFFORT")
var _effort_down := PanelButton.for_key("−", &"effort_step", 1)
var _effort_up := PanelButton.for_key("+", &"effort_step", 0)
var _autopilot := PanelButton.for_key("AUTOPILOT", &"autopilot_drive")
var _glide := PanelButton.for_key("START THE GLIDE", &"glide")
## The groups' boxes, as last placed.
var _groups: Array[Rect2] = []
## The history plot's box, as last placed; empty while none shows.
var _plot := Rect2()
var _plot_legend := Label.new()


## The words for what waits for EXEC: the pending Course and the pending
## Glide plot, or that nothing does.
static func pending_text(of: DiveSimulation) -> String:
	if not of.has_pending():
		return "nothing pending"
	var parts := PackedStringArray()
	if of.has_pending_course():
		parts.append("Course %03.0f  %+.0f deg" % [of.pending_course_heading(), of.pending_course_pitch()])
	if of.has_pending_glide():
		parts.append("Glide plot %d m" % roundi(of.pending_glide()))
	return " · ".join(parts)


## The strip shown: the one selected on the left panel.
func strip() -> StringName:
	return glance.selected if glance else DriveGlance.COURSE


## The Drive's status lines, under the close-up: each a String (white) or
## [text, meaning], as StationScreen.show_lines() takes them; at most
## LINES_MOST.
func show_lines(lines: Array) -> void:
	for i in _lines.size():
		var label := _lines[i]
		label.visible = i < lines.size()
		if not label.visible:
			continue
		var line: Variant = lines[i]
		label.text = line if line is String else str(line[0])
		_mean(label, StationTheme.NOW if line is String else line[1])


## Every word on the panel that is showing, its controls' among them.
func texts() -> PackedStringArray:
	var words := PackedStringArray()
	for label in labels():
		if label.is_visible_in_tree() and not label.text.is_empty():
			words.append(label.text)
	return words


func labels() -> Array[Label]:
	var all: Array[Label] = [_title, _subtitle, _figure, _unit, _caption, _bar_legend, _plot_legend, _throttle_name,
			_effort_name]
	all.append_array(_rows)
	all.append_array(_values)
	all.append_array(_lines)
	for button in buttons():
		all.append_array(button.labels())
	return all


## Every control on the panel, showing or not.
func buttons() -> Array[PanelButton]:
	var all: Array[PanelButton] = [_back, _upright, _exec, _cockpit, _throttle_down, _throttle_up,
			_effort_down, _effort_up, _autopilot, _glide]
	return all


## The controls the selected strip's close-up has, in the order they are laid
## out, groups (a name, then its pair) as arrays.
func controls() -> Array:
	match strip():
		DriveGlance.SPEED:
			return [[_throttle_name, _throttle_down, _throttle_up], _autopilot]
		DriveGlance.STEERING:
			return [[_effort_name, _effort_down, _effort_up], _back]
		DriveGlance.GLIDE:
			return [_glide]
		DriveGlance.DEPTH:
			return []
	return [_back, _upright, _exec, _cockpit]


## What the crew can point at on the panel, in its own pixels: the close-up.
func readings() -> Dictionary:
	return {StringName("%s_detail" % strip()): _close_up()}


## The close-up's history plot, in the panel's pixels; empty while none
## shows (only SPEED and DEPTH have one).
func plot() -> Rect2:
	return _plot


## The history the close-up plots, or null.
func plotted() -> ReadingHistory:
	match strip():
		DriveGlance.SPEED:
			return speed_history
		DriveGlance.DEPTH:
			return depth_history
	return null


## The values at the plot's foot and top: the speed from rest up to the
## fastest kept (at least the glance's crawl scale); the depth turned over,
## the shallowest kept at the top and the deepest at the foot, at least
## DEPTH_SPAN_LEAST_M apart.
func plot_range() -> Vector2:
	var history := plotted()
	if history == null:
		return Vector2.ZERO
	var span := history.span()
	if strip() == DriveGlance.SPEED:
		return Vector2(0.0, maxf(span.y, DriveGlance.SPEED_SCALE_MPS))
	var middle := (span.x + span.y) / 2.0
	var half := maxf(span.y - span.x, DEPTH_SPAN_LEAST_M) / 2.0
	return Vector2(middle + half, middle - half)


## The big compass, in the Course's close-up: its centre and radius.
func compass_circle() -> Dictionary:
	var box := _close_up()
	var across := minf(_COMPASS_PX, minf(box.size.x * 0.42, box.size.y))
	return {centre = Vector2(box.position.x + across / 2.0, box.get_center().y), radius = across / 2.0 - 2.0}


## Brings the writing up to the simulation and redraws: as the left panel
## refreshes.
func refresh() -> void:
	if sim == null:
		return
	_write()
	_place()
	queue_redraw()


# --- Inside -------------------------------------------------------------------

func _init() -> void:
	clip_contents = true
	_own(_title, StationTheme.PANEL_FONT_SMALL, true, StationTheme.TRACKING_WIDE)
	_own(_subtitle, StationTheme.PANEL_FONT_SMALL, false, StationTheme.TRACKING_WIDE)
	_own(_figure, StationTheme.PANEL_FONT_FIGURE)
	_own(_unit, StationTheme.PANEL_FONT_UNIT)
	_own(_caption, StationTheme.PANEL_FONT_SMALL)
	_own(_bar_legend, StationTheme.PANEL_FONT_TINY, false, StationTheme.TRACKING)
	_own(_plot_legend, StationTheme.PANEL_FONT_TINY, false, StationTheme.TRACKING)
	_caption.clip_text = true
	for i in COURSE_ROWS:
		var key := Label.new()
		_own(key, StationTheme.PANEL_FONT_TINY, false, StationTheme.TRACKING)
		_rows.append(key)
		var value := Label.new()
		_own(value, StationTheme.PANEL_FONT_SMALL)
		value.clip_text = true
		_values.append(value)
	for i in LINES_MOST:
		var line := Label.new()
		_own(line, StationTheme.PANEL_FONT_SMALL)
		line.clip_text = true
		line.visible = false
		_lines.append(line)
	add_child(_throttle_name)
	add_child(_effort_name)
	for button in buttons():
		add_child(button)
	for button: PanelButton in [_throttle_down, _throttle_up, _effort_down, _effort_up]:
		button.in_group = true


func _own(label: Label, font_size: int, strong := false, tracking := 0) -> void:
	add_child(label)
	StationTheme.dress(label, StationTheme.NOW, font_size, strong, tracking)


func _mean(label: Label, meaning: StringName) -> void:
	label.theme_type_variation = StationTheme.variation(meaning)


func _write() -> void:
	var shown := strip()
	_mean(_subtitle, StationTheme.LEGEND)
	_mean(_unit, StationTheme.LEGEND)
	_mean(_caption, StationTheme.LEGEND)
	_mean(_bar_legend, StationTheme.LEGEND)
	_mean(_figure, StationTheme.NOW)
	_unit.text = ""
	_bar_legend.text = ""
	for i in COURSE_ROWS:
		_rows[i].text = ""
		_values[i].text = ""
	match shown:
		DriveGlance.SPEED:
			_write_speed()
		DriveGlance.STEERING:
			_write_steering()
		DriveGlance.DEPTH:
			_write_depth()
		DriveGlance.GLIDE:
			_write_glide()
		_:
			_write_course()
	var engaged := sim.autopilot(DiveSimulation.STATION_DRIVE)
	_autopilot.set_state(true, engaged, StationTheme.ENGAGED)
	_exec.set_state(sim.has_pending(), sim.has_pending(), StationTheme.CAUTION)
	_back.set_state(sim.overriding(), false)
	_upright.set_state(not sim.held_upright(), false)
	_cockpit.set_state(true, true)
	_throttle_down.set_state(sim.power() > 0.0, false)
	_throttle_up.set_state(sim.power() < 1.0, false)
	_effort_down.set_state(sim.steering_effort() > 0.0, false)
	_effort_up.set_state(sim.steering_effort() < 1.0, false)
	var gliding := sim.glide_state() == DiveSimulation.GLIDE_GLIDING
	_glide.set_words("DROP OUT" if gliding else "START THE GLIDE", KeyMap.label(&"glide"))
	var ready := sim.glide_refusal().is_empty()
	_glide.set_state(gliding or ready, gliding or ready, StationTheme.CAUTION if gliding else StationTheme.SELECTED)
	var showing := {}
	for control: Variant in controls():
		for each: Control in (control if control is Array else [control]):
			showing[each] = true
	for control: Control in [_throttle_name, _effort_name] + buttons():
		control.visible = showing.has(control)


func _write_course() -> void:
	_title.text = "COURSE"
	_subtitle.text = "NAV COMPASS"
	_figure.text = ""
	var place := DriveGlance.course_place(sim)
	var off := DriveGlance.off_degrees(place)
	var deviation := CourseDeviation.of(sim)
	var engaged := sim.autopilot(DiveSimulation.STATION_DRIVE)
	var rows := [
		["COURSE", "pitch %+.0f° · heading %03.0f°" % [sim.course_pitch(), sim.course_heading()], StationTheme.SELECTED],
		["HEAD", "pitch %+.0f° · heading %03.0f°" % [sim.pitch(), sim.heading_degrees()], StationTheme.NOW],
		["OFF", "%d deg %s" % [roundi(off), "ahead" if place.z >= 0.0 else "BEHIND"],
				StationTheme.NOW if place.z >= 0.0 else StationTheme.CAUTION],
		["ROLL", DriveStation.roll_words(sim.roll()), StationTheme.NOW if sim.held_upright() else StationTheme.SELECTED],
		["AUTOPILOT", "ENGAGED · waits for EXEC" if engaged else "OFF · acts at once",
				StationTheme.ENGAGED if engaged else StationTheme.LEGEND],
		["PENDING", pending_text(sim), StationTheme.CAUTION if sim.has_pending() else StationTheme.LEGEND],
	]
	if not deviation.is_empty():
		rows[2][1] += " · nudged %s" % deviation
	for i in rows.size():
		_rows[i].text = rows[i][0]
		_mean(_rows[i], StationTheme.LEGEND)
		_values[i].text = rows[i][1]
		_mean(_values[i], rows[i][2])
	_caption.text = ""


func _write_speed() -> void:
	_title.text = "SPEED AND THROTTLE"
	_subtitle.text = "SET AND LEAVE"
	_figure.text = "%.1f" % sim.speed() if sim.gliding() else "%.2f" % sim.speed()
	_unit.text = "m/s"
	if sim.gliding():
		_caption.text = "in a Glide: the jet, not the throttle"
	elif sim.quiet_ship():
		_caption.text = "Quiet Ship: halted"
	else:
		_caption.text = "in the %s" % sim.medium().name
	_bar_legend.text = "THROTTLE %d%%  set" % roundi(sim.power() * 100.0)


func _write_steering() -> void:
	_title.text = "STEERING EFFORT"
	_subtitle.text = "HOW HARD IT TURNS"
	_figure.text = "%d" % roundi(sim.steering_effort() * 100.0)
	_unit.text = "%"
	_caption.text = "more effort turns sooner and makes more heat"
	if sim.autopilot(DiveSimulation.STATION_DRIVE):
		_caption.text = "the autopilot steers no harder than %d%%" % roundi(DriveSteering.autopilot_effort() * 100.0)
	_bar_legend.text = "EFFORT %d%%  set" % roundi(sim.steering_effort() * 100.0)


func _write_depth() -> void:
	_title.text = "DEPTH"
	_subtitle.text = "BELOW THE SURFACE"
	_figure.text = "%.1f" % sim.depth()
	_unit.text = "m"
	var sinking := sim.speed() * sin(deg_to_rad(sim.pitch())) * 60.0
	_caption.text = "%.1f m/min %s" % [absf(sinking), "down" if sinking >= 0.0 else "up"]


func _write_glide() -> void:
	_title.text = "THE GLIDE"
	_subtitle.text = "PLOTTED AT NAVIGATION"
	var gliding := sim.gliding()
	_figure.text = "%d" % roundi(sim.glide_range_left() if gliding else sim.glide_plotted())
	_unit.text = "m left" if gliding else "m plotted"
	if gliding:
		_caption.text = "GLIDING"
		_mean(_figure, StationTheme.ENGAGED)
	elif sim.glide_plotted() > 0.0 and sim.glide_refusal().is_empty():
		_caption.text = "reach %d m · ready" % roundi(sim.glide_reach())
	else:
		_caption.text = "reach %d m · %s" % [roundi(sim.glide_reach()),
				StationView.glide_refusal_words(sim.glide_refusal()) if not sim.glide_refusal().is_empty() else ""]
	if sim.has_pending_glide():
		_bar_legend.text = "PENDING %d m · EXEC to make it live" % roundi(sim.pending_glide())
		_mean(_bar_legend, StationTheme.CAUTION)


## The close-up's room: under the title, over the status lines and the
## controls.
func _close_up() -> Rect2:
	var top := _TITLE_PX + _GAP_PX
	return Rect2(0.0, top, size.x, _lines_top() - _GAP_PX - top)


## The status lines' top: over the controls' rows.
func _lines_top() -> float:
	var shown := 0
	for line in _lines:
		if line.visible:
			shown += 1
	return _controls_top() - _GAP_PX - _LINE_PX * shown


## The controls' rows, from the panel's foot up: as many as they need.
func _controls_top() -> float:
	return size.y - _control_rows().size() * (PanelButton.HEIGHT_PX + 6.0) + 6.0


## The controls split into rows that fit across the panel.
func _control_rows() -> Array:
	var rows: Array = []
	var row: Array = []
	var x := 0.0
	for control: Variant in controls():
		var wide := _width(control)
		if not row.is_empty() and x + wide > size.x:
			rows.append(row)
			row = []
			x = 0.0
		row.append(control)
		x += wide + 6.0
	if not row.is_empty():
		rows.append(row)
	return rows


func _width(control: Variant) -> float:
	if control is Array:
		var wide := 0.0
		for each: Control in control:
			wide += each.get_combined_minimum_size().x + (16.0 if each is Label else 0.0)
		return wide
	return (control as Control).get_combined_minimum_size().x


func _place() -> void:
	_title.position = Vector2.ZERO
	_subtitle.position = Vector2(size.x - _subtitle.get_minimum_size().x, 0.0)
	var box := _close_up()
	var on_course := strip() == DriveGlance.COURSE
	for label: Label in [_figure, _unit, _caption, _bar_legend]:
		label.visible = not on_course and not label.text.is_empty()
	for i in COURSE_ROWS:
		_rows[i].visible = on_course
		_values[i].visible = on_course
	if on_course:
		var circle := compass_circle()
		var x: float = circle.centre.x + circle.radius + 16.0
		var y := box.get_center().y - COURSE_ROWS * _ROW_PX / 2.0
		for i in COURSE_ROWS:
			_rows[i].position = Vector2(x, y + 2.0)
			_values[i].position = Vector2(x + _KEY_COLUMN_PX, y)
			_values[i].size = Vector2(size.x - x - _KEY_COLUMN_PX, _ROW_PX)
			y += _ROW_PX
	else:
		var y := box.position.y + 6.0
		_figure.position = Vector2(0.0, y)
		var baseline := _figure.position.y + _baseline(_figure)
		_unit.position = Vector2(_figure.get_minimum_size().x + 6.0, baseline - _baseline(_unit))
		_caption.position = Vector2(0.0, y + _FIGURE_ROW_PX)
		_caption.size = Vector2(size.x, _CAPTION_ROW_PX)
		_bar_legend.position = Vector2(0.0, _bar().end.y + 4.0)
	_place_plot(box)
	var line_y := _lines_top()
	for line in _lines:
		if not line.visible:
			continue
		line.position = Vector2(0.0, line_y)
		line.size = Vector2(size.x, _LINE_PX)
		line_y += _LINE_PX
	_place_controls()


## The controls in their rows along the foot, left to right, each as wide as
## its words and key need; a group's name, then its pair, inside one box.
func _place_controls() -> void:
	_groups = []
	var y := _controls_top()
	for row: Array in _control_rows():
		var x := 0.0
		for control: Variant in row:
			var from := x
			for each: Control in (control if control is Array else [control]):
				if each is Label:
					x += 8.0
					each.position = Vector2(x, y + (PanelButton.HEIGHT_PX - each.get_minimum_size().y) / 2.0)
					x += each.get_minimum_size().x + 8.0
					continue
				each.position = Vector2(x, y)
				each.size = Vector2(each.get_combined_minimum_size().x, PanelButton.HEIGHT_PX)
				x += each.size.x
			if control is Array:
				_groups.append(Rect2(from, y, x - from, PanelButton.HEIGHT_PX))
			x += 6.0
		y += PanelButton.HEIGHT_PX + 6.0


## The history plot under the bar and its legend, as tall as the
## prototype's or the room left; its legend (the span and how long it
## covers) over it. None on a close-up without one, or with too little room.
func _place_plot(box: Rect2) -> void:
	_plot = Rect2()
	var history := plotted()
	_plot_legend.visible = false
	if history == null:
		return
	var top := _bar().end.y + 4.0 + _bar_legend.get_minimum_size().y + _GAP_PX
	var legend := _plot_legend.get_minimum_size().y + 2.0
	var most := _SPEED_PLOT_PX if strip() == DriveGlance.SPEED else _DEPTH_PLOT_PX
	var tall := minf(most, box.end.y - top - legend)
	if tall < _PLOT_LEAST_PX:
		return
	var span := plot_range()
	_plot_legend.text = "LAST %d MIN · %s" % [roundi(ReadingHistory.LENGTH * ReadingHistory.SAMPLE_S / 60.0),
			("0 to %.1f m/s" % span.y) if strip() == DriveGlance.SPEED else ("%.0f m to %.0f m" % [span.y, span.x])]
	_plot_legend.visible = true
	_mean(_plot_legend, StationTheme.LEGEND)
	_plot_legend.position = Vector2(0.0, top)
	_plot = Rect2(0.0, top + legend, size.x, tall)


## The close-up's bar, under its figure and caption, for every strip but the
## Course's.
func _bar() -> Rect2:
	var box := _close_up()
	return Rect2(0.0, box.position.y + 6.0 + _FIGURE_ROW_PX + _CAPTION_ROW_PX + _GAP_PX, size.x, _BAR_PX)


## A Label's baseline under its top, in pixels.
func _baseline(label: Label) -> float:
	var font := label.get_theme_font(&"font")
	var font_size := label.get_theme_font_size(&"font_size")
	return font.get_ascent(font_size) + (label.get_minimum_size().y - font.get_height(font_size)) / 2.0


func _draw() -> void:
	if sim == null:
		return
	for group in _groups:
		PanelButton.draw_group(self, group)
	if _plot.has_area():
		var span := plot_range()
		plotted().draw(self, _plot, span.x, span.y, StationTheme.NOW_COLOUR)
	match strip():
		DriveGlance.COURSE:
			var circle := compass_circle()
			DriveGlance.draw_compass(self, circle.centre, circle.radius, DriveGlance.course_place(sim),
					DriveGlance.DOT_PX * 1.5)
		DriveGlance.SPEED:
			_draw_bar(DriveGlance.speed_share(sim.speed(), sim.gliding()),
					StationTheme.ENGAGED_COLOUR if sim.gliding() else StationTheme.NOW_COLOUR,
					NAN if sim.gliding() else sim.power())
		DriveGlance.STEERING:
			_draw_bar(sim.steering_effort(), StationTheme.SELECTED_COLOUR, NAN)
		DriveGlance.DEPTH:
			_draw_bar(DriveGlance.depth_share(sim.depth()), StationTheme.NOW_COLOUR, NAN)
		DriveGlance.GLIDE:
			var glide := DriveGlance.glide_bar(sim)
			_draw_bar(glide.share, StationTheme.ENGAGED_COLOUR if glide.gliding else StationTheme.SELECTED_COLOUR, NAN)
			if not is_nan(glide.reach):
				var bar := _bar()
				var at: float = bar.position.x + bar.size.x * glide.reach
				draw_rect(Rect2(at - 1.0, bar.position.y - 3.0, 2.0, bar.size.y + 6.0), StationTheme.CAUTION_COLOUR)


## The close-up's bar filled to `share` in `colour`, a cyan `mark` across it
## (a setting) unless NAN.
func _draw_bar(share: float, colour: Color, mark: float) -> void:
	var bar := _bar()
	draw_style_box(StationTheme.panel_box(StationTheme.GLASS_COLOUR, StationTheme.GRID_STRONG_COLOUR, 1, 3),
			bar.grow(1.0))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(share, 0.0, 1.0), bar.size.y)),
			StationTheme.faded(colour, 0.75))
	if not is_nan(mark):
		var at := bar.position.x + bar.size.x * clampf(mark, 0.0, 1.0)
		draw_rect(Rect2(at - 1.0, bar.position.y - 3.0, 2.0, bar.size.y + 6.0), StationTheme.SELECTED_COLOUR)
