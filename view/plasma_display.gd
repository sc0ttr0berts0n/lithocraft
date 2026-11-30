## The Reactor Station's left panel (#184, the prototype's variant A, Two
## lanes; its look #218): in the body of its screen's frame, the Shift dial's
## two channels as stacked lanes, the Boundary countdown with its shift
## lights, and the Reactor's controls. The selected lane's close-up is the
## right panel (ReactorDetail), which this one keeps up to date.
##
## Two lanes, ACTIVE over STANDBY, like an airliner radio's active and standby
## frequencies, each a box (cyan edged on the one the Reactor's controls tune)
## with its names in a narrow column at the left and its plots filling the
## rest, as the prototype has them:
##
##   the names   the lane's name, marked TUNING on the one the controls tune,
##               then its two waves by name in their own colours: the WOBBLE
##               (white: what is happening; STANDBY's is the WOBBLE GUESS, the
##               scan's, which has no numbers) and the COUNTER-WAVE (cyan:
##               what the crew has selected) with its numbers, dim; then
##               ACTIVE's Residual and whether it is IN BAND, or STANDBY's
##               scan and its prediction, whose fan is on the right panel.
##               Clicking the names picks the lane (PanelButton.for_channel()).
##   ACTIVE      its Wobble and Counter-wave drawn over one another, then its
##               RESIDUAL, the two summed, against the BAND, a green strip
##               about the middle line: white inside it, amber once it reaches
##               outside. Flat when the cancelling is perfect, a wave of one
##               size when the amplitude is off, one that swells and fades
##               when the frequency is off.
##   STANDBY     the scan's guess of the Wobble ahead, drawn as many faint
##               candidate Wobbles under its Counter-wave, a trace as wide as
##               the spread, narrowing as the Boundary ahead is better scanned
##               (#174).
##
## The guess prints no frequency or amplitude, and nothing here says BAND for
## STANDBY until the guess is sure, so the screen never gives the answer
## away: tuning is matching the trace and narrowing the fan.
##
## Under the lanes: the countdown's track, NOW at its left, the Boundary
## coming down it (the shift lights take its place for the last seconds,
## ShiftLights: all green within the confinement time either side of the
## crossing, a miss flashing after); under it the countdown with its
## plus-or-minus, giving way to "BOUNDARY CROSSED" and the swap's key while
## the Residual is outside the Band after a crossing; then the controls, each
## showing its key (PanelButton): TUNING, the FREQ and AMP groups and SHIFT
## (amber while a crossing wants it), the Reactor's PULSE on the right panel.
##
## The look is the prototype's (#218): small dim names so the instruments
## dominate, hairline traces over a faint grid on dark glass, quiet controls.
##
## Every wave is the simulation's own (DiveSimulation.waves()) on the dive's
## clock, and the Band is band() at the Residual's own scale, so the picture
## is what wears the Head and a still of it is the dive at that moment. It
## reads only the simulation and keeps no state but its pace. Its writing is
## Labels under the pair's Theme; its colours are StationTheme's.
class_name PlasmaDisplay
extends Control

## Seconds of wave across a plot, the newest at the right: about three
## cycles of a Wobble near 1.2 Hz, as the prototype shows, so the guess's fan
## reads as a few waves and not a busy weave.
const SPAN_S := 2.5
## The value drawn at the edge of a waves plot: a little more than the
## biggest Wobble.
const WAVE_SCALE := 1.25
## The value drawn at the edge of a Residual plot. Smaller than WAVE_SCALE,
## so the Band is wide enough to judge by; a Residual past it is pinned to
## the edge, far outside the Band either way.
const RESIDUAL_SCALE := 0.5
## The seconds the countdown's track runs from NOW at its left.
const TRACK_S := 120.0
## The track opens out toward NOW, as a logarithm of the seconds: these many
## seconds off take as much of it as twice as many beyond them, so the last
## seconds before a Boundary are wide enough to aim a Shift by. Ten seconds
## off stands mid-way.
const TRACK_NEAR_S := 1.0
## The seconds off at which the track is marked, NOW and its far end among
## them.
const TRACK_MARKS_S: Array[float] = [0.0, 1.0, 10.0, 60.0, TRACK_S]
## The mark on the lane the Reactor's controls tune.
const TUNING := "TUNING"
## How strongly the many faint lines of a spread (STANDBY's guess, the right
## panel's fan) are drawn together: each line is this over their number, so
## where they crowd together reads brightest, as the prototype's 48 lines at
## 0.09 each; never fainter than _FAINTEST nor stronger than _FAINT_MOST.
const SPREAD_STRENGTH := 4.3
const _FAINTEST := 0.09
const _FAINT_MOST := 0.4

