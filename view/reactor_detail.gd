## The Reactor Station's right panel (#184, the prototype's variant A): the
## selected lane's Residual close up, on the pair's StationPanel beside the
## left panel (PlasmaDisplay), whose fetch of the waves it draws from and
## whose pace it keeps (PlasmaDisplay.refresh()).
##
##   STANDBY selected  its predicted Residual as a fan: the Residual its
##                     Counter-wave would leave of each Wobble the scan's
##                     guess allows, against the Band, amber for each line
##                     that leaves it; under it the odds that the Residual
##                     stays inside (DiveSimulation.standby_odds()) as a
##                     figure, the verdict, and how sure the scan is. It says
##                     BAND only once the guess is sure.
##   ACTIVE selected   its Residual drawn bold against the Band, white inside
##                     it and amber outside, its size as the figure, and the
##                     verdict.
##
## Then the Band as a bar beside what it has narrowed from, and the Head's
## wear; room for transducer heat and the emergency store (#194); and the
## controls that are not tuning: RELIGHT, lit only while there is a lost
## plasma to relight, the Reactor's autopilot, and the spot shot (#192),
## dimmed while the transducer refuses pulses.
##
## It reads only the simulation and keeps no state. Its writing is Labels
## under the Theme; its colours are StationTheme's.
class_name ReactorDetail
extends Control

## The value drawn at the plot's top edge: as PlasmaDisplay's Residual plot,
## so the Band reads the same size on both panels' scale.
const RESIDUAL_SCALE := PlasmaDisplay.RESIDUAL_SCALE

## The layout, in the panel's pixels: margins, the title's row, the plot's
## height, the figure's row, the bars' row, and the controls' row.
const _EDGE_PX := 12.0
const _TITLE_PX := 34.0
const _PLOT_PX := 200.0
const _FIGURE_PX := 64.0
const _BARS_PX := 46.0
const _CONTROLS_PX := 38.0
const _GAP_PX := 8.0
## How strongly each line of STANDBY's fan is drawn.
const _FAINT := 0.4
const _FIGURE_FONT := 46
const _ROW_FONT := 17
const _LEGEND_FONT := 15
const _CONTROL_FONT := 16

var sim: DiveSimulation
## The left panel, whose fetch of the waves this one draws.
var display: PlasmaDisplay

var _title := Label.new()
var _channel := Label.new()
var _band_name := Label.new()
var _figure := Label.new()
var _figure_legend := Label.new()
var _verdict := Label.new()
var _caption := Label.new()
var _band := Label.new()
var _wear := Label.new()
var _relight := PanelButton.for_key("RELIGHT", &"relight", 0, _CONTROL_FONT)
var _autopilot := PanelButton.for_key("AUTOPILOT", &"autopilot_reactor", 0, _CONTROL_FONT)
## The spot shot (#192): a pulse aimed by itself where the path crosses the
## next Boundary, dimmed while the transducer refuses pulses.
var _spot_shot := PanelButton.for_key("SPOT SHOT", &"spot_shot", 0, _CONTROL_FONT)


## The figure for a channel: STANDBY's odds of staying inside the Band (0 to
## 1) as a percentage, ACTIVE's Residual at its fullest; a dash for none
## (NAN).
static func figure_text(value: float, standby: bool) -> String:
	if is_nan(value):
		return "—"
	return "%d%%" % roundi(value * 100.0) if standby else "%.2f" % value


## The channel shown: the one the Reactor's controls tune.
func channel() -> StringName:
	return sim.selected_channel()


## Where the Residual is drawn against the Band.
func plot_rect() -> Rect2:
	return Rect2(_EDGE_PX, _TITLE_PX, size.x - 2.0 * _EDGE_PX, _PLOT_PX)


## The drawn Band's top and bottom edges in the plot, as Vector2(top,
## bottom): band() either side of the middle line, at the Residual's scale.
func band_edges() -> Vector2:
	var plot := plot_rect()
	return Vector2(PlasmaDisplay.value_y(plot, sim.band(), RESIDUAL_SCALE),
			PlasmaDisplay.value_y(plot, -sim.band(), RESIDUAL_SCALE))


## ACTIVE's Residual as it is drawn, oldest to newest, while ACTIVE is
## selected; empty otherwise, and when the simulation has none to give.
func residual_points() -> PackedVector2Array:
	if channel() != DiveSimulation.CHANNEL_ACTIVE:
		return PackedVector2Array()
	return PlasmaDisplay.line(plot_rect(), display.traced(DiveSimulation.CHANNEL_ACTIVE).residual, RESIDUAL_SCALE)


