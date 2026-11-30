## The Thermal Station's right panel (#196): the close-up of the strip
## selected on the left panel (ThermalStrips, which keeps this one up to
## date) and its controls, as the prototype's Heat flow pick draws them.
##
##   HULL             the hull close up (ThermalGauge): its temperature
##                    against what it bears, which way it is going, its wear;
##                    under it the hull's history (ThermalStation's
##                    ReadingHistory), the scale's span top to foot, the
##                    warning and what the hull bears dashed across it.
##   SPLIT            the heat flow large (HeatFlow), the Column down the
##                    middle sized by its share; under it the survey value
##                    the heat is losing (column_record_lost()) and the
##                    temperature the hull settles toward at this split; the
##                    SPLIT controls (out / in) and Thermal's autopilot.
##   GLIDE HEAT       the Head's heat from Glides toward the limit at which a
##                    Glide is cut, CLIMBING or COOLING, and the reach left.
##   STRANDING        the stranding clock beside the rescue's time (Comms has
##                    the rescue), and while stranded how hard the pumps cool
##                    on the store, with the COOLING controls.
##   EMERGENCY STORE  what is left, how long it lasts, the relight's share
##                    marked, and every draw on it, Thermal's own in cyan.
##
## At its foot Thermal's power, set against actual (StationView.power_line()).
## The keys act whatever is selected; the controls show only on the close-ups
## they belong to, as the prototype has them. It reads only the simulation
## and keeps no state. Its writing is Labels under the pair's Theme; its
## colours are StationTheme's.
class_name ThermalDetail
extends Control

## The share of the survey's value lost past which the figure reads as a
## caution: more than half the record is being cooked away.
const LOSS_CAUTION := 0.5
## Each close-up's title and what it shows, by strip (ThermalStrips).
const TITLES: Array[String] = ["THE HULL", "HEAT SPLIT", "GLIDE HEAT", "STRANDING", "EMERGENCY STORE"]
const SUBTITLES: Array[String] = ["TEMPERATURE, TREND, WEAR", "OUTWARD OR INTO THE COLUMN",
		"THE HEAD'S HEAT TOWARD ITS LIMIT", "THE CLOCK AND COOLING", "EVERY DRAW ON IT"]

## The layout, in the panel's pixels: the title's row, the gap between
## parts, the flow's height, a figure's row and its caption's, a tall bar,
## a row of the store's draws.
const _TITLE_PX := 24.0
const _GAP_PX := 10.0
const _FLOW_PX := 220.0
const _FIGURE_ROW_PX := 50.0
const _CAPTION_PX := 16.0
const _BAR_PX := 14.0
const _ROW_PX := 30.0
const _ROWS_MOST := 3
## The hull's history chart's height at its most (the prototype's).
const _CHART_PX := 130.0

var sim: DiveSimulation
## The left panel, whose selection this one shows.
var strips: ThermalStrips
## The hull's temperature over the last minutes (ThermalStation's), plotted
## on the HULL close-up; none, no chart.
var history: ReadingHistory

var _title := Label.new()
var _subtitle := Label.new()
## Two figures side by side, each {value, unit, caption}.
var _figures: Array[Dictionary] = []
var _note := Label.new()
var _bar_left := Label.new()
var _bar_right := Label.new()
## The store's draws, each {name, value}.
var _rows: Array[Dictionary] = []
var _power := Label.new()
var _gauge := ThermalGauge.new()
var _flow := HeatFlow.new()
var _group_name := PanelButton.group_name("SPLIT")
var _out := PanelButton.for_key("out", &"heat_split", 0)
var _in := PanelButton.for_key("in", &"heat_split", 1)
var _autopilot := PanelButton.for_key("AUTOPILOT", &"autopilot_thermal", 0)

## What _draw() draws, as _write() worked it out: the bar (its share, its
## colour, its marks as [share, colour]) and each draw's share and colour.
var _bar := {}
var _row_bars: Array = []
## The SPLIT / COOLING group's box, as last placed.
var _group := Rect2()
## The hull's history chart, as last placed; empty while not shown.
var _chart := Rect2()


# --- What it shows ------------------------------------------------------------

