## The Reactor Station's right panel (#184, the prototype's variant A; its
## look #218): the selected lane's Residual close up, on the pair's
## StationPanel beside the left panel (PlasmaDisplay), whose fetch of the
## waves it draws from and whose pace it keeps (PlasmaDisplay.refresh()).
##
##   STANDBY selected  its predicted Residual as a fan: the Residual its
##                     Counter-wave would leave of each Wobble the scan's
##                     guess allows, many fine lines against the Band, amber
##                     for each that leaves it; under it the odds that the
##                     Residual stays inside (DiveSimulation.standby_odds())
##                     as a big figure, the verdict, and how sure the scan is.
##                     It names the Band only once the guess is sure; before,
##                     the Band's edges say what they mean (the Head bears
##                     inside, wears outside), as the prototype's do. Under
##                     them the spot shot in section (#221, SpotShotSection):
##                     where PULSE would aim and how wide, and the
##                     transducer's heat as a bar with how much a shot sent
##                     now would firm the guess (spot_shot_firming()).
##   ACTIVE selected   its Residual drawn against the Band, white inside it
##                     and amber outside, its size as the figure, and the
##                     verdict.
##
##   ON THE STORE      (#194) in place of either, while the Lithocraft runs on
##                     the emergency store: what is left of it as the figure,
##                     how long it lasts at what is drawn, the store as a bar
##                     marked where a relight's pulse takes it, then every
##                     Station's draw on it, each a bar, the Reactor's own
##                     marked as this Station's.
##
## Then the Band as a bar beside what it has narrowed from, and the Head's
## wear; and the controls that are not tuning: RELIGHT, lit amber only while
## there is a lost plasma to relight, and the Reactor's autopilot, green
## while engaged. The power lines are the left panel's POWER tab (#194), the
## spot shot STANDBY's lane's.
##
## It reads only the simulation and keeps no state. Its writing is Labels
## under the pair's Theme; its colours are StationTheme's.
class_name ReactorDetail
extends Control

## The value drawn at the plot's top edge: as PlasmaDisplay's Residual plot,
## so the Band reads the same size on both panels' scale.
const RESIDUAL_SCALE := PlasmaDisplay.RESIDUAL_SCALE
## Each Station that draws on the emergency store, as its row names it, top
## to bottom: the Station and what draws.
const STORE_ROWS := [[DiveSimulation.STATION_REACTOR, "REACTOR · a relight's pulse only"],
		[DiveSimulation.STATION_THERMAL, "THERMAL · pumps cooling the hull"],
		[DiveSimulation.STATION_COMMS, "COMMS · the link"]]

## The layout, in the panel's pixels (the prototype's CSS pixels): the
## title's row, the gaps, the plot's least height, the readout's rows (the
## figure, the verdict, the caption), a bar's row, and a store row's words.
const _TITLE_PX := 15.0
const _GAP_PX := 8.0
const _PLOT_LEAST_PX := 120.0
const _FIGURE_ROW_PX := 50.0
const _VERDICT_ROW_PX := 20.0
const _CAPTION_ROW_PX := 16.0
const _BAR_ROW_PX := 26.0
const _LINE_PX := 15.0
## The spot shot's section's height and the heat row's under it (bar and
## words), in the panel's pixels (the prototype's).
const _SECTION_PX := 112.0
const _HEAT_ROW_PX := 29.0
## The plot's grid: divisions across and down (the prototype's).
const _GRID := Vector2i(8, 6)
## The traces' widths, in the panel's pixels: ACTIVE's Residual, one of the
## fan's many lines.
const _RESIDUAL_PX := 2.6
const _SPREAD_PX := 1.2

var sim: DiveSimulation
## The left panel, whose fetch of the waves this one draws.
var display: PlasmaDisplay

var _title := Label.new()
var _channel := Label.new()
var _figure := Label.new()
var _figure_legend := Label.new()
var _verdict := Label.new()
var _caption := Label.new()
var _band := Label.new()
var _wear := Label.new()
## Each Station's draw on the emergency store, by row: its name, its draw.
var _store_names: Array[Label] = []
var _store_draws: Array[Label] = []
## The spot shot's title, its legend, its section, and the heat's words.
var _shot_title := Label.new()
var _shot_legend := Label.new()
var _section := SpotShotSection.new()
var _heat := Label.new()
var _heat_figure := Label.new()
var _relight := PanelButton.for_key("RELIGHT", &"relight", 0)
var _autopilot := PanelButton.for_key("AUTOPILOT", &"autopilot_reactor", 0)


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


