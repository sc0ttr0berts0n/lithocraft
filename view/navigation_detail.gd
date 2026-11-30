## Navigation's right panel (#197): the close-up of the strip picked on the
## left panel (NavigationStrips, which keeps this one up to date) and its
## controls, as the prototype's picks draw them (design 32).
##
##   SCOPE       the plan over the section (ScanDisplay's picture), or the
##               world-up 3D view; clicking the plan sets the Course's
##               heading toward the dot, the section its pitch, dragging the
##               3D view orbits its eye; the HEADING and PITCH dials
##               (CourseDial) with their coarse and fine keys, turned too by
##               the wheel or a drag over them (#226); COURSE TO TARGET,
##               NEXT TARGET and EXEC (lit amber while a pending set waits);
##               ZOOM, the 3D view's switch, PULSE and QUIET SHIP.
##   BEAM        its aim (BeamAim) beside its cone in section (BeamCone,
##               #226), its width, reach and pulsing, the
##               transducer's heat; PULSE, AUTO PULSE, QUIET SHIP, the
##               autopilot, WIDTH, AIM and DEAD AHEAD.
##   GLIDE PLOT  the plan over the section with the Glide on them, the plot
##               against the heat's reach and the scan; LENGTH, ALL THE SCAN
##               SHOWS and EXEC.
##   SWEEP       its spiral large (SweepSpiral) and its range and progress;
##               SWEEP / CUT SHORT and RANGE.
##   TARGETS     each Target the Orders name: how far, which way, how deep,
##               how wide its place; NEXT TARGET, COURSE TO TARGET.
##   TARGET      the look down the projected path (DownThePath), the picked
##               Target placed by its offset; NEXT TARGET, COURSE TO TARGET,
##               SWEEP.
##
## At its foot the status lines that belong to the close-up
## (NavigationStation._lines(), LINES). It reads only the simulation and the
## view state handed in, and keeps no state. Its writing is Labels under the
## pair's Theme; its colours are StationTheme's.
class_name NavigationDetail
extends Control

## Each close-up's title and what it shows, by strip.
const TITLES: Array[String] = ["SCOPE", "THE BEAM", "GLIDE PLOT", "THE SWEEP", "TARGETS", "TARGET"]
const SUBTITLES: Array[String] = ["PLAN NORTH UP · SECTION ALONG THE COURSE", "AIMED ON ITS OWN",
		"ON THE PLAN AND THE SECTION", "A SPIRAL OVER THE FORWARD HEMISPHERE", "FROM THE ORDERS",
		"LOOKING DOWN THE PROJECTED PATH"]
const SUBTITLE_3D := "3D VIEW · WORLD UP · DRAG TO ORBIT, IT SPRINGS BACK"
## Which of Navigation's status lines (NavigationStation._lines(): the
## Course, the deviation, hearing, the Beam, the rock, the Glide, power) each
## close-up shows at its foot, by strip.
const LINES: Array[Array] = [[0, 1, 5], [2, 3, 4], [5, 6], [2], [0], [0, 1]]
## The scope's pictures a click lands on (the plan, the section) or drags
## (the 3D view), by reading name.
const PICTURES: Array[StringName] = [&"scope_plan", &"scope_section", &"scope_3d"]
## The dials as places the centre dot finds (#226): HEADING, PITCH. A click
## on one begins its drag (dial_drag), the wheel over one turns it.
const DIALS: Array[StringName] = [&"dial_heading", &"dial_pitch"]
## Targets listed on TARGETS at most.
const ROWS_MOST := 5

## The layout, in the panel's pixels: the title's row, the gap between
## parts, the scope's picture's height, the dials' height and width, the
## side column's width, a status line's height, the picture beside words on
## BEAM, SWEEP and TARGET.
const _TITLE_PX := 20.0
const _GAP_PX := 6.0
const _PICTURE_PX := 222.0
const _DIAL_PX := 88.0
const _DIAL_WIDE_PX := 150.0
const _LINE_PX := 13.0
const _SIDE_PX := 200.0
const _ROW_PX := 30.0
## BEAM's aim and cone pictures' height (#226), the two side by side.
const _BEAM_PX := 170.0