## STANDBY's predicted Residuals as they are drawn while STANDBY is
## selected, one line for each Wobble the guess allows that is drawn
## (DiveSimulation.waves() `residuals`); empty otherwise, and with no scan.
func residual_fan() -> Array[PackedVector2Array]:
	var fan: Array[PackedVector2Array] = []
	if channel() != DiveSimulation.CHANNEL_STANDBY:
		return fan
	for values: PackedFloat64Array in display.traced(DiveSimulation.CHANNEL_STANDBY).residuals:
		fan.append(PlasmaDisplay.line(plot_rect(), values, RESIDUAL_SCALE))
	return fan


## The Band as a share of the widest it can be.
func band_share() -> float:
	return sim.band() / sim.band_widest()


func wear_text() -> String:
	return "HEAD WEAR %d%%" % roundi(sim.head_wear() * 100.0)


## Every word on the panel that is showing, its controls' among them.
func texts() -> PackedStringArray:
	var words := PackedStringArray()
	for label in labels():
		if label.is_visible_in_tree() and not label.text.is_empty():
			words.append(label.text)
	return words


## Every Label of the panel, showing or not, its controls' among them.
func labels() -> Array[Label]:
	var all: Array[Label] = [_title, _channel, _band_name, _figure, _figure_legend, _verdict, _caption,
			_band, _wear]
	for button in buttons():
		all.append_array(button.labels())
	return all


func buttons() -> Array[PanelButton]:
	var all: Array[PanelButton] = [_relight, _autopilot, _spot_shot]
	return all


## What the crew can point at on the panel, in its own pixels: the
## Residual's close-up, the Band and the Head's wear. Its controls name
## themselves (PanelButton.readings()).
func readings() -> Dictionary:
	var bars := _bars()
	return {&"residual_detail": plot_rect(), &"band": bars[0], &"head_wear": bars[1]}


## Brings the writing up to the simulation and redraws: as the left panel
## refreshes.
func refresh() -> void:
	if sim == null or display == null:
		return
	_write()
	_place()
	queue_redraw()


# --- Inside -------------------------------------------------------------------

func _init() -> void:
	clip_contents = true
	_own(_title, StationTheme.FONT_SIZE_SMALL)
	_own(_channel, StationTheme.FONT_SIZE_SMALL)
	_own(_band_name, _LEGEND_FONT)
	_band_name.text = "BAND"
	_own(_figure, _FIGURE_FONT)
	_own(_figure_legend, _LEGEND_FONT)
	_own(_verdict, _ROW_FONT)
	_own(_caption, _LEGEND_FONT)
	_own(_band, _LEGEND_FONT)
	_own(_wear, _LEGEND_FONT)
	for button in buttons():
		add_child(button)


func _own(label: Label, font_size: int) -> void:
	label.add_theme_font_size_override(&"font_size", font_size)
	add_child(label)


func _mean(label: Label, meaning: StringName) -> void:
	label.theme_type_variation = StationTheme.variation(meaning)


func _write() -> void:
	var lost := sim.plasma_lost()
	var standby := channel() == DiveSimulation.CHANNEL_STANDBY
	var band := sim.band()
	var sure := standby and sim.wobble_ahead_sure()
	var residual := sim.residual(channel())
	_title.text = "PREDICTED RESIDUAL" if standby else "RESIDUAL"
	_mean(_title, StationTheme.NOW)
	_channel.text = "STANDBY" if standby else "ACTIVE"
	_mean(_channel, StationTheme.SELECTED)
	# STANDBY names the Band only once its guess is sure.
	_band_name.visible = not lost and (sure or not standby)
	_mean(_band_name, StationTheme.ENGAGED)
	var odds := sim.standby_odds() if standby else NAN
	_figure.text = figure_text(odds if standby else residual, standby)
	_figure_legend.text = "PREDICTED IN" if standby else "AT ITS FULLEST"
	var doubtful := odds < 0.5 if standby else not is_nan(residual) and residual > band
	_mean(_figure, StationTheme.CAUTION if doubtful else StationTheme.NOW)
	_mean(_figure_legend, StationTheme.LEGEND)
	var said := PlasmaDisplay.verdict(residual, band, sure, standby)
	if lost:
		said = ["PLASMA LOST", StationTheme.WARNING]
	_verdict.text = said[0]
	_mean(_verdict, said[1])
	_caption.text = PlasmaDisplay.sure_text(sim.wobble_ahead_frequency(), sure) if standby else "ON THE HEAD NOW"
	_mean(_caption, StationTheme.LEGEND)
	_band.text = PlasmaDisplay.band_text(band, sim.band_widest())
	_mean(_band, StationTheme.ENGAGED)
	_wear.text = wear_text()
	_mean(_wear, StationTheme.CAUTION if DiveSimulation.CAUSE_WORN in sim.steadiness_causes() else StationTheme.NOW)
	_relight.set_state(sim.plasma_lost(), false)
	_autopilot.set_state(true, sim.autopilot(DiveSimulation.STATION_REACTOR))
	_spot_shot.set_state(not sim.transducer_locked(), false)


