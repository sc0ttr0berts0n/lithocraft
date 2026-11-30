## Navigation's left panel (#197, the pick in design 32): in the body of its
## screen's frame, two tabs, PLOT and PROSPECT, each with three strips, one
## under another. Clicking a strip picks it (cyan edged, tagged SEL) and the
## right panel (NavigationDetail), which this one keeps up to date, is its
## close-up with its controls; the tab's key is boxed on the other tab.
##
##   PLOT
##   SCOPE       the Course dialled (pending amber), and the plan over the
##               section small (the point cloud's picture, ScanDisplay).
##   BEAM        its width and aim, pulsing by itself or by hand, and the
##               transducer's heat as a bar with its mark (#192).
##   GLIDE PLOT  the plot against the reach the heat allows (amber) and what
##               the scan shows (cyan), as a bar, and Navigation's Glide line.
##   PROSPECT
##   SWEEP       its range and state, and its spiral small (SweepSpiral).
##   TARGETS     how many the Orders name, and each with its distance, the
##               picked one cyan.
##   TARGET      the picked Target's name, and the look down the path small
##               (DownThePath).
##
## It reads only the simulation and the view state NavigationStation hands it
## (tab, strip, target, three_d) and keeps nothing else but its pace. Its
## writing is Labels under the pair's Theme; its colours are StationTheme's.
class_name NavigationStrips
extends Control

## Each strip's name, what it shows, and its name as a reading, by strip
## (NavigationStation.SCOPE ...).
const NAMES: Array[String] = ["SCOPE", "BEAM", "GLIDE PLOT", "SWEEP", "TARGETS", "TARGET"]
const WHAT: Array[String] = ["plan · section", "width · aim", "along the Course", "the spiral",
		"from the Orders", "down the path"]
const READINGS: Array[StringName] = [&"pick_scope", &"pick_beam", &"pick_glide_plot", &"pick_sweep",
		&"pick_targets", &"pick_target"]
const TAB_NAMES: Array[String] = ["PLOT", "PROSPECT"]
## Targets listed on the TARGETS strip at most.
const LISTED_MOST := 4
## The Glide bar's scale: this much room past the longer of the plot and the
## scan, and never shorter than this many metres.
const GLIDE_ROOM := 1.25
const GLIDE_LEAST_M := 100.0

## The layout, in the panel's pixels: the tabs' row, a strip's height at its
## most and least, its padding, its names' column, the gap between strips.
const _TAB_PX := 22.0
const _STRIP_MOST_PX := 112.0
const _STRIP_LEAST_PX := 64.0
const _PAD_PX := 8.0
const _NAMES_PX := 132.0
const _GAP_PX := 8.0

var sim: DiveSimulation
## The point cloud, whose picture SCOPE shows small.
var scan: ScanDisplay
## The right panel, brought up to date with this one (refresh()).
var detail: NavigationDetail
## The view state, as NavigationStation hands it.
var tab := NavigationStation.TAB_PLOT
var strip := NavigationStation.SCOPE
var target: TargetRegion
var three_d := false

## Each strip's writing by strip: {title, tag, what, figure, left, right}.
var _writing: Array[Dictionary] = []
var _picks: Array[PanelButton] = []
var _tab_names: Array[Label] = []
var _tab_key := Label.new()
var _tab_switch := PanelButton.for_key("", &"navigation_tab", 0)
var _scope := TextureRect.new()
var _spiral := SweepSpiral.new()
var _path := DownThePath.new()
var _listed: Array[Label] = []
## Drawn every frame while the crew is at Navigation, a few times a second
## while not.
var _pace := ScreenPace.new()


# --- What it shows -----------------------------------------------------------

## The strips on the tab shown, in order.
func shown() -> Array:
	return NavigationStation.TABS[tab]


## Where strip `which` lies, in its own pixels; an empty Rect2 if it is not
## on the tab shown.
func strip_rect(which: int) -> Rect2:
	var at := shown().find(which)
	if at < 0:
		return Rect2()
	var high := _strip_px()
	return Rect2(0.0, _TAB_PX + _GAP_PX + at * (high + _GAP_PX), size.x, high)