var sim: DiveSimulation
## The point cloud, whose picture the SCOPE and GLIDE PLOT close-ups show.
var scan: ScanDisplay
## The left panel, which keeps this one up to date.
var strips: NavigationStrips
## The view state, as NavigationStation hands it.
var tab := NavigationStation.TAB_PLOT
var strip := NavigationStation.SCOPE
var target: TargetRegion
var three_d := false

var _title := Label.new()
var _subtitle := Label.new()
var _note := Label.new()
var _lines: Array[Label] = []
var _rows: Array[Label] = []
var _picture := TextureRect.new()
var _heading := CourseDial.new()
var _pitch := CourseDial.new()
var _aim := BeamAim.new()
var _cone := BeamCone.new()
## The places over the dials, HEADING's and PITCH's.
var _on_dials: Array[PanelButton] = [PanelButton.new(), PanelButton.new()]
var _spiral := SweepSpiral.new()
var _path := DownThePath.new()
## The places to click on the scope's pictures.
var _on_plan := PanelButton.new()
var _on_section := PanelButton.new()
var _on_3d := PanelButton.new()
## The controls, by name.
var _controls := {}
## Each group's box as last placed, and its name's Label, by group.
var _groups: Array[Rect2] = []
var _group_names := {}
## What _draw() draws: the bar (its rect, share, colour, marks as [share,
## colour]), or {}.
var _bar := {}


## The size of the scope's picture on the panel, in its pixels: what the
## point cloud's viewport is laid out at (ScanDisplay.set_pixels()).
static func picture_px() -> Vector2i:
	var inside := GimballedStation.PAIR_RIGHT_PX - Vector2i.ONE * StationTheme.PAIR_MARGIN * 2
	return Vector2i(inside.x, int(_PICTURE_PX))


# --- What it shows ------------------------------------------------------------

## Brings the writing up to the simulation and redraws: as the left panel
## refreshes.
func refresh() -> void:
	if sim == null:
		return
	_write()
	_place()
	queue_redraw()
	for picture: Control in [_heading, _pitch, _aim, _cone, _spiral, _path]:
		picture.queue_redraw()


## The close-up's status lines (NavigationStation._lines()): those of LINES
## for the strip shown, each a String or [text, meaning].
func show_lines(lines: Array) -> void:
	var shown: Array = LINES[strip]
	for i in _lines.size():
		var label := _lines[i]
		label.visible = i < shown.size() and shown[i] < lines.size()
		if not label.visible:
			continue
		var line: Variant = lines[shown[i]]
		label.text = line if line is String else str(line[0])
		_mean(label, StationTheme.NOW if line is String else line[1])


## Where the centre dot is on the point cloud's own picture, its pixels,
## from where it is on a picture of the scope (`dot`: {reading, share}, as
## NavigationStation finds it); INF off them.
func scan_point(dot: Dictionary) -> Vector2:
	var button: PanelButton = {&"scope_plan": _on_plan, &"scope_section": _on_section,
			&"scope_3d": _on_3d}.get(dot.get(&"reading", &""), null)
	if button == null or not button.is_visible_in_tree():
		return Vector2.INF
	var on_picture: Vector2 = button.position - _picture.position + dot.share * button.size
	return on_picture * StationPanel.layout_size(scan) / _picture.size


## The heading (x) or the pitch (y) a click at the dot on the plan or the
## section sets (ScanDisplay.course_at()); NAN for the other, or for both
## off them.
func course_at(dot: Dictionary) -> Vector2:
	var at := scan_point(dot)
	if not at.is_finite():
		return Vector2(NAN, NAN)
	return scan.course_at(at)


## The words under the pending set as Navigation's close-ups write them, the
## Drive's (DriveStation.pending_line()) with Navigation's EXEC key: what waits
## for EXEC, or that the autopilot holds changes for it, or that the dials
## act at once while hand-flying.
static func pending_words(of: DiveSimulation) -> Array:
	var engaged := of.autopilot(DiveSimulation.STATION_DRIVE)
	if engaged and of.has_pending():
		return ["PENDING · %s · %s EXEC makes it live" % [DriveDetail.pending_text(of),
				KeyMap.label(&"exec_navigation")], StationTheme.CAUTION]
	if engaged:
		return ["autopilot holds · Course and Glide plot wait for EXEC", StationTheme.LEGEND]
	return ["hand-flying · the dials act at once · no EXEC", StationTheme.LEGEND]


