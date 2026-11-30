## The Reactor Station's left panel (#184, the prototype's variant A, Two
## lanes): in the body of its screen's frame (habitat.gd `_build_stations`),
## the Shift dial's two channels as stacked lanes, the Boundary countdown with
## its shift lights, and the Reactor's controls. The selected lane's close-up
## is the right panel (ReactorDetail), which this one keeps up to date.
##
## Two lanes, ACTIVE over STANDBY, like an airliner radio's active and standby
## frequencies:
##
##   the names   the lane's name (cyan and marked TUNING on the one the
##               Reactor's controls tune, with a cyan bar down its edge), then
##               its two waves by name in their own colours: the WOBBLE
##               (white: what is happening; STANDBY's is the WOBBLE GUESS, the
##               scan's, which has no numbers) and the COUNTER-WAVE (cyan:
##               what the crew has selected) with its numbers. Clicking the
##               names picks the lane (PanelButton.for_channel()).
##   ACTIVE      its Wobble and Counter-wave drawn over one another, then its
##               RESIDUAL, the two summed, drawn bold against the BAND, a
##               green strip about the middle line: white inside it, amber
##               once it reaches outside. Flat when the cancelling is perfect,
##               a wave of one size when the amplitude is off, one that swells
##               and fades when the frequency is off.
##   STANDBY     the scan's guess of the Wobble ahead, drawn wide as many
##               faint candidate Wobbles under its Counter-wave, a trace as
##               wide as the spread, narrowing as the Boundary ahead is better
##               scanned (#174); over it whether the scan is sure, and its
##               prediction, whose fan is on the right panel.
##
## The guess prints no frequency or amplitude, and nothing here says BAND for
## STANDBY until the guess is sure, so the screen never gives the answer
## away: tuning is matching the trace and narrowing the fan.
##
## Under the lanes: the Boundary countdown with its plus-or-minus, the shift
## lights over a track the Boundary comes down toward NOW (ShiftLights: all
## green within the confinement time either side of the crossing, a miss
## flashing after), giving way to "BOUNDARY CROSSED" and the swap's key while
## the Residual is outside the Band after a crossing; then the controls, each
## showing its key (PanelButton): TUNING, FREQ, AMP and SHIFT, room left at
## the end of the row for the Reactor's PULSE (#192, #194).
##
## Every wave is the simulation's own (DiveSimulation.waves()) on the dive's
## clock, and the Band is band() at the Residual's own scale, so the picture
## is what wears the Head and a still of it is the dive at that moment. It
## reads only the simulation and keeps no state but its pace. Its writing is
## Labels under the Theme; its colours are StationTheme's.
class_name PlasmaDisplay
extends Control

## Seconds of wave across a plot, the newest at the right: long enough for a
## slow beat to be seen swelling and fading.
const SPAN_S := 6.0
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

## The lanes, top to bottom: the channel and the name written on it.
const _LANES := [[DiveSimulation.CHANNEL_ACTIVE, "ACTIVE"], [DiveSimulation.CHANNEL_STANDBY, "STANDBY"]]
## Points along a drawn wave.
const _STEPS := 240
## The layout, in the panel's pixels: the countdown's row of writing and its
## row of lights and track, the controls' row, the names' column, the row of
## writing over a plot, and the margins.
const _COUNT_ROW_PX := 24.0
const _LIGHTS_ROW_PX := 30.0
const _CONTROLS_PX := 38.0
const _NAMES_PX := 206.0
const _HEAD_ROW_PX := 20.0
const _EDGE_PX := 10.0
const _GAP_PX := 8.0
## The share of ACTIVE's plots' width its waves plot takes; its Residual's
## has the rest.
const _WAVES_SHARE := 0.55
## How strongly each line of STANDBY's spread is drawn: faint, so where they
## crowd together reads brightest.
const _FAINT := 0.4
## The writing's sizes: a lane's name, its rows, the legends over a plot and
## the controls.
const _NAME_FONT := StationTheme.FONT_SIZE_SMALL
const _ROW_FONT := 17
const _LEGEND_FONT := 15
const _CONTROL_FONT := 16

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
## The controls, left to right.
var _select := PanelButton.for_key("TUNING", &"select_channel", 0, _CONTROL_FONT)
var _frequency_down := PanelButton.for_key("FREQ -", &"tune_frequency", 0, _CONTROL_FONT)
var _frequency_up := PanelButton.for_key("+", &"tune_frequency", 1, _CONTROL_FONT)
var _amplitude_down := PanelButton.for_key("AMP -", &"tune_amplitude", 0, _CONTROL_FONT)
var _amplitude_up := PanelButton.for_key("+", &"tune_amplitude", 1, _CONTROL_FONT)
var _shift := PanelButton.for_key("SHIFT", &"shift", 0, _CONTROL_FONT)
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
	return "%.2f Hz x%.2f" % [frequency, amplitude]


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


