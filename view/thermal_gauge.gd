## The hull close up (#196): the HULL strip's close-up on Thermal's right
## panel (ThermalDetail), the hull's temperature against what it bears, which
## way it is going, and its wear, in the pair's look.
##
##   the figure  the hull's temperature in °C (vessel_temperature(), kept in
##               kelvin by the simulation: celsius()),
##               large, in the colour of the range it is in (range_of()); at
##               its right the hull's wear (creep) as a bar and a share.
##   the caption which way it is going and how fast (hull_warming_rate()),
##               RISING, FALLING or STEADY, and the two thresholds.
##   the scale   a bar along a scale in °C filled to the hull's
##               temperature. The amber range starts at
##               hull_warning_temperature() and the red at
##               hull_damage_temperature(), the simulation's own thresholds:
##               in the amber the heat warning is on, in the red the hull
##               creeps. Over it the trend arrow, an airliner's speed trend
##               arrow: from the hull's place to where it will be in
##               TREND_AHEAD_S at the rate it is changing now, in the colour
##               of the range its tip reaches. Under it the °C marks.
##   the foot    the hull's integrity and how fast it is creeping
##               (hull_integrity(), hull_creep_rate()), and the Medium round
##               the hull.
##
## The hull's history, the prototype's chart, is under it (ThermalDetail,
## from ThermalStation's ReadingHistory); the gauge itself keeps no state. It
## reads only the simulation; its colours are StationTheme's.
class_name ThermalGauge
extends Control

## The cool end of the scale, in kelvin: below any rock the first dive meets.
const SCALE_FROM_K := 250.0
## How far past the temperature the hull bears the scale runs, as a share of
## the scale below it, so the red range has room and an overheating hull
## still moves along it.
const PAST_LIMIT := 0.3
## A marked temperature every this many degrees along the scale.
const TICK_EVERY_C := 100.0
## The kelvin at 0 °C: the simulation keeps kelvin, the panels show °C.
const ZERO_CELSIUS_K := 273.15
## The trend arrow reaches to where the hull will be this many seconds on.
const TREND_AHEAD_S := 30.0
## A hull changing slower than this, in kelvin per second, reads as steady.
const STEADY_K_PER_S := 0.05
## A rate in K/s (the same as °C/s) as the panel shows it, per minute.
const PER_MIN := 60.0
## Hull creep as the panel shows it, percent of the hull a minute, per unit
## of hull_creep_rate() (a share of the hull a second).
const PERCENT_PER_MIN := 100.0 * 60.0

## The parts' heights and the gaps after them, top to bottom, in the panel's
## pixels: the figure, the caption, the trend's lane, the scale's bar, its
## marks, the foot.
const _HEIGHTS: Array[float] = [50.0, 16.0, 12.0, 22.0, 22.0, 16.0]
const _GAPS: Array[float] = [0.0, 12.0, 0.0, 0.0, 10.0, 0.0]
## The wear's block at the right of the figure, as wide as this.
const _WEAR_PX := 190.0

var sim: DiveSimulation


# --- What it shows, read from the simulation --------------------------------

## A temperature the simulation gives in kelvin, in °C as the panels show it.
static func celsius(kelvin: float) -> float:
	return kelvin - ZERO_CELSIUS_K


## A temperature as the panels write it: "319" (°C, whole degrees).
static func degrees(kelvin: float) -> String:
	return "%d" % roundi(celsius(kelvin))


## The scale's ends in kelvin.
func scale_from() -> float:
	return SCALE_FROM_K


func scale_to() -> float:
	var bears := sim.hull_damage_temperature()
	return bears + (bears - SCALE_FROM_K) * PAST_LIMIT


## Where a temperature stands along the scale, 0 (its cool end) to 1; one off
## the scale is pinned to the nearer end.
func place(kelvin: float) -> float:
	return clampf(inverse_lerp(scale_from(), scale_to(), kelvin), 0.0, 1.0)