## A Target in words, as TARGETS lists it: how far, its bearing, how deep,
## and how wide its place is, as the scan has it.
func target_words(region: TargetRegion) -> String:
	var off := region.centre - sim.head_position()
	var aim := DriveSteering.aim_at(off)
	var place := "narrowed" if region.support > 0.0 else "the Orders' place"
	return "%s · bearing %03d · %d m deep · ±%d m (%s)" % [NavigationStation.glide_metres(off.length()),
			roundi(aim.x) % 360, roundi(-region.centre.y), roundi(maxf(region.half_size.x, region.half_size.z)), place]


## The picked Target's place off the path in words: on it, or how far off
## toward which hour (12 up), and how far along; behind, that it is.
func path_words() -> Array:
	var seen := _path.reading()
	if seen.is_empty():
		return ["No Target: the Orders name none, or there is no survey", StationTheme.LEGEND]
	if seen.behind:
		return ["TARGET %s IS BEHIND · the projected path runs away from it · turn the Course toward it" % target.label,
				StationTheme.CAUTION]
	var half := maxf(target.half_size.x, maxf(target.half_size.y, target.half_size.z))
	if seen.off < half:
		return ["ON THE PATH · within its place ±%d m · nearest %s along it" % [roundi(half),
				NavigationStation.glide_metres(seen.along)], StationTheme.ENGAGED]
	var hour := roundi(fposmod(rad_to_deg(atan2(seen.x, seen.y)), 360.0) / 30.0)
	return ["%s off the path toward %d o'clock (12 is up) · nearest %s along it" % [
			NavigationStation.glide_metres(seen.off), 12 if hour % 12 == 0 else hour % 12,
			NavigationStation.glide_metres(seen.along)], StationTheme.SELECTED]


## Every word on the panel that is showing, its controls' among them.
func texts() -> PackedStringArray:
	var words := PackedStringArray()
	for label in labels():
		if label.is_visible_in_tree() and not label.text.is_empty():
			words.append(label.text)
	return words


func labels() -> Array[Label]:
	var all: Array[Label] = [_title, _subtitle, _note]
	all.append_array(_lines)
	all.append_array(_rows)
	all.append_array(_group_names.values())
	for button in buttons():
		all.append_array(button.labels())
	return all


## Every control of the panel, showing or not.
func buttons() -> Array[PanelButton]:
	var all: Array[PanelButton] = [_on_plan, _on_section, _on_3d]
	all.append_array(_on_dials)
	for button: PanelButton in _controls.values():
		all.append(button)
	return all


## One of the controls by name (_init()), for tests.
func control(name: StringName) -> PanelButton:
	return _controls.get(name, null)


func dials() -> Array[CourseDial]:
	var both: Array[CourseDial] = [_heading, _pitch]
	return both


## A dial's size on the panel, its pixels, by its place's name (DIALS): what
## a drag over it is measured in.
func dial_px(dial: StringName) -> Vector2:
	return _on_dials[DIALS.find(dial)].size


func cone() -> BeamCone:
	return _cone


func path() -> DownThePath:
	return _path


# --- Inside -------------------------------------------------------------------