## The lanes, top to bottom: the channel and the name written on it.
const _LANES := [[DiveSimulation.CHANNEL_ACTIVE, "ACTIVE"], [DiveSimulation.CHANNEL_STANDBY, "STANDBY"]]
## Points along a drawn wave.
const _STEPS := 240
## The layout, in the panel's pixels (the prototype's CSS pixels): a lane's
## padding, its names' column, the gap between plots and between parts, the
## countdown's track row and its writing's, and the controls' row.
const _LANE_PAD_PX := 8.0
const _NAMES_PX := 128.0
const _PLOT_GAP_PX := 6.0
const _GAP_PX := 8.0
const _TRACK_ROW_PX := 16.0
const _COUNT_ROW_PX := 16.0
const _CONTROLS_PX := PanelButton.HEIGHT_PX
## The names' rows at their most apart: the prototype's line height.
const _ROW_MOST_PX := 17.6
## The share of ACTIVE's plots' width its waves plot takes; its Residual's
## has the rest (the prototype's 1.6 to 1).
const _WAVES_SHARE := 1.6 / 2.6
## The plots' grids, divisions across and down: ACTIVE's waves and Residual,
## STANDBY's guess (the prototype's).
const _WAVES_GRID := Vector2i(8, 4)
const _RESIDUAL_GRID := Vector2i(4, 4)
const _GUESS_GRID := Vector2i(12, 4)
## The traces' widths, in the panel's pixels: a wave, the Counter-wave over
## a guess, the Residual, one of a spread's many lines.
const _WAVE_PX := 1.5
const _COUNTER_PX := 1.8
const _RESIDUAL_PX := 2.5
const _SPREAD_PX := 1.2

var sim: DiveSimulation
## The right panel, brought up to date with this one (refresh()).
var detail: ReactorDetail

## Each lane's writing, by channel: {name, tuning, wobble, counter,
## counter_numbers, source, residual, band}.
var _lanes := {}
## Each lane's place to click, by channel.
var _picks := {}
var _boundary := Label.new()
var _swap := Label.new()
var _now := Label.new()
var _far := Label.new()
var _lost := Label.new()
var _lights := ShiftLights.new()
## The controls, left to right, and the names of the two groups.
var _select := PanelButton.for_key("TUNING", &"select_channel", 0)
var _frequency_name := PanelButton.group_name("FREQ")
var _frequency_down := PanelButton.for_key("−", &"tune_frequency", 0)
var _frequency_up := PanelButton.for_key("+", &"tune_frequency", 1)
var _amplitude_name := PanelButton.group_name("AMP")
var _amplitude_down := PanelButton.for_key("−", &"tune_amplitude", 0)
var _amplitude_up := PanelButton.for_key("+", &"tune_amplitude", 1)
var _shift := PanelButton.for_key("SHIFT", &"shift", 0)
## The groups' boxes, as last placed.
var _groups: Array[Rect2] = []
## Each channel's waves as last fetched (DiveSimulation.waves()), kept until
## the next refresh() so both panels draw from one fetch.
var _traced := {}
## How often it brings itself up to the simulation: every frame while the
## crew is at the Reactor, a few times a second while they are not.
var _pace := ScreenPace.new()


# --- What it reads, as words --------------------------------------------------

## A wave's frequency and amplitude, or a dash for one there is no scan of:
## for a Counter-wave, never for the scan's guess.
static func wave_text(frequency: float, amplitude: float) -> String:
	if is_nan(frequency):
		return "—"
	return "%.2f Hz · %.2f" % [frequency, amplitude]


## ACTIVE's Residual at its fullest, over its plot; none while no Wobble
## reaches the plasma (a Glide, and the idle after it: NAN).
static func residual_text(residual: float) -> String:
	if is_nan(residual):
		return "RESIDUAL —"
	return "RESIDUAL %.2f" % residual


## STANDBY's predicted Residual, as the odds (0 to 1) that it stays inside
## the Band against the rocks the guess allows; a dash with no scan (NAN).
static func predicted_text(odds: float) -> String:
	if is_nan(odds):
		return "PREDICTED —"
	return "PREDICTED %d%% IN" % roundi(odds * 100.0)


## Whether the scan is `sure` of its guess of the Wobble ahead, or that there
## is no scan (a NAN frequency). Its width on the screen says how sure.
static func sure_text(frequency: float, sure: bool) -> String:
	if is_nan(frequency):
		return "NO SCAN AHEAD"
	return "GUESS SURE" if sure else "GUESS UNSURE"


