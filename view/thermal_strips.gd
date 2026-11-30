## The Thermal Station's left panel (#196, the prototype's Heat flow pick):
## in the body of its screen's frame, everything Thermal has as strips, one
## under another, and self-destruct's guarded switch under them
## (SelfDestructGuard). Clicking a strip selects it (cyan edged, tagged SEL)
## and the right panel (ThermalDetail), which this one keeps up to date, is
## its close-up with its controls.
##
##   HULL             the hull's temperature in its range's colour, which
##                    way it is going, and its wear as a bar.
##   SPLIT            where the heat goes, small (HeatFlow).
##   GLIDE HEAT       only while the Head holds a Glide's heat: the Head's
##                    heat toward the limit at which a Glide is cut, and the
##                    reach it allows.
##   STRANDING        only once sealed in or stranded: the stranding clock,
##                    red while it would run out before the rescue; sealed in
##                    but under way, what it would be if the plasma went now.
##   EMERGENCY STORE  only while stranded: what is left of the store and how
##                    long it lasts at what draws on it.
##
## A strip that stops applying goes, and with it its selection: the HULL is
## selected instead. It reads only the simulation and keeps no state but
## which strip is selected (handed in by ThermalStation) and its pace. Its
## writing is Labels under the pair's Theme; its colours are StationTheme's.
class_name ThermalStrips
extends Control

## The strips, in the order they are listed.
const HULL := 0
const SPLIT := 1
const GLIDE_HEAT := 2
const STRANDING := 3
const EMERGENCY_STORE := 4
## Each strip's name, what it shows, and its name as a reading, by strip.
const NAMES: Array[String] = ["HULL", "SPLIT", "GLIDE HEAT", "STRANDING", "EMERGENCY STORE"]
const WHAT: Array[String] = ["temp · trend · wear", "where the heat goes", "toward its limit",
		"the clock", "stranded"]
const READINGS: Array[StringName] = [&"hull_temperature", &"heat_split", &"head_heat", &"stranding",
		&"emergency_store"]
## The Head's heat from Glides, as a share of its limit, past which it reads
## as a caution: little Glide is left.
const HEAD_CAUTION := 0.8

## The layout, in the panel's pixels (the prototype's CSS pixels): a strip's
## height at its most and least, its padding, its names' column, the gap
## between strips, and before the guard.
const _STRIP_MOST_PX := 72.0
const _STRIP_LEAST_PX := 56.0
const _PAD_PX := 8.0
const _NAMES_PX := 118.0
const _GAP_PX := 8.0
const _GUARD_GAP_PX := 12.0

var sim: DiveSimulation
## The right panel, brought up to date with this one (refresh()).
var detail: ThermalDetail
## The strip the crew has selected (ThermalStation): shown if it applies.
var selected := HULL

## Each strip's writing by strip: {title, tag, what, figure, unit, left,
## right} (the last four as each strip uses them), and its place to click.
var _writing: Array[Dictionary] = []
var _picks: Array[PanelButton] = []
var _flow := HeatFlow.new()
var _guard := SelfDestructGuard.new()
## The hull's readings, worked out as its close-up works them.
var _hull := ThermalGauge.new()
## Drawn every frame while the crew is at Thermal, a few times a second while
## not.
var _pace := ScreenPace.new()


# --- What it shows -----------------------------------------------------------

## The strips that apply now, in order: the HULL and the SPLIT always, GLIDE
## HEAT while the Head holds a Glide's heat (climbing in one, cooling after),
## STRANDING once sealed in or stranded, EMERGENCY STORE while stranded.
func shown() -> Array[int]:
	var strips: Array[int] = [HULL, SPLIT]
	if sim.gliding() or sim.head_heat() > 0.0:
		strips.append(GLIDE_HEAT)
	if sim.stranded() or sim.tunnel_sealed():
		strips.append(STRANDING)
	if sim.stranded():
		strips.append(EMERGENCY_STORE)
	return strips


## The strip whose close-up is on the right panel: the one selected, or the
## HULL while that one does not apply.
func current() -> int:
	return selected if selected in shown() else HULL


## Where strip `strip` lies, in its own pixels; an empty Rect2 if it is not
## shown.
func strip_rect(strip: int) -> Rect2:
	var strips := shown()
	var at := strips.find(strip)
	if at < 0:
		return Rect2()
	var high := _strip_px()
	return Rect2(0.0, at * (high + _GAP_PX), size.x, high)