## Whether it shows the spot shot: while STANDBY is selected and the
## Lithocraft is not on the emergency store.
func shows_spot_shot() -> bool:
	return channel() == DiveSimulation.CHANNEL_STANDBY and not on_store()


## The spot shot's section, in the panel's pixels: under its title, over the
## heat's row; empty while it is not shown.
func section_rect() -> Rect2:
	if not shows_spot_shot():
		return Rect2()
	var bottom := _shot_bottom() - _HEAT_ROW_PX
	return Rect2(0.0, bottom - _SECTION_PX, size.x, _SECTION_PX)


## The section itself, to read what it draws.
func section() -> SpotShotSection:
	return _section


## The transducer's heat bar under the section.
func heat_bar() -> Rect2:
	return Rect2(0.0, section_rect().end.y + 6.0, size.x, 6.0)


## The heat's figure beside its words: how hot, and how much a spot shot now
## would firm the guess against one from a cool transducer.
static func heat_figure_text(heat: float, firming: float) -> String:
	return "%d%% · firms ×%.2f" % [roundi(heat * 100.0), firming]


## Whether it shows the emergency store in place of a channel: while the
## Lithocraft runs on it (DiveSimulation.on_emergency_store()).
func on_store() -> bool:
	return sim.on_emergency_store()


## The store's bar, under its figure and caption: filled to what is left.
func store_bar() -> Rect2:
	var top := _TITLE_PX + _GAP_PX + _FIGURE_ROW_PX + _CAPTION_ROW_PX + _GAP_PX
	return Rect2(0.0, top, size.x, 8.0)


## Each Station's draw's bar under its row's words, in STORE_ROWS' order.
func store_draw_bars() -> Array[Rect2]:
	var bars: Array[Rect2] = []
	var y := store_bar().end.y + _GAP_PX
	for i in STORE_ROWS.size():
		bars.append(Rect2(0.0, y + _LINE_PX + 2.0, size.x, 4.0))
		y += _LINE_PX + 2.0 + 4.0 + _GAP_PX
	return bars


## The share of a full emergency store left, 0 to 1.
func store_share() -> float:
	return sim.emergency_store() / sim.emergency_store_capacity()


## Where the Residual is drawn against the Band: under the title, as tall as
## the rest of the panel leaves it.
func plot_rect() -> Rect2:
	var top := _TITLE_PX + _GAP_PX
	return Rect2(0.0, top, size.x, maxf(_PLOT_LEAST_PX, _readout_top() - _GAP_PX - top))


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
	var all: Array[Label] = [_title, _channel, _figure, _figure_legend, _verdict, _caption,
			_band, _wear, _shot_title, _shot_legend, _heat, _heat_figure]
	all.append_array(_store_names)
	all.append_array(_store_draws)
	for button in buttons():
		all.append_array(button.labels())
	return all


func buttons() -> Array[PanelButton]:
	var all: Array[PanelButton] = [_relight, _autopilot]
	return all


## What the crew can point at on the panel, in its own pixels: the
## Residual's close-up, the Band and the Head's wear. Its controls name
## themselves (PanelButton.readings()).
func readings() -> Dictionary:
	var bars := _bars()
	var close_up := Rect2(0.0, 0.0, size.x, bars[0].position.y - _BAR_ROW_PX)
	var shown := {&"emergency_store_detail" if on_store() else &"residual_detail":
			close_up if on_store() else plot_rect(), &"band": bars[0], &"head_wear": bars[1]}
	if shows_spot_shot():
		shown[&"spot_shot_section"] = section_rect()
	return shown


## Brings the writing up to the simulation and redraws: as the left panel
## refreshes.
func refresh() -> void:
	if sim == null or display == null:
		return
	_write()
	_place()
	_section.sim = sim
	_section.visible = shows_spot_shot()
	if _section.visible:
		_section.refresh()
	queue_redraw()


# --- Inside -------------------------------------------------------------------