## The Course as dialled, small: "+20 · 040", with a pending one after it.
func course_text() -> String:
	var live := "%s · %03d" % [ScanDisplay.signed_degrees(sim.course_pitch()), roundi(sim.course_heading()) % 360]
	if not sim.has_pending_course():
		return live
	return "%s → %s · %03d PEND" % [live, ScanDisplay.signed_degrees(sim.pending_course_pitch()),
			roundi(sim.pending_course_heading()) % 360]


## The transducer's heat in Navigation's words, the Reactor's
## (PlasmaDisplay.transducer_text()).
func transducer_words() -> String:
	return PlasmaDisplay.transducer_text(sim.transducer_heat(), sim.transducer_mark(), sim.transducer_locked())


## The meaning of the transducer's heat: a caution past its mark.
func transducer_meaning() -> StringName:
	return StationTheme.CAUTION if sim.transducer_heat() > sim.transducer_mark() else StationTheme.NOW


## The longest Glide the bar shows, metres: a quarter more than the plot or
## what the scan shows, whichever is longer, so both fit with room past them;
## a reach beyond it is marked at the bar's end.
func glide_scale_m() -> float:
	return maxf(sim.dialled_glide(), maxf(sim.glide_scan_shows(), GLIDE_LEAST_M)) * GLIDE_ROOM


## A Target's distance from the Head, metres, as the scan has it.
func distance_to(region: TargetRegion) -> float:
	return region.centre.distance_to(sim.head_position())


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
	all.append_array(_tab_names)
	all.append(_tab_key)
	all.append_array(_listed)
	return all


## The controls on the panel: each strip's place to click, then the tab's.
func buttons() -> Array[PanelButton]:
	var all: Array[PanelButton] = []
	all.append_array(_picks)
	all.append(_tab_switch)
	return all


## Brings the writing up to the simulation and redraws, the right panel too.
func refresh() -> void:
	if sim == null or _writing.is_empty():
		return
	_write()
	_place()
	queue_redraw()
	_spiral.queue_redraw()
	_path.queue_redraw()
	if detail:
		detail.refresh()


# --- Inside -------------------------------------------------------------------

func _init() -> void:
	theme = StationTheme.pair_theme()
	clip_contents = true
	_scope.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_scope.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_scope.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for picture: Control in [_scope, _spiral, _path]:
		add_child(picture)
	for which in NAMES.size():
		var writing := {}
		for part: StringName in [&"title", &"tag", &"what", &"figure", &"left", &"right"]:
			var label := Label.new()
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(label)
			writing[part] = label
		StationTheme.dress(writing.title, StationTheme.NOW, StationTheme.PANEL_FONT_SMALL + 1, false,
				StationTheme.TRACKING_WIDE)
		StationTheme.dress(writing.tag, StationTheme.NOW, StationTheme.PANEL_FONT_TAG, false, StationTheme.TRACKING)
		writing.tag.theme_type_variation = StationTheme.LAMP_LIT_TEXT
		StationTheme.dress(writing.what, StationTheme.LEGEND, StationTheme.PANEL_FONT_SMALL)
		StationTheme.dress(writing.figure, StationTheme.SELECTED, StationTheme.PANEL_FONT_SMALL)
		writing.figure.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		for part: StringName in [&"left", &"right"]:
			StationTheme.dress(writing[part], StationTheme.LEGEND, StationTheme.PANEL_FONT_TINY, false,
					StationTheme.TRACKING)
		writing.left.clip_text = true
		writing.title.text = NAMES[which]
		writing.tag.text = "SEL"
		writing.what.text = WHAT[which]
		_writing.append(writing)
	for i in LISTED_MOST:
		var label := Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
		StationTheme.dress(label, StationTheme.LEGEND, StationTheme.PANEL_FONT_SMALL)
		_listed.append(label)
	for name in TAB_NAMES:
		var label := Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
		StationTheme.dress(label, StationTheme.NOW, StationTheme.PANEL_FONT_SMALL, false, StationTheme.TRACKING_WIDE)
		label.text = name
		_tab_names.append(label)
	add_child(_tab_key)
	StationTheme.dress(_tab_key, StationTheme.LEGEND, StationTheme.PANEL_FONT_TAG)
	_tab_key.text = KeyMap.label(&"navigation_tab").trim_prefix("[").trim_suffix("]")
	# The places to click lie over the strips' writing, so come after it.
	for which in NAMES.size():
		var pick := PanelButton.new()
		pick.framed = false
		pick.command = {action = &"navigation_strip", index = which}
		pick.reading_name = READINGS[which]
		add_child(pick)
		_picks.append(pick)
	_tab_switch.framed = false
	add_child(_tab_switch)