func _init() -> void:
	clip_contents = true
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_SCALE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heading.kind = CourseDial.HEADING
	_pitch.kind = CourseDial.PITCH
	_path.big = true
	for picture: Control in [_picture, _heading, _pitch, _aim, _cone, _spiral, _path]:
		add_child(picture)
	_own(_title, StationTheme.PANEL_FONT_SMALL, true, StationTheme.TRACKING_WIDE)
	_own(_subtitle, StationTheme.PANEL_FONT_TAG, false, StationTheme.TRACKING)
	_own(_note, StationTheme.PANEL_FONT_SMALL)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in 3:
		var line := Label.new()
		_own(line, StationTheme.PANEL_FONT_TINY)
		line.clip_text = true
		_lines.append(line)
	for i in ROWS_MOST:
		var row := Label.new()
		_own(row, StationTheme.PANEL_FONT_SMALL)
		row.clip_text = true
		_rows.append(row)
	for each: Array in [[&"scope_plan", _on_plan, &"plot_click", 0], [&"scope_section", _on_section, &"plot_click", 1],
			[&"scope_3d", _on_3d, &"scope_orbit", 0]]:
		var button: PanelButton = each[1]
		button.framed = false
		button.reading_name = each[0]
		button.command = {action = each[2], index = each[3]}
		add_child(button)
	for i in DIALS.size():
		var button := _on_dials[i]
		button.framed = false
		button.reading_name = DIALS[i]
		button.command = {action = &"dial_drag", index = i}
		add_child(button)
	var small := StationTheme.PANEL_FONT_SMALL
	# name, words, action, index, font size, in a group
	for each: Array in [
			[&"heading_down", "", &"plot_heading_step", 0], [&"heading_up", "", &"plot_heading_step", 1],
			[&"pitch_down", "", &"plot_pitch_step", 0], [&"pitch_up", "", &"plot_pitch_step", 1],
			[&"course_to_target", "COURSE TO A", &"course_to_target", 0], [&"next_target", "NEXT TARGET", &"next_target", 0],
			[&"exec", "EXEC", &"exec_navigation", 0], [&"zoom", "ZOOM 500 m", &"scope_zoom", 0],
			[&"three_d", "3D VIEW", &"scope_3d", 0], [&"pulse", "PULSE", &"pulse", 0], [&"auto_pulse", "AUTO PULSE", &"beam_pulsing", 0],
			[&"quiet_ship", "QUIET SHIP", &"quiet_ship", 0], [&"autopilot", "AUTOPILOT", &"autopilot_navigation", 0],
			[&"wider", "wide", &"beam_width", 0], [&"narrower", "narrow", &"beam_width", 1],
			[&"aim_left", "left", &"beam_aim_across", 0], [&"aim_right", "right", &"beam_aim_across", 1],
			[&"aim_down", "down", &"beam_aim_up", 0], [&"aim_up", "up", &"beam_aim_up", 1],
			[&"dead_ahead", "DEAD AHEAD", &"beam_aim_ahead", 0],
			[&"shorter", "−50", &"plot_glide_step", 0], [&"longer", "+50", &"plot_glide_step", 1],
			[&"all_the_scan", "ALL THE SCAN SHOWS", &"plot_glide_all", 0],
			[&"sweep", "SWEEP", &"sweep", 0],
			[&"range_shorter", "shorter", &"sweep_range", 0], [&"range_longer", "longer", &"sweep_range", 1]]:
		var button := PanelButton.for_key(each[1], each[2], each[3], small)
		add_child(button)
		_controls[each[0]] = button
	for each: Array in [[&"heading_left", Vector2.LEFT, &"plot_heading_fine", 0],
			[&"heading_right", Vector2.RIGHT, &"plot_heading_fine", 1],
			[&"pitch_climb", Vector2.UP, &"plot_pitch_fine", 0], [&"pitch_dive", Vector2.DOWN, &"plot_pitch_fine", 1]]:
		var button := PanelButton.for_arrow(each[1], each[2], each[3])
		add_child(button)
		_controls[each[0]] = button
	for group: StringName in [&"WIDTH", &"AIM", &"TILT", &"LENGTH", &"RANGE"]:
		var name := PanelButton.group_name(String(group))
		add_child(name)
		_group_names[group] = name
	for name: StringName in [&"heading_down", &"heading_up", &"heading_left", &"heading_right", &"pitch_down",
			&"pitch_up", &"pitch_climb", &"pitch_dive", &"wider", &"narrower", &"aim_left",
			&"aim_right", &"aim_down", &"aim_up", &"shorter", &"longer", &"range_shorter", &"range_longer"]:
		_controls[name].in_group = true


func _own(label: Label, font_size: int, strong := false, tracking := 0) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	StationTheme.dress(label, StationTheme.NOW, font_size, strong, tracking)


func _mean(label: Label, meaning: StringName) -> void:
	label.theme_type_variation = StationTheme.variation(meaning)


## The controls each close-up shows, by strip.
func _shown_controls() -> Array:
	match strip:
		NavigationStation.SCOPE:
			return [&"heading_down", &"heading_up", &"heading_left", &"heading_right", &"pitch_down", &"pitch_up",
					&"pitch_climb", &"pitch_dive", &"course_to_target", &"next_target", &"exec", &"zoom", &"three_d",
					&"pulse", &"quiet_ship"]
		NavigationStation.BEAM:
			return [&"pulse", &"auto_pulse", &"quiet_ship", &"autopilot", &"wider", &"narrower", &"aim_left",
					&"aim_right", &"aim_down", &"aim_up", &"dead_ahead"]
		NavigationStation.GLIDE_PLOT:
			return [&"shorter", &"longer", &"all_the_scan", &"exec"]
		NavigationStation.SWEEP:
			return [&"sweep", &"range_shorter", &"range_longer"]
		NavigationStation.TARGETS:
			return [&"next_target", &"course_to_target"]
	return [&"next_target", &"course_to_target", &"sweep"]