## The strip whose close-up this is.
func showing() -> int:
	return strips.current() if strips else ThermalStrips.HULL


## The survey value being lost, as its figure writes it: "−18%".
func loss_text() -> String:
	return "−%d%%" % roundi(clampf(sim.column_record_lost(), 0.0, 1.0) * 100.0)


## Every word on the panel that is showing, its controls' among them.
func texts() -> PackedStringArray:
	var words := PackedStringArray()
	for label in labels():
		if label.is_visible_in_tree() and not label.text.is_empty():
			words.append(label.text)
	return words


func labels() -> Array[Label]:
	var all: Array[Label] = [_title, _subtitle, _note, _bar_left, _bar_right, _power, _group_name]
	for figure in _figures:
		all.append_array([figure.value, figure.unit, figure.caption])
	for row in _rows:
		all.append_array([row.name, row.value])
	for button in buttons():
		all.append_array(button.labels())
	return all


## Every control of the panel, showing or not.
func buttons() -> Array[PanelButton]:
	var all: Array[PanelButton] = [_out, _in, _autopilot]
	return all


func gauge() -> ThermalGauge:
	return _gauge


func flow() -> HeatFlow:
	return _flow


## Where the hull's history chart is, in the panel's pixels; empty while it
## is not shown.
func chart() -> Rect2:
	return _chart


## Brings the writing up to the simulation and redraws: as the left panel
## refreshes.
func refresh() -> void:
	if sim == null:
		return
	_gauge.sim = sim
	_flow.sim = sim
	_write()
	_place()
	queue_redraw()
	_gauge.queue_redraw()
	_flow.queue_redraw()


# --- Inside -------------------------------------------------------------------

func _init() -> void:
	clip_contents = true
	_flow.big = true
	add_child(_gauge)
	add_child(_flow)
	_own(_title, StationTheme.PANEL_FONT_SMALL, true, StationTheme.TRACKING_WIDE)
	_own(_subtitle, StationTheme.PANEL_FONT_SMALL, false, StationTheme.TRACKING_WIDE)
	for i in 2:
		var figure := {value = Label.new(), unit = Label.new(), caption = Label.new()}
		_own(figure.value, StationTheme.PANEL_FONT_FIGURE)
		_own(figure.unit, StationTheme.PANEL_FONT_UNIT)
		_own(figure.caption, StationTheme.PANEL_FONT_SMALL)
		_figures.append(figure)
	_own(_note, StationTheme.PANEL_FONT_SMALL)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for label: Label in [_bar_left, _bar_right]:
		_own(label, StationTheme.PANEL_FONT_TINY, false, StationTheme.TRACKING)
	for i in _ROWS_MOST:
		var row := {name = Label.new(), value = Label.new()}
		_own(row.name, StationTheme.PANEL_FONT_TINY, false, StationTheme.TRACKING)
		_own(row.value, StationTheme.PANEL_FONT_TINY)
		_rows.append(row)
	_own(_power, StationTheme.PANEL_FONT_TINY, false, StationTheme.TRACKING)
	_power.clip_text = true
	add_child(_group_name)
	for button in buttons():
		add_child(button)
	_out.in_group = true
	_in.in_group = true


func _own(label: Label, font_size: int, strong := false, tracking := 0) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	StationTheme.dress(label, StationTheme.NOW, font_size, strong, tracking)


func _mean(label: Label, meaning: StringName) -> void:
	label.theme_type_variation = StationTheme.variation(meaning)


## Sets a figure: its value in `meaning`, its unit and its caption dim.
func _figure(index: int, value: String, unit: String, caption: String, meaning := StationTheme.NOW) -> void:
	var figure: Dictionary = _figures[index]
	figure.value.text = value
	figure.unit.text = unit
	figure.caption.text = caption
	_mean(figure.value, meaning)
	_mean(figure.unit, StationTheme.LEGEND)
	_mean(figure.caption, StationTheme.LEGEND)