## Where lane `index` lies: the lanes share the height over the foot.
func lane_rect(index: int) -> Rect2:
	var height := (size.y - _foot_px()) / _LANES.size()
	return Rect2(0.0, height * index, size.x, height)


## Where a channel's Wobble and Counter-wave are drawn: beside ACTIVE's
## Residual, or the whole of STANDBY's lane, whose Residual is the right
## panel's.
func waves_plot(channel: StringName) -> Rect2:
	var room := _plots(channel)
	if channel == DiveSimulation.CHANNEL_STANDBY:
		return room
	return Rect2(room.position, Vector2((room.size.x - _GAP_PX) * _WAVES_SHARE, room.size.y))


## Where ACTIVE's Residual is drawn against the Band; nowhere on STANDBY's
## lane (an empty Rect2): its predicted Residual is the right panel's.
func residual_plot(channel: StringName) -> Rect2:
	if channel == DiveSimulation.CHANNEL_STANDBY:
		return Rect2()
	var room := _plots(channel)
	var from := waves_plot(channel).end.x + _GAP_PX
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
	var all: Array[Label] = [_boundary, _swap, _now, _far, _lost]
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
	return Rect2(_EDGE_PX, size.y - _CONTROLS_PX, size.x - 2.0 * _EDGE_PX, _CONTROLS_PX - 4.0)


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
		&"boundary_countdown": Rect2(_EDGE_PX, _foot_top(), size.x - 2.0 * _EDGE_PX,
				_COUNT_ROW_PX + _LIGHTS_ROW_PX),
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


# --- Inside -------------------------------------------------------------------

func _init() -> void:
	theme = StationTheme.theme()
	clip_contents = true
	for lane: Array in _LANES:
		var writing := {}
		for part: StringName in [&"name", &"tuning", &"wobble", &"counter", &"counter_numbers",
				&"source", &"residual", &"band"]:
			var font_size := _NAME_FONT if part == &"name" \
					else _LEGEND_FONT if part in [&"source", &"residual", &"band", &"tuning"] else _ROW_FONT
			writing[part] = _label(font_size)
		writing.name.text = lane[1]
		writing.tuning.text = TUNING
		writing.counter.text = "COUNTER-WAVE"
		writing.band.text = "BAND"
		_lanes[lane[0]] = writing
		_picks[lane[0]] = PanelButton.for_channel(lane[0])
		add_child(_picks[lane[0]])
	for label: Label in [_boundary, _swap]:
		_own(label, _ROW_FONT)
	for label: Label in [_now, _far]:
		_own(label, _LEGEND_FONT)
	_now.text = "NOW"
	_far.text = "%d min" % roundi(TRACK_S / 60.0)
	_own(_lost, StationTheme.FONT_SIZE_HEADER)
	_lost.text = "PLASMA LOST"
	_lost.visible = false
	add_child(_lights)
	for button: PanelButton in [_select, _frequency_down, _frequency_up, _amplitude_down,
			_amplitude_up, _shift]:
		add_child(button)


func _process(delta: float) -> void:
	if _pace.due_at(delta, sim, DiveSimulation.STATION_REACTOR):
		refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_pace.hurry()


func _label(font_size: int) -> Label:
	return _own(Label.new(), font_size)


func _own(label: Label, font_size: int) -> Label:
	label.add_theme_font_size_override(&"font_size", font_size)
	add_child(label)
	return label


func _showing(of: Array) -> PackedStringArray:
	var words := PackedStringArray()
	for label: Label in of:
		if label.is_visible_in_tree() and not label.text.is_empty():
			words.append(label.text)
	return words


func _mean(label: Label, meaning: StringName) -> void:
	label.theme_type_variation = StationTheme.variation(meaning)


## The foot under the lanes: the countdown's two rows, then the controls.
func _foot_px() -> float:
	return _COUNT_ROW_PX + _LIGHTS_ROW_PX + _CONTROLS_PX + _GAP_PX


