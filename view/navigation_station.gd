## Navigation's view logic (StationView): its pair of panels (#197), PLOT and
## PROSPECT; the view state they show (the tab, the strip picked on each, the
## Target picked, the zoom step, the 3D view and its drag); the centre dot
## over its scope (where it lies on the plan, the section or the 3D view, for
## a click and a drag, and over the rock for the rock card, #175); and its
## keys: the Course's dials, COURSE TO TARGET and EXEC, the Beam, the Sweep
## and the Glide's plot.
class_name NavigationStation
extends StationView

## How much one press of a dial's coarse keys moves the Course (a Nudge's
## size, design 32), and its fine keys.
const PITCH_STEP := 15.0
const HEADING_STEP := 15.0
const FINE_STEP := 1.0
## One press swings the Beam's aim this far off the vessel's axis, degrees, as
## a Course step swings the Course.
const AIM_STEP := 15.0
## A dial dragged with the centre dot (#226) turns a step each time the dot
## has moved this far over it, the panel's pixels: a fine step, or with
## Shift a coarse one. Up and right turn the heading clockwise; the pitch's
## bug follows the dot up (toward climbing) and down (toward diving).
const DRAG_PX_PER_STEP := 5.0
const DRAG_PX_PER_COARSE_STEP := 20.0
## Metres a press of the Glide keys lengthens or shortens the plot.
const GLIDE_STEP_M := 50.0

## The left panel's tabs, and its strips: each tab's, in order.
const TAB_PLOT := 0
const TAB_PROSPECT := 1
const SCOPE := 0
const BEAM := 1
const GLIDE_PLOT := 2
const SWEEP := 3
const TARGETS := 4
const TARGET := 5
const TABS: Array[Array] = [[SCOPE, BEAM, GLIDE_PLOT], [SWEEP, TARGETS, TARGET]]
## Dragging across the whole 3D view turns its eye this far round (x) and up
## (y), degrees: the drag's direction is the eye's.
const ORBIT_PER_DRAG := Vector2(-200.0, 120.0)

## The tab shown, and the strip picked on each tab.
var tab := TAB_PLOT
var picked: Array[int] = [SCOPE, SWEEP]
## The Target picked (an index into target_regions()), for COURSE TO TARGET
## and PROSPECT's look down the path.
var target_index := 0
## The plan's, the section's and the 3D view's span, metres
## (ScanDisplay.ZOOM_STEPS_M), one key stepping it; and whether SCOPE shows
## the world-up 3D view in place of the plan and section.
var span_m := ScanDisplay.ZOOM_STEPS_M[1]
var three_d := false
## Whether the click that began a drag of the 3D view is still held down. The
## mouse's button by default; a test hands in its own.
var pressing: Callable = func() -> bool: return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
## Whether a dial's wheel or drag takes the coarse step: Shift held. A test
## hands in its own.
var coarse: Callable = func() -> bool: return Input.is_key_pressed(KEY_SHIFT)

## The point cloud: the plan over the section, or the 3D view, drawn in its
## own viewport and shown on both panels.
var scan_view: ScanDisplay
var _strips: NavigationStrips
var _detail: NavigationDetail
## Where the centre dot is on the scope's pictures: {reading (&"scope_plan",
## &"scope_section" or &"scope_3d"), share (Vector2, 0 to 1 across and down
## it)}, or {} off them.
var _dot := {}
## The 3D view's drag while the click that began it is held: {from (where
## the dot was, as _dot.share), orbit (the eye's turn then)}; {} otherwise.
var _drag := {}
## A dial's drag while the click that began it is held (#226): {dial
## (&"dial_heading" or &"dial_pitch"), from (where the dot was, as
## _dot.share), steps (taken so far)}; {} otherwise.
var _dial_drag := {}
## The debug key's scan view (DiveSimulation.scan_view()) as last seen: its
## world-up candidate turns the 3D view on, the others off (F4, and the
## screenshot recipes' debug_next_scan_view).
var _debug_view := &""


func paired() -> bool:
	return true