## The temperature at a place along the scale.
func kelvin_at(along: float) -> float:
	return lerpf(scale_from(), scale_to(), along)


## Where the hull stands along the scale now.
func needle() -> float:
	return place(sim.vessel_temperature())


## Where the amber range starts along the scale, and the red.
func caution_from() -> float:
	return place(sim.hull_warning_temperature())


func warning_from() -> float:
	return place(sim.hull_damage_temperature())


## What a hull at this temperature means, as StationTheme has it: a warning
## above what it bears (it creeps), a caution from the warning temperature,
## else simply what is happening now.
func range_of(kelvin: float) -> StringName:
	if kelvin > sim.hull_damage_temperature():
		return StationTheme.WARNING
	if kelvin >= sim.hull_warning_temperature():
		return StationTheme.CAUTION
	return StationTheme.NOW


## What the hull's temperature means now.
func meaning() -> StringName:
	return range_of(sim.vessel_temperature())


## Which way the hull is going: 1 rising, -1 falling, 0 steady.
func trend() -> int:
	var rate := sim.hull_warming_rate()
	return 0 if absf(rate) < STEADY_K_PER_S else signi(roundi(signf(rate)))


## Where along the scale the hull will be TREND_AHEAD_S on at the rate it is
## changing now: the trend arrow's tip. The needle itself while steady.
func trend_place() -> float:
	if trend() == 0:
		return needle()
	return place(sim.vessel_temperature() + sim.hull_warming_rate() * TREND_AHEAD_S)


## Which way the hull is going, in words: RISING or FALLING and how fast, or
## STEADY.
func trend_words() -> String:
	match trend():
		1:
			return "RISING %.0f °C/min" % (sim.hull_warming_rate() * PER_MIN)
		-1:
			return "FALLING %.0f °C/min" % absf(sim.hull_warming_rate() * PER_MIN)
	return "STEADY"


## What the wear means: a warning while the hull creeps now, else simply
## what has happened.
func wear_meaning() -> StringName:
	return StationTheme.WARNING if sim.hull_creep_rate() > 0.0 else StationTheme.NOW


## The foot's words: the hull's integrity and its creep.
func integrity_words() -> String:
	return "INTEGRITY %.1f%%  creep %.2f%%/min" % [sim.hull_integrity() * 100.0,
			sim.hull_creep_rate() * PERCENT_PER_MIN]


# --- Where it draws ---------------------------------------------------------

## Its parts, top to bottom, each a rectangle in its own pixels: the figure's
## row, the caption, the lane the trend arrow runs in, the scale's bar, its
## marks, and the foot.
func parts() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var y := 0.0
	for i in _HEIGHTS.size():
		rects.append(Rect2(0.0, y, size.x, _HEIGHTS[i]))
		y += _HEIGHTS[i] + _GAPS[i]
	return rects


## The height its parts take.
static func height() -> float:
	var total := 0.0
	for i in _HEIGHTS.size():
		total += _HEIGHTS[i] + _GAPS[i]
	return total


## The wear's bar, at the right of the figure's row.
func wear_bar() -> Rect2:
	var row := parts()[0]
	return Rect2(row.end.x - _WEAR_PX, row.end.y - 14.0, _WEAR_PX, 8.0)


## What the crew can point at on it, in its own pixels: the hull close up.
func readings() -> Dictionary:
	var rects := parts()
	return {&"hull_detail": rects[0].merge(rects[rects.size() - 1])}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if sim == null:
		return
	var rects := parts()
	_draw_figure(rects[0])
	_draw_caption(rects[1])
	_draw_trend_arrow(rects[2])
	_draw_scale(rects[3])
	_draw_marks(rects[4])
	_draw_foot(rects[5])


