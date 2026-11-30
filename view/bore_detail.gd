## The Bore Station's right panel (#199): the close-up of the strip selected
## on the left panel (BorePanel), with its controls, as the prototype's Ride
## along has it.
##
##   COLUMN     the whole Column (the overview, the zoomed stretch outlined)
##              over a zoomed stretch of it that rides along with the Arm's
##              lock (zoom_window()), each rock's name along its foot;
##              where the Arm is locked on, in words;
##              the click mode, MARK A or MARK B, in which a click on the
##              zoomed Column places that mark (one unframed control per
##              slice of it, mark_column_<i>); then the core sample plan,
##              NOT FITTED until coring is built.
##   ASSAY      the laser's element lines building on the spot, how sure the
##              reading is, how long until the feature reaches the Tail, the
##              strongest lines' shares so far.
##   CHAMBERS   NOT FITTED.
##
## Under every close-up: the Drive halt and the autopilot, whose keys the
## Bore Station keeps. The panel keeps no state but what BoreMarks holds; the
## left panel refreshes it.
class_name BoreDetail
extends Control

## How long a stretch of the Column the zoomed close-up shows, metres: about
## as much of the Column as the prototype's (12 of 32 m) shows of its.
const ZOOM_M := 5.0
## How many places along the zoomed Column a click can put a mark: a tenth
## of a metre each.
const MARK_SLICES := 50
## Under this many seconds to the Tail, the time left is a caution.
const TAIL_NEAR_S := 15.0
const ELEMENTS_SHOWN := 6

const _TITLE_PX := 18.0
const _GAP_PX := 8.0
const _OVERVIEW_PX := 40.0
const _ZOOM_PX := 150.0
const _CAPTION_PX := 30.0
const _NOT_FITTED_PX := 34.0
const _SPECTRUM_PX := 180.0
const _FIGURE_ROW_PX := 50.0
const _ELEMENT_ROW_PX := 19.0

var sim: DiveSimulation
var marks: BoreMarks
## As BorePanel.spot_behind_head.
var spot_behind_head: Callable

var _title := Label.new()
var _aside := Label.new()
var _caption := Label.new()
var _plan_title := Label.new()
var _plan_aside := Label.new()
var _not_fitted := Label.new()
var _figure := Label.new()
var _figure_legend := Label.new()
var _time := Label.new()
var _time_legend := Label.new()
var _elements: Array[Label] = []
var _value := Label.new()
var _click_name := PanelButton.group_name("CLICK")
var _mark_a := PanelButton.for_key("MARK A", &"mark", 0)
var _mark_b := PanelButton.for_key("MARK B", &"mark", 1)
var _halt := PanelButton.for_key("DRIVE HALT", &"drive_halt", 0)
var _autopilot := PanelButton.for_key("AUTOPILOT", &"autopilot_bore", 0)
var _slices: Array[PanelButton] = []
var _group := Rect2()


## The stretch the zoomed close-up shows, metres behind the Head (from, to):
## ZOOM_M about the spot, else mark A, else mark B, else the middle of the
## Column, kept on the Column inside the vessel.
static func zoom_window(sim: DiveSimulation, bore_marks: BoreMarks, spot: float) -> Vector2:
	var length := DiveSimulation.VESSEL_LENGTH_M
	var middle := length / 2.0
	if not is_nan(spot):
		middle = spot
	elif bore_marks and not is_nan(bore_marks.a):
		middle = BoreMarks.behind(sim, bore_marks.a)
	elif bore_marks and not is_nan(bore_marks.b):
		middle = BoreMarks.behind(sim, bore_marks.b)
	var beyond := BorePanel.OVERVIEW_BEYOND_M
	var from := clampf(middle - ZOOM_M / 2.0, -beyond, length + beyond - ZOOM_M)
	return Vector2(from, from + ZOOM_M)


## The words under the zoomed Column: where the Arm is locked on and how long
## until it reaches the Tail, or how to lock on; in a Glide, that there is
## no Column.
static func lock_text(sim: DiveSimulation, spot: float) -> String:
	if sim.gliding() or sim.column_absent(DiveSimulation.VESSEL_LENGTH_M / 2.0):
		return "No Column in the Bore: melted by the Glide"
	var feature := BorePanel.locked_feature(sim)
	var bracket := " · bracket %.1f m: a third of the Column inside" % BoreMarks.bracket_m()
	if feature == null:
		return "ARM NOT LOCKED ON · %s a feature in the Column from the Arm to lock on and ride along%s" % [
				KeyMap.label(&"click"), bracket]
	var assay := sim.assay()
	var tail := "halted, it stays" if assay == null or is_inf(assay.seconds_to_tail) \
			else "reaches the Tail in %s" % BorePanel.clock_text(assay.seconds_to_tail)
	return "ARM LOCKED ON %s at %.1f m · riding along · %s%s" % [
			BorePanel.feature_name(feature).to_upper(), spot, tail, bracket]