## Navigation's pair of panels (#197): on the left its strips under two tabs,
## PLOT (SCOPE, BEAM, GLIDE PLOT) and PROSPECT (SWEEP, TARGETS, TARGET)
## (NavigationStrips); on the right the picked strip's close-up with its
## controls (NavigationDetail). The point cloud is drawn in its own viewport
## under the room and shown on both.
func build(room: Node3D) -> void:
	var scan := ScanDisplay.new()
	scan.sim = sim
	scan.framed = false
	scan.font_size = StationTheme.PANEL_FONT_TINY
	scan.font = StationTheme.font()
	scan.set_pixels(NavigationDetail.picture_px())
	room.add_child(scan)
	scan_view = scan
	_strips = NavigationStrips.new()
	_strips.sim = sim
	_strips.scan = scan
	_detail = NavigationDetail.new()
	_detail.sim = sim
	_detail.scan = scan
	_detail.strips = _strips
	_strips.detail = _detail
	_pass_state()
	station.screen().set_instrument(_strips)
	station.right_panel().set_instrument(_detail)


## The left panel and the right, for tests and tools.
func strips() -> NavigationStrips:
	return _strips


func detail() -> NavigationDetail:
	return _detail


## The strip whose close-up is on the right panel: the one picked on the tab
## shown.
func strip() -> int:
	return picked[tab]


## The Target picked, as the scan has it, or null with none.
func target() -> TargetRegion:
	var regions := sim.target_regions()
	if regions.is_empty():
		return null
	return regions[clampi(target_index, 0, regions.size() - 1)]


## Each step: the panels fold out while the crew is at Navigation, the view
## state goes to both panels and the point cloud, and the screen dims while
## Navigation is starved. Its readings are all on the panels: the status
## lines are the close-ups' (NavigationDetail.show_lines()).
func show(at: bool) -> void:
	station.set_open(at)
	if sim.scan_view() != _debug_view:
		_debug_view = sim.scan_view()
		three_d = _debug_view == DiveSimulation.SCAN_VIEW_WORLD_UP
	station.set_supplied(sim.navigation_supplied())
	_pass_state()
	station.show_lines([])
	if _detail:
		_detail.show_lines(_lines())


func _pass_state() -> void:
	if scan_view:
		scan_view.shown_view = DiveSimulation.SCAN_VIEW_WORLD_UP if three_d \
				else DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION
		scan_view.span_m = span_m
	for panel: Object in [_strips, _detail]:
		if panel:
			panel.set(&"tab", tab)
			panel.set(&"strip", strip())
			panel.set(&"target", target())
			panel.set(&"three_d", three_d)


## The close-up's status lines, as Navigation's screen wrote them before its
## pair: the Course, whether the Drive follows it (CourseDeviation, the
## Drive's own words), how well it hears, the Beam, the rock beyond the
## Boundary ahead, the Glide's plot, and its power. Each close-up shows those
## that belong to it (NavigationDetail.LINES).
func _lines() -> Array:
	return [
		course_line(sim),
		["Drive is off the Course by %s" % CourseDeviation.of(sim), StationTheme.SELECTED]
				if sim.overriding() else ["Drive follows the Course", StationTheme.ENGAGED],
		_listening_line(sim),
		[_beam_line(sim), StationTheme.SELECTED],
		ScanDisplay.rock_label(sim),
		_glide_plot_line(sim),
		power_line(sim, sim.navigation_request(), sim.navigation_draw()),
	]


## Each frame: where the centre dot lies on the scope's pictures (`under` is
## Habitat.under_dot(), `view` the crew's eyes), for a click on the plan or
## the section, the 3D view's drag, and the rock card over the point cloud
## (ScanDisplay.hover(), #175). A drag of the 3D view turns its eye while the
## click is held, and lets it spring back once let go.
func hover(under: Dictionary, view: Transform3D) -> void:
	_dot = {}
	if not under.is_empty() and under.station == station and under.reading >= 0:
		var name := station.instrument(under.reading)
		if name in NavigationDetail.PICTURES or name in NavigationDetail.DIALS:
			var face := station.face()
			var hit := Pointing.on_face(view.origin, -view.basis.z, face)
			var rect: Rect2 = face.readings[under.reading]
			if hit.is_finite() and rect.has_area():
				_dot = {reading = name, share = Vector2((hit.x - rect.position.x) / rect.size.x,
						(rect.end.y - hit.y) / rect.size.y)}
	_follow_drag()
	if scan_view:
		scan_view.hover(_detail.scan_point(_dot) if _detail and not _dot.is_empty() else Vector2.INF)


