## The Bore Station's left panel (#199, the prototype's Ride along): in the
## body of its screen's frame, its three strips, each a box with its names in
## a narrow column at the left and its picture filling the rest, as the
## prototype has them:
##
##   COLUMN     the Column in the Bore from the Head (left) to the Tail
##              (right), the rock in its own colours with the features
##              sliding along it, where the Arm is locked on (the Assay's
##              spot) and marks A and B.
##   ASSAY      the laser's element lines building on the spot, how sure the
##              reading is and how long until the feature reaches the Tail.
##   CHAMBERS   greyed, NOT FITTED: there is no coring yet.
##
## Clicking a strip selects it (cyan edged, tagged SEL); the right panel
## (BoreDetail) is its close-up, kept up to date from here. There is no
## reticle: the spot is aimed from the Arm (ArmRiding, #179), and the panels
## only show where it is locked on. The drawing of the Column and of the
## element lines is shared with the right panel (draw_column(),
## draw_spectrum()). Its colours are StationTheme's, but for the rock's own
## (ColumnLook), which are a picture of the world.
class_name BorePanel
extends Control

## The Column's metres beyond the Head and the Tail drawn on the overview.
const OVERVIEW_BEYOND_M := 0.5
## Where each element's strongest lines fall in a laser spark's light, in
## nanometres: real emission lines (NIST), the ones a LIBS reading of rock
## shows plainly.
const ELEMENT_LINES_NM := {
	&"Si": [288.0, 390.0], &"Fe": [404.0, 438.0, 495.0], &"Ca": [393.0, 422.0], &"Al": [309.0, 396.0],
	&"Mg": [285.0, 518.0], &"Na": [589.0], &"K": [766.0], &"H": [656.0], &"Ti": [334.0, 498.0],
	&"O": [777.0], &"C": [248.0], &"S": [545.0], &"Cu": [325.0, 510.0],
}
const SPECTRUM_FROM_NM := 240.0
const SPECTRUM_TO_NM := 800.0
## How many sparks a second the analysis head fires while reading
## (AnalysisHead's, as ChemCam).
const SPARKS_PER_S := 3.0
## A run of rock on the zoomed Column is named only when wider than this, in
## the panel's pixels (the prototype's).
const ROCK_NAME_LEAST_PX := 50.0

const _STRIP_HIGH_PX: Array[float] = [76.0, 82.0, 56.0]
const _GAP_PX := 8.0
const _PAD_PX := 8.0
const _NAMES_PX := 118.0
## How faint a strip that is NOT FITTED is drawn: the prototype's 0.38.
const _NOT_FITTED := 0.38
## A plot's inner margin either side of the Bore along it.
const _ALONG_PAD_PX := 14.0

var sim: DiveSimulation
var marks: BoreMarks
var detail: BoreDetail
## Where the Assay's spot is now, metres behind the Head, or NAN: the Arm's
## lock (BoreStation hands ArmRiding's spot_z on); unset, the middle of the
## feature locked on to.
var spot_behind_head: Callable

## Each strip's writing: {name, tag, first, second}, top to bottom.
var _strips: Array[Dictionary] = []
var _picks: Array[PanelButton] = []
var _assay_left := Label.new()
var _assay_right := Label.new()
var _pace := ScreenPace.new()


## A time in minutes and seconds ("1:13"), or "halted" for never.
static func clock_text(seconds: float) -> String:
	if is_inf(seconds) or is_nan(seconds):
		return "halted"
	var whole := roundi(seconds)
	return "%d:%02d" % [whole / 60, whole % 60]


## The spot now, metres behind the Head, or NAN with none: where the Arm says
## it is, else the middle of the feature locked on to.
static func spot_of(sim: DiveSimulation, given: Callable) -> float:
	if sim.observed_feature() < 0:
		return NAN
	if given.is_valid():
		var at: float = given.call()
		if not is_nan(at):
			return at
	for feature in sim.features_in_column():
		if feature.id == sim.observed_feature():
			return sim.distance() - feature.at
	return NAN


## The feature locked on to, or null.
static func locked_feature(sim: DiveSimulation) -> ColumnFeature:
	for feature in sim.features_in_column():
		if feature.id == sim.observed_feature():
			return feature
	return null


## A feature as the panels name it: its kind, and the target it is.
static func feature_name(feature: ColumnFeature) -> String:
	var called := String(feature.kind).capitalize()
	return called if feature.target == &"" else "Target %s: %s" % [feature.target, called]