func _init() -> void:
	clip_contents = true
	_own(_title, StationTheme.PANEL_FONT_SMALL, true, StationTheme.TRACKING_WIDE)
	_own(_channel, StationTheme.PANEL_FONT_SMALL, false, StationTheme.TRACKING_WIDE)
	_own(_figure, StationTheme.PANEL_FONT_FIGURE)
	_own(_figure_legend, StationTheme.PANEL_FONT_UNIT)
	_own(_verdict, StationTheme.PANEL_FONT_UNIT, false, StationTheme.TRACKING_WIDE)
	_own(_caption, StationTheme.PANEL_FONT_SMALL)
	_own(_band, StationTheme.PANEL_FONT_TINY, false, StationTheme.TRACKING)
	_own(_wear, StationTheme.PANEL_FONT_TINY, false, StationTheme.TRACKING)
	_own(_shot_title, StationTheme.PANEL_FONT_SMALL, true, StationTheme.TRACKING_WIDE)
	_own(_shot_legend, StationTheme.PANEL_FONT_SMALL, false, StationTheme.TRACKING_WIDE)
	_own(_heat, StationTheme.PANEL_FONT_TINY, false, StationTheme.TRACKING)
	_own(_heat_figure, StationTheme.PANEL_FONT_TINY)
	_shot_title.text = "SPOT SHOT"
	_shot_legend.text = "AIMS ITSELF AT THE CROSSING"
	add_child(_section)
	for row: Array in STORE_ROWS:
		var name := Label.new()
		var draw := Label.new()
		_own(name, StationTheme.PANEL_FONT_SMALL)
		_own(draw, StationTheme.PANEL_FONT_SMALL)
		name.text = row[1]
		_store_names.append(name)
		_store_draws.append(draw)
	for button in buttons():
		add_child(button)


func _own(label: Label, font_size: int, strong := false, tracking := 0) -> void:
	add_child(label)
	StationTheme.dress(label, StationTheme.NOW, font_size, strong, tracking)


func _mean(label: Label, meaning: StringName) -> void:
	label.theme_type_variation = StationTheme.variation(meaning)


func _write() -> void:
	var lost := sim.plasma_lost()
	var store := on_store()
	for label: Label in _store_names + _store_draws:
		label.visible = store
	_verdict.visible = true
	var standby := channel() == DiveSimulation.CHANNEL_STANDBY
	var band := sim.band()
	var sure := standby and sim.wobble_ahead_sure()
	var residual := sim.residual(channel())
	_title.text = "PREDICTED RESIDUAL" if standby else "RESIDUAL"
	_channel.text = "SELECTED: %s" % ("STANDBY" if standby else "ACTIVE")
	_mean(_channel, StationTheme.LEGEND)
	var odds := sim.standby_odds() if standby else NAN
	_figure.text = figure_text(odds if standby else residual, standby)
	_figure_legend.text = "predicted in" if standby else "at its fullest"
	var doubtful := odds < 0.5 if standby else not is_nan(residual) and residual > band
	_mean(_figure, StationTheme.CAUTION if doubtful else StationTheme.NOW)
	_mean(_figure_legend, StationTheme.LEGEND)
	var said := PlasmaDisplay.verdict(residual, band, sure, standby)
	if lost:
		said = ["PLASMA LOST", StationTheme.WARNING]
	_verdict.text = said[0]
	_mean(_verdict, said[1])
	_caption.text = _caption_text(standby, sure)
	_mean(_caption, StationTheme.LEGEND)
	_band.text = PlasmaDisplay.band_text(band, sim.band_widest())
	_mean(_band, StationTheme.ENGAGED)
	_wear.text = wear_text()
	_mean(_wear, StationTheme.CAUTION if DiveSimulation.CAUSE_WORN in sim.steadiness_causes() else StationTheme.LEGEND)
	_relight.set_state(lost, lost, StationTheme.CAUTION)
	_autopilot.set_state(true, sim.autopilot(DiveSimulation.STATION_REACTOR), StationTheme.ENGAGED)
	_write_spot_shot()
	if store:
		_write_store()


## The spot shot's title and the heat's words, while it is shown: the heat in
## Navigation's words (PlasmaDisplay.transducer_text()), amber past the mark.
func _write_spot_shot() -> void:
	var shown := shows_spot_shot()
	for label: Label in [_shot_title, _shot_legend, _heat, _heat_figure]:
		label.visible = shown
	if not shown:
		return
	var heat := sim.transducer_heat()
	_mean(_shot_legend, StationTheme.LEGEND)
	_heat.text = PlasmaDisplay.transducer_text(heat, sim.transducer_mark(), sim.transducer_locked())
	_heat_figure.text = heat_figure_text(heat, sim.spot_shot_firming())
	for label: Label in [_heat, _heat_figure]:
		_mean(label, StationTheme.CAUTION if heat > sim.transducer_mark() else StationTheme.LEGEND)