## "261 °C", large in the colour of its range, and the wear at the right.
func _draw_figure(row: Rect2) -> void:
	var font := StationTheme.font()
	var base := row.end.y - 6.0
	var number := degrees(sim.vessel_temperature())
	draw_string(font, Vector2(row.position.x, base), number, HORIZONTAL_ALIGNMENT_LEFT, -1,
			StationTheme.PANEL_FONT_FIGURE, StationTheme.colour(meaning()))
	var x := row.position.x + font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1,
			StationTheme.PANEL_FONT_FIGURE).x + 8.0
	draw_string(font, Vector2(x, base - 6.0), "°C", HORIZONTAL_ALIGNMENT_LEFT, -1, StationTheme.PANEL_FONT_UNIT,
			StationTheme.LEGEND_COLOUR)
	var bar := wear_bar()
	var words := bar.position.y - 4.0
	draw_string(font, Vector2(bar.position.x, words), "WEAR (creep)", HORIZONTAL_ALIGNMENT_LEFT, -1,
			StationTheme.PANEL_FONT_TINY, StationTheme.LEGEND_COLOUR)
	draw_string(font, Vector2(bar.position.x, words), "%d%%" % roundi(sim.vessel_wear() * 100.0),
			HORIZONTAL_ALIGNMENT_RIGHT, bar.size.x, StationTheme.PANEL_FONT_TINY, StationTheme.colour(wear_meaning()))
	StationTheme.draw_bar(self, bar, sim.vessel_wear(), StationTheme.colour(wear_meaning()))


## Which way the hull goes, in its range's colour, then the thresholds, dim.
func _draw_caption(row: Rect2) -> void:
	var font := StationTheme.font()
	var base := row.position.y + 11.0
	var going := trend_words()
	draw_string(font, Vector2(row.position.x, base), going, HORIZONTAL_ALIGNMENT_LEFT, -1,
			StationTheme.PANEL_FONT_SMALL, StationTheme.colour(range_of(kelvin_at(trend_place()))))
	var x := row.position.x + font.get_string_size(going, HORIZONTAL_ALIGNMENT_LEFT, -1, StationTheme.PANEL_FONT_SMALL).x
	draw_string(font, Vector2(x, base), " · warns at %s °C · bears %s °C" % [degrees(sim.hull_warning_temperature()),
			degrees(sim.hull_damage_temperature())], HORIZONTAL_ALIGNMENT_LEFT, row.end.x - x,
			StationTheme.PANEL_FONT_SMALL, StationTheme.LEGEND_COLOUR)


## The trend arrow, in its lane over the bar: from the hull's place to where
## it is heading, in the colour of the range its tip lies in.
func _draw_trend_arrow(lane: Rect2) -> void:
	if trend() == 0:
		return
	var from := lane.position.x + lane.size.x * needle()
	var to := lane.position.x + lane.size.x * trend_place()
	var colour := StationTheme.colour(range_of(kelvin_at(trend_place())))
	var mid := lane.position.y + lane.size.y / 2.0
	var head := minf(lane.size.y, absf(to - from))
	var toward := signf(to - from)
	draw_line(Vector2(from, mid), Vector2(to - toward * head, mid), colour, maxf(2.0, lane.size.y / 4.0))
	draw_colored_polygon(PackedVector2Array([Vector2(to, mid),
			Vector2(to - toward * head, lane.position.y), Vector2(to - toward * head, lane.end.y)]), colour)


## The scale's bar on the glass: its ranges behind, filled to the hull's
## temperature, the needle at the fill's end.
func _draw_scale(bar: Rect2) -> void:
	draw_style_box(StationTheme.panel_box(StationTheme.GLASS_COLOUR, StationTheme.GRID_STRONG_COLOUR, 1, 3),
			bar.grow(1.0))
	var amber := bar.position.x + bar.size.x * caution_from()
	var red := bar.position.x + bar.size.x * warning_from()
	draw_rect(Rect2(amber, bar.position.y, red - amber, bar.size.y), StationTheme.faded(StationTheme.CAUTION_COLOUR, 0.2))
	draw_rect(Rect2(red, bar.position.y, bar.end.x - red, bar.size.y), StationTheme.faded(StationTheme.WARNING_COLOUR, 0.2))
	var at := bar.position.x + bar.size.x * needle()
	var inset := bar.size.y * 0.3
	draw_rect(Rect2(bar.position.x, bar.position.y + inset, at - bar.position.x, bar.size.y - 2.0 * inset),
			StationTheme.faded(StationTheme.colour(meaning()), 0.75))
	# The ranges' edges stay in sight over the fill.
	draw_dashed_line(Vector2(amber, bar.position.y), Vector2(amber, bar.end.y), StationTheme.CAUTION_COLOUR, 1.0, 3.0)
	draw_dashed_line(Vector2(red, bar.position.y), Vector2(red, bar.end.y), StationTheme.WARNING_COLOUR, 1.0, 3.0)
	draw_line(Vector2(at, bar.position.y - 3.0), Vector2(at, bar.end.y + 3.0), StationTheme.NOW_COLOUR, 2.0)


