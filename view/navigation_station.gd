## Navigation's view logic (StationView): its one wide screen round one big
## scope (#246, NavigationScreen); the view state it shows (the Target
## picked, the zoom step, ARC or ROSE, the 3D view and its drag); the centre
## dot over the scope (where it lies on the plan, the section or the 3D view,
## for a click and a drag: the Beam's cone swung or widened, a Target picked,
## the 3D view orbited, and over the rock for the rock card, #175) and over
## the dials; and its keys: the Course's dials, COURSE TO TARGET and EXEC,
## the Beam, the Sweep and the Glide's plot.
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
## has moved this far over it, the screen's pixels: a fine step, or with
## Shift a coarse one. Up and right turn the heading clockwise; the pitch's
## bug follows the dot up (toward climbing) and down (toward diving).
const DRAG_PX_PER_STEP := 5.0
const DRAG_PX_PER_COARSE_STEP := 20.0
## Metres a press of the Glide keys lengthens or shortens the plot.
const GLIDE_STEP_M := 50.0
## Dragging across the whole 3D view turns its eye this far round (x) and up
## (y), degrees: the drag's direction is the eye's.
const ORBIT_PER_DRAG := Vector2(-200.0, 120.0)
## On the scope's plan dragged with the Beam looking straight up or down, the
## dot this share of the span from the vessel tips it 45 degrees toward it.
const TIP_SHARE := 0.25

## The Target picked (an index into target_regions()), for COURSE TO TARGET.
var target_index := 0
## The plan's, the section's and the 3D view's span, metres
## (ScanDisplay.ZOOM_STEPS_M); ARC or ROSE; and whether the 3D view takes
## the section's place.
var span_m := ScanDisplay.ZOOM_STEPS_M[1]
var arc := true
var three_d := false
## Whether the click that began a drag is still held down. The mouse's
## button by default; a test hands in its own.
var pressing: Callable = func() -> bool: return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
## Whether a dial's wheel or drag takes the coarse step: Shift held. A test
## hands in its own.
var coarse: Callable = func() -> bool: return Input.is_key_pressed(KEY_SHIFT)

## The point cloud: the plan beside the section (or the 3D view), drawn in
## its own viewport and shown on the screen.
var scan_view: ScanDisplay
var _screen: NavigationScreen
## Where the centre dot is on the scope's pictures or the dials: {reading
## (NavigationScreen.PICTURES or DIALS), share (Vector2, 0 to 1 across and
## down it)}, or {} off them.
var _dot := {}
## The 3D view's drag while the click that began it is held: {from (where
## the dot was, as _dot.share), orbit (the eye's turn then)}; {} otherwise.
var _drag := {}
## A dial's drag while the click that began it is held (#226): {dial, from,
## steps}; {} otherwise.
var _dial_drag := {}
## The Beam's drag on the scope while the click that began it is held
## (#246): {pane (0 the plan, 1 the section), widen (the ring, else the
## cone)}; {} otherwise.
var _beam_drag := {}
## The debug key's scan view (DiveSimulation.scan_view()) as last seen: its
## world-up candidate turns the 3D view on, the others off (F4, and the
## screenshot recipes' debug_next_scan_view).
var _debug_view := &""


func paired() -> bool:
	return true


## Navigation's pair is one wide panel (#246): GimballedStation.wide.
func wide() -> bool:
	return true


## Navigation's one screen (NavigationScreen) on its wide panel; the point
## cloud is drawn in its own viewport under the room and shown on it.
func build(room: Node3D) -> void:
	var scan := ScanDisplay.new()
	scan.sim = sim
	scan.framed = false
	scan.font_size = StationTheme.PANEL_FONT_TINY
	scan.font = StationTheme.font()
	room.add_child(scan)
	scan_view = scan
	_screen = NavigationScreen.new()
	_screen.sim = sim
	_screen.scan = scan
	_pass_state()
	station.screen().set_instrument(_screen)


## The screen, for tests and tools.
func screen() -> NavigationScreen:
	return _screen


## The Target picked, as the scan has it, or null with none.
func target() -> TargetRegion:
	var regions := sim.target_regions()
	if regions.is_empty():
		return null
	return regions[clampi(target_index, 0, regions.size() - 1)]