## A lane's verdict as [words, meaning]: whether its Residual at its fullest
## is inside the Band. A `predicted` one (STANDBY's) is only as true as the
## scan: with no scan (NAN) there is none, and until the guess is `sure` it
## names no Band and asks for pulses, the odds standing alone.
static func verdict(residual: float, band: float, sure: bool, predicted: bool) -> Array:
	if not predicted and is_nan(residual):
		return ["NO WOBBLE ON THE PLASMA", StationTheme.LEGEND]
	if not predicted:
		return ["RESIDUAL OUT OF THE BAND", StationTheme.CAUTION] if residual > band \
				else ["RESIDUAL INSIDE THE BAND", StationTheme.NOW]
	if is_nan(residual):
		return ["NO SCAN: NO PREDICTION", StationTheme.LEGEND]
	if not sure:
		return ["PULSE TO FIRM THE GUESS", StationTheme.LEGEND]
	if residual > band:
		return ["PREDICTED OUT OF THE BAND", StationTheme.CAUTION]
	return ["PREDICTED INSIDE THE BAND", StationTheme.NOW]


## The Boundary countdown: the best figure and its plus-or-minus in seconds,
## or beyond `cap` seconds (INF: the scan cannot say better).
static func countdown_text(seconds: float, doubt: float, cap: float) -> String:
	if is_inf(seconds):
		return "BOUNDARY > %d min" % roundi(cap / 60.0)
	return "BOUNDARY IN %d s ±%d" % [roundi(seconds), ceili(doubt)]


## The Band beside the widest it can be.
static func band_text(band: float, widest: float) -> String:
	return "BAND %.2f OF %.2f" % [band, widest]


## Where along the countdown's track a Boundary `seconds` off stands: 0 at
## NOW, 1 at TRACK_S and beyond, opening out toward NOW (TRACK_NEAR_S).
static func track_place(seconds: float) -> float:
	if is_inf(seconds):
		return 1.0
	return clampf(log(1.0 + maxf(seconds, 0.0) / TRACK_NEAR_S) / log(1.0 + TRACK_S / TRACK_NEAR_S),
			0.0, 1.0)


## The height on the screen of a wave's `value` in `plot`, with `full_scale`
## at the plot's top edge and its negative at the bottom; a value beyond is
## pinned to the edge.
static func value_y(plot: Rect2, value: float, full_scale: float) -> float:
	return plot.get_center().y - plot.size.y / 2.0 * clampf(value / full_scale, -1.0, 1.0)