## What a click on the zoomed Column does now, as the close-up's corner says.
static func mode_text(bore_marks: BoreMarks) -> String:
	match bore_marks.mode:
		BoreMarks.MODE_A:
			return "CLICK: SETS MARK A"
		BoreMarks.MODE_B:
			return "CLICK: SETS MARK B"
	return "CLICK: PICK MARK A OR B"


## Where a mark goes for a click on slice `index` of the zoomed Column, metres
## behind the Head: the middle of that slice.
func slice_metres(index: int) -> float:
	var window := zoom_window(sim, marks, BorePanel.spot_of(sim, spot_behind_head))
	return window.x + (index + 0.5) * (window.y - window.x) / MARK_SLICES


## The overview of the whole Column and the zoomed stretch, in the panel's
## pixels.
func overview_rect() -> Rect2:
	return Rect2(0.0, _TITLE_PX + 4.0, size.x, _OVERVIEW_PX)


func zoom_rect() -> Rect2:
	return Rect2(0.0, overview_rect().end.y + 6.0, size.x, _ZOOM_PX)


## The rocks named along the zoomed Column now, from the Head (#223, the
## prototype's labels): each run wide enough for its name.
func zoom_rock_names() -> PackedStringArray:
	var window := zoom_window(sim, marks, BorePanel.spot_of(sim, spot_behind_head))
	return BorePanel.rock_names(sim, zoom_rect(), window.x, window.y)


func spectrum_rect() -> Rect2:
	return Rect2(0.0, _TITLE_PX + 4.0, size.x, _SPECTRUM_PX)


## The NOT FITTED box of the core sample plan, or of the chambers.
func not_fitted_rect() -> Rect2:
	if marks and marks.strip == BoreMarks.CHAMBERS:
		return Rect2(0.0, _TITLE_PX + 6.0, size.x, _NOT_FITTED_PX)
	var y := _controls_y() + PanelButton.HEIGHT_PX + 12.0 + _TITLE_PX
	return Rect2(0.0, y, size.x, _NOT_FITTED_PX)


## Every word on the panel that is showing, its controls' among them.
func texts() -> PackedStringArray:
	var words := PackedStringArray()
	for label in labels():
		if label.is_visible_in_tree() and not label.text.is_empty():
			words.append(label.text)
	return words


func labels() -> Array[Label]:
	var all: Array[Label] = [_title, _aside, _caption, _plan_title, _plan_aside, _not_fitted, _figure,
			_figure_legend, _time, _time_legend, _value, _click_name]
	all.append_array(_elements)
	for button in buttons():
		all.append_array(button.labels())
	return all


## Its framed controls.
func buttons() -> Array[PanelButton]:
	var all: Array[PanelButton] = [_mark_a, _mark_b, _halt, _autopilot]
	return all


## The places along the zoomed Column a click marks.
func slices() -> Array[PanelButton]:
	return _slices


## What the crew can point at, in its own pixels: the overview, or the
## element lines. The zoomed Column is its slices (PanelButton.readings()).
func readings() -> Dictionary:
	if marks == null or marks.strip == BoreMarks.COLUMN:
		return {&"column_overview": overview_rect()}
	if marks.strip == BoreMarks.ASSAY:
		return {&"element_lines": spectrum_rect()}
	return {}


## Brings the writing up to the simulation and redraws: as the left panel
## refreshes.
func refresh() -> void:
	if sim == null or marks == null:
		return
	_write()
	_place()
	queue_redraw()