func _write() -> void:
	var strip := showing()
	_title.text = TITLES[strip]
	_subtitle.text = SUBTITLES[strip]
	_mean(_subtitle, StationTheme.LEGEND)
	for i in 2:
		_figure(i, "", "", "")
	_note.text = ""
	_mean(_note, StationTheme.LEGEND)
	_bar_left.text = ""
	_bar_right.text = ""
	_mean(_bar_left, StationTheme.LEGEND)
	_mean(_bar_right, StationTheme.LEGEND)
	_bar = {}
	_row_bars = []
	for row in _rows:
		row.name.text = ""
		row.value.text = ""
	match strip:
		ThermalStrips.SPLIT:
			_write_split()
		ThermalStrips.GLIDE_HEAT:
			_write_glide_heat()
		ThermalStrips.STRANDING:
			_write_stranding()
		ThermalStrips.EMERGENCY_STORE:
			_write_store()
	_gauge.visible = strip == ThermalStrips.HULL
	_flow.visible = strip == ThermalStrips.SPLIT
	var cooling := sim.stranded()
	var splits := strip != ThermalStrips.HULL and (strip != ThermalStrips.STRANDING or cooling)
	for control: Control in [_group_name, _out, _in]:
		control.visible = splits
	_group_name.text = "COOLING" if cooling else "SPLIT"
	if _out.words() != ("−" if cooling else "out"):
		_out.set_words("−" if cooling else "out", KeyMap.label(&"heat_split", 0))
		_in.set_words("+" if cooling else "in", KeyMap.label(&"heat_split", 1))
	_out.set_state(sim.heat_split() > 0.0, false)
	_in.set_state(sim.heat_split() < 1.0, false)
	_autopilot.visible = strip == ThermalStrips.SPLIT
	_autopilot.set_state(true, sim.autopilot(DiveSimulation.STATION_THERMAL), StationTheme.ENGAGED)
	var power := StationView.power_line(sim, sim.thermal_request(), sim.thermal_draw())
	_power.text = power[0]
	_mean(_power, StationTheme.LEGEND if power[1] == StationTheme.NOW else power[1])


func _write_split() -> void:
	if sim.stranded():
		_note.text = "Stranded: the split is how hard the pumps cool the hull on the store (STRANDING)."
		return
	var lost := clampf(sim.column_record_lost(), 0.0, 1.0)
	_figure(0, loss_text(), "", "survey value lost to the cooked Column",
			StationTheme.CAUTION if lost > LOSS_CAUTION else StationTheme.NOW)
	var settles := sim.hull_settling_temperature()
	_figure(1, ThermalGauge.degrees(settles), "°C", "the hull settles toward", _gauge.range_of(settles))
	if sim.gliding():
		_note.text = "GLIDE: the jet carries the heat away aft, no Column is recorded."


func _write_glide_heat() -> void:
	var words := strips.head_words()
	var climbing := "CLIMBING" if sim.gliding() else "COOLING"
	_figure(0, "%d%%" % roundi(sim.head_heat() * 100.0), climbing,
			"of the heat the Head can take from Glides · at 100% a Glide is cut", strips.head_meaning())
	_bar = {share = strips.head_fill(), colour = StationTheme.colour(strips.head_meaning()),
			marks = [[ThermalStrips.HEAD_CAUTION, StationTheme.CAUTION_COLOUR], [1.0, StationTheme.WARNING_COLOUR]]}
	_bar_left.text = words[1]
	_mean(_bar_left, StationTheme.NOW)
	if sim.gliding():
		_bar_right.text = "%s of plot left" % ThermalStrips.metres(sim.glide_range_left())


func _write_stranding() -> void:
	var clock := strips.clock_words()
	var stranded := sim.stranded()
	_figure(0, DiveNotices.duration(sim.stranding_clock()), "",
			"until the hull fails" if stranded else "until the hull fails, if the plasma were lost now",
			clock[1] if stranded else StationTheme.NOW)
	_figure(1, DiveNotices.duration(sim.rescue_time()), "", "rescue (Comms has it)", StationTheme.LEGEND)
	if not stranded:
		_note.text = "Sealed in: no open tunnel leads up. Lose the plasma now and this is the race."
		return
	var draws := ThermalStrips.store_draws(sim)
	_bar = {share = sim.heat_split(), colour = StationTheme.SELECTED_COLOUR, marks = []}
	_bar_left.text = "COOLING ON THE STORE"
	_bar_right.text = "%d%% · draws %.2f /s" % [roundi(sim.heat_split() * 100.0), draws.thermal]
	_mean(_bar_right, StationTheme.SELECTED)
	if sim.emergency_store() <= 0.0:
		_note.text = "STORE EMPTY · PUMPS STOPPED"
		_mean(_note, StationTheme.WARNING)
	else:
		_note.text = "Harder cooling slows the clock and empties the store sooner."