## One wave's `values` across `plot`, oldest at the left, at `full_scale`;
## empty for a wave the simulation cannot give (NAN).
static func line(plot: Rect2, values: PackedFloat64Array, full_scale: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var last := values.size() - 1
	for i in values.size():
		if is_nan(values[i]):
			return PackedVector2Array()
		points.append(Vector2(plot.position.x + plot.size.x * float(i) / last,
				value_y(plot, values[i], full_scale)))
	return points


## How strongly each of `count` lines of a spread is drawn (SPREAD_STRENGTH).
static func spread_alpha(count: int) -> float:
	return clampf(SPREAD_STRENGTH / maxf(count, 1), _FAINTEST, _FAINT_MOST)


# --- What it shows, read from the simulation ----------------------------------

## Under the lanes: the countdown, or that the Boundary is crossed, from the
## crossing until the Residual is back inside the Band.
func boundary_text() -> String:
	if sim.settling_in():
		return "BOUNDARY CROSSED"
	return countdown_text(sim.boundary_countdown(), sim.boundary_countdown_doubt(),
			sim.boundary_countdown_cap())


## Beside that, once crossed: the key that swaps STANDBY in. "" before.
func swap_text() -> String:
	return "%s SWAPS STANDBY IN" % KeyMap.label(&"shift") if sim.settling_in() else ""


func boundary_meaning() -> StringName:
	return StationTheme.CAUTION if sim.settling_in() else StationTheme.NOW


## The shift lights' reading now (ShiftLights.reading()): toward the
## Boundary ahead, or, once crossed, by how long the Residual has stood
## outside the Band. Dark with the plasma lost or no Wobble on it.
func shift_lights() -> Dictionary:
	if sim.plasma_lost() or is_nan(sim.residual(DiveSimulation.CHANNEL_ACTIVE)):
		return ShiftLights.reading(INF, sim.confinement_time())
	return ShiftLights.reading(sim.boundary_countdown(), sim.confinement_time(), sim.settling_in(),
			sim.mismatched_for())


## Where lane `index` lies, its box: the lanes share the height over the
## foot, a gap between them.
func lane_rect(index: int) -> Rect2:
	var height := (size.y - _foot_px() - _GAP_PX * (_LANES.size() - 1)) / _LANES.size()
	return Rect2(0.0, (height + _GAP_PX) * index, size.x, height)


## Where a channel's Wobble and Counter-wave are drawn: beside ACTIVE's
## Residual, or the whole of STANDBY's lane, whose Residual is the right
## panel's.
func waves_plot(channel: StringName) -> Rect2:
	var room := _plots(channel)
	if channel == DiveSimulation.CHANNEL_STANDBY:
		return room
	return Rect2(room.position, Vector2(roundf((room.size.x - _PLOT_GAP_PX) * _WAVES_SHARE), room.size.y))


## Where ACTIVE's Residual is drawn against the Band; nowhere on STANDBY's
## lane (an empty Rect2): its predicted Residual is the right panel's.
func residual_plot(channel: StringName) -> Rect2:
	if channel == DiveSimulation.CHANNEL_STANDBY:
		return Rect2()
	var room := _plots(channel)
	var from := waves_plot(channel).end.x + _PLOT_GAP_PX
	return Rect2(from, room.position.y, room.end.x - from, room.size.y)


## The drawn Band's top and bottom edges in ACTIVE's Residual plot, as
## Vector2(top, bottom): band() either side of the middle line, at the
## Residual's scale.
func band_edges(channel: StringName) -> Vector2:
	var plot := residual_plot(channel)
	return Vector2(value_y(plot, sim.band(), RESIDUAL_SCALE), value_y(plot, -sim.band(), RESIDUAL_SCALE))


## ACTIVE's Residual as it is drawn, oldest to newest; empty when the
## simulation has none to give, and on STANDBY.
func residual_points(channel: StringName) -> PackedVector2Array:
	if channel == DiveSimulation.CHANNEL_STANDBY:
		return PackedVector2Array()
	return line(residual_plot(channel), traced(channel).residual, RESIDUAL_SCALE)


## STANDBY's guess as it is drawn: one line for each Wobble it allows that is
## drawn, together a trace as wide as its spread; empty on ACTIVE and with no
## scan.
func guess_trace(channel: StringName) -> Array[PackedVector2Array]:
	var lines: Array[PackedVector2Array] = []
	for values: PackedFloat64Array in traced(channel).guesses:
		lines.append(line(waves_plot(channel), values, WAVE_SCALE))
	return lines


## A channel's waves from SPAN_S seconds ago to now (DiveSimulation.waves()),
## fetched once a refresh() for both panels.
func traced(channel: StringName) -> Dictionary:
	if not _traced.has(channel):
		_traced[channel] = sim.waves(channel, SPAN_S, _STEPS)
	return _traced[channel]


## The words on a channel's lane that are showing.
func lane_texts(channel: StringName) -> PackedStringArray:
	return _showing(_lanes[channel].values())


## Every word on the panel that is showing, its controls' among them.
func texts() -> PackedStringArray:
	return _showing(labels())


## Every Label of the panel, showing or not, its controls' among them.
func labels() -> Array[Label]:
	var all: Array[Label] = [_boundary, _swap, _now, _far, _lost, _frequency_name, _amplitude_name]
	for lane: Dictionary in _lanes.values():
		for label: Label in lane.values():
			all.append(label)
	for button in buttons():
		all.append_array(button.labels())
	return all


## The controls on the panel, the lanes' places to click first.
func buttons() -> Array[PanelButton]:
	var all: Array[PanelButton] = [_picks[DiveSimulation.CHANNEL_ACTIVE], _picks[DiveSimulation.CHANNEL_STANDBY],
			_select, _frequency_down, _frequency_up, _amplitude_down, _amplitude_up, _shift]
	return all


## The row of controls, for checks: where it lies.
func controls_rect() -> Rect2:
	return Rect2(0.0, size.y - _CONTROLS_PX, size.x, _CONTROLS_PX)


## The shift lights' place.
func lights_rect() -> Rect2:
	return _lights.get_rect()


## What the crew can point at on the panel, each a rectangle in its own
## pixels (StationScreen.instrument_readings()): each channel's lane and the
## countdown. Its controls name themselves (PanelButton.readings()).
func readings() -> Dictionary:
	return {
		&"active": lane_rect(_index(DiveSimulation.CHANNEL_ACTIVE)),
		&"standby": lane_rect(_index(DiveSimulation.CHANNEL_STANDBY)),
		&"boundary_countdown": Rect2(0.0, _foot_top(), size.x, _TRACK_ROW_PX + _COUNT_ROW_PX),
	}


## Brings the writing up to the simulation, and asks for the waves to be
## drawn anew, here and on the right panel: every frame while the crew is at
## the Reactor, and at least every ScreenPace.UNWATCHED_S while they are not
## (_process()).
func refresh() -> void:
	if sim == null or _lanes.is_empty():
		return
	_traced = {}
	_write()
	_place()
	queue_redraw()
	if detail:
		detail.refresh()


## Whether the shift lights show in the track's place now: from the first
## pair lit before a Boundary (ShiftLights.LEAD confinement times before its
## window, about the last 10 s on a fresh Head) through the window and a miss
## after; the track the rest of the approach.
func lights_take_over() -> bool:
	return not sim.plasma_lost() and ShiftLights.takes_over(shift_lights())


## A plot's glass, its grid of `grid` divisions across and down, its middle
## line and its frame, drawn on `canvas` as the prototype draws them.
static func draw_plot(canvas: CanvasItem, plot: Rect2, grid := Vector2i(8, 4)) -> void:
	canvas.draw_rect(plot, StationTheme.GLASS_COLOUR)
	for i in range(1, grid.x):
		var x := roundf(plot.position.x + plot.size.x * i / grid.x) + 0.5
		canvas.draw_line(Vector2(x, plot.position.y), Vector2(x, plot.end.y), StationTheme.GRID_COLOUR, 1.0)
	for i in range(1, grid.y):
		var y := roundf(plot.position.y + plot.size.y * i / grid.y) + 0.5
		canvas.draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), StationTheme.GRID_COLOUR, 1.0)
	var mid := roundf(plot.get_center().y) + 0.5
	canvas.draw_line(Vector2(plot.position.x, mid), Vector2(plot.end.x, mid), StationTheme.GRID_STRONG_COLOUR, 1.0)
	canvas.draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.GLASS_COLOUR, 0.0),
			StationTheme.GRID_STRONG_COLOUR, 1, 3), plot.grow(1.0))