## Where the guard lies: under the strips.
func guard_rect() -> Rect2:
	var strips := shown()
	var top := strips.size() * (_strip_px() + _GAP_PX) - _GAP_PX + _GUARD_GAP_PX
	return Rect2(0.0, top, size.x, SelfDestructGuard.HEIGHT_PX)


## The hull's temperature as the HULL strip writes it.
func hull_text() -> String:
	return ThermalGauge.degrees(sim.vessel_temperature())


## The Head's heat from Glides as a share of its limit, 0 to 1, and what it
## means: a caution near the limit.
func head_fill() -> float:
	return clampf(sim.head_heat(), 0.0, 1.0)


func head_meaning() -> StringName:
	return StationTheme.CAUTION if sim.head_heat() >= HEAD_CAUTION else StationTheme.NOW


## The Head's heat in words: its share, whether it is CLIMBING in a Glide or
## COOLING after, and the reach it allows.
func head_words() -> Array[String]:
	var heat := "%d%%" % roundi(sim.head_heat() * 100.0)
	if sim.gliding():
		heat += "  CLIMBING"
	elif sim.head_heat() > 0.0:
		heat += "  COOLING"
	return [heat, "GLIDE REACH %s" % ThermalStrips.metres(sim.glide_reach())]


## The stranding clock in words and what it means: while stranded, the race
## itself (a warning when the hull would fail before the rescue arrives, a
## caution while the rescue wins it); sealed in but under way, what it would
## be if the plasma went now.
func clock_words() -> Array:
	var clock := sim.stranding_clock()
	if not sim.stranded():
		return ["if stranded now: %s" % DiveNotices.duration(clock), StationTheme.LEGEND]
	return [DiveNotices.duration(clock), StationTheme.WARNING if clock < sim.rescue_time() else StationTheme.CAUTION]


## The emergency store's draws together, per second (Thermal's holds
## self-destruct's dump), and how long it lasts at them (INF while nothing
## draws).
static func store_draw(of: DiveSimulation) -> float:
	return of.store_draw(DiveSimulation.STATION_THERMAL) + of.store_draw(DiveSimulation.STATION_COMMS)


## Each draw on the emergency store per second, apart: {thermal, the pumps;
## comms, the link; self_destruct, a running self-destruct's dump}.
static func store_draws(of: DiveSimulation) -> Dictionary:
	var dump := of.store_draw(DiveSimulation.DRAW_SELF_DESTRUCT)
	return {thermal = of.store_draw(DiveSimulation.STATION_THERMAL) - dump,
			comms = of.store_draw(DiveSimulation.STATION_COMMS), self_destruct = dump}


static func store_lasts(of: DiveSimulation) -> float:
	var draw := ThermalStrips.store_draw(of)
	return INF if draw <= 0.0 else of.emergency_store() / draw


## Metres as a reading writes them: whole metres, kilometres past 1000.
static func metres(distance: float) -> String:
	return "%d m" % roundi(distance) if distance < 1000.0 else "%.1f km" % (distance / 1000.0)


## Every word on the panel that is showing.
func texts() -> PackedStringArray:
	var words := PackedStringArray()
	for label in labels():
		if label.is_visible_in_tree() and not label.text.is_empty():
			words.append(label.text)
	return words


func labels() -> Array[Label]:
	var all: Array[Label] = []
	for writing in _writing:
		for part: Label in writing.values():
			all.append(part)
	all.append_array(_guard.labels())
	return all


## The controls on the panel: each strip's place to click, then the guard's.
func buttons() -> Array[PanelButton]:
	var all: Array[PanelButton] = []
	all.append_array(_picks)
	all.append_array(_guard.buttons())
	return all


func guard() -> SelfDestructGuard:
	return _guard


## Brings the writing up to the simulation and redraws, the right panel too.
func refresh() -> void:
	if sim == null or _writing.is_empty():
		return
	_write()
	_place()
	queue_redraw()
	_flow.queue_redraw()
	_guard.refresh()
	if detail:
		detail.refresh()


# --- Inside -------------------------------------------------------------------