func _write_store() -> void:
	var share := sim.emergency_store() / sim.emergency_store_capacity()
	var low := sim.emergency_store() < sim.relight_cost()
	var lasts := ThermalStrips.store_lasts(sim)
	_figure(0, "%d%%" % roundi(share * 100.0), "of the store",
			"lasts %s at what draws on it · a relight needs %d%% (the amber mark)" % [
				DiveNotices.duration(lasts) if is_finite(lasts) else "while nothing draws",
				roundi(sim.relight_store_share() * 100.0)],
			StationTheme.CAUTION if low else StationTheme.NOW)
	_bar = {share = share, colour = StationTheme.CAUTION_COLOUR if low else StationTheme.NOW_COLOUR,
			marks = [[sim.relight_store_share(), StationTheme.CAUTION_COLOUR]]}
	var draws := ThermalStrips.store_draws(sim)
	var total := ThermalStrips.store_draw(sim)
	var rows := [["THERMAL · THIS STATION · pumps cooling the hull", draws.thermal, StationTheme.SELECTED],
			["COMMS · the link", draws.comms, StationTheme.NOW]]
	if sim.self_destructing():
		rows.append(["SELF-DESTRUCT · the store dumped into the hull", draws.self_destruct, StationTheme.WARNING])
	for i in rows.size():
		var row: Dictionary = _rows[i]
		row.name.text = rows[i][0]
		row.value.text = "%d%% of the draw" % roundi(rows[i][1] / total * 100.0) if total > 0.0 else "none"
		_mean(row.name, rows[i][2] if rows[i][2] != StationTheme.NOW else StationTheme.LEGEND)
		_mean(row.value, StationTheme.LEGEND)
		_row_bars.append([rows[i][1] / total if total > 0.0 else 0.0, StationTheme.colour(rows[i][2])])


func _place() -> void:
	_title.position = Vector2.ZERO
	_right(_subtitle, size.x, 0.0)
	var y := _TITLE_PX
	var strip := showing()
	if strip == ThermalStrips.HULL:
		_gauge.position = Vector2(0.0, y)
		_gauge.size = Vector2(size.x, ThermalGauge.height())
		y += ThermalGauge.height() + _GAP_PX
	_chart = Rect2()
	if strip == ThermalStrips.HULL and history:
		var room := size.y - _power.get_minimum_size().y - _GAP_PX - y
		if room > _CHART_PX / 2.0:
			_chart = Rect2(0.0, y, size.x, minf(_CHART_PX, room))
			y += _chart.size.y + _GAP_PX
	if strip == ThermalStrips.SPLIT:
		_flow.position = Vector2(0.0, y)
		_flow.size = Vector2(size.x, _FLOW_PX)
		y += _FLOW_PX + _GAP_PX
	if not _figures[0].value.text.is_empty():
		var x := 0.0
		for figure in _figures:
			if figure.value.text.is_empty():
				continue
			var value: Label = figure.value
			value.position = Vector2(x, y + (_FIGURE_ROW_PX - value.get_minimum_size().y) / 2.0)
			figure.unit.position = Vector2(x + value.get_minimum_size().x + 6.0,
					value.position.y + value.get_minimum_size().y - figure.unit.get_minimum_size().y - 10.0)
			figure.caption.position = Vector2(x, y + _FIGURE_ROW_PX)
			x += maxf(value.get_minimum_size().x + figure.unit.get_minimum_size().x + 6.0,
					figure.caption.get_minimum_size().x) + 24.0
		y += _FIGURE_ROW_PX + _CAPTION_PX + _GAP_PX
	if not _bar.is_empty():
		_bar_left.position = Vector2(0.0, y)
		_right(_bar_right, size.x, y)
		y += _bar_left.get_minimum_size().y + 2.0
		_bar.rect = Rect2(0.0, y, size.x, _BAR_PX)
		y += _BAR_PX + _GAP_PX
	for i in _rows.size():
		var row: Dictionary = _rows[i]
		row.name.position = Vector2(0.0, y)
		_right(row.value, size.x, y)
		if i < _row_bars.size():
			y += _ROW_PX
	if not _note.text.is_empty():
		_note.position = Vector2(0.0, y)
		_note.size = Vector2(size.x, 0.0)
		y += _note.get_minimum_size().y + _GAP_PX
	_place_controls(y)
	_power.position = Vector2(0.0, size.y - _power.get_minimum_size().y)
	_power.size.x = size.x