func _foot_top() -> float:
	return size.y - _foot_px() + _GAP_PX / 2.0


## The room a channel's plots share: right of the names, under the row of
## writing over them.
func _plots(channel: StringName) -> Rect2:
	var lane := lane_rect(_index(channel))
	return Rect2(_NAMES_PX, lane.position.y + _HEAD_ROW_PX,
			lane.size.x - _NAMES_PX - _EDGE_PX, lane.size.y - _HEAD_ROW_PX - 6.0)


func _index(channel: StringName) -> int:
	for i in _LANES.size():
		if _LANES[i][0] == channel:
			return i
	return 0


## The countdown's track: under the countdown's words, between NOW and the
## far end's name. The shift lights take its place for the last seconds.
func _track() -> Rect2:
	var y := _foot_top() + _COUNT_ROW_PX + (_LIGHTS_ROW_PX - 6.0) / 2.0
	var from := _EDGE_PX + _now.get_minimum_size().x + 8.0
	var to := size.x - _EDGE_PX - _far.get_minimum_size().x - 8.0
	return Rect2(from, y, to - from, 6.0)


## Whether the shift lights show in the track's place now: from the first
## pair lit before a Boundary (ShiftLights.LEAD confinement times before its
## window, about the last 10 s on a fresh Head) through the window and a miss
## after; the track the rest of the approach.
func lights_take_over() -> bool:
	return not sim.plasma_lost() and ShiftLights.takes_over(shift_lights())


## The words and the controls' states, from the simulation.
func _write() -> void:
	var lost := sim.plasma_lost()
	var band := sim.band()
	_lost.visible = lost
	_mean(_lost, StationTheme.WARNING)
	for label: Label in [_boundary, _swap, _now, _far]:
		label.visible = not lost
	var lights := lights_take_over()
	_lights.visible = lights
	_boundary.text = boundary_text()
	_mean(_boundary, boundary_meaning())
	_swap.text = swap_text()
	_mean(_swap, boundary_meaning())
	var tracked := not lost and not sim.settling_in() and not lights
	_now.visible = tracked
	_far.visible = tracked
	_mean(_now, StationTheme.LEGEND)
	_mean(_far, StationTheme.LEGEND)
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
		var is_selected := selected == channel
		var residual := sim.residual(channel)
		var sure := standby and sim.wobble_ahead_sure()
		var odds := sim.standby_odds() if standby else NAN
		_mean(writing.name, StationTheme.SELECTED if is_selected else StationTheme.NOW)
		writing.tuning.visible = is_selected
		_mean(writing.tuning, StationTheme.SELECTED)
		writing.wobble.text = "WOBBLE GUESS" if standby else "WOBBLE"
		_mean(writing.counter, StationTheme.SELECTED)
		writing.counter_numbers.text = wave_text(sim.counter_wave_frequency(channel),
				sim.counter_wave_amplitude(channel))
		_mean(writing.counter_numbers, StationTheme.SELECTED)
		if standby:
			writing.source.text = sure_text(sim.wobble_ahead_frequency(), sure)
		else:
			writing.source.text = "ON THE HEAD NOW"
		_mean(writing.source, StationTheme.LEGEND)
		# STANDBY's Residual is predicted, its fan on the right panel.
		writing.residual.text = predicted_text(odds) + "  >" if standby else residual_text(residual)
		var doubtful := odds < 0.5 if standby else _outside(residual, band)
		_mean(writing.residual, StationTheme.CAUTION if doubtful else StationTheme.NOW)
		# STANDBY's lane draws no Band: its Residual is the right panel's.
		writing.band.visible = not standby
		_mean(writing.band, StationTheme.ENGAGED)
	_select.set_words("TUNING %s" % ("ACTIVE" if selected == DiveSimulation.CHANNEL_ACTIVE else "STANDBY"),
			KeyMap.label(&"select_channel"))
	_select.set_state(not lost, true)
	for button: PanelButton in [_frequency_down, _frequency_up, _amplitude_down, _amplitude_up, _shift]:
		button.set_state(not lost, false)