## On the store, in place of a channel's: the store left as the figure, how
## long it lasts at every draw and what a relight takes, and each Station's
## draw on it as a share of the Reactor's full output, as the power lines
## read power; the Reactor's row cyan, as this Station's.
func _write_store() -> void:
	var full := sim.reactor_full_output()
	var drawn := 0.0
	for row: Array in STORE_ROWS:
		drawn += sim.store_draw(row[0])
	var low := sim.emergency_store() < sim.relight_cost()
	_title.text = "EMERGENCY STORE"
	_channel.text = "EVERY STATION'S DRAW"
	_figure.text = "%d%%" % roundi(store_share() * 100.0)
	_mean(_figure, StationTheme.CAUTION if low else StationTheme.NOW)
	_figure_legend.text = "of the store"
	_verdict.visible = false
	_caption.text = "%s at %d%% · a relight takes %d%%, chance %d%% (the amber mark)" % [
			PlasmaDisplay.store_lasts_text(sim.emergency_store(), drawn), PowerLine.percent(drawn, full),
			roundi(sim.relight_store_share() * 100.0), roundi(sim.relight_chance() * 100.0)]
	for i in STORE_ROWS.size():
		var mine: bool = STORE_ROWS[i][0] == DiveSimulation.STATION_REACTOR
		_store_draws[i].text = "%d%%" % PowerLine.percent(sim.store_draw(STORE_ROWS[i][0]), full)
		_store_names[i].text = STORE_ROWS[i][1] + (" · THIS STATION" if mine else "")
		for label: Label in [_store_names[i], _store_draws[i]]:
			_mean(label, StationTheme.SELECTED if mine else StationTheme.NOW)


## Under the verdict, dim: how sure STANDBY's scan is and what its figure
## counts, or that ACTIVE's Residual is the one on the Head now.
func _caption_text(standby: bool, sure: bool) -> String:
	if not standby:
		return "ON THE HEAD NOW"
	var scan := PlasmaDisplay.sure_text(sim.wobble_ahead_frequency(), sure)
	if is_nan(sim.wobble_ahead_frequency()):
		return scan
	return scan + " · of the rocks the guess allows, the share the Head bears"


func _place() -> void:
	_title.position = Vector2.ZERO
	_right(_channel, size.x, 0.0)
	# On the store, its figure under the title; else under the plot.
	var top := _TITLE_PX + _GAP_PX if on_store() else _readout_top()
	var figure_high := _figure.get_minimum_size().y
	# The figure's capitals fill its row; its legend sits on its baseline.
	_figure.position = Vector2(0.0, top + (_FIGURE_ROW_PX - figure_high) / 2.0)
	var baseline := _figure.position.y + _baseline(_figure)
	_figure_legend.position = Vector2(_figure.get_minimum_size().x + 6.0, baseline - _baseline(_figure_legend))
	_verdict.position = Vector2(0.0, top + _FIGURE_ROW_PX)
	_caption.position = Vector2(0.0, top + _FIGURE_ROW_PX + (0.0 if on_store() else _VERDICT_ROW_PX))
	_caption.size.x = size.x
	_caption.clip_text = true
	var rows := store_draw_bars()
	for i in rows.size():
		var y := rows[i].position.y - _LINE_PX - 2.0
		_store_names[i].position = Vector2(0.0, y)
		_right(_store_draws[i], size.x, y)
	var bars := _bars()
	_band.position = Vector2(bars[0].position.x, bars[0].position.y - _band.get_minimum_size().y - 1.0)
	_wear.position = Vector2(bars[1].position.x, bars[1].position.y - _wear.get_minimum_size().y - 1.0)
	if shows_spot_shot():
		var shot := section_rect()
		_shot_title.position = Vector2(0.0, shot.position.y - _TITLE_PX - 4.0)
		_right(_shot_legend, size.x, shot.position.y - _TITLE_PX - 4.0)
		_section.position = shot.position
		_section.size = shot.size
		var words := heat_bar().end.y + 2.0
		_heat.position = Vector2(0.0, words)
		_right(_heat_figure, size.x, words)
	var x := 0.0
	for button in buttons():
		button.position = Vector2(x, size.y - PanelButton.HEIGHT_PX)
		button.size = Vector2(button.get_combined_minimum_size().x, PanelButton.HEIGHT_PX)
		x += button.size.x + 6.0


## Where the readout under the plot starts: what the spot shot, the bars and
## the controls leave above them.
func _readout_top() -> float:
	var under := _shot_bottom()
	if shows_spot_shot():
		under -= _HEAT_ROW_PX + _SECTION_PX + 4.0 + _TITLE_PX + _GAP_PX
	return under - _CAPTION_ROW_PX - _VERDICT_ROW_PX - _FIGURE_ROW_PX


## Where what sits over the bars ends: the readout, or the spot shot's heat
## row under it.
func _shot_bottom() -> float:
	return _bars()[0].position.y - _BAR_ROW_PX + 8.0 - _GAP_PX