## Each step: the panel folds out while the crew is at Navigation, the view
## state goes to the screen and the point cloud, and the screen dims while
## Navigation is starved. No status lines: every figure has one place on the
## screen (#246).
func show(at: bool) -> void:
	station.set_open(at)
	if sim.scan_view() != _debug_view:
		_debug_view = sim.scan_view()
		three_d = _debug_view == DiveSimulation.SCAN_VIEW_WORLD_UP
	station.set_supplied(sim.navigation_supplied())
	_pass_state()
	station.show_lines([])


func _pass_state() -> void:
	var picked := target()
	if scan_view:
		scan_view.shown_view = DiveSimulation.SCAN_VIEW_WORLD_UP if three_d \
				else DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION
		scan_view.span_m = span_m
		scan_view.arc = arc
		scan_view.picked_target = picked.label if picked else ""
	if _screen:
		_screen.target = picked
		_screen.three_d = three_d


## Each frame: where the centre dot lies on the scope's pictures or the
## dials (`under` is Habitat.under_dot(), `view` the crew's eyes), for a
## click, a drag and the rock card over the point cloud (ScanDisplay.hover(),
## #175). A drag follows the dot while its click is held.
func hover(under: Dictionary, view: Transform3D) -> void:
	_dot = {}
	if not under.is_empty() and under.station == station and under.reading >= 0:
		var name := station.instrument(under.reading)
		if name in NavigationScreen.PICTURES or name in NavigationScreen.DIALS:
			var face := station.face()
			var hit := Pointing.on_face(view.origin, -view.basis.z, face)
			var rect: Rect2 = face.readings[under.reading]
			if hit.is_finite() and rect.has_area():
				_dot = {reading = name, share = Vector2((hit.x - rect.position.x) / rect.size.x,
						(rect.end.y - hit.y) / rect.size.y)}
	_follow_drag()
	if scan_view:
		scan_view.hover(_on_scan(_dot))


## Puts the centre dot on a picture of the scope or a dial, as hover()
## finds it: for tests and tools.
func dot_on(reading: StringName, share: Vector2) -> void:
	_dot = {reading = reading, share = share}
	_follow_drag()


## Where `dot` lies on the point cloud's whole picture, its pixels; INF off it.
func _on_scan(dot: Dictionary) -> Vector2:
	if _screen == null or dot.is_empty():
		return Vector2.INF
	var on := _screen.scan_point(dot)
	if on.is_empty():
		return Vector2.INF
	return scan_view.panes_at[on.pane].position + on.at


func _follow_drag() -> void:
	_follow_dial_drag()
	_follow_beam_drag()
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
## dot has moved from where it began (DRAG_PX_PER_COARSE_STEP with Shift).
func _follow_dial_drag() -> void:
	if _dial_drag.is_empty():
		return
	if not pressing.call():
		_dial_drag = {}
		return
	if _dot.get(&"reading", &"") != _dial_drag.dial or _screen == null:
		return
	var moved: Vector2 = (_dot.share - _dial_drag.from) * _screen.dial_px(_dial_drag.dial)
	# The dot's share runs down the dial; up is toward its top.
	var amount := -moved.y if _dial_drag.dial == &"dial_pitch" else moved.x - moved.y
	var big: bool = coarse.call()
	var steps := int(amount / (DRAG_PX_PER_COARSE_STEP if big else DRAG_PX_PER_STEP))
	if steps != _dial_drag.steps:
		_turn_dial(_dial_drag.dial, steps - _dial_drag.steps, big)
		_dial_drag.steps = steps


## The Beam's drag on the scope (#246): while the click that began it is
## held and the dot stays on its pane, the cone swings to point at the dot
## (on the plan across, on the section up and down), or, dragged by its
## ring, takes the width whose edge lies nearest the dot.
func _follow_beam_drag() -> void:
	if _beam_drag.is_empty():
		return
	if not pressing.call():
		_beam_drag = {}
		return
	var on := _screen.scan_point(_dot) if _screen and not _dot.is_empty() else {}
	if on.is_empty() or on.pane != _beam_drag.pane:
		return
	var offset := scan_view.pane_offset(on.pane, on.at)
	if not offset.is_finite() or offset.length() < 0.01:
		return
	if _beam_drag.widen:
		sim.set_beam_width(width_nearest(rad_to_deg(sim.beam_axis().angle_to(offset))))
		return
	sim.aim_beam_toward(aim_toward(offset, on.pane))