func _write() -> void:
	for picture: Variant in [_heading, _pitch, _aim, _cone, _spiral]:
		picture.sim = sim
	_path.sim = sim
	_path.target = target
	_title.text = TITLES[strip] if strip != NavigationStation.TARGET or target == null \
			else "TARGET %s" % target.label
	_subtitle.text = SUBTITLE_3D if strip == NavigationStation.SCOPE and three_d else SUBTITLES[strip]
	_mean(_subtitle, StationTheme.LEGEND)
	var scoped := strip == NavigationStation.SCOPE or strip == NavigationStation.GLIDE_PLOT
	_picture.visible = scoped
	_picture.texture = scan.get_texture() if scan else null
	_on_plan.visible = scoped and not three_d
	_on_section.visible = scoped and not three_d
	_on_3d.visible = strip == NavigationStation.SCOPE and three_d
	_heading.visible = strip == NavigationStation.SCOPE
	_pitch.visible = strip == NavigationStation.SCOPE
	for button in _on_dials:
		button.visible = strip == NavigationStation.SCOPE
	_aim.visible = strip == NavigationStation.BEAM
	_cone.visible = strip == NavigationStation.BEAM
	_spiral.visible = strip == NavigationStation.SWEEP
	_path.visible = strip == NavigationStation.TARGET
	var shown := _shown_controls()
	for name: StringName in _controls:
		_controls[name].visible = name in shown
	for row in _rows:
		row.text = ""
	_note.text = ""
	_mean(_note, StationTheme.LEGEND)
	_bar = {}
	_write_controls()
	match strip:
		NavigationStation.SCOPE:
			_note.text = ""
		NavigationStation.BEAM:
			_write_beam()
		NavigationStation.GLIDE_PLOT:
			_write_glide()
		NavigationStation.SWEEP:
			_write_sweep()
		NavigationStation.TARGETS:
			_write_targets()
		NavigationStation.TARGET:
			var words := path_words()
			_note.text = words[0]
			_mean(_note, words[1])


## The controls' words and lamps: ZOOM names its step, the 3D switch what it
## turns to, COURSE TO names the Target, EXEC lit amber while a pending set
## waits, AUTO PULSE, QUIET SHIP and the autopilot lit while on, a running
## Sweep's control CUT SHORT, each dimmed while it would do nothing.
func _write_controls() -> void:
	_relabel(&"zoom", "ZOOM %s" % ScanDisplay.span_words(scan.span_m if scan else ScanDisplay.ZOOM_STEPS_M[1]))
	_relabel(&"three_d", "PLAN VIEW" if three_d else "3D VIEW")
	_relabel(&"course_to_target", "COURSE TO %s" % (target.label if target else "-"))
	_relabel(&"sweep", "CUT SHORT" if sim.sweep_running() else "SWEEP")
	_controls[&"course_to_target"].set_state(target != null, false)
	_controls[&"next_target"].set_state(sim.target_regions().size() > 1, false)
	_controls[&"exec"].set_state(sim.has_pending(), sim.has_pending(), StationTheme.CAUTION)
	_controls[&"three_d"].set_state(true, three_d)
	_controls[&"pulse"].set_state(not sim.transducer_locked(), false)
	_controls[&"auto_pulse"].set_state(true, sim.beam_pulsing(), StationTheme.ENGAGED)
	_controls[&"quiet_ship"].set_state(true, sim.quiet_ship(), StationTheme.ENGAGED)
	_controls[&"autopilot"].set_state(true, sim.autopilot(DiveSimulation.STATION_NAVIGATION), StationTheme.ENGAGED)
	_controls[&"dead_ahead"].set_state(sim.beam_aim() != Vector2.ZERO, false)
	_controls[&"sweep"].set_state(true, sim.sweep_running(), StationTheme.ENGAGED)
	var widths := DiveSimulation.BEAM_WIDTHS
	_controls[&"wider"].set_state(widths.find(sim.beam_width()) > 0, false)
	_controls[&"narrower"].set_state(widths.find(sim.beam_width()) < widths.size() - 1, false)
	var ranges := DiveSimulation.SWEEP_RANGES
	var at := ranges.find(sim.sweep_range())
	_controls[&"range_shorter"].set_state(not sim.sweep_running() and at > 0, false)
	_controls[&"range_longer"].set_state(not sim.sweep_running() and at < ranges.size() - 1, false)