func _init() -> void:
	clip_contents = true
	_own(_title, StationTheme.PANEL_FONT_SMALL, StationTheme.NOW, true, StationTheme.TRACKING_WIDE)
	_own(_aside, StationTheme.PANEL_FONT_SMALL, StationTheme.LEGEND, false, StationTheme.TRACKING_WIDE)
	_own(_caption, StationTheme.PANEL_FONT_SMALL, StationTheme.LEGEND)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_own(_plan_title, StationTheme.PANEL_FONT_SMALL, StationTheme.NOW, true, StationTheme.TRACKING_WIDE)
	_plan_title.text = "CORE SAMPLE PLAN"
	_own(_plan_aside, StationTheme.PANEL_FONT_SMALL, StationTheme.LEGEND, false, StationTheme.TRACKING_WIDE)
	_plan_aside.text = "NOT FITTED"
	_own(_not_fitted, StationTheme.PANEL_FONT_SIZE, StationTheme.LEGEND, false, StationTheme.TRACKING_WIDE)
	_not_fitted.text = "NOT FITTED"
	_own(_figure, StationTheme.PANEL_FONT_FIGURE, StationTheme.NOW)
	_own(_figure_legend, StationTheme.PANEL_FONT_SMALL, StationTheme.LEGEND)
	_own(_time, StationTheme.PANEL_FONT_FIGURE, StationTheme.NOW)
	_own(_time_legend, StationTheme.PANEL_FONT_SMALL, StationTheme.LEGEND)
	_own(_value, StationTheme.PANEL_FONT_SMALL, StationTheme.LEGEND)
	for i in ELEMENTS_SHOWN:
		var line := Label.new()
		_own(line, StationTheme.PANEL_FONT_SIZE, StationTheme.NOW)
		_elements.append(line)
	add_child(_click_name)
	for button: PanelButton in [_mark_a, _mark_b]:
		button.in_group = true
	for button in buttons():
		add_child(button)
	# The zoomed Column's places to click lie over its picture, after it.
	for i in MARK_SLICES:
		var slice := PanelButton.new()
		slice.command = {action = &"mark_column", index = i}
		slice.framed = false
		slice.reading_name = StringName("mark_column_%d" % i)
		_slices.append(slice)
		add_child(slice)


func _own(label: Label, font_size: int, meaning: StringName, strong := false, tracking := 0) -> void:
	add_child(label)
	StationTheme.dress(label, meaning, font_size, strong, tracking)


func _mean(label: Label, meaning: StringName) -> void:
	label.theme_type_variation = StationTheme.variation(meaning)


func _write() -> void:
	var strip := marks.strip
	var column := strip == BoreMarks.COLUMN
	var assay_shown := strip == BoreMarks.ASSAY
	var spot := BorePanel.spot_of(sim, spot_behind_head)
	_title.text = ["THE COLUMN", "ASSAY", "CHAMBERS"][strip]
	_aside.text = mode_text(marks) if column else "the laser's element lines, building" if assay_shown else ""
	for control: Control in [_caption, _plan_title, _plan_aside, _click_name, _mark_a, _mark_b]:
		control.visible = column
	for slice in _slices:
		slice.visible = column
		slice.set_state(marks.mode != BoreMarks.MODE_NONE and not sim.gliding(), false)
	_not_fitted.visible = column or strip == BoreMarks.CHAMBERS
	for control: Control in [_figure, _figure_legend, _time, _time_legend, _value]:
		control.visible = assay_shown
	_caption.text = lock_text(sim, spot)
	_mean(_caption, StationTheme.CAUTION if sim.gliding() else StationTheme.LEGEND)
	_mark_a.set_state(true, marks.mode == BoreMarks.MODE_A)
	_mark_b.set_state(true, marks.mode == BoreMarks.MODE_B)
	_halt.set_state(sim.power() > 0.0 and not sim.gliding(), false)
	_autopilot.set_state(true, sim.autopilot(DiveSimulation.STATION_BORE), StationTheme.ENGAGED)
	var assay := sim.assay()
	var order: Array[StringName] = []
	if assay:
		order = assay.strongest_first()
	for i in _elements.size():
		_elements[i].visible = assay_shown and assay != null and i < order.size()
		if _elements[i].visible:
			_elements[i].text = "%-3s %3d%%" % [order[i], roundi(assay.lines[order[i]] * 100.0)]
	_value.text = "survey value %d" % roundi(sim.survey_value())
	if assay == null:
		_figure.text = "—"
		_figure_legend.text = "no spot: the Arm is not locked on"
		_time.text = ""
		_time_legend.text = ""
		return
	_figure.text = "%d%%" % roundi(assay.sureness * 100.0)
	var feature := BorePanel.locked_feature(sim)
	if assay.sureness >= 1.0 and feature:
		_figure_legend.text = "read in full · %s" % BorePanel.feature_name(feature)
	elif not assay.alongside:
		_figure_legend.text = "sure · NOT ALONGSIDE: the spot is not firing"
	else:
		_figure_legend.text = "sure · longer on the spot, surer"
	_mean(_figure, StationTheme.ENGAGED if assay.sureness >= 1.0 else StationTheme.NOW)
	_mean(_figure_legend, StationTheme.CAUTION if not assay.alongside and assay.sureness < 1.0 else StationTheme.LEGEND)
	var halted := is_inf(assay.seconds_to_tail)
	_time.text = "—" if halted else BorePanel.clock_text(assay.seconds_to_tail)
	_time_legend.text = "halted: it stays in the Bore" if halted else "before it reaches the Tail"
	_mean(_time, StationTheme.CAUTION if assay.seconds_to_tail < TAIL_NEAR_S else StationTheme.NOW)