## The Band in a Residual plot on `canvas`: a faint green strip `band` either
## side of the middle line at `full_scale` with hairline edges, dashed where
## it has narrowed from (`widest`, a fresh Head's with the hull cool), and
## its name over it unless `label` is "".
static func draw_band(canvas: CanvasItem, plot: Rect2, band: float, widest: float, full_scale: float,
		label := "BAND") -> void:
	var top := value_y(plot, band, full_scale)
	var bottom := value_y(plot, -band, full_scale)
	canvas.draw_rect(Rect2(plot.position.x, top, plot.size.x, bottom - top),
			StationTheme.faded(StationTheme.ENGAGED_COLOUR, 0.16))
	for edge: float in [top, bottom]:
		canvas.draw_line(Vector2(plot.position.x, edge), Vector2(plot.end.x, edge),
				StationTheme.faded(StationTheme.ENGAGED_COLOUR, 0.7), 1.0)
	if band / widest < 0.97:
		for sign: float in [1.0, -1.0]:
			var at := value_y(plot, sign * widest, full_scale)
			canvas.draw_dashed_line(Vector2(plot.position.x, at), Vector2(plot.end.x, at),
					StationTheme.faded(StationTheme.ENGAGED_COLOUR, 0.45), 1.0, 4.0)
	if not label.is_empty():
		draw_caption(canvas, Vector2(plot.position.x + 6.0, top - 4.0), label, StationTheme.ENGAGED_COLOUR)


## A plot's caption on `canvas` (the Band's name, what the Head bears): the
## prototypes' 10 px, its baseline at `at`, ending there instead if
## `right_aligned`.
static func draw_caption(canvas: CanvasItem, at: Vector2, text: String, colour: Color, right_aligned := false) -> void:
	var font := StationTheme.font()
	var from := at
	if right_aligned:
		from.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, StationTheme.PANEL_FONT_TINY).x
	canvas.draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, StationTheme.PANEL_FONT_TINY, colour)


## A wave's points on `canvas`, antialiased.
static func draw_trace(canvas: CanvasItem, points: PackedVector2Array, colour: Color, width: float) -> void:
	if points.size() > 1:
		canvas.draw_polyline(points, colour, width, true)


# --- Inside -------------------------------------------------------------------