## Re-places a control's words when they change (a lit PanelButton is
## re-placed before it is sized).
func _relabel(name: StringName, words: String) -> void:
	var button: PanelButton = _controls[name]
	if button.words() != words:
		button.set_words(words, button.key_text())


func _write_beam() -> void:
	var next := sim.beam_next_pulse_in()
	_note.text = "width %s · a %d deg cone · reaches %d m in the rock here\naim %s · %s" % [
			String(sim.beam_width()).to_upper(), roundi(2.0 * sim.beam_half_angle()), roundi(sim.beam_reach()),
			ScanDisplay.aim_words(sim.beam_aim()),
			"pulses by hand only" if is_inf(next) else "pulses by itself · next in %d m" % ceili(next)]
	_mean(_note, StationTheme.SELECTED)
	_rows[0].text = "%s · %d%% · its mark %d%%" % [strips.transducer_words() if strips else "",
			roundi(sim.transducer_heat() * 100.0), roundi(sim.transducer_mark() * 100.0)]
	_mean(_rows[0], strips.transducer_meaning() if strips else StationTheme.NOW)
	_bar = {share = sim.transducer_heat(), colour = StationTheme.colour(strips.transducer_meaning() if strips
			else StationTheme.NOW), marks = [[sim.transducer_mark(), StationTheme.CAUTION_COLOUR]]}


func _write_glide() -> void:
	var most := strips.glide_scale_m() if strips else maxf(sim.glide_reach(), 1.0)
	_note.text = "plotted %s along the Course · reach %s (the Head's heat) · the scan shows %s" % [
			NavigationStation.glide_metres(sim.glide_plotted()), NavigationStation.glide_metres(sim.glide_reach()),
			NavigationStation.glide_metres(sim.glide_scan_shows())]
	if sim.gliding():
		_note.text += " · GLIDING"
	_mean(_note, StationTheme.LEGEND)
	var pending := pending_words(sim)
	_rows[0].text = pending[0]
	_mean(_rows[0], pending[1])
	_bar = {share = sim.dialled_glide() / most, colour = StationTheme.CAUTION_COLOUR if sim.has_pending_glide()
			else StationTheme.SELECTED_COLOUR, marks = [[sim.glide_reach() / most, StationTheme.CAUTION_COLOUR],
			[sim.glide_scan_shows() / most, StationTheme.SELECTED_COLOUR]]}


func _write_sweep() -> void:
	var running := sim.sweep_running()
	_note.text = "range %d m\n%s\nsees thickest ahead, nothing behind" % [roundi(sim.sweep_range()),
			"winding out · %d%% · %s left" % [floori(sim.sweep_progress() * 100.0),
			ScanDisplay.minutes(sim.sweep_time_left())] if running
			else "ready · takes %s" % ScanDisplay.minutes(sim.sweep_duration())]
	_mean(_note, StationTheme.ENGAGED if running else StationTheme.SELECTED)
	_rows[0].text = (strips.transducer_words() if strips else "") + " · a Sweep heats it too"
	_mean(_rows[0], strips.transducer_meaning() if strips else StationTheme.NOW)
	_bar = {share = sim.transducer_heat(), colour = StationTheme.colour(strips.transducer_meaning() if strips
			else StationTheme.NOW), marks = [[sim.transducer_mark(), StationTheme.CAUTION_COLOUR]]}


func _write_targets() -> void:
	var regions := sim.target_regions()
	if regions.is_empty():
		_note.text = "The Orders name no Target with a place: no survey."
		return
	for i in mini(regions.size(), _rows.size()):
		var picked := target != null and regions[i].label == target.label
		_rows[i].text = "TARGET %s  %s" % [regions[i].label, target_words(regions[i])]
		_mean(_rows[i], StationTheme.SELECTED if picked else StationTheme.LEGEND)