## Where `metres` behind the Head lies across `plot`, which shows from_m to
## to_m behind the Head (the Head toward the left).
static func x_of(plot: Rect2, from_m: float, to_m: float, metres: float) -> float:
	var inside := plot.size.x - 2.0 * _ALONG_PAD_PX
	return plot.position.x + _ALONG_PAD_PX + (metres - from_m) * inside / (to_m - from_m)


## The other way: metres behind the Head at `x` across `plot`.
static func metres_at(plot: Rect2, from_m: float, to_m: float, x: float) -> float:
	var inside := plot.size.x - 2.0 * _ALONG_PAD_PX
	return from_m + (x - plot.position.x - _ALONG_PAD_PX) * (to_m - from_m) / inside


## The Column from `from_m` to `to_m` behind the Head on `canvas` across
## `plot`: the glass, the rock in its own colours (or the melt in a Glide),
## the features, the bracket of the longest core sample, marks A and B, the
## Head and the Tail, and the Arm's lock at `spot` (NAN: none). `mini` is
## the overview's thin drawing; `ticks` writes metres under it; a `window`
## (x from, x to in metres; empty for none) is outlined.
static func draw_column(canvas: CanvasItem, plot: Rect2, from_m: float, to_m: float, sim: DiveSimulation,
		bore_marks: BoreMarks, spot: float, mini: bool, ticks := false, window := Vector2(NAN, NAN)) -> void:
	var top := plot.position.y + (6.0 if mini else 26.0)
	var bottom := plot.end.y - (6.0 if mini else 26.0)
	var length := DiveSimulation.VESSEL_LENGTH_M
	var x := func(m: float) -> float: return x_of(plot, from_m, to_m, m)
	canvas.draw_rect(plot, StationTheme.GLASS_COLOUR)
	if sim == null:
		return
	var head_x: float = x.call(maxf(0.0, from_m))
	var tail_x: float = x.call(minf(length, to_m))
	if sim.gliding():
		canvas.draw_rect(Rect2(head_x, top, tail_x - head_x, bottom - top), StationTheme.faded(StationTheme.CAUTION_COLOUR, 0.45))
		if not mini:
			PlasmaDisplay.draw_caption(canvas, Vector2(plot.get_center().x - 90.0, (top + bottom) / 2.0 + 4.0),
					"MELT · NO COLUMN IN A GLIDE", StationTheme.NOW_COLOUR)
	else:
		_draw_rock(canvas, x, top, bottom, maxf(0.0, from_m), minf(length, to_m), sim)
		for feature in sim.features_in_column():
			var middle := sim.distance() - feature.at
			var near: float = x.call(clampf(middle - feature.size_m / 2.0, from_m, to_m))
			var far: float = x.call(clampf(middle + feature.size_m / 2.0, from_m, to_m))
			if far <= plot.position.x or near >= plot.end.x:
				continue
			canvas.draw_rect(Rect2(near, top, maxf(2.0, far - near), bottom - top), StationTheme.faded(StationTheme.SCREEN_COLOUR, 0.82))
			if feature.is_recorded():
				canvas.draw_line(Vector2(near, bottom), Vector2(maxf(near + 2.0, far), bottom), StationTheme.ENGAGED_COLOUR, 2.0)
		if not mini:
			_draw_rock_names(canvas, x, bottom, maxf(0.0, from_m), minf(length, to_m), sim)
	var a := BoreMarks.behind(sim, bore_marks.a) if bore_marks else NAN
	var b := BoreMarks.behind(sim, bore_marks.b) if bore_marks else NAN
	if not mini and not sim.gliding():
		var from := a if not is_nan(a) else spot
		if not is_nan(from):
			# The bracket: toward the Head from A (or the spot, faintly, as a
			# guide), unless B lies toward the Tail.
			var way := 1.0 if not is_nan(b) and b > from else -1.0
			var to := from + way * BoreMarks.bracket_m()
			var y := top - 8.0
			var colour := StationTheme.faded(StationTheme.SELECTED_COLOUR, 0.9 if not is_nan(a) else 0.35)
			canvas.draw_polyline(PackedVector2Array([Vector2(x.call(from), y + 5.0), Vector2(x.call(from), y),
					Vector2(x.call(to), y), Vector2(x.call(to), y + 5.0)]), colour, 1.5)
			if not is_nan(a):
				PlasmaDisplay.draw_caption(canvas, Vector2((x.call(from) + x.call(to)) / 2.0 - 14.0, y - 3.0),
						"%.1f m" % BoreMarks.bracket_m(), StationTheme.SELECTED_COLOUR)
	if not is_nan(a) and not is_nan(b):
		var near: float = x.call(clampf(minf(a, b), from_m, to_m))
		var far: float = x.call(clampf(maxf(a, b), from_m, to_m))
		canvas.draw_rect(Rect2(near, top, far - near, bottom - top), StationTheme.faded(StationTheme.SELECTED_COLOUR, 0.18))
	for mark: Array in [["A", a], ["B", b]]:
		var at: float = mark[1]
		if is_nan(at) or at < from_m or at > to_m:
			continue
		var mx: float = x.call(at)
		canvas.draw_rect(Rect2(mx - 1.0, top, 2.0, bottom - top), StationTheme.SELECTED_COLOUR)
		if not mini:
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(mx, bottom), Vector2(mx - 5.0, bottom + 8.0),
					Vector2(mx + 5.0, bottom + 8.0)]), StationTheme.SELECTED_COLOUR)
			PlasmaDisplay.draw_caption(canvas, Vector2(mx - 3.0, bottom + 19.0), mark[0], StationTheme.SELECTED_COLOUR)
	# The Head and the Tail.
	for end: Array in [[0.0, "HEAD"], [length, "TAIL"]]:
		if end[0] < from_m or end[0] > to_m:
			continue
		var ex: float = x.call(end[0])
		canvas.draw_rect(Rect2(ex - 1.0, top - 4.0, 3.0, bottom - top + 8.0), StationTheme.NOW_COLOUR)
		if not mini:
			PlasmaDisplay.draw_caption(canvas, Vector2(ex + 4.0, plot.position.y + 12.0) if end[0] == 0.0
					else Vector2(ex - 4.0, plot.position.y + 12.0), end[1], StationTheme.LEGEND_COLOUR, end[0] != 0.0)
	if not is_nan(spot) and spot >= from_m and spot <= to_m:
		_draw_lock(canvas, plot, x.call(spot), (top + bottom) / 2.0, top, mini, head_x, tail_x, sim)
	if ticks:
		for m in range(ceili(from_m), floori(to_m) + 1):
			var tx: float = x.call(float(m))
			canvas.draw_line(Vector2(tx + 0.5, bottom + 1.0), Vector2(tx + 0.5, bottom + 6.0), StationTheme.LEGEND_COLOUR, 1.0)
			PlasmaDisplay.draw_caption(canvas, Vector2(tx - 8.0, bottom + 19.0), "%d m" % m, StationTheme.LEGEND_COLOUR)
	if not is_nan(window.x):
		canvas.draw_rect(Rect2(x.call(window.x), plot.position.y + 1.0, x.call(window.y) - x.call(window.x),
				plot.size.y - 2.0), StationTheme.SELECTED_COLOUR, false, 1.0)