## Puts every word and control in its place, by the panel's size now.
func _place() -> void:
	for lane: Array in _LANES:
		var channel: StringName = lane[0]
		var writing: Dictionary = _lanes[channel]
		var rect := lane_rect(_index(channel))
		var left := _EDGE_PX + 4.0
		var name_high: float = writing.name.get_minimum_size().y
		var row_high: float = writing.wobble.get_minimum_size().y
		# The three rows under the name share what the lane has left, a row
		# never further below the last than a row's own height.
		var under := rect.position.y + name_high - 4.0
		var row := minf(row_high, (rect.end.y - under - row_high) / 2.0)
		writing.name.position = Vector2(left, rect.position.y)
		writing.tuning.position = Vector2(left + writing.name.get_minimum_size().x + 10.0,
				rect.position.y + name_high - writing.tuning.get_minimum_size().y - 3.0)
		writing.wobble.position = Vector2(left, under)
		writing.counter.position = Vector2(left, under + row)
		writing.counter_numbers.position = Vector2(left, under + 2.0 * row)
		var waves := waves_plot(channel)
		var over := rect.position.y + 1.0
		writing.source.position = Vector2(waves.position.x, over)
		if channel == DiveSimulation.CHANNEL_STANDBY:
			_right(writing.residual, waves.end.x, over)
		else:
			var sum := residual_plot(channel)
			writing.residual.position = Vector2(sum.position.x, over)
			_right(writing.band, sum.end.x, over)
		var pick: PanelButton = _picks[channel]
		pick.position = rect.position + Vector2(_EDGE_PX, 2.0)
		pick.size = Vector2(_NAMES_PX - _EDGE_PX - _GAP_PX, rect.size.y - 4.0)
	var top := _foot_top()
	_boundary.position = Vector2(_EDGE_PX, top)
	# Once crossed, beside the crossing.
	_swap.position = Vector2(_EDGE_PX + _boundary.get_minimum_size().x + 16.0, top)
	# The lights in the track's own row, across its width.
	var track := _track()
	_lights.position = Vector2(_EDGE_PX, top + _COUNT_ROW_PX + 1.0)
	_lights.size = Vector2(size.x - 2.0 * _EDGE_PX, _LIGHTS_ROW_PX - 6.0)
	var beside := track.get_center().y - _now.get_minimum_size().y / 2.0
	_now.position = Vector2(_EDGE_PX, beside)
	_right(_far, size.x - _EDGE_PX, beside)
	_place_controls()
	_lost.position = (size - _lost.get_minimum_size()) / 2.0


## The controls along the foot, left to right, each as wide as its words
## and key need: the tuning pair and the frequency and amplitude pairs
## together, then SHIFT, which nearly fills the row: the Reactor's pulses are on
## the right panel (ReactorDetail).
func _place_controls() -> void:
	var row := controls_rect()
	var x := row.position.x
	for group: Array in [[_select], [_frequency_down, _frequency_up], [_amplitude_down, _amplitude_up], [_shift]]:
		for button: PanelButton in group:
			button.position = Vector2(x, row.position.y)
			button.size = Vector2(button.get_combined_minimum_size().x, row.size.y)
			x += button.size.x
		x += _GAP_PX


## Places a Label with its right end at `x`.
func _right(label: Label, x: float, y: float) -> void:
	label.position = Vector2(x - label.get_minimum_size().x, y)


## Whether a Residual reaches outside the Band (never, while unknown).
func _outside(residual: float, band: float) -> bool:
	return not is_nan(residual) and residual > band


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), StationTheme.SCREEN_COLOUR)
	if sim == null:
		return
	var foot := size.y - _foot_px()
	draw_line(Vector2(0.0, foot), Vector2(size.x, foot), StationTheme.RULE_COLOUR, 2.0)
	if sim.plasma_lost():
		return
	for i in _LANES.size():
		_draw_lane(i)
	_draw_track()