func _place() -> void:
	_title.position = Vector2(_EDGE_PX, 4.0)
	_right(_channel, size.x - _EDGE_PX, 4.0)
	var plot := plot_rect()
	_right(_band_name, plot.end.x - 4.0, plot.position.y + 2.0)
	var figure_top := plot.end.y + _GAP_PX
	_figure.position = Vector2(_EDGE_PX, figure_top - 4.0)
	var beside := _EDGE_PX + _figure.get_minimum_size().x + 14.0
	_figure_legend.position = Vector2(beside, figure_top)
	_verdict.position = Vector2(beside, figure_top + 18.0)
	_caption.position = Vector2(beside, figure_top + 40.0)
	var bars := _bars()
	_band.position = bars[0].position - Vector2(0.0, _band.get_minimum_size().y + 2.0)
	_wear.position = bars[1].position - Vector2(0.0, _wear.get_minimum_size().y + 2.0)
	var row := Rect2(_EDGE_PX, size.y - _CONTROLS_PX, size.x - 2.0 * _EDGE_PX, _CONTROLS_PX - 4.0)
	var x := row.position.x
	for button in buttons():
		button.position = Vector2(x, row.position.y)
		button.size = Vector2(button.get_combined_minimum_size().x, row.size.y)
		x += button.size.x + _GAP_PX


## The Band's bar and the wear's, side by side under the figure.
func _bars() -> Array[Rect2]:
	var top := _TITLE_PX + _PLOT_PX + _GAP_PX + _FIGURE_PX + _BARS_PX - 14.0
	var half := (size.x - 2.0 * _EDGE_PX - 2.0 * _GAP_PX) / 2.0
	var bars: Array[Rect2] = [Rect2(_EDGE_PX, top, half, 10.0),
			Rect2(_EDGE_PX + half + 2.0 * _GAP_PX, top, half, 10.0)]
	return bars


func _right(label: Label, x: float, y: float) -> void:
	label.position = Vector2(x - label.get_minimum_size().x, y)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), StationTheme.SCREEN_COLOUR)
	if sim == null or display == null:
		return
	var bars := _bars()
	_draw_bar(bars[0], band_share(), StationTheme.faded(StationTheme.ENGAGED_COLOUR, 0.8))
	_draw_bar(bars[1], sim.head_wear(), StationTheme.colour(StationTheme.CAUTION
			if DiveSimulation.CAUSE_WORN in sim.steadiness_causes() else StationTheme.NOW))
	var plot := plot_rect()
	PlasmaDisplay.draw_plot(self, plot)
	if sim.plasma_lost():
		return
	PlasmaDisplay.draw_band(self, plot, sim.band(), sim.band_widest(), RESIDUAL_SCALE)
	if channel() == DiveSimulation.CHANNEL_STANDBY:
		var waves := display.traced(DiveSimulation.CHANNEL_STANDBY)
		var fan := residual_fan()
		for i in fan.size():
			var colour := StationTheme.NOW_COLOUR if waves.inside[i] else StationTheme.CAUTION_COLOUR
			_draw_wave(fan[i], StationTheme.faded(colour, _FAINT), 2.0)
		return
	var residual := sim.residual(DiveSimulation.CHANNEL_ACTIVE)
	_draw_wave(residual_points(), StationTheme.CAUTION_COLOUR if not is_nan(residual) and residual > sim.band()
			else StationTheme.NOW_COLOUR, 3.5)


func _draw_wave(points: PackedVector2Array, colour: Color, width: float) -> void:
	if points.size() > 1:
		draw_polyline(points, colour, width, true)


## A bar filled to `share`, in `colour`.
func _draw_bar(bar: Rect2, share: float, colour: Color) -> void:
	draw_rect(bar, StationTheme.RULE_COLOUR, false, 1.0)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(share, 0.0, 1.0), bar.size.y)), colour)