## Puts the centre dot on a picture of the scope, as hover() finds it: for
## tests and tools.
func dot_on(reading: StringName, share: Vector2) -> void:
	_dot = {reading = reading, share = share}
	_follow_drag()


func _follow_drag() -> void:
	_follow_dial_drag()
	if _drag.is_empty() or scan_view == null:
		return
	if not pressing.call():
		_drag = {}
		scan_view.holding = false
		return
	scan_view.holding = true
	if _dot.get(&"reading", &"") == &"scope_3d":
		scan_view.orbit = _drag.orbit + (_dot.share - _drag.from) * ORBIT_PER_DRAG


## A dial's drag (#226): while the click that began it is held and the dot
## stays on that dial, the dial turns a step for each DRAG_PX_PER_STEP the
## dot has moved from where it began (DRAG_PX_PER_COARSE_STEP a coarse step
## with Shift), as the prototype's dial turns under a dragged pointer.
func _follow_dial_drag() -> void:
	if _dial_drag.is_empty():
		return
	if not pressing.call():
		_dial_drag = {}
		return
	if _dot.get(&"reading", &"") != _dial_drag.dial or _detail == null:
		return
	var moved: Vector2 = (_dot.share - _dial_drag.from) * _detail.dial_px(_dial_drag.dial)
	# The dot's share runs down the dial; up is toward its top.
	var amount := -moved.y if _dial_drag.dial == &"dial_pitch" else moved.x - moved.y
	var big: bool = coarse.call()
	var steps := int(amount / (DRAG_PX_PER_COARSE_STEP if big else DRAG_PX_PER_STEP))
	if steps != _dial_drag.steps:
		_turn_dial(_dial_drag.dial, steps - _dial_drag.steps, big)
		_dial_drag.steps = steps


## Turns a dial (&"dial_heading" or &"dial_pitch") `steps` steps, fine or
## coarse: the heading clockwise, the pitch's bug up toward climbing. From
## the Course as dialled, as the dials' keys step (pending under the Drive's
## autopilot).
func _turn_dial(dial: StringName, steps: int, big: bool) -> void:
	if steps == 0:
		return
	if dial == &"dial_heading":
		var by := steps * (HEADING_STEP if big else FINE_STEP)
		sim.set_course(sim.dialled_heading() + by, sim.dialled_pitch())
	else:
		var by := steps * (PITCH_STEP if big else FINE_STEP)
		sim.set_course(sim.dialled_heading(), sim.dialled_pitch() - by)


## Navigation's line for the Glide: the one plotted against the reach the
## Head's heat allows and how far the scan shows the way along the Course,
## or the range left while one runs, or why none can be plotted.
static func _glide_plot_line(sim: DiveSimulation) -> Array:
	if sim.gliding():
		return ["GLIDING  %d m left" % roundi(sim.glide_range_left()), StationTheme.ENGAGED]
	if sim.glide_reach() <= 0.0:
		var why := &"head_too_hot" if sim.head_heat() >= 1.0 else &"near_the_surface"
		return ["Glide: %s" % glide_refusal_words(why), StationTheme.LEGEND]
	var reach := "heat %s  scan %s" % [glide_metres(sim.glide_reach()), glide_metres(sim.glide_scan_shows())]
	if sim.glide_plotted() <= 0.0:
		return ["Glide: none plotted  %s  %s %s" % [reach, KeyMap.label(&"plot_glide_step"),
				KeyMap.label(&"plot_glide_all")], StationTheme.LEGEND]
	var past := "  PAST SCAN" if sim.glide_plotted() > sim.glide_scan_shows() else ""
	return ["Glide %d m plotted  %s%s" % [roundi(sim.glide_plotted()), reach, past], StationTheme.SELECTED]


## A Glide's length as Navigation writes it: metres, or kilometres from one.
static func glide_metres(metres: float) -> String:
	return "%d m" % roundi(metres) if metres < 1000.0 else "%.1f km" % (metres / 1000.0)


## Navigation's line for how well it hears: how quiet the vessel is, the
## points heard, and the transducer's heat (#192), amber past its mark (where
## echoes are heard less clearly) and saying so while it refuses pulses.
static func _listening_line(sim: DiveSimulation) -> Array:
	var heat := "TRANSDUCER HOT: COOLING" if sim.transducer_locked() \
			else "transducer %d%%" % roundi(sim.transducer_heat() * 100.0)
	return ["%s  noise %d%%  %d points  %s" % ["QUIET SHIP" if sim.quiet_ship() else "under way",
			roundi(sim.noise() * 100.0), sim.point_count(), heat],
			StationTheme.CAUTION if sim.transducer_heat() > sim.transducer_mark() else StationTheme.NOW]