func _init() -> void:
	theme = StationTheme.pair_theme()
	clip_contents = true
	for lane: Array in _LANES:
		var writing := {}
		for part: StringName in [&"name", &"tuning", &"wobble", &"counter", &"counter_numbers",
				&"source", &"residual", &"band"]:
			var label := Label.new()
			add_child(label)
			writing[part] = label
		StationTheme.dress(writing.name, StationTheme.NOW, StationTheme.PANEL_FONT_SMALL + 1, false,
				StationTheme.TRACKING_WIDE)
		StationTheme.dress(writing.tuning, StationTheme.NOW, StationTheme.PANEL_FONT_TAG, false, StationTheme.TRACKING)
		# Dark letters on the tag's cyan (_draw_lane()).
		writing.tuning.theme_type_variation = StationTheme.LAMP_LIT_TEXT
		for part: StringName in [&"wobble", &"counter", &"counter_numbers", &"source", &"residual", &"band"]:
			StationTheme.dress(writing[part], StationTheme.NOW, StationTheme.PANEL_FONT_SMALL)
		writing.name.text = lane[1]
		writing.tuning.text = TUNING
		writing.counter.text = "COUNTER-WAVE"
		_lanes[lane[0]] = writing
		_picks[lane[0]] = PanelButton.for_channel(lane[0])
		add_child(_picks[lane[0]])
	for label: Label in [_boundary, _swap]:
		add_child(label)
		StationTheme.dress(label, StationTheme.LEGEND, StationTheme.PANEL_FONT_SMALL, false, StationTheme.TRACKING)
	for label: Label in [_now, _far]:
		add_child(label)
		StationTheme.dress(label, StationTheme.LEGEND, StationTheme.PANEL_FONT_TINY)
	_now.text = "NOW"
	_far.text = "%d min" % roundi(TRACK_S / 60.0)
	add_child(_lost)
	StationTheme.dress(_lost, StationTheme.WARNING, 22, true, StationTheme.TRACKING_WIDE)
	_lost.text = "PLASMA LOST"
	_lost.visible = false
	add_child(_lights)
	for control: Control in [_select, _frequency_name, _frequency_down, _frequency_up, _amplitude_name,
			_amplitude_down, _amplitude_up, _shift]:
		add_child(control)
	for button: PanelButton in [_frequency_down, _frequency_up, _amplitude_down, _amplitude_up]:
		button.in_group = true


func _process(delta: float) -> void:
	if _pace.due_at(delta, sim, DiveSimulation.STATION_REACTOR):
		refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_pace.hurry()


func _showing(of: Array) -> PackedStringArray:
	var words := PackedStringArray()
	for label: Label in of:
		if label.is_visible_in_tree() and not label.text.is_empty():
			words.append(label.text)
	return words


func _mean(label: Label, meaning: StringName) -> void:
	label.theme_type_variation = StationTheme.variation(meaning)


## The foot under the lanes: a gap, the countdown's track and writing, a
## gap, then the controls.
func _foot_px() -> float:
	return _GAP_PX + _TRACK_ROW_PX + _COUNT_ROW_PX + _GAP_PX + _CONTROLS_PX


func _foot_top() -> float:
	return size.y - _foot_px() + _GAP_PX


## The room a channel's plots share: right of the names, inside the lane's
## padding.
func _plots(channel: StringName) -> Rect2:
	var inside := lane_rect(_index(channel)).grow(-_LANE_PAD_PX)
	var from := inside.position.x + _NAMES_PX + _LANE_PAD_PX
	return Rect2(from, inside.position.y, inside.end.x - from, inside.size.y)


func _index(channel: StringName) -> int:
	for i in _LANES.size():
		if _LANES[i][0] == channel:
			return i
	return 0


## The countdown's track: between NOW and the far end's name, in its row.
## The shift lights take its place for the last seconds.
func _track() -> Rect2:
	var y := _foot_top() + (_TRACK_ROW_PX - 8.0) / 2.0
	var from := _now.get_minimum_size().x + 8.0
	var to := size.x - _far.get_minimum_size().x - 8.0
	return Rect2(from, y, to - from, 8.0)