## Under the bar: a tick and its degrees every TICK_EVERY_C, and the two
## thresholds named in their own colours, which a tick's number gives way to.
func _draw_marks(row: Rect2) -> void:
	var font := StationTheme.font()
	var tiny := StationTheme.PANEL_FONT_TINY
	var base := row.position.y + 6.0 + font.get_ascent(tiny)
	var taken: Array[Rect2] = []
	var named := [
		[sim.hull_damage_temperature(), "BEARS %s" % degrees(sim.hull_damage_temperature()), StationTheme.WARNING_COLOUR, false],
		[sim.hull_warning_temperature(), "WARNS %s" % degrees(sim.hull_warning_temperature()), StationTheme.CAUTION_COLOUR, true],
	]
	for mark: Array in named:
		var x: float = row.position.x + row.size.x * place(mark[0])
		var width := font.get_string_size(mark[1], HORIZONTAL_ALIGNMENT_LEFT, -1, tiny).x
		# The warning's name ends at its edge, the limit's starts at its own,
		# so the two never run into each other however close the thresholds.
		var from := x - width - 4.0 if mark[3] else x + 4.0
		draw_line(Vector2(x, row.position.y), Vector2(x, row.position.y + 6.0), mark[2], 1.0)
		draw_string(font, Vector2(from, base), mark[1], HORIZONTAL_ALIGNMENT_LEFT, -1, tiny, mark[2])
		taken.append(Rect2(from, row.position.y, width, row.size.y).grow_individual(6.0, 0.0, 6.0, 0.0))
	var tick := ceilf(celsius(scale_from()) / TICK_EVERY_C) * TICK_EVERY_C
	while tick + ZERO_CELSIUS_K <= scale_to():
		var x := row.position.x + row.size.x * place(tick + ZERO_CELSIUS_K)
		var text := "%d" % roundi(tick)
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, tiny).x
		var from := clampf(x - width / 2.0, row.position.x, row.end.x - width)
		var box := Rect2(from, row.position.y, width, row.size.y)
		draw_line(Vector2(x, row.position.y), Vector2(x, row.position.y + 4.0), StationTheme.LEGEND_COLOUR, 1.0)
		if not taken.any(func(other: Rect2) -> bool: return other.intersects(box)):
			draw_string(font, Vector2(from, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, tiny,
					StationTheme.LEGEND_COLOUR)
		tick += TICK_EVERY_C


## The hull's integrity and creep (a warning while it creeps), and the
## Medium round it at the right.
func _draw_foot(row: Rect2) -> void:
	var font := StationTheme.font()
	var base := row.position.y + 11.0
	draw_string(font, Vector2(row.position.x, base), integrity_words(), HORIZONTAL_ALIGNMENT_LEFT, -1,
			StationTheme.PANEL_FONT_SMALL, StationTheme.colour(wear_meaning()))
	draw_string(font, Vector2(row.position.x, base), "Medium %s °C" % degrees(sim.surroundings_temperature()),
			HORIZONTAL_ALIGNMENT_RIGHT, row.size.x, StationTheme.PANEL_FONT_SMALL, StationTheme.LEGEND_COLOUR)