## The rock from `from_m` to `to_m` behind the Head, one box for each run
## of one Medium (rock_runs()). Off the overview, the names go on after the
## features (_draw_rock_names(), as the prototype's zoomed Column has, #223).
static func _draw_rock(canvas: CanvasItem, x: Callable, top: float, bottom: float, from_m: float, to_m: float,
		sim: DiveSimulation) -> void:
	for run: Dictionary in rock_runs(sim, from_m, to_m):
		var colour := StationTheme.faded(StationTheme.CAUTION_COLOUR, 0.3) if run.medium == null \
				else StationTheme.faded(ColumnLook.matrix_colour(run.medium), 0.6)
		var near: float = x.call(run.from)
		var far: float = x.call(run.to)
		canvas.draw_rect(Rect2(near, top, far - near, bottom - top), colour)


## Each run's name along its foot, in the widest part of it no feature
## covers, where that is wider than ROCK_NAME_LEAST_PX (drawn over the
## features, so a feature never hides the name).
static func _draw_rock_names(canvas: CanvasItem, x: Callable, bottom: float, from_m: float, to_m: float,
		sim: DiveSimulation) -> void:
	for run: Dictionary in rock_runs(sim, from_m, to_m):
		if run.medium == null:
			continue
		var clear := _clear_of_features(sim, run.from, run.to)
		var near: float = x.call(clear.x)
		var far: float = x.call(clear.y)
		if far - near > ROCK_NAME_LEAST_PX:
			_draw_rock_name(canvas, rock_name(run.medium), (near + far) / 2.0, bottom - 4.0)