func _place() -> void:
	_title.position = Vector2.ZERO
	_subtitle.position = Vector2(size.x - _subtitle.get_minimum_size().x, 2.0)
	var y := _TITLE_PX
	_groups = []
	for name: StringName in _group_names:
		_group_names[name].visible = false
	match strip:
		NavigationStation.SCOPE:
			y = _place_picture(y)
			y = _place_dials(y)
			y = _row(y, [[&"zoom"], [&"three_d"], [&"pulse"], [&"quiet_ship"]])
		NavigationStation.BEAM:
			# The aim and the cone in section side by side, the words under them.
			var side := minf(_BEAM_PX, size.x * 0.45)
			_aim.position = Vector2(0.0, y)
			_aim.size = Vector2(side, side)
			_cone.position = Vector2(side + _GAP_PX, y)
			_cone.size = Vector2(size.x - side - _GAP_PX, side)
			y += side + _GAP_PX
			_note.position = Vector2(0.0, y)
			_note.size = Vector2(size.x, 0.0)
			y = _place_bar(y + _note.get_minimum_size().y + _GAP_PX)
			y = _row(y, [[&"pulse"], [&"auto_pulse"], [&"quiet_ship"], [&"autopilot"]])
			y = _row(y, [[&"WIDTH", &"wider", &"narrower"], [&"AIM", &"aim_left", &"aim_right"]])
			y = _row(y, [[&"TILT", &"aim_down", &"aim_up"], [&"dead_ahead"]])
		NavigationStation.GLIDE_PLOT:
			y = _place_picture(y)
			_note.position = Vector2(0.0, y)
			_note.size = Vector2(size.x, 0.0)
			y += _note.get_minimum_size().y + _GAP_PX
			y = _place_bar(y)
			y = _row(y, [[&"LENGTH", &"shorter", &"longer"], [&"all_the_scan"], [&"exec"]])
		NavigationStation.SWEEP:
			var side := minf(_SIDE_PX + 40.0, size.x * 0.5)
			_spiral.position = Vector2(0.0, y)
			_spiral.size = Vector2(side, side)
			_note.position = Vector2(side + 12.0, y)
			_note.size = Vector2(size.x - side - 12.0, 0.0)
			y = _place_bar(y + side + _GAP_PX)
			y = _row(y, [[&"sweep"], [&"RANGE", &"range_shorter", &"range_longer"]])
		NavigationStation.TARGETS:
			for row in _rows:
				row.position = Vector2(0.0, y)
				row.size = Vector2(size.x, 0.0)
				y += _ROW_PX * 0.6
			_note.position = Vector2(0.0, y)
			_note.size = Vector2(size.x, 0.0)
			y += _GAP_PX + _note.get_minimum_size().y
			y = _row(y, [[&"next_target"], [&"course_to_target"]])
		NavigationStation.TARGET:
			var side := minf(size.x, 280.0)
			_path.position = Vector2((size.x - side) / 2.0, y)
			_path.size = Vector2(side, side)
			y += side + _GAP_PX
			_note.position = Vector2(0.0, y)
			_note.size = Vector2(size.x, 0.0)
			y += _note.get_minimum_size().y + _GAP_PX
			y = _row(y, [[&"next_target"], [&"course_to_target"], [&"sweep"]])
	var foot := size.y
	for i in range(_lines.size() - 1, -1, -1):
		if _lines[i].visible:
			foot -= _LINE_PX
	for line in _lines:
		if line.visible:
			line.position = Vector2(0.0, foot)
			line.size = Vector2(size.x, _LINE_PX)
			foot += _LINE_PX


## The scope's picture, the point cloud's viewport shown at its own pixels,
## and the places to click over its panes; returns where the next part goes.
func _place_picture(y: float) -> float:
	var pixels := Vector2(picture_px())
	_picture.position = Vector2(0.0, y)
	_picture.size = Vector2(minf(size.x, pixels.x), pixels.y)
	if scan:
		scan.set_pixels(Vector2i(_picture.size))
		var panes := scan.pane_rects()
		var laid_out := StationPanel.layout_size(scan)
		# Before the point cloud's viewport is laid out it has no size to scale by.
		var scale := _picture.size / laid_out if laid_out.x > 0.0 and laid_out.y > 0.0 else Vector2.ZERO
		for i in 2:
			var button: PanelButton = [_on_plan, _on_section][i]
			var pane: Rect2 = panes[i] if i < panes.size() else Rect2()
			button.position = _picture.position + pane.position * scale
			button.size = pane.size * scale
	_on_3d.position = _picture.position
	_on_3d.size = _picture.size
	return y + _picture.size.y + _GAP_PX