## The words and the controls' states, from the simulation.
func _write() -> void:
	var lost := sim.plasma_lost()
	var band := sim.band()
	_lost.visible = lost
	for label: Label in [_boundary, _swap, _now, _far]:
		label.visible = not lost
	var lights := lights_take_over()
	_lights.visible = lights
	_boundary.text = boundary_text()
	_mean(_boundary, boundary_meaning())
	_swap.text = swap_text()
	_mean(_swap, boundary_meaning())
	var tracked := not lost and not lights
	_now.visible = tracked
	_far.visible = tracked
	_lights.show_reading(shift_lights(), sim.dive_time())
	var selected := sim.selected_channel()
	for lane: Array in _LANES:
		var channel: StringName = lane[0]
		var writing: Dictionary = _lanes[channel]
		for label: Label in writing.values():
			label.visible = not lost
		_picks[channel].visible = not lost
		if lost:
			continue
		var standby := channel == DiveSimulation.CHANNEL_STANDBY
		var residual := sim.residual(channel)
		var sure := standby and sim.wobble_ahead_sure()
		var odds := sim.standby_odds() if standby else NAN
		writing.tuning.visible = selected == channel
		writing.wobble.text = "WOBBLE GUESS" if standby else "WOBBLE"
		_mean(writing.counter, StationTheme.SELECTED)
		writing.counter_numbers.text = wave_text(sim.counter_wave_frequency(channel),
				sim.counter_wave_amplitude(channel))
		_mean(writing.counter_numbers, StationTheme.LEGEND)
		# ACTIVE: its Residual and whether the Band holds it. STANDBY: its
		# scan and its prediction, whose fan is the right panel's.
		writing.source.visible = standby
		writing.source.text = sure_text(sim.wobble_ahead_frequency(), sure) if standby else ""
		_mean(writing.source, StationTheme.LEGEND)
		writing.residual.text = predicted_text(odds) + " ›" if standby else residual_text(residual)
		var doubtful := odds < 0.5 if standby else _outside(residual, band)
		_mean(writing.residual, StationTheme.CAUTION if doubtful else StationTheme.LEGEND)
		writing.band.visible = not standby and not is_nan(residual)
		writing.band.text = "OUT OF BAND" if _outside(residual, band) else "IN BAND"
		_mean(writing.band, StationTheme.CAUTION if _outside(residual, band) else StationTheme.NOW)
	_select.set_words("TUNING %s" % ("ACTIVE" if selected == DiveSimulation.CHANNEL_ACTIVE else "STANDBY"),
			KeyMap.label(&"select_channel"))
	_select.set_state(not lost, true)
	for button: PanelButton in [_frequency_down, _frequency_up, _amplitude_down, _amplitude_up]:
		button.set_state(not lost, false)
	# SHIFT lit amber while a crossing wants it.
	_shift.set_state(not lost, sim.settling_in(), StationTheme.CAUTION)


## Puts every word and control in its place, by the panel's size now.
func _place() -> void:
	for lane: Array in _LANES:
		var channel: StringName = lane[0]
		var writing: Dictionary = _lanes[channel]
		var inside := lane_rect(_index(channel)).grow(-_LANE_PAD_PX)
		var rows: Array = [writing.wobble, writing.counter, writing.counter_numbers]
		rows.append_array([writing.source, writing.residual] if channel == DiveSimulation.CHANNEL_STANDBY
				else [writing.residual, writing.band])
		var name_high: float = writing.name.get_minimum_size().y
		# The rows under the name at the prototype's line height, closer
		# together only when the lane is short.
		var row := minf(_ROW_MOST_PX, (inside.size.y - name_high) / rows.size())
		writing.name.position = inside.position
		writing.tuning.position = Vector2(inside.position.x + writing.name.get_minimum_size().x + 8.0,
				inside.position.y + (name_high - writing.tuning.get_minimum_size().y) / 2.0)
		for i in rows.size():
			(rows[i] as Label).position = Vector2(inside.position.x, inside.position.y + name_high + 2.0 + row * i)
		var pick: PanelButton = _picks[channel]
		pick.position = inside.position
		pick.size = Vector2(_NAMES_PX, inside.size.y)
	var top := _foot_top()
	var track := _track()
	var beside := track.get_center().y - _now.get_minimum_size().y / 2.0
	_now.position = Vector2(0.0, beside)
	_right(_far, size.x, beside)
	# The lights in the track's own row, across its width.
	_lights.position = Vector2(0.0, top + 1.0)
	_lights.size = Vector2(size.x, _TRACK_ROW_PX - 2.0)
	var count_y := top + _TRACK_ROW_PX + 1.0
	_boundary.position = Vector2(0.0, count_y)
	# Once crossed, beside the crossing.
	_swap.position = Vector2(_boundary.get_minimum_size().x + 16.0, count_y)
	_place_controls()
	_lost.position = (size - _lost.get_minimum_size()) / 2.0


## The controls along the foot, left to right, each as wide as its words
## and key need: TUNING, the FREQ and AMP groups (a name, then the pair of
## controls inside one box), then SHIFT; the Reactor's PULSE is on the right
## panel (ReactorDetail).
func _place_controls() -> void:
	var row := controls_rect()
	var x := row.position.x
	_groups = []
	for group: Array in [[_select], [_frequency_name, _frequency_down, _frequency_up],
			[_amplitude_name, _amplitude_down, _amplitude_up], [_shift]]:
		var from := x
		for control: Control in group:
			if control is Label:
				x += 8.0
				control.position = Vector2(x, row.get_center().y - control.get_minimum_size().y / 2.0)
				x += control.get_minimum_size().x + 8.0
				continue
			control.position = Vector2(x, row.position.y)
			control.size = Vector2(control.get_combined_minimum_size().x, row.size.y)
			x += control.size.x
		if group.size() > 1:
			_groups.append(Rect2(from, row.position.y, x - from, row.size.y))
		x += _PLOT_GAP_PX


## Places a Label with its right end at `x`.
func _right(label: Label, x: float, y: float) -> void:
	label.position = Vector2(x - label.get_minimum_size().x, y)