func _init() -> void:
	theme = StationTheme.pair_theme()
	clip_contents = true
	add_child(_flow)
	for strip in NAMES.size():
		var writing := {}
		for part: StringName in [&"title", &"tag", &"what", &"figure", &"unit", &"left", &"right"]:
			var label := Label.new()
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(label)
			writing[part] = label
		StationTheme.dress(writing.title, StationTheme.NOW, StationTheme.PANEL_FONT_SMALL + 1, false,
				StationTheme.TRACKING_WIDE)
		StationTheme.dress(writing.tag, StationTheme.NOW, StationTheme.PANEL_FONT_TAG, false, StationTheme.TRACKING)
		# Dark letters on the tag's cyan (_draw()).
		writing.tag.theme_type_variation = StationTheme.LAMP_LIT_TEXT
		StationTheme.dress(writing.what, StationTheme.LEGEND, StationTheme.PANEL_FONT_SMALL)
		writing.what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		StationTheme.dress(writing.figure, StationTheme.NOW, 20)
		StationTheme.dress(writing.unit, StationTheme.LEGEND, StationTheme.PANEL_FONT_SMALL)
		for part: StringName in [&"left", &"right"]:
			StationTheme.dress(writing[part], StationTheme.LEGEND, StationTheme.PANEL_FONT_TINY, false, StationTheme.TRACKING)
		writing.title.text = NAMES[strip]
		writing.tag.text = "SEL"
		writing.what.text = WHAT[strip]
		_writing.append(writing)
	# The places to click lie over the strips' writing, so come after it.
	for strip in NAMES.size():
		var pick := PanelButton.new()
		pick.framed = false
		pick.command = {action = &"thermal_strip", index = strip}
		pick.reading_name = READINGS[strip]
		add_child(pick)
		_picks.append(pick)
	add_child(_guard)


func _process(delta: float) -> void:
	if _pace.due_at(delta, sim, DiveSimulation.STATION_THERMAL):
		refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_pace.hurry()
	elif what == NOTIFICATION_PREDELETE:
		_hull.free()


## A strip's height: its most, less if that many would leave the guard no
## room, never under its least.
func _strip_px() -> float:
	var count := shown().size()
	var room := size.y - _GUARD_GAP_PX - SelfDestructGuard.HEIGHT_PX - (count - 1) * _GAP_PX
	return clampf(room / count, _STRIP_LEAST_PX, _STRIP_MOST_PX)


func _mean(label: Label, meaning: StringName) -> void:
	label.theme_type_variation = StationTheme.variation(meaning)


func _write() -> void:
	_hull.sim = sim
	_flow.sim = sim
	_guard.sim = sim
	var strips := shown()
	for strip in NAMES.size():
		var showing := strip in strips
		for label: Label in _writing[strip].values():
			label.visible = showing
		_picks[strip].visible = showing
		_writing[strip].tag.visible = showing and strip == current()
	_flow.visible = SPLIT in strips
	var hull: Dictionary = _writing[HULL]
	hull.figure.text = hull_text()
	_mean(hull.figure, _hull.meaning())
	hull.unit.text = "°C  %s" % _hull.trend_words()
	hull.left.text = ""
	hull.right.text = ""
	var glide: Dictionary = _writing[GLIDE_HEAT]
	var words := head_words()
	glide.figure.text = ""
	glide.unit.text = ""
	glide.left.text = words[0]
	_mean(glide.left, head_meaning())
	glide.right.text = words[1]
	var stranding: Dictionary = _writing[STRANDING]
	var clock := clock_words()
	stranding.what.text = "the clock" if sim.stranded() else "sealed in"
	stranding.figure.text = clock[0] if sim.stranded() else ""
	_mean(stranding.figure, clock[1])
	stranding.unit.text = "" if sim.stranded() else clock[0]
	stranding.left.text = ""
	stranding.right.text = ""
	var store: Dictionary = _writing[EMERGENCY_STORE]
	store.figure.text = ""
	store.unit.text = ""
	store.left.text = "%d%% left" % roundi(sim.emergency_store() / sim.emergency_store_capacity() * 100.0)
	_mean(store.left, StationTheme.CAUTION if sim.emergency_store() < sim.relight_cost() else StationTheme.LEGEND)
	var lasts := store_lasts(sim)
	store.right.text = "lasts %s" % DiveNotices.duration(lasts) if is_finite(lasts) else "nothing draws"
	var split: Dictionary = _writing[SPLIT]
	for part: StringName in [&"figure", &"unit", &"left", &"right"]:
		split[part].text = ""