## Navigation's line for the Beam: its width and cone, where it is aimed
## once off the vessel's axis, how far it reaches in the rock the Head is in,
## and, while it pulses by itself, the ground to its next pulse (the scan
## strip's countdown, ScanDisplay.beam_label(), #201), else that it pulses by
## hand only.
static func _beam_line(sim: DiveSimulation) -> String:
	var aimed := "" if sim.beam_aim() == Vector2.ZERO else "  aim %s" % ScanDisplay.aim_words(sim.beam_aim())
	var next := sim.beam_next_pulse_in()
	return "Beam %s  %d deg%s  reach %d m  %s" % [String(sim.beam_width()).to_upper(),
			roundi(2.0 * sim.beam_half_angle()), aimed, roundi(sim.beam_reach()),
			"by hand only" if is_inf(next) else "next pulse in %d m" % ceili(next)]


## The Glide M plots: as far as the scan shows the way along the Course,
## held to the reach the Head's heat allows; with no Boundary on the line to
## show the way to, all the heat allows.
static func glide_plot_all(sim: DiveSimulation) -> float:
	var shows := sim.glide_scan_shows()
	return minf(shows, sim.glide_reach()) if shows > 0.0 else sim.glide_reach()


## The dials' coarse steps. Each key steps from the Course as dialled
## (DiveSimulation.dialled_heading()): under the Drive's autopilot a pending
## one, so steps add up until EXEC (#195). The dials replaced the dive /
## level / climb presets (#226, design 32).
func _key_plot_pitch_step(index: int) -> void:
	sim.set_course(sim.dialled_heading(), sim.dialled_pitch() + minus_plus(index) * PITCH_STEP)


func _key_plot_heading_step(index: int) -> void:
	sim.set_course(sim.dialled_heading() + minus_plus(index) * HEADING_STEP, sim.dialled_pitch())


## The dials' fine steps (#197): the heading [Left] / [Right], the pitch
## [Up] toward climbing / [Down] toward diving.
func _key_plot_heading_fine(index: int) -> void:
	sim.set_course(sim.dialled_heading() + minus_plus(index) * FINE_STEP, sim.dialled_pitch())


func _key_plot_pitch_fine(index: int) -> void:
	sim.set_course(sim.dialled_heading(), sim.dialled_pitch() + minus_plus(index) * FINE_STEP)


## A click on the plan (0) sets the Course's heading toward the dot from the
## vessel; on the section (1), its pitch (#197). Keyless: the picture's own.
func _key_plot_click(index: int) -> void:
	if _dot.is_empty() or _detail == null:
		return
	var course := _detail.course_at(_dot)
	if index == 0 and is_finite(course.x):
		sim.set_course(course.x, sim.dialled_pitch())
	elif index == 1 and is_finite(course.y):
		sim.set_course(sim.dialled_heading(), course.y)


## The wheel over a dial (#226): a notch down / up turns it a fine step (a
## coarse one with Shift) counter-clockwise / clockwise, the pitch's bug
## down / up; a sideways notch (Shift's on a Mac) a coarse step. Off the
## dials, nothing.
func _key_dial_wheel(index: int) -> void:
	var dial: StringName = _dot.get(&"reading", &"")
	if not dial in NavigationDetail.DIALS:
		return
	_turn_dial(dial, 1 if index % 2 == 1 else -1, index >= 2 or coarse.call())


## A click on a dial begins its drag (#226): while held, it turns as the dot
## moves over it (_follow_dial_drag()). Keyless: the dial's own.
func _key_dial_drag(index: int) -> void:
	var dial: StringName = NavigationDetail.DIALS[index]
	if _dot.get(&"reading", &"") != dial:
		return
	_dial_drag = {dial = dial, from = _dot.share, steps = 0}


## COURSE TO TARGET (#197): the Course aimed straight at the Target picked,
## from where the vessel is (DiveSimulation.course_to_target()).
func _key_course_to_target(_index: int) -> void:
	var picked_target := target()
	if picked_target:
		sim.course_to_target(picked_target.label)