func _process(delta: float) -> void:
	if _pace.due_at(delta, sim, DiveSimulation.STATION_NAVIGATION):
		refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_pace.hurry()


## A strip's height: its most, less if three would not fit, never under its
## least.
func _strip_px() -> float:
	var room := size.y - _TAB_PX - _GAP_PX - 2.0 * _GAP_PX
	return clampf(room / 3.0, _STRIP_LEAST_PX, _STRIP_MOST_PX)


func _mean(label: Label, meaning: StringName) -> void:
	label.theme_type_variation = StationTheme.variation(meaning)


func _write() -> void:
	_spiral.sim = sim
	_path.sim = sim
	_path.target = target
	var strips := shown()
	for which in NAMES.size():
		var showing := which in strips
		for label: Label in _writing[which].values():
			label.visible = showing
		_picks[which].visible = showing
		_writing[which].tag.visible = showing and which == strip
	for i in TAB_NAMES.size():
		_mean(_tab_names[i], StationTheme.SELECTED if i == tab else StationTheme.LEGEND)
	_scope.visible = NavigationStation.SCOPE in strips
	_scope.texture = scan.get_texture() if scan else null
	_spiral.visible = NavigationStation.SWEEP in strips
	_path.visible = NavigationStation.TARGET in strips
	var scope: Dictionary = _writing[NavigationStation.SCOPE]
	scope.what.text = "3D view · world up" if three_d else WHAT[NavigationStation.SCOPE]
	scope.figure.text = course_text()
	_mean(scope.figure, StationTheme.CAUTION if sim.has_pending_course() else StationTheme.SELECTED)
	var beam: Dictionary = _writing[NavigationStation.BEAM]
	beam.figure.text = "%s · %s\n%s" % [String(sim.beam_width()).to_upper(), ScanDisplay.aim_words(sim.beam_aim()),
			"by itself" if sim.beam_pulsing() else "by hand"]
	beam.left.text = transducer_words()
	_mean(beam.left, transducer_meaning())
	beam.right.text = "%d%%" % roundi(sim.transducer_heat() * 100.0)
	var glide: Dictionary = _writing[NavigationStation.GLIDE_PLOT]
	var line := NavigationStation._glide_plot_line(sim)
	glide.figure.text = "%s · reach %s" % [NavigationStation.glide_metres(sim.glide_plotted()),
			NavigationStation.glide_metres(sim.glide_reach())]
	if sim.has_pending_glide():
		glide.figure.text += " → %s PEND" % NavigationStation.glide_metres(sim.pending_glide())
	_mean(glide.figure, StationTheme.CAUTION if sim.has_pending_glide() else StationTheme.SELECTED)
	glide.left.text = line[0]
	_mean(glide.left, line[1])
	glide.right.text = ""
	var sweep: Dictionary = _writing[NavigationStation.SWEEP]
	sweep.figure.text = "%d m · %s" % [roundi(sim.sweep_range()),
			"running %d%%" % floori(sim.sweep_progress() * 100.0) if sim.sweep_running() else "ready"]
	_mean(sweep.figure, StationTheme.ENGAGED if sim.sweep_running() else StationTheme.SELECTED)
	sweep.left.text = "sees thickest ahead, nothing behind"
	sweep.right.text = "%s left" % ScanDisplay.minutes(sim.sweep_time_left()) if sim.sweep_running() \
			else ScanDisplay.minutes(sim.sweep_duration())
	var regions := sim.target_regions()
	var targets: Dictionary = _writing[NavigationStation.TARGETS]
	targets.figure.text = "%d named" % regions.size()
	_mean(targets.figure, StationTheme.NOW)
	targets.left.text = "" if not regions.is_empty() else "no survey: the Orders give no place"
	targets.right.text = ""
	for i in _listed.size():
		var label := _listed[i]
		label.visible = NavigationStation.TARGETS in strips and i < regions.size()
		if i < regions.size():
			label.text = "TARGET %s · %s" % [regions[i].label, NavigationStation.glide_metres(distance_to(regions[i]))]
			_mean(label, StationTheme.SELECTED if target and regions[i].label == target.label else StationTheme.LEGEND)
	var aimed: Dictionary = _writing[NavigationStation.TARGET]
	aimed.figure.text = "TARGET %s" % target.label if target else "none"
	_mean(aimed.figure, StationTheme.SELECTED)
	var seen := _path.reading()
	if seen.is_empty():
		aimed.left.text = ""
	elif seen.behind:
		aimed.left.text = "BEHIND"
	else:
		aimed.left.text = "%s off · %s along" % [NavigationStation.glide_metres(seen.off),
				NavigationStation.glide_metres(seen.along)]
	_mean(aimed.left, StationTheme.CAUTION if not seen.is_empty() and seen.behind else StationTheme.LEGEND)
	aimed.right.text = ""
	for part: StringName in [&"left", &"right"]:
		_writing[NavigationStation.SCOPE][part].text = ""
	for part: StringName in [&"right"]:
		_writing[NavigationStation.GLIDE_PLOT][part].text = ""