## One channel's lane: its edge (cyan on the one being tuned), its waves,
## and ACTIVE's Residual against the Band.
func _draw_lane(index: int) -> void:
	var channel: StringName = _LANES[index][0]
	var lane := lane_rect(index)
	if index > 0:
		draw_line(lane.position, Vector2(lane.end.x, lane.position.y), StationTheme.RULE_COLOUR, 1.0)
	if sim.selected_channel() == channel:
		draw_rect(Rect2(lane.position.x, lane.position.y + 3.0, 5.0, lane.size.y - 6.0),
				StationTheme.SELECTED_COLOUR)

	var waves_now := traced(channel)
	var waves := waves_plot(channel)
	_draw_plot(waves)
	var guesses := waves_now.guesses as Array
	if guesses.is_empty():
		# ACTIVE's Wobble, felt; STANDBY's with no scan, the spurious sines alone.
		_draw_wave(line(waves, waves_now.wobble, WAVE_SCALE), StationTheme.NOW_COLOUR, 2.0)
	for values: PackedFloat64Array in guesses:
		# The guess, fuzzy: each Wobble it allows, faint, as wide as its spread.
		_draw_wave(line(waves, values, WAVE_SCALE), StationTheme.faded(StationTheme.NOW_COLOUR, _FAINT), 2.0)
	_draw_wave(line(waves, waves_now.counter, WAVE_SCALE), StationTheme.SELECTED_COLOUR, 2.0)
	if channel == DiveSimulation.CHANNEL_STANDBY:
		return

	var sum := residual_plot(channel)
	draw_band(self, sum, sim.band(), sim.band_widest(), RESIDUAL_SCALE)
	var residual := sim.residual(channel)
	_draw_wave(line(sum, waves_now.residual, RESIDUAL_SCALE), StationTheme.CAUTION_COLOUR if _outside(residual, sim.band())
			else StationTheme.NOW_COLOUR, 3.0)


## A plot's frame and its middle line.
func _draw_plot(plot: Rect2) -> void:
	draw_plot(self, plot)


## A plot's frame and its middle line, drawn on `canvas`.
static func draw_plot(canvas: CanvasItem, plot: Rect2) -> void:
	canvas.draw_rect(plot, StationTheme.faded(StationTheme.RULE_COLOUR, 0.25))
	canvas.draw_rect(plot, StationTheme.RULE_COLOUR, false, 1.0)
	var mid := plot.get_center().y
	canvas.draw_line(Vector2(plot.position.x, mid), Vector2(plot.end.x, mid),
			StationTheme.faded(StationTheme.RULE_COLOUR, 0.8), 1.0)


## The Band in a Residual plot on `canvas`: a green strip `band` either side
## of the middle line at `full_scale`, and dashed where it has narrowed from
## (`widest`, a fresh Head's with the hull cool).
static func draw_band(canvas: CanvasItem, plot: Rect2, band: float, widest: float, full_scale: float) -> void:
	var top := value_y(plot, band, full_scale)
	var bottom := value_y(plot, -band, full_scale)
	canvas.draw_rect(Rect2(plot.position.x, top, plot.size.x, bottom - top),
			StationTheme.faded(StationTheme.ENGAGED_COLOUR, 0.22))
	for edge: float in [top, bottom]:
		canvas.draw_line(Vector2(plot.position.x, edge), Vector2(plot.end.x, edge),
				StationTheme.faded(StationTheme.ENGAGED_COLOUR, 0.8), 1.5)
	if band / widest < 0.97:
		for sign: float in [1.0, -1.0]:
			var at := value_y(plot, sign * widest, full_scale)
			canvas.draw_dashed_line(Vector2(plot.position.x, at), Vector2(plot.end.x, at),
					StationTheme.faded(StationTheme.ENGAGED_COLOUR, 0.45), 1.0, 6.0)


func _draw_wave(points: PackedVector2Array, colour: Color, width: float) -> void:
	if points.size() > 1:
		draw_polyline(points, colour, width, true)


## The countdown's track: NOW at its left, the Boundary coming down it with
## its plus-or-minus as a span either side, opening out as it nears. Not
## drawn once crossed.
func _draw_track() -> void:
	if sim.settling_in() or lights_take_over():
		return
	var track := _track()
	var mid := track.get_center().y
	draw_line(Vector2(track.position.x, mid), Vector2(track.end.x, mid), StationTheme.RULE_COLOUR, 2.0)
	for mark: float in TRACK_MARKS_S:
		var x := track.position.x + track.size.x * track_place(mark)
		draw_line(Vector2(x, mid - 4.0), Vector2(x, mid + 4.0), StationTheme.RULE_COLOUR, 2.0)
	var seconds := sim.boundary_countdown()
	if is_inf(seconds):
		return
	var at := track.position.x + track.size.x * track_place(seconds)
	var doubt := sim.boundary_countdown_doubt()
	var from := track.position.x + track.size.x * track_place(seconds - doubt)
	var to := track.position.x + track.size.x * track_place(seconds + doubt)
	draw_rect(Rect2(from, mid - 3.0, to - from, 6.0), StationTheme.faded(StationTheme.NOW_COLOUR, 0.45))
	draw_rect(Rect2(at - 2.0, track.position.y - 3.0, 4.0, track.size.y + 6.0), StationTheme.NOW_COLOUR)