## The way the Beam is swung toward the dot `offset` (metres from the Head)
## on pane `pane` of the scope: on the plan its bearing turned to the dot's,
## its tilt kept (looking straight up or down, tipped toward the dot); on
## the section its tilt in the slice turned to the dot's, how far it points
## across the slice kept.
func aim_toward(offset: Vector3, pane: int) -> Vector3:
	var axis := sim.beam_axis()
	if pane == 0:
		var level := Vector3(axis.x, 0.0, axis.z)
		var toward := Vector3(offset.x, 0.0, offset.z)
		if level.length() > 0.05:
			return toward.normalized() * level.length() + Vector3.UP * axis.y
		return toward + Vector3.UP * axis.y * maxf(toward.length(), span_m * TIP_SHARE)
	var across := ScanDisplay.level_right(scan_view.section_heading())
	return offset.normalized() + across * axis.dot(across)


## The Beam's width (DiveSimulation.BEAM_WIDTHS) whose cone's edge lies
## nearest `degrees` off its axis.
static func width_nearest(degrees: float) -> StringName:
	var best := DiveSimulation.BEAM_WIDTHS[0]
	for width in DiveSimulation.BEAM_WIDTHS:
		if absf(Beam.half_angle_of(width) - degrees) < absf(Beam.half_angle_of(best) - degrees):
			best = width
	return best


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


## A Glide's length as Navigation writes it: metres, or kilometres from one.
static func glide_metres(metres: float) -> String:
	return NavigationScreen.metres_words(metres)


## The Glide M plots: as far as the scan shows the way along the Course,
## held to the reach the Head's heat allows; with no Boundary on the line to
## show the way to, all the heat allows.
static func glide_plot_all(sim: DiveSimulation) -> float:
	var shows := sim.glide_scan_shows()
	return minf(shows, sim.glide_reach()) if shows > 0.0 else sim.glide_reach()


## The dials' coarse steps. Each key steps from the Course as dialled
## (DiveSimulation.dialled_heading()): under the Drive's autopilot a pending
## one, so steps add up until EXEC (#195).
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


## A click on the scope's plan (0) or section (1) (#246): on the Beam's
## ring it begins widening or narrowing it, on its disc or inside its cone
## it begins swinging it, on a Target's diamond it picks that Target.
## Keyless: the picture's own. Clicks never set the Course (cut: the dials
## and COURSE TO TARGET do).
func _key_scope_click(index: int) -> void:
	var on := _screen.scan_point(_dot) if _screen and not _dot.is_empty() else {}
	if on.is_empty() or on.pane != index:
		return
	var handles := scan_view.beam_handles(index)
	if not handles.is_empty() and on.at.distance_to(handles.ring) <= ScanDisplay.HANDLE_REACH_PX:
		_beam_drag = {pane = index, widen = true}
		return
	var on_tip: bool = not handles.is_empty() and on.at.distance_to(handles.tip) <= ScanDisplay.HANDLE_REACH_PX
	if on_tip or scan_view.in_cone(index, on.at):
		_beam_drag = {pane = index, widen = false}
		return
	var label := scan_view.target_at(index, on.at)
	if not label.is_empty():
		var regions := sim.target_regions()
		for i in regions.size():
			if regions[i].label == label:
				target_index = i
		_pass_state()


## The wheel (#226, #246): over a dial a notch down / up turns it a fine step
## (a coarse one with Shift) counter-clockwise / clockwise, the pitch's bug
## down / up; a sideways notch (Shift's on a Mac) a coarse step. Over the
## Beam's cone on the scope, a notch up narrows it, down widens it.
func _key_dial_wheel(index: int) -> void:
	var dial: StringName = _dot.get(&"reading", &"")
	if dial in NavigationScreen.DIALS:
		_turn_dial(dial, 1 if index % 2 == 1 else -1, index >= 2 or coarse.call())
		return
	var on := _screen.scan_point(_dot) if _screen and not _dot.is_empty() else {}
	if on.is_empty():
		return
	if scan_view.in_cone(on.pane, on.at):
		_step_width(1 if index % 2 == 1 else -1)