## The widest stretch from `from_m` to `to_m` behind the Head that no
## feature in the Column covers, as (from, to); (from, from) if all of it is.
static func _clear_of_features(sim: DiveSimulation, from_m: float, to_m: float) -> Vector2:
	var pieces: Array[Vector2] = [Vector2(from_m, to_m)]
	for feature in sim.features_in_column():
		var middle := sim.distance() - feature.at
		var covered := Vector2(middle - feature.size_m / 2.0, middle + feature.size_m / 2.0)
		var left: Array[Vector2] = []
		for piece in pieces:
			if covered.y <= piece.x or covered.x >= piece.y:
				left.append(piece)
				continue
			if covered.x > piece.x:
				left.append(Vector2(piece.x, covered.x))
			if covered.y < piece.y:
				left.append(Vector2(covered.y, piece.y))
		pieces = left
	var widest := Vector2(from_m, from_m)
	for piece in pieces:
		if piece.y - piece.x > widest.y - widest.x:
			widest = piece
	return widest


## The Column from `from_m` to `to_m` behind the Head as runs of one rock, a
## tenth of a metre at a time: each {from, to, medium}, the medium null
## where the Column is absent (cut away); none where there is no Column.
static func rock_runs(sim: DiveSimulation, from_m: float, to_m: float) -> Array[Dictionary]:
	const CELL_M := 0.1
	var runs: Array[Dictionary] = []
	var start := from_m
	var medium: Medium = null
	var absent := false
	var at := from_m
	while at < to_m + CELL_M * 0.5:
		var end := at >= to_m
		var here: Medium = null if end else sim.column_at(at)
		var gone := false if end else sim.column_absent(at)
		if end or here != medium or gone != absent:
			if at > start and (medium != null or absent):
				runs.append({from = start, to = minf(at, to_m), medium = null if absent else medium})
			start = at
			medium = here
			absent = gone
		if end:
			break
		at = minf(at + CELL_M, to_m)
	return runs


## The rocks named along a Column drawn across `plot` from `from_m` to
## `to_m` (draw_column(), not mini): each run with room for its name clear
## of the features, in order from the Head.
static func rock_names(sim: DiveSimulation, plot: Rect2, from_m: float, to_m: float) -> PackedStringArray:
	var names := PackedStringArray()
	if sim.gliding():
		return names
	var length := DiveSimulation.VESSEL_LENGTH_M
	for run: Dictionary in rock_runs(sim, maxf(0.0, from_m), minf(length, to_m)):
		if run.medium == null:
			continue
		var clear := _clear_of_features(sim, run.from, run.to)
		if x_of(plot, from_m, to_m, clear.y) - x_of(plot, from_m, to_m, clear.x) > ROCK_NAME_LEAST_PX:
			names.append(rock_name(run.medium))
	return names


## A rock's name as the zoomed Column writes it: "SANDSTONE".
static func rock_name(medium: Medium) -> String:
	return String(medium.name).replace("_", " ").to_upper()


