## Navigation's view logic (StationView): its point cloud and moving map, its
## status lines, the centre dot's hover over the point cloud (#175), and its
## keys: the Course, the Beam, the Sweep and the Glide's plot.
class_name NavigationStation
extends StationView

## How much one press moves the Course.
const PITCH_STEP := 15.0
const HEADING_STEP := 15.0
## One press swings the Beam's aim this far off the vessel's axis, degrees, as
## a Course step swings the Course.
const AIM_STEP := 15.0
## The Course's pitch for dive, level and climb (the keys 1, 2, 3).
const PITCHES: Array[float] = [90.0, 0.0, -90.0]
## The status lines Navigation's screen usually shows under its displays:
## what their viewports are sized for (StationScreen.body_size()).
const NAVIGATION_LINES := 7
## Metres a press of the Glide keys lengthens or shortens the plot.
const GLIDE_STEP_M := 50.0

## The point cloud, which the centre dot hovers (#175).
var scan_view: ScanDisplay


## The point cloud (as one of its candidate views) on the left of the screen
## and the moving map, a cross-section of the whole dive, on the right.
func build(room: Node3D) -> void:
	var scan := ScanDisplay.new()
	scan.size = _navigation_display_px()
	scan.sim = sim
	room.add_child(scan)
	scan_view = scan
	var map := MovingMap.new()
	map.size = _navigation_display_px()
	map.sim = sim
	room.add_child(map)
	var displays: Array[Texture2D] = [scan.get_texture(), map.get_texture()]
	station.show_displays(displays)


## The size in pixels of each of the two displays side by side.
static func _navigation_display_px() -> Vector2i:
	var body := StationScreen.body_size(NAVIGATION_LINES)
	return Vector2i(int((body.x - StationScreen.GAP_PX) / 2.0), int(body.y))


## Navigation's status lines, under its point cloud and moving map (which
## show the Course): the Course plotted, whether the Drive follows it or how
## far off it steers (the Drive's own words, CourseDeviation), how quiet the
## vessel is, the points heard and the transducer's heat, the Beam's width,
## reach and switch, the scan's estimate of the rock beyond the Boundary ahead (ScanDisplay's words),
## and its power.
func show(_at: bool) -> void:
	station.set_supplied(sim.navigation_supplied())
	station.show_lines([
		course_line(sim),
		["Drive is off the Course by %s" % CourseDeviation.of(sim), StationTheme.SELECTED]
				if sim.overriding() else ["Drive follows the Course", StationTheme.ENGAGED],
		_listening_line(sim),
		[_beam_line(sim), StationTheme.SELECTED],
		ScanDisplay.rock_label(sim),
		_glide_plot_line(sim),
		power_line(sim, sim.navigation_request(), sim.navigation_draw()),
	])


## The centre dot hovers the point cloud while it is on it (#175): where it
## lies on the display, in the display's pixels, so the colour of the rock
## under it lists the rocks it could be (ScanDisplay.hover()); nowhere when
## the dot is elsewhere or hidden. `under` is Habitat.under_dot(), `view`
## the crew's eyes.
func hover(under: Dictionary, view: Transform3D) -> void:
	var at := Vector2.INF
	if not under.is_empty() and under.station == station and station.display_index(under.reading) == 0:
		var face := station.face()
		var hit := Pointing.on_face(view.origin, -view.basis.z, face)
		var rect: Rect2 = face.readings[under.reading]
		if hit.is_finite() and rect.has_area():
			at = Vector2((hit.x - rect.position.x) / rect.size.x, (rect.end.y - hit.y) / rect.size.y) \
					* Vector2(scan_view.size)
	scan_view.hover(at)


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


## Plot the Course's pitch, dive / level / climb. Each key steps from the
## Course as dialled (DiveSimulation.dialled_heading()): under the Drive's
## autopilot a pending one, so steps add up until EXEC (#195).
func _key_plot_pitch(index: int) -> void:
	sim.set_course(sim.dialled_heading(), PITCHES[index])


func _key_plot_pitch_step(index: int) -> void:
	sim.set_course(sim.dialled_heading(), sim.dialled_pitch() + minus_plus(index) * PITCH_STEP)


func _key_plot_heading_step(index: int) -> void:
	sim.set_course(sim.dialled_heading() + minus_plus(index) * HEADING_STEP, sim.dialled_pitch())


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
	sim.plot_glide(maxf(sim.dialled_glide() + minus_plus(index) * GLIDE_STEP_M, 0.0))


## A Glide of all the scan shows along the Course (or all the heat allows),
## or with one plotted, none: a second press undoes the first (finding 13).
func _key_plot_glide_all(_index: int) -> void:
	sim.plot_glide(0.0 if sim.dialled_glide() > 0.0 else glide_plot_all(sim))


## Start a Sweep (V), or cut the running one short.
func _key_sweep(_index: int) -> void:
	if sim.sweep_running():
		sim.stop_sweep()
	else:
		sim.start_sweep()


## The next Sweep's range one step shorter (G) / longer (T), stopping at the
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