## The next Target the Orders name, round again after the last.
func _key_next_target(_index: int) -> void:
	var count := sim.target_regions().size()
	target_index = 0 if count == 0 else (target_index + 1) % count


## EXEC at Navigation (#197): the pending set made live, as the Drive's EXEC.
func _key_exec_navigation(_index: int) -> void:
	sim.exec_pending()


## The scope's next zoom step, round again after the widest.
func _key_scope_zoom(_index: int) -> void:
	span_m = ScanDisplay.next_zoom(span_m)
	_pass_state()


## SCOPE's world-up 3D view in place of the plan and section, or back.
func _key_scope_3d(_index: int) -> void:
	three_d = not three_d
	_drag = {}
	_pass_state()


## A click on the 3D view begins a drag: while held, the eye turns as the dot
## moves over it; let go, it springs back. Keyless: the picture's own.
func _key_scope_orbit(_index: int) -> void:
	if scan_view == null or _dot.get(&"reading", &"") != &"scope_3d":
		return
	_drag = {from = _dot.share, orbit = scan_view.orbit}
	scan_view.holding = true


## The left panel's other tab: PLOT / PROSPECT.
func _key_navigation_tab(_index: int) -> void:
	tab = TAB_PROSPECT if tab == TAB_PLOT else TAB_PLOT
	_pass_state()


## A click on a strip of the left panel picks it: its close-up goes on the
## right panel. Keyless: the panel's own command.
func _key_navigation_strip(index: int) -> void:
	for each in TABS.size():
		if index in TABS[each]:
			tab = each
			picked[each] = index
	_pass_state()


func _key_pulse(_index: int) -> void:
	sim.pulse()


func _key_quiet_ship(_index: int) -> void:
	sim.set_quiet_ship(not sim.quiet_ship())


## The Beam one width wider (B) / narrower (N), stopping at the widest and
## the narrowest.
func _key_beam_width(index: int) -> void:
	var widths := DiveSimulation.BEAM_WIDTHS
	var at := clampi(widths.find(sim.beam_width()) + int(minus_plus(index)), 0, widths.size() - 1)
	sim.set_beam_width(widths[at])


## The switch that pulses the Beam by itself as the vessel moves.
func _key_beam_pulsing(_index: int) -> void:
	sim.set_beam_pulsing(not sim.beam_pulsing())


## The Glide's plot shorter (-) / longer (=), the simulation holding it to
## what the scan shows.
func _key_plot_glide_step(index: int) -> void:
	sim.plot_glide(maxf(sim.glide_plotted() + minus_plus(index) * GLIDE_STEP_M, 0.0))


## A Glide of all the scan shows along the Course (or all the heat allows),
## or with one plotted, none: a second press undoes the first (finding 13).
func _key_plot_glide_all(_index: int) -> void:
	sim.plot_glide(0.0 if sim.glide_plotted() > 0.0 else glide_plot_all(sim))


## Start a Sweep (V), or cut the running one short.
func _key_sweep(_index: int) -> void:
	if sim.sweep_running():
		sim.stop_sweep()
	else:
		sim.start_sweep()


## The next Sweep's range one step shorter / longer, stopping at the
## shortest and the longest.
func _key_sweep_range(index: int) -> void:
	var ranges := DiveSimulation.SWEEP_RANGES
	var at := clampi(ranges.find(sim.sweep_range()) + int(minus_plus(index)), 0, ranges.size() - 1)
	sim.set_sweep_range(ranges[at])


## The Beam's aim one step to the vessel's left (F) / right (H).
func _key_beam_aim_across(index: int) -> void:
	var aim := sim.beam_aim()
	sim.set_beam_aim(aim.x + minus_plus(index) * AIM_STEP, aim.y)


## The Beam's aim one step toward the vessel's underside (K) / top (I).
func _key_beam_aim_up(index: int) -> void:
	var aim := sim.beam_aim()
	sim.set_beam_aim(aim.x, aim.y + minus_plus(index) * AIM_STEP)


## The Beam back to dead ahead (R), whatever its aim.
func _key_beam_aim_ahead(_index: int) -> void:
	sim.set_beam_aim(0.0, 0.0)


func _key_autopilot_navigation(_index: int) -> void:
	_switch_autopilot()