func _place() -> void:
	_place_tabs()
	for which in shown():
		var box := strip_rect(which)
		var writing: Dictionary = _writing[which]
		var x := box.position.x + _PAD_PX
		var y := box.position.y + _PAD_PX
		writing.title.position = Vector2(x, y - 2.0)
		writing.tag.position = Vector2(x + writing.title.get_minimum_size().x + 6.0, y)
		writing.what.position = Vector2(x, y + 15.0)
		writing.figure.position = Vector2(x, y + 30.0)
		writing.figure.size = Vector2(_NAMES_PX - _PAD_PX, 0.0)
		writing.figure.max_lines_visible = maxi(1, floori((box.size.y - 2.0 * _PAD_PX - 30.0) / 14.0))
		var body := _body(which)
		var under: float = body.end.y - (writing.left as Label).get_minimum_size().y
		writing.left.position = Vector2(body.position.x, under)
		writing.left.size = Vector2(body.size.x - writing.right.get_minimum_size().x - 8.0, 0.0)
		writing.right.position = Vector2(body.end.x - writing.right.get_minimum_size().x, under)
		_picks[which].position = box.position
		_picks[which].size = box.size
	if _scope.visible:
		_scope.position = _body(NavigationStation.SCOPE).position
		_scope.size = _body(NavigationStation.SCOPE).size
	if _spiral.visible:
		var body := _body(NavigationStation.SWEEP)
		var side := minf(body.size.y - 16.0, body.size.x)
		_spiral.position = body.position
		_spiral.size = Vector2(side, side)
	if _path.visible:
		var body := _body(NavigationStation.TARGET)
		var side := minf(body.size.y - 16.0, body.size.x)
		_path.position = body.position
		_path.size = Vector2(side, side)
	var listed := _body(NavigationStation.TARGETS)
	for i in _listed.size():
		_listed[i].position = listed.position + Vector2(0.0, i * 16.0)


## The tabs along the top, each its name; the other's key in its own box
## after its name, and its place to click over the whole tab, as the
## Reactor's (PlasmaDisplay).
func _place_tabs() -> void:
	var rects := _tab_rects()
	for i in TAB_NAMES.size():
		var name := _tab_names[i]
		name.position = Vector2(rects[i].position.x + 12.0, (_TAB_PX - name.get_minimum_size().y) / 2.0)
		if i != tab:
			_tab_key.position = Vector2(name.position.x + name.get_minimum_size().x + 9.0,
					(_TAB_PX - _tab_key.get_minimum_size().y) / 2.0)
			_tab_switch.position = rects[i].position
			_tab_switch.size = rects[i].size