## A click on a dial begins its drag (#226): while held, it turns as the dot
## moves over it (_follow_dial_drag()). Keyless: the dial's own.
func _key_dial_drag(index: int) -> void:
	var dial: StringName = NavigationScreen.DIALS[index]
	if _dot.get(&"reading", &"") != dial:
		return
	_dial_drag = {dial = dial, from = _dot.share, steps = 0}


## COURSE TO TARGET (#197): the Course aimed straight at the Target picked,
## from where the vessel is (DiveSimulation.course_to_target()).
func _key_course_to_target(_index: int) -> void:
	var picked_target := target()
	if picked_target:
		sim.course_to_target(picked_target.label)


## The next Target the Orders name (Y, ›), or the one before (‹, keyless),
## round again past the ends.
func _key_next_target(index: int) -> void:
	var count := sim.target_regions().size()
	target_index = 0 if count == 0 else posmod(target_index + (1 if index == 0 else -1), count)
	_pass_state()


## EXEC at Navigation (#197): the pending set made live, as the Drive's EXEC.
func _key_exec_navigation(_index: int) -> void:
	sim.exec_pending()


## The scope's zoom a step out (C, -) or in (Shift+C, +), held to the
## nearest and the widest (#246).
func _key_scope_zoom(index: int) -> void:
	span_m = ScanDisplay.zoom_step(span_m, 1 if index == 0 else -1)
	_pass_state()


## ARC (the vessel set back, most of the scope ahead) or ROSE (centred)
## (#246, U). The key map still names U's action by the tabs it replaced; it
## is to be renamed scope_arc.
func _key_navigation_tab(_index: int) -> void:
	arc = not arc
	_pass_state()


## The 3D view in the section's place, or back (#246, G).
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


func _key_pulse(_index: int) -> void:
	sim.pulse()


func _key_quiet_ship(_index: int) -> void:
	sim.set_quiet_ship(not sim.quiet_ship())


## The Beam's width (#246): B (and a click on its control) cycles WID →
## MID → NAR → WID; N, while the key map keeps it, one narrower, stopping at
## the narrowest.
func _key_beam_width(index: int) -> void:
	var widths := DiveSimulation.BEAM_WIDTHS
	var at := widths.find(sim.beam_width())
	if index == 0:
		sim.set_beam_width(widths[(at + 1) % widths.size()])
	else:
		_step_width(1)


## The Beam one width narrower (`by` 1) or wider (-1), stopping at the ends.
func _step_width(by: int) -> void:
	var widths := DiveSimulation.BEAM_WIDTHS
	sim.set_beam_width(widths[clampi(widths.find(sim.beam_width()) + by, 0, widths.size() - 1)])


## The switch that pulses the Beam by itself as the vessel moves.
func _key_beam_pulsing(_index: int) -> void:
	sim.set_beam_pulsing(not sim.beam_pulsing())


## The Glide's plot shorter (-) / longer (=), the simulation holding it to
## what the heat allows.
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


## The Beam's aim one step to the vessel's left (F) / right (H): kept for
## keyboard players beside dragging the cone (#246).
func _key_beam_aim_across(index: int) -> void:
	var aim := sim.beam_aim()
	sim.set_beam_aim(aim.x + minus_plus(index) * AIM_STEP, aim.y)


## The Beam's aim one step toward the vessel's underside (K) / top (I).
func _key_beam_aim_up(index: int) -> void:
	var aim := sim.beam_aim()
	sim.set_beam_aim(aim.x, aim.y + minus_plus(index) * AIM_STEP)


## AHEAD (R): the Beam back to dead ahead, whatever its aim.
func _key_beam_aim_ahead(_index: int) -> void:
	sim.set_beam_aim(0.0, 0.0)


func _key_autopilot_navigation(_index: int) -> void:
	_switch_autopilot()