## Whether a Residual reaches outside the Band (never, while unknown).
func _outside(residual: float, band: float) -> bool:
	return not is_nan(residual) and residual > band


func _draw() -> void:
	if sim == null:
		return
	for group in _groups:
		PanelButton.draw_group(self, group)
	if sim.plasma_lost():
		return
	for i in _LANES.size():
		_draw_lane(i)
	_draw_track()


## One channel's lane: its box (cyan edged on the one being tuned, with the
## TUNING tag), its waves, and ACTIVE's Residual against the Band.
func _draw_lane(index: int) -> void:
	var channel: StringName = _LANES[index][0]
	var lane := lane_rect(index)
	var selected := sim.selected_channel() == channel
	draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.PANEL_COLOUR, 0.0),
			StationTheme.SELECTED_COLOUR if selected else StationTheme.GRID_STRONG_COLOUR), lane)
	if selected:
		draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.PANEL_COLOUR, 0.0),
				StationTheme.faded(StationTheme.SELECTED_COLOUR, 0.25), 1, 3), lane.grow(-1.0))
		var tag: Label = _lanes[channel].tuning
		draw_style_box(StationTheme.panel_box(StationTheme.SELECTED_COLOUR, StationTheme.SELECTED_COLOUR, 0, 2),
				Rect2(tag.position, tag.get_minimum_size()).grow_individual(4.0, -1.0, 3.0, -1.0))

	var waves_now := traced(channel)
	var standby := channel == DiveSimulation.CHANNEL_STANDBY
	var waves := waves_plot(channel)
	draw_plot(self, waves, _GUESS_GRID if standby else _WAVES_GRID)
	var guesses := waves_now.guesses as Array
	if guesses.is_empty():
		# ACTIVE's Wobble, felt; STANDBY's with no scan, the spurious sines alone.
		draw_trace(self, line(waves, waves_now.wobble, WAVE_SCALE), StationTheme.NOW_COLOUR, _WAVE_PX)
	var faint := StationTheme.faded(StationTheme.NOW_COLOUR, spread_alpha(guesses.size()))
	for values: PackedFloat64Array in guesses:
		# The guess, fuzzy: each Wobble it allows, faint, as wide as its spread.
		draw_trace(self, line(waves, values, WAVE_SCALE), faint, _SPREAD_PX)
	draw_trace(self, line(waves, waves_now.counter, WAVE_SCALE), StationTheme.SELECTED_COLOUR,
			_COUNTER_PX if standby else _WAVE_PX)
	if standby:
		return

	var sum := residual_plot(channel)
	draw_plot(self, sum, _RESIDUAL_GRID)
	draw_band(self, sum, sim.band(), sim.band_widest(), RESIDUAL_SCALE)
	var residual := sim.residual(channel)
	draw_trace(self, line(sum, waves_now.residual, RESIDUAL_SCALE), StationTheme.CAUTION_COLOUR
			if _outside(residual, sim.band()) else StationTheme.NOW_COLOUR, _RESIDUAL_PX)


## The countdown's track, as the prototype's: a slim box, NOW at its left,
## filled from NOW to where the Boundary stands, its plus-or-minus fainter
## either side, the track opening out as the Boundary nears. Not drawn once
## crossed, nor while the shift lights have its place.
func _draw_track() -> void:
	if sim.settling_in() or lights_take_over():
		return
	var track := _track()
	draw_style_box(StationTheme.panel_box(StationTheme.GLASS_COLOUR, StationTheme.GRID_STRONG_COLOUR, 1, 4), track)
	for mark: float in TRACK_MARKS_S.slice(1, -1):
		var x := roundf(track.position.x + track.size.x * track_place(mark)) + 0.5
		draw_line(Vector2(x, track.position.y + 1.0), Vector2(x, track.end.y - 1.0), StationTheme.GRID_STRONG_COLOUR, 1.0)
	var seconds := sim.boundary_countdown()
	if is_inf(seconds):
		return
	var inside := track.grow(-1.0)
	var at := inside.size.x * track_place(seconds)
	var doubt := sim.boundary_countdown_doubt()
	var from := inside.size.x * track_place(seconds - doubt)
	var to := inside.size.x * track_place(seconds + doubt)
	draw_rect(Rect2(inside.position.x + from, inside.position.y, to - from, inside.size.y),
			StationTheme.faded(StationTheme.SELECTED_COLOUR, 0.25))
	draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.SELECTED_COLOUR, 0.6),
			StationTheme.faded(StationTheme.SELECTED_COLOUR, 0.0), 0, 3),
			Rect2(inside.position, Vector2(maxf(at, 2.0), inside.size.y)))