## The two dials, each with its keys under it in a group (coarse, then fine),
## and COURSE TO TARGET, NEXT TARGET and EXEC stacked beside them.
func _place_dials(y: float) -> float:
	var x := 0.0
	for each: Array in [[_heading, [&"heading_down", &"heading_up", &"heading_left", &"heading_right"]],
			[_pitch, [&"pitch_down", &"pitch_up", &"pitch_climb", &"pitch_dive"]]]:
		var dial: CourseDial = each[0]
		dial.position = Vector2(x, y)
		dial.size = Vector2(_DIAL_WIDE_PX, _DIAL_PX)
		var place: PanelButton = _on_dials[0 if dial == _heading else 1]
		place.position = dial.position
		place.size = dial.size
		_group(x, y + _DIAL_PX + 2.0, [&""] + each[1])
		x += _DIAL_WIDE_PX + 8.0
	var side := y
	for name: StringName in [&"course_to_target", &"next_target", &"exec"]:
		var button: PanelButton = _controls[name]
		button.position = Vector2(x + 4.0, side)
		button.size = Vector2(size.x - x - 4.0, PanelButton.HEIGHT_PX)
		side += PanelButton.HEIGHT_PX + 4.0
	return y + _DIAL_PX + 2.0 + PanelButton.HEIGHT_PX + _GAP_PX


## The bar with its words over it (_rows[0]); returns
## where the next part goes.
func _place_bar(y: float) -> float:
	if _bar.is_empty():
		return y
	_rows[0].position = Vector2(0.0, y)
	_rows[0].size = Vector2(size.x, 0.0)
	y += _rows[0].get_minimum_size().y + 2.0
	_bar.rect = Rect2(0.0, y, size.x, 10.0)
	return y + 10.0 + _GAP_PX


## A row of controls: each item a control's name, or a group: its name
## first, then its controls, in one box. Returns where the next row goes.
func _row(y: float, items: Array) -> float:
	var x := 0.0
	for item: Array in items:
		if item.size() == 1:
			var button: PanelButton = _controls[item[0]]
			button.position = Vector2(x, y)
			button.size = Vector2(button.get_combined_minimum_size().x, PanelButton.HEIGHT_PX)
			x += button.size.x + 6.0
		else:
			x = _group(x, y, item) + 6.0
	return y + PanelButton.HEIGHT_PX + _GAP_PX


## A group's box at (x, y): its name first (one of _group_names, or &"" for
## none), then its controls; returns where it ends.
func _group(x: float, y: float, item: Array) -> float:
	var from := x
	var controls := item.slice(1)
	if _group_names.has(item[0]):
		var name: Label = _group_names[item[0]]
		name.visible = true
		x += 6.0
		name.position = Vector2(x, y + (PanelButton.HEIGHT_PX - name.get_minimum_size().y) / 2.0)
		x += name.get_minimum_size().x + 6.0
	for each: StringName in controls:
		var button: PanelButton = _controls[each]
		button.position = Vector2(x, y)
		button.size = Vector2(button.get_combined_minimum_size().x, PanelButton.HEIGHT_PX)
		x += button.size.x
	_groups.append(Rect2(from, y, x - from, PanelButton.HEIGHT_PX))
	return x


func _draw() -> void:
	if sim == null:
		return
	for rect in _groups:
		PanelButton.draw_group(self, rect)
	if _picture.visible:
		draw_rect(Rect2(_picture.position, _picture.size).grow(1.0), StationTheme.GRID_STRONG_COLOUR, false, 1.0)
	if _bar.has("rect"):
		var bar: Rect2 = _bar.rect
		StationTheme.draw_bar(self, bar, clampf(_bar.share, 0.0, 1.0), _bar.colour)
		for mark: Array in _bar.marks:
			var x: float = bar.position.x + bar.size.x * clampf(mark[0], 0.0, 1.0)
			draw_line(Vector2(x, bar.position.y - 2.0), Vector2(x, bar.end.y + 2.0), mark[1], 2.0)