func _place() -> void:
	var strips := shown()
	for strip in strips:
		var box := strip_rect(strip)
		var writing: Dictionary = _writing[strip]
		var x := box.position.x + _PAD_PX
		var y := box.position.y + _PAD_PX
		writing.title.position = Vector2(x, y - 2.0)
		writing.tag.position = Vector2(x + writing.title.get_minimum_size().x + 6.0, y)
		writing.what.position = Vector2(x, y + 17.0)
		writing.what.size = Vector2(_NAMES_PX - _PAD_PX, 0.0)
		writing.what.max_lines_visible = maxi(1, floori((box.size.y - 2.0 * _PAD_PX - 17.0) / 15.0))
		var body := _body(strip)
		var figure: Label = writing.figure
		figure.position = Vector2(body.position.x, body.position.y)
		writing.unit.position = Vector2(body.position.x + (figure.get_minimum_size().x + 6.0
				if not figure.text.is_empty() else 0.0),
				body.position.y + (figure.get_minimum_size().y - writing.unit.get_minimum_size().y) / 2.0 + 2.0)
		var under: float = body.end.y - (writing.left as Label).get_minimum_size().y
		writing.left.position = Vector2(body.position.x, under)
		writing.right.position = Vector2(body.end.x - writing.right.get_minimum_size().x, under)
		_picks[strip].position = box.position
		_picks[strip].size = box.size
	if SPLIT in strips:
		var body := _body(SPLIT)
		_flow.position = body.position
		_flow.size = body.size
	var guard := guard_rect()
	_guard.position = guard.position
	_guard.size = guard.size


## A strip's body, right of its names: where its reading goes.
func _body(strip: int) -> Rect2:
	var box := strip_rect(strip)
	return Rect2(box.position.x + _PAD_PX + _NAMES_PX, box.position.y + _PAD_PX,
			box.size.x - 2.0 * _PAD_PX - _NAMES_PX, box.size.y - 2.0 * _PAD_PX)


## A bar along the foot of a strip's body, above its words if it has them.
func _bar_rect(strip: int) -> Rect2:
	var body := _body(strip)
	if strip == HULL:
		# Under the figure, as the prototype has it.
		return Rect2(body.position.x, body.position.y + (_writing[HULL].figure as Label).get_minimum_size().y + 2.0,
				body.size.x, 8.0)
	var under: float = body.end.y - (_writing[strip].left.get_minimum_size().y + 4.0)
	return Rect2(body.position.x, under - 8.0, body.size.x, 8.0)


func _draw() -> void:
	if sim == null:
		return
	_hull.sim = sim
	var on := current()
	for strip in shown():
		var box := strip_rect(strip)
		var chosen := strip == on
		draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.PANEL_COLOUR, 0.0),
				StationTheme.SELECTED_COLOUR if chosen else StationTheme.GRID_STRONG_COLOUR, 1, 4), box)
		if chosen:
			draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.PANEL_COLOUR, 0.0),
					StationTheme.faded(StationTheme.SELECTED_COLOUR, 0.25), 1, 3), box.grow(-1.0))
			var tag: Label = _writing[strip].tag
			draw_style_box(StationTheme.panel_box(StationTheme.SELECTED_COLOUR, StationTheme.SELECTED_COLOUR, 0, 2),
					Rect2(tag.position, tag.get_minimum_size()).grow_individual(4.0, 0.0, 4.0, 0.0))
	if HULL in shown():
		StationTheme.draw_bar(self, _bar_rect(HULL), sim.vessel_wear(), StationTheme.colour(_hull.wear_meaning()))
	if GLIDE_HEAT in shown():
		var bar := _bar_rect(GLIDE_HEAT)
		StationTheme.draw_bar(self, bar, head_fill(), StationTheme.colour(head_meaning()))
		var caution := bar.position.x + bar.size.x * HEAD_CAUTION
		draw_line(Vector2(caution, bar.position.y - 2.0), Vector2(caution, bar.end.y + 2.0), StationTheme.CAUTION_COLOUR, 2.0)
	if EMERGENCY_STORE in shown():
		var bar := _bar_rect(EMERGENCY_STORE)
		var low := sim.emergency_store() < sim.relight_cost()
		StationTheme.draw_bar(self, bar, sim.emergency_store() / sim.emergency_store_capacity(),
				StationTheme.CAUTION_COLOUR if low else StationTheme.NOW_COLOUR)
		var relight := bar.position.x + bar.size.x * sim.relight_store_share()
		draw_line(Vector2(relight, bar.position.y - 2.0), Vector2(relight, bar.end.y + 2.0), StationTheme.CAUTION_COLOUR, 2.0)