## The Band's bar and the wear's, side by side over the controls.
func _bars() -> Array[Rect2]:
	var top := size.y - PanelButton.HEIGHT_PX - _GAP_PX - 8.0
	var half := (size.x - 2.0 * _GAP_PX) / 2.0
	var bars: Array[Rect2] = [Rect2(0.0, top, half, 6.0), Rect2(half + 2.0 * _GAP_PX, top, half, 6.0)]
	return bars


## A Label's baseline under its top, in pixels.
func _baseline(label: Label) -> float:
	var font := label.get_theme_font(&"font")
	var font_size := label.get_theme_font_size(&"font_size")
	return font.get_ascent(font_size) + (label.get_minimum_size().y - font.get_height(font_size)) / 2.0


func _right(label: Label, x: float, y: float) -> void:
	label.position = Vector2(x - label.get_minimum_size().x, y)


func _draw() -> void:
	if sim == null or display == null:
		return
	var bars := _bars()
	_draw_bar(bars[0], band_share(), StationTheme.ENGAGED_COLOUR)
	_draw_bar(bars[1], sim.head_wear(), StationTheme.colour(StationTheme.CAUTION
			if DiveSimulation.CAUSE_WORN in sim.steadiness_causes() else StationTheme.NOW))
	if on_store():
		_draw_store()
		return
	if shows_spot_shot():
		_draw_bar(heat_bar(), clampf(sim.transducer_heat(), 0.0, 1.0), StationTheme.CAUTION_COLOUR
				if sim.transducer_heat() > sim.transducer_mark() else StationTheme.SELECTED_COLOUR,
				sim.transducer_mark())
	var plot := plot_rect()
	PlasmaDisplay.draw_plot(self, plot, _GRID)
	if sim.plasma_lost():
		return
	var standby := channel() == DiveSimulation.CHANNEL_STANDBY
	var sure := sim.wobble_ahead_sure()
	PlasmaDisplay.draw_band(self, plot, sim.band(), sim.band_widest(), RESIDUAL_SCALE,
			"BAND" if sure or not standby else "")
	if not standby:
		var residual := sim.residual(DiveSimulation.CHANNEL_ACTIVE)
		PlasmaDisplay.draw_trace(self, residual_points(), StationTheme.CAUTION_COLOUR
				if not is_nan(residual) and residual > sim.band() else StationTheme.NOW_COLOUR, _RESIDUAL_PX)
		return
	var waves := display.traced(DiveSimulation.CHANNEL_STANDBY)
	var fan := residual_fan()
	var faint := PlasmaDisplay.spread_alpha(fan.size()) * 1.4
	for i in fan.size():
		var colour := StationTheme.NOW_COLOUR if waves.inside[i] else StationTheme.CAUTION_COLOUR
		PlasmaDisplay.draw_trace(self, fan[i], StationTheme.faded(colour, faint), _SPREAD_PX)
	if not sure and not fan.is_empty():
		# Until the guess is sure the Band goes unnamed: its edges say what
		# they mean.
		var top := band_edges().x
		var green := StationTheme.faded(StationTheme.ENGAGED_COLOUR, 0.8)
		PlasmaDisplay.draw_caption(self, Vector2(plot.end.x - 6.0, top - 4.0), "the Head bears inside", green, true)
		PlasmaDisplay.draw_caption(self, Vector2(plot.end.x - 6.0, plot.position.y + 12.0), "wears outside", green, true)


## A bar filled to `share`, in `colour`, as the prototypes draw one: a slim
## box on the glass (StationTheme.draw_bar()).
func _draw_bar(bar: Rect2, share: float, colour: Color, mark := -1.0) -> void:
	StationTheme.draw_bar(self, bar, share, colour, mark)


## The emergency store close up: its bar, amber below a relight's pulse and
## marked where one takes it, then each Station's draw as a bar of the
## Reactor's full output, the Reactor's cyan.
func _draw_store() -> void:
	var low := sim.emergency_store() < sim.relight_cost()
	_draw_bar(store_bar(), store_share(), StationTheme.CAUTION_COLOUR if low else StationTheme.NOW_COLOUR,
			sim.relight_store_share())
	var full := sim.reactor_full_output()
	var rows := store_draw_bars()
	for i in rows.size():
		var station: StringName = STORE_ROWS[i][0]
		_draw_bar(rows[i], sim.store_draw(station) / full, StationTheme.SELECTED_COLOUR
				if station == DiveSimulation.STATION_REACTOR else StationTheme.NOW_COLOUR)