## A rock's name centred on `middle_x`, its baseline at `base`, in the
## prototype's faint white.
static func _draw_rock_name(canvas: CanvasItem, text: String, middle_x: float, base: float) -> void:
	var font := StationTheme.font()
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, StationTheme.PANEL_FONT_TAG).x
	canvas.draw_string(font, Vector2(middle_x - wide / 2.0, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			StationTheme.PANEL_FONT_TAG, StationTheme.faded(StationTheme.NOW_COLOUR, 0.8))


## Where the Arm is locked on, at `spot_x`: on the close-up the analysis head
## on its rail and its laser down to the spot, on the overview a tick; the
## spot ringed, and sparking while the reading fires.
static func _draw_lock(canvas: CanvasItem, plot: Rect2, spot_x: float, middle: float, top: float, mini: bool,
		head_x: float, tail_x: float, sim: DiveSimulation) -> void:
	var assay := sim.assay()
	var firing := assay != null and assay.alongside and not assay.sureness >= 1.0
	var spark := firing and fmod(sim.dive_time() * SPARKS_PER_S, 1.0) < 0.5
	if mini:
		canvas.draw_rect(Rect2(spot_x - 1.0, plot.position.y, 2.0, top - plot.position.y), StationTheme.SELECTED_COLOUR)
	else:
		var rail := plot.position.y + 18.0
		canvas.draw_rect(Rect2(head_x, rail, tail_x - head_x, 2.0), StationTheme.RULE_COLOUR)
		canvas.draw_rect(Rect2(spot_x - 8.0, rail - 5.0, 16.0, 9.0), StationTheme.NOW_COLOUR)
		PlasmaDisplay.draw_caption(canvas, Vector2(spot_x + 12.0, rail + 3.0), "ARM", StationTheme.SELECTED_COLOUR)
		canvas.draw_line(Vector2(spot_x + 0.5, rail + 4.0), Vector2(spot_x + 0.5, middle),
				StationTheme.faded(StationTheme.SELECTED_COLOUR, 0.9 if spark else 0.5), 1.0)
	if spark:
		canvas.draw_circle(Vector2(spot_x, middle), 2.0 if mini else 3.0, StationTheme.NOW_COLOUR)
	canvas.draw_arc(Vector2(spot_x, middle), 3.5 if mini else 6.0, 0.0, TAU, 24,
			StationTheme.faded(StationTheme.SELECTED_COLOUR, 0.8), 1.0, true)


## The element lines read so far on `canvas` across `plot`: one trace over
## the light's span, each element's lines standing as far out of the noise as
## the reading is sure (Assay.lines), the noise fading as it firms. `big`
## names the lines and the span's ends; with no assay, "NO SPOT".
static func draw_spectrum(canvas: CanvasItem, plot: Rect2, assay: Assay, time_s: float, big: bool) -> void:
	PlasmaDisplay.draw_plot(canvas, plot, Vector2i(14, 4))
	if assay == null:
		if big:
			PlasmaDisplay.draw_caption(canvas, plot.get_center() + Vector2(-22.0, 4.0), "NO SPOT", StationTheme.LEGEND_COLOUR)
		return
	canvas.draw_polyline(spectrum_points(plot, assay, time_s, big), StationTheme.NOW_COLOUR, 1.2, true)
	if not big:
		return
	var span := SPECTRUM_TO_NM - SPECTRUM_FROM_NM
	for element: StringName in assay.lines:
		if assay.lines[element] < 0.02 or not ELEMENT_LINES_NM.has(element):
			continue
		# Each named over its strongest line, the first listed.
		var nm: float = ELEMENT_LINES_NM[element][0]
		var lx := plot.position.x + (nm - SPECTRUM_FROM_NM) / span * plot.size.x
		PlasmaDisplay.draw_caption(canvas, Vector2(lx - 5.0, plot.position.y + 12.0), String(element),
				StationTheme.SELECTED_COLOUR)
	PlasmaDisplay.draw_caption(canvas, Vector2(plot.position.x + 3.0, plot.end.y - 4.0),
			"%d nm" % roundi(SPECTRUM_FROM_NM), StationTheme.LEGEND_COLOUR)
	PlasmaDisplay.draw_caption(canvas, Vector2(plot.end.x - 3.0, plot.end.y - 4.0),
			"%d nm" % roundi(SPECTRUM_TO_NM), StationTheme.LEGEND_COLOUR, true)


## The trace of the element lines across `plot`: higher where the light is
## stronger.
static func spectrum_points(plot: Rect2, assay: Assay, time_s: float, big: bool) -> PackedVector2Array:
	var points := PackedVector2Array()
	var base := plot.end.y - (18.0 if big else 2.0)
	var high := base - plot.position.y - 8.0
	var steps := maxi(2, roundi(plot.size.x / 2.0))
	var span := SPECTRUM_TO_NM - SPECTRUM_FROM_NM
	for i in steps + 1:
		var nm := SPECTRUM_FROM_NM + span * i / steps
		var light := (1.0 - assay.sureness) * 0.25 * absf(sin(nm * 1.7 + time_s * 9.0) * sin(nm * 0.31 - time_s * 4.0))
		for element: StringName in assay.lines:
			for line: float in ELEMENT_LINES_NM.get(element, []):
				light += assay.lines[element] * 1.6 * exp(-pow(nm - line, 2.0) / 6.0)
		points.append(Vector2(plot.position.x + plot.size.x * i / steps, base - minf(light, 1.0) * high))
	return points


## Every word on the panel that is showing.
func texts() -> PackedStringArray:
	var words := PackedStringArray()
	for label in labels():
		if label.is_visible_in_tree() and not label.text.is_empty():
			words.append(label.text)
	return words


func labels() -> Array[Label]:
	var all: Array[Label] = [_assay_left, _assay_right]
	for writing in _strips:
		all.append_array([writing.name, writing.tag, writing.first, writing.second])
	return all


## Strip `index`'s box, in the panel's pixels.
func strip_rect(index: int) -> Rect2:
	var y := 0.0
	for i in index:
		y += _STRIP_HIGH_PX[i] + _GAP_PX
	return Rect2(0.0, y, size.x, _STRIP_HIGH_PX[index])


## Where strip `index` draws its picture.
func body_rect(index: int) -> Rect2:
	var box := strip_rect(index)
	var from := _PAD_PX + _NAMES_PX + _GAP_PX
	return Rect2(box.position.x + from, box.position.y + _PAD_PX, box.size.x - from - _PAD_PX, box.size.y - 2.0 * _PAD_PX)


## The clickable place over each strip, top to bottom.
func picks() -> Array[PanelButton]:
	return _picks


## Brings the writing up to the simulation, redraws, and refreshes the right
## panel.
func refresh() -> void:
	if sim == null or marks == null:
		return
	marks.forget_gone(sim)
	_write()
	_place()
	queue_redraw()
	if detail:
		detail.refresh()


func _init() -> void:
	theme = StationTheme.pair_theme()
	clip_contents = true
	for i in BoreMarks.STRIPS.size():
		var writing := {}
		for part: StringName in [&"name", &"tag", &"first", &"second"]:
			var label := Label.new()
			add_child(label)
			writing[part] = label
		StationTheme.dress(writing.name, StationTheme.NOW, StationTheme.PANEL_FONT_SMALL + 1, false, StationTheme.TRACKING_WIDE)
		StationTheme.dress(writing.tag, StationTheme.NOW, StationTheme.PANEL_FONT_TAG, false, StationTheme.TRACKING)
		# Dark letters on the tag's cyan (_draw()).
		writing.tag.theme_type_variation = StationTheme.LAMP_LIT_TEXT
		writing.tag.text = "SEL"
		for part: StringName in [&"first", &"second"]:
			StationTheme.dress(writing[part], StationTheme.LEGEND, StationTheme.PANEL_FONT_SMALL)
		writing.name.text = BoreMarks.STRIPS[i]
		_strips.append(writing)
		var pick := PanelButton.new()
		pick.command = {action = &"bore_strip", index = i}
		pick.framed = false
		pick.reading_name = StringName("pick_%s" % BoreMarks.STRIPS[i].to_lower())
		_picks.append(pick)
	for label: Label in [_assay_left, _assay_right]:
		add_child(label)
		StationTheme.dress(label, StationTheme.LEGEND, StationTheme.PANEL_FONT_SMALL)
	# Clickable places come after the writing they lie over.
	for pick in _picks:
		add_child(pick)


func _process(delta: float) -> void:
	if _pace.due_at(delta, sim, DiveSimulation.STATION_BORE):
		refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_pace.hurry()


func _mean(label: Label, meaning: StringName) -> void:
	label.theme_type_variation = StationTheme.variation(meaning)


func _write() -> void:
	for i in _strips.size():
		_strips[i].tag.visible = marks.strip == i
	var column: Dictionary = _strips[BoreMarks.COLUMN]
	column.first.text = "Head → Tail"
	var melted := sim.gliding()
	column.second.text = "MELTED" if melted else "locked on" if sim.observed_feature() >= 0 else "full"
	_mean(column.second, StationTheme.CAUTION if melted else StationTheme.SELECTED
			if sim.observed_feature() >= 0 else StationTheme.LEGEND)
	var assay_writing: Dictionary = _strips[BoreMarks.ASSAY]
	var assay := sim.assay()
	var feature := locked_feature(sim)
	if assay == null or feature == null:
		assay_writing.first.text = "no spot"
		_assay_left.text = "Arm not locked on"
		_assay_right.text = ""
	else:
		assay_writing.first.text = feature_name(feature) if assay.sureness >= 1.0 else "reading…"
		_assay_left.text = "%d%%" % roundi(assay.sureness * 100.0)
		_assay_right.text = "halted" if is_inf(assay.seconds_to_tail) \
				else "%s to the Tail" % clock_text(assay.seconds_to_tail)
	_mean(assay_writing.first, StationTheme.NOW if assay != null and assay.sureness >= 1.0 else StationTheme.LEGEND)
	assay_writing.second.text = "" if assay == null or assay.alongside else "NOT ALONGSIDE"
	_mean(assay_writing.second, StationTheme.CAUTION)
	var chambers: Dictionary = _strips[BoreMarks.CHAMBERS]
	chambers.first.text = "NOT FITTED"
	chambers.second.text = ""
	for part: StringName in [&"name", &"first"]:
		(chambers[part] as Label).modulate.a = _NOT_FITTED


func _place() -> void:
	for i in _strips.size():
		var box := strip_rect(i)
		var writing: Dictionary = _strips[i]
		var x := box.position.x + _PAD_PX + 1.0
		var y := box.position.y + _PAD_PX
		writing.name.position = Vector2(x, y)
		var name_high: float = writing.name.get_minimum_size().y
		writing.tag.position = Vector2(x + writing.name.get_minimum_size().x + 6.0,
				y + (name_high - writing.tag.get_minimum_size().y) / 2.0)
		writing.first.position = Vector2(x, y + name_high + 1.0)
		writing.second.position = Vector2(x, y + name_high + 16.0)
		for part: StringName in [&"first", &"second"]:
			(writing[part] as Label).size.x = _NAMES_PX
			(writing[part] as Label).clip_text = true
		_picks[i].position = box.position
		_picks[i].size = box.size
	var body := body_rect(BoreMarks.ASSAY)
	var row := body.end.y - _assay_left.get_minimum_size().y
	_assay_left.position = Vector2(body.position.x, row)
	_assay_right.position = Vector2(body.end.x - _assay_right.get_minimum_size().x, row)


## Where the ASSAY strip draws its element lines and its sureness bar.
func _assay_rects() -> Array[Rect2]:
	var body := body_rect(BoreMarks.ASSAY)
	var lines := Rect2(body.position, Vector2(body.size.x, 30.0))
	var bar := Rect2(body.position.x, lines.end.y + 7.0, body.size.x, 6.0)
	var rects: Array[Rect2] = [lines, bar]
	return rects


func _draw() -> void:
	for i in BoreMarks.STRIPS.size():
		var selected := marks != null and marks.strip == i
		var box := strip_rect(i).grow(-0.5)
		var edge := StationTheme.SELECTED_COLOUR if selected else StationTheme.GRID_STRONG_COLOUR
		if i == BoreMarks.CHAMBERS:
			edge = StationTheme.faded(edge, _NOT_FITTED)
		draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.PANEL_COLOUR, 0.0), edge), box)
		if selected:
			draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.PANEL_COLOUR, 0.0),
					StationTheme.faded(StationTheme.SELECTED_COLOUR, 0.25)), box.grow(-1.0))
			var tag: Label = _strips[i].tag
			draw_style_box(StationTheme.panel_box(StationTheme.SELECTED_COLOUR, StationTheme.SELECTED_COLOUR, 0, 2),
					Rect2(tag.position - Vector2(4.0, 0.0), tag.get_minimum_size() + Vector2(8.0, 0.0)))
	if sim == null:
		return
	var length := DiveSimulation.VESSEL_LENGTH_M
	var spot := spot_of(sim, spot_behind_head)
	draw_column(self, body_rect(BoreMarks.COLUMN), -OVERVIEW_BEYOND_M, length + OVERVIEW_BEYOND_M, sim, marks, spot, true)
	var rects := _assay_rects()
	var assay := sim.assay()
	draw_spectrum(self, rects[0], assay, sim.dive_time(), false)
	draw_style_box(StationTheme.panel_box(StationTheme.GLASS_COLOUR, StationTheme.GRID_STRONG_COLOUR, 1, 3), rects[1].grow(1.0))
	if assay != null:
		var sure := assay.sureness
		draw_rect(Rect2(rects[1].position, Vector2(rects[1].size.x * clampf(sure, 0.0, 1.0), rects[1].size.y)),
				StationTheme.faded(StationTheme.ENGAGED_COLOUR if sure >= 1.0 else StationTheme.SELECTED_COLOUR, 0.75))