func _tab_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var x := 0.0
	for i in TAB_NAMES.size():
		var wide := _tab_names[i].get_minimum_size().x + 24.0
		if i != tab:
			wide += _tab_key.get_minimum_size().x + 9.0
		rects.append(Rect2(x, 0.0, wide, _TAB_PX))
		x += wide + 4.0
	return rects


## A strip's body, right of its names: where its reading goes.
func _body(which: int) -> Rect2:
	var box := strip_rect(which)
	if not box.has_area():
		return Rect2()
	return Rect2(box.position.x + _PAD_PX + _NAMES_PX, box.position.y + _PAD_PX,
			box.size.x - 2.0 * _PAD_PX - _NAMES_PX, box.size.y - 2.0 * _PAD_PX)


## A bar along a strip's body, over its words.
func _bar_rect(which: int) -> Rect2:
	var body := _body(which)
	var under: float = body.end.y - (_writing[which].left as Label).get_minimum_size().y - 4.0
	return Rect2(body.position.x, under - 8.0, body.size.x, 8.0)


func _draw() -> void:
	if sim == null:
		return
	var rects := _tab_rects()
	for i in TAB_NAMES.size():
		draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.PANEL_COLOUR, 0.0),
				StationTheme.SELECTED_COLOUR if i == tab else StationTheme.GRID_STRONG_COLOUR, 1, 3), rects[i])
		if i != tab:
			var key := Rect2(_tab_key.position, _tab_key.get_minimum_size()).grow_individual(3.0, -1.0, 3.0, -1.0)
			draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.BUTTON_COLOUR, 0.0),
					StationTheme.RULE_COLOUR, 1, 2), key)
	for which in shown():
		var box := strip_rect(which)
		var chosen: bool = which == strip
		draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.PANEL_COLOUR, 0.0),
				StationTheme.SELECTED_COLOUR if chosen else StationTheme.GRID_STRONG_COLOUR, 1, 4), box)
		if chosen:
			draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.PANEL_COLOUR, 0.0),
					StationTheme.faded(StationTheme.SELECTED_COLOUR, 0.25), 1, 3), box.grow(-1.0))
			var tag: Label = _writing[which].tag
			draw_style_box(StationTheme.panel_box(StationTheme.SELECTED_COLOUR, StationTheme.SELECTED_COLOUR, 0, 2),
					Rect2(tag.position, tag.get_minimum_size()).grow_individual(4.0, 0.0, 4.0, 0.0))
	if NavigationStation.BEAM in shown():
		StationTheme.draw_bar(self, _bar_rect(NavigationStation.BEAM), sim.transducer_heat(),
				StationTheme.colour(transducer_meaning()))
		_mark(_bar_rect(NavigationStation.BEAM), sim.transducer_mark(), StationTheme.CAUTION_COLOUR)
	if NavigationStation.GLIDE_PLOT in shown():
		var bar := _bar_rect(NavigationStation.GLIDE_PLOT)
		var most := glide_scale_m()
		StationTheme.draw_bar(self, bar, sim.dialled_glide() / most,
				StationTheme.CAUTION_COLOUR if sim.has_pending_glide() else StationTheme.SELECTED_COLOUR)
		_mark(bar, sim.glide_reach() / most, StationTheme.CAUTION_COLOUR)
		_mark(bar, sim.glide_scan_shows() / most, StationTheme.SELECTED_COLOUR)


## A mark across a bar at `share` of it.
func _mark(bar: Rect2, share: float, colour: Color) -> void:
	var x := bar.position.x + bar.size.x * clampf(share, 0.0, 1.0)
	draw_line(Vector2(x, bar.position.y - 2.0), Vector2(x, bar.end.y + 2.0), colour, 2.0)