## The controls in a row: the SPLIT (or COOLING) group, a name and its pair
## in one box, then the autopilot.
func _place_controls(y: float) -> void:
	var x := 0.0
	_group = Rect2()
	if _group_name.visible:
		var from := x
		x += 8.0
		_group_name.position = Vector2(x, y + (PanelButton.HEIGHT_PX - _group_name.get_minimum_size().y) / 2.0)
		x += _group_name.get_minimum_size().x + 8.0
		for button: PanelButton in [_out, _in]:
			button.position = Vector2(x, y)
			button.size = Vector2(button.get_combined_minimum_size().x, PanelButton.HEIGHT_PX)
			x += button.size.x
		_group = Rect2(from, y, x - from, PanelButton.HEIGHT_PX)
		x += 6.0
	_autopilot.position = Vector2(x, y)
	_autopilot.size = Vector2(_autopilot.get_combined_minimum_size().x, PanelButton.HEIGHT_PX)


func _right(label: Label, x: float, y: float) -> void:
	label.position = Vector2(x - label.get_minimum_size().x, y)


func _draw() -> void:
	if sim == null:
		return
	if _group.has_area():
		PanelButton.draw_group(self, _group)
	if _chart.has_area():
		_draw_chart(_chart)
	if _bar.has("rect"):
		var bar: Rect2 = _bar.rect
		StationTheme.draw_bar(self, bar, _bar.share, _bar.colour)
		for mark: Array in _bar.marks:
			var x: float = bar.position.x + bar.size.x * clampf(mark[0], 0.0, 1.0)
			draw_line(Vector2(x, bar.position.y - 2.0), Vector2(x, bar.end.y + 2.0), mark[1], 2.0)
	for i in _row_bars.size():
		var label: Label = _rows[i].name
		var bar := Rect2(0.0, label.position.y + label.get_minimum_size().y + 2.0, size.x, 6.0)
		StationTheme.draw_bar(self, bar, _row_bars[i][0], _row_bars[i][1])


## The hull's history on the gauge's scale, coolest at the foot, and the two
## thresholds dashed across it with their names, as the prototype's chart
## has creep and fail: the warning's under its line and what the hull bears
## over its own, so the names stay clear of the narrow band between.
func _draw_chart(box: Rect2) -> void:
	history.draw(self, box, _gauge.scale_from(), _gauge.scale_to(), StationTheme.NOW_COLOUR)
	var font := StationTheme.font()
	var tiny := StationTheme.PANEL_FONT_TINY
	var marks := [[sim.hull_warning_temperature(), "warns %s", StationTheme.CAUTION_COLOUR, 3.0 + font.get_ascent(tiny)],
			[sim.hull_damage_temperature(), "bears %s", StationTheme.WARNING_COLOUR, -3.0]]
	for mark: Array in marks:
		var y: float = history.place(0, mark[0], box, _gauge.scale_from(), _gauge.scale_to()).y
		draw_dashed_line(Vector2(box.position.x, y), Vector2(box.end.x, y), StationTheme.faded(mark[2], 0.6), 1.0, 3.0)
		draw_string(font, Vector2(box.position.x + 4.0, y + mark[3]), mark[1] % ThermalGauge.degrees(mark[0]),
				HORIZONTAL_ALIGNMENT_LEFT, -1, tiny, mark[2])