func _controls_y() -> float:
	return zoom_rect().end.y + 4.0 + _CAPTION_PX + _GAP_PX


func _place() -> void:
	_title.position = Vector2.ZERO
	_right(_aside, size.x, 0.0)
	if marks.strip == BoreMarks.COLUMN:
		_place_column()
	elif marks.strip == BoreMarks.ASSAY:
		_place_assay()
	var box := not_fitted_rect()
	_not_fitted.position = box.get_center() - _not_fitted.get_minimum_size() / 2.0
	var x := 0.0
	for button: PanelButton in [_halt, _autopilot]:
		button.position = Vector2(x, size.y - PanelButton.HEIGHT_PX)
		button.size = Vector2(button.get_combined_minimum_size().x, PanelButton.HEIGHT_PX)
		x += button.size.x + 6.0


func _place_column() -> void:
	var zoom := zoom_rect()
	_caption.position = Vector2(0.0, zoom.end.y + 4.0)
	_caption.size = Vector2(size.x, _CAPTION_PX)
	var y := _controls_y()
	var x := 8.0
	_click_name.position = Vector2(x, y + (PanelButton.HEIGHT_PX - _click_name.get_minimum_size().y) / 2.0)
	x += _click_name.get_minimum_size().x + 8.0
	for button: PanelButton in [_mark_a, _mark_b]:
		button.position = Vector2(x, y)
		button.size = Vector2(button.get_combined_minimum_size().x, PanelButton.HEIGHT_PX)
		x += button.size.x
	_group = Rect2(0.0, y, x, PanelButton.HEIGHT_PX)
	var plan_y := y + PanelButton.HEIGHT_PX + 12.0
	_plan_title.position = Vector2(0.0, plan_y)
	_right(_plan_aside, size.x, plan_y)
	var window := zoom_window(sim, marks, BorePanel.spot_of(sim, spot_behind_head))
	var from := BorePanel.x_of(zoom, window.x, window.y, window.x)
	var wide := (BorePanel.x_of(zoom, window.x, window.y, window.y) - from) / MARK_SLICES
	for i in _slices.size():
		_slices[i].position = Vector2(from + i * wide, zoom.position.y)
		_slices[i].size = Vector2(wide, zoom.size.y)


func _place_assay() -> void:
	var top := spectrum_rect().end.y + 10.0
	_figure.position = Vector2(0.0, top)
	var under := top + _figure.get_minimum_size().y
	_figure_legend.position = Vector2(0.0, under)
	_right(_time, size.x, top)
	_right(_time_legend, size.x, under)
	var y := under + 22.0
	for i in _elements.size():
		_elements[i].position = Vector2(float(i % 3) * size.x / 3.0, y + float(i / 3) * _ELEMENT_ROW_PX)
	_value.position = Vector2(0.0, y + 2.0 * _ELEMENT_ROW_PX + 8.0)


func _right(label: Label, x: float, y: float) -> void:
	label.position = Vector2(x - label.get_minimum_size().x, y)


func _draw() -> void:
	if sim == null or marks == null:
		return
	var spot := BorePanel.spot_of(sim, spot_behind_head)
	if marks.strip == BoreMarks.COLUMN:
		var window := zoom_window(sim, marks, spot)
		var beyond := BorePanel.OVERVIEW_BEYOND_M
		var length := DiveSimulation.VESSEL_LENGTH_M
		BorePanel.draw_column(self, overview_rect(), -beyond, length + beyond, sim, marks, spot, true, false, window)
		BorePanel.draw_column(self, zoom_rect(), window.x, window.y, sim, marks, spot, false, true)
		PanelButton.draw_group(self, _group)
		_draw_not_fitted(not_fitted_rect())
	elif marks.strip == BoreMarks.ASSAY:
		BorePanel.draw_spectrum(self, spectrum_rect(), sim.assay(), sim.dive_time(), true)
	else:
		_draw_not_fitted(not_fitted_rect())


## A dashed box round NOT FITTED, as the prototype draws one.
func _draw_not_fitted(box: Rect2) -> void:
	var colour := StationTheme.RULE_COLOUR
	var corners := [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
	for i in 4:
		draw_dashed_line(corners[i], corners[(i + 1) % 4], colour, 1.0, 4.0)
