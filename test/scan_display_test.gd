# Navigation's scan display: the three candidate views of one scan, tested by
# where each puts a place in the world (ScanDisplay's static functions) and
# by where a real pulse's returns land. A place on the screen is (x to the
# right, y down the screen), so "up the screen" is the lesser y.
# Assert relationships, never tuned constants (ADR 0001).
extends GdUnitTestSuite

const BEARINGS: Array[float] = [0.0, 60.0, 90.0, 200.0, 315.0]
const PITCHES: Array[float] = [90.0, 60.0, 30.0, 0.0, -45.0]


## The way the Head points at this compass heading and pitch (+90 straight
## down), as the simulation's frame has it: 0 along -Z, 90 along +X.
func _heading(bearing: float, pitch: float) -> Vector3:
	var b := deg_to_rad(bearing)
	var p := deg_to_rad(pitch)
	return Vector3(sin(b) * cos(p), -sin(p), -cos(b) * cos(p))


## The vessel's right at this compass heading: level, square to its track.
func _right(bearing: float) -> Vector3:
	var b := deg_to_rad(bearing)
	return Vector3(cos(b), 0.0, sin(b))


## Sends a pulse, lets it return and gives back the points it added.
func _pulse(sim: DiveSimulation) -> Array[ScanPoint]:
	var before := sim.pulses_sent()
	sim.pulse()
	sim.advance(0.1)
	return sim.points().filter(func(p: ScanPoint) -> bool: return p.pulse >= before)


## Test values only: a soft rock and a hard, tight one by turns, a Boundary
## every 200 m, so a pulse always has something to return from wherever the
## vessel has got to.
func _banded() -> MediumLayout:
	var layers := []
	for i in 20:
		layers.append([i * 200.0, DiveTestKit.rock(1.0) if i % 2 == 0 else DiveTestKit.basalt(4.0, 1.0, 0.02)])
	return MediumLayout.layered(layers)


## A dive straight down, under way; the Reactor and Thermal mind themselves.
func _diving() -> DiveSimulation:
	var sim := DiveSimulation.new(_banded())
	sim.set_autopilot(DiveSimulation.STATION_THERMAL, true)
	sim.set_autopilot(DiveSimulation.STATION_REACTOR, true)
	sim.set_power(1.0)
	DiveTestKit.run(sim, 60.0)
	sim.take_events()
	return sim


## The same dive part way through a turn from straight down toward level,
## heading east.
func _mid_turn() -> DiveSimulation:
	var sim := _diving()
	sim.set_steering_effort(1.0)
	sim.set_course(90.0, 0.0)
	for i in 600:
		if sim.pitch() < 60.0:
			break
		sim.advance(1.0)
		sim.take_events()
	assert_float(sim.pitch()).is_between(1.0, 60.0)
	assert_bool(sim.plasma_lost()).is_false()
	return sim


func _mean(places: Array[Vector2]) -> Vector2:
	var sum := Vector2.ZERO
	for place in places:
		sum += place
	return sum / maxf(places.size(), 1.0)


# --- The forward scope ------------------------------------------------------

func test_on_the_forward_scope_what_lies_ahead_is_up_the_screen_whatever_the_heading() -> void:
	for bearing in BEARINGS:
		for pitch in PITCHES:
			var ahead := _heading(bearing, pitch)
			var near := ScanDisplay.scope_place(ahead * 100.0, ahead, bearing)
			var far := ScanDisplay.scope_place(ahead * 200.0, ahead, bearing)
			var behind := ScanDisplay.scope_place(ahead * -100.0, ahead, bearing)

			assert_float(near.x).is_equal_approx(0.0, 0.001)
			assert_float(near.y).is_less(0.0)
			assert_float(far.y).is_less(near.y)
			assert_float(behind.y).is_greater(0.0)


func test_the_forward_scope_keeps_distance_ahead_as_range() -> void:
	var ahead := _heading(60.0, 40.0)

	var place := ScanDisplay.scope_place(ahead * 150.0, ahead, 60.0)

	assert_float(place.length()).is_equal_approx(150.0, 0.001)


func test_on_the_forward_scope_a_level_boundary_is_one_line_at_any_pitch() -> void:
	# Places on one level surface under the vessel, spread to its left and
	# right: each lands where the one in the vessel's own vertical plane does.
	for pitch in PITCHES:
		var ahead := _heading(90.0, pitch)
		var under := Vector3(40.0, -120.0, 0.0)
		var middle := ScanDisplay.scope_place(under, ahead, 90.0)
		for aside: float in [-80.0, 35.0, 150.0]:
			var place := ScanDisplay.scope_place(under + _right(90.0) * aside, ahead, 90.0)
			assert_float(place.distance_to(middle)).is_equal_approx(0.0, 0.001)


func test_on_the_forward_scope_down_swings_from_ahead_to_one_side_as_the_vessel_levels() -> void:
	var diving := ScanDisplay.scope_place(Vector3.DOWN * 100.0, _heading(0.0, 90.0), 0.0)
	var slanting := ScanDisplay.scope_place(Vector3.DOWN * 100.0, _heading(0.0, 45.0), 0.0)
	var level := ScanDisplay.scope_place(Vector3.DOWN * 100.0, _heading(0.0, 0.0), 0.0)

	assert_float(diving.y).is_less(slanting.y)
	assert_float(slanting.y).is_less(level.y)
	assert_float(level.y).is_equal_approx(0.0, 0.001)
	# To the left all the way, since in a dive onward along the compass
	# heading is to the right, as the section has it.
	assert_float(slanting.x).is_less(0.0)
	assert_float(level.x).is_less(slanting.x)
	assert_float(ScanDisplay.scope_place(_heading(0.0, 0.0) * 100.0, _heading(0.0, 90.0), 0.0).x).is_greater(0.0)


func test_the_forward_scope_rolls_with_the_vessel() -> void:
	# Upright, the vessel's own top is the scope's plane; rolled a quarter
	# turn right, its plane is the one through its right, so a place out to
	# the vessel's right lies across the screen and one above it does not.
	var ahead := _heading(30.0, 0.0)
	var upright_top := _right(30.0).cross(ahead).normalized()
	var rolled_top := _right(30.0)
	var aside := ahead * 50.0 + _right(30.0) * 40.0

	assert_vector(ScanDisplay.scope_place(aside, ahead, 30.0, upright_top)).is_equal_approx(
			ScanDisplay.scope_place(aside, ahead, 30.0), Vector2.ONE * 0.001)
	assert_float(ScanDisplay.scope_place(aside, ahead, 30.0).x).is_equal_approx(0.0, 0.001)
	assert_float(ScanDisplay.scope_place(aside, ahead, 30.0, rolled_top).x).is_equal_approx(40.0, 0.001)
	assert_float(ScanDisplay.scope_place(Vector3.UP * 40.0, ahead, 30.0, rolled_top).x).is_equal_approx(0.0, 0.001)


func test_on_the_forward_scope_a_dive_s_returns_lie_ahead_of_the_vessel() -> void:
	for sim: DiveSimulation in [_diving(), _mid_turn()]:
		var returns := _pulse(sim)
		var places: Array[Vector2] = []
		for point in returns:
			places.append(ScanDisplay.scope_place(point.position - sim.head_position(),
					sim.heading(), sim.heading_degrees()))

		assert_int(returns.size()).is_greater(0)
		assert_float(_mean(places).y).is_less(0.0)
		assert_int(places.filter(func(p: Vector2) -> bool: return p.y < 0.0).size()) \
				.is_greater(places.size() * 3 / 4)


func test_on_the_forward_scope_the_surface_is_one_line_with_the_sky_beyond_it_at_any_pitch() -> void:
	# #173 (finding 19): the surface shows on the scope, as on the section.
	# Diving, it lies behind (down the screen), the sky further down; climbing,
	# ahead (up the screen); and further from the vessel the deeper it is.
	for bearing in BEARINGS:
		for pitch in PITCHES:
			var ahead := _heading(bearing, pitch)
			var place := func(offset: Vector3) -> Vector2: return ScanDisplay.scope_place(offset, ahead, bearing)
			var shallow := ScanDisplay.surface_on_screen(place, Vector3(0.0, -100.0, 0.0), bearing)
			var deep := ScanDisplay.surface_on_screen(place, Vector3(0.0, -300.0, 0.0), bearing)
			assert_bool(shallow.is_empty()).is_false()
			# Every level place on it lands on its line.
			for way: Vector3 in [_right(bearing), Vector3(1.0, 0.0, 2.0).normalized()]:
				var on: Vector2 = place.call(Vector3(0.0, 100.0, 0.0) + way * 70.0) - shallow.point
				assert_float(absf(on.cross(shallow.along))).is_less(0.01)
			# The sky is the side the world's up is drawn, away from the vessel.
			assert_float(shallow.sky.dot(-shallow.point)).is_less(0.0)
			assert_float(_from_line(deep)).is_greater(_from_line(shallow))
			if pitch > 0.0:
				assert_float(shallow.sky.y).is_greater(0.0)
			elif pitch < 0.0:
				assert_float(shallow.sky.y).is_less(0.0)


## How far the vessel's marker (the screen's origin) lies from the surface's line.
func _from_line(surface: Dictionary) -> float:
	return absf((surface.point as Vector2).cross(surface.along))


func test_near_the_surface_the_scope_names_it() -> void:
	# A dive just begun: the surface a few metres behind the Head.
	var sim := DiveSimulation.new(_banded())
	DiveTestKit.run(sim, 2.0)
	var display: ScanDisplay = auto_free(ScanDisplay.new())
	display.size = _game_display_px()
	display.sim = sim
	add_child(display)
	display._process(0.0)
	var texts := (display.label_boxes().labels as Array).map(func(word: Array) -> String: return word[0])

	assert_float(-sim.head_position().y).is_less(ScanDisplay.SCOPE_RANGES_M[0].x * 0.1)
	assert_array(texts).contains(["surface"])


# --- The plan and section pair ----------------------------------------------

func test_in_the_section_deeper_is_lower_and_ahead_is_to_the_right() -> void:
	for bearing in BEARINGS:
		var onward := _heading(bearing, 0.0)
		var here := ScanDisplay.section_place(Vector3.ZERO, bearing)
		var deeper := ScanDisplay.section_place(Vector3.DOWN * 50.0, bearing)
		var ahead := ScanDisplay.section_place(onward * 50.0, bearing)
		var aside := ScanDisplay.section_place(_right(bearing) * 50.0, bearing)

		assert_float(deeper.y).is_greater(here.y)
		assert_float(deeper.x).is_equal_approx(here.x, 0.001)
		assert_float(ahead.x).is_greater(here.x)
		assert_float(ahead.y).is_equal_approx(here.y, 0.001)
		assert_float(aside.distance_to(here)).is_equal_approx(0.0, 0.001)


func test_the_plan_is_north_up_and_depth_moves_nothing() -> void:
	var here := ScanDisplay.plan_place(Vector3.ZERO)
	var north := ScanDisplay.plan_place(_heading(0.0, 0.0) * 50.0)
	var east := ScanDisplay.plan_place(_heading(90.0, 0.0) * 50.0)
	var deeper := ScanDisplay.plan_place(Vector3.DOWN * 50.0)

	assert_float(north.y).is_less(here.y)
	assert_float(north.x).is_equal_approx(here.x, 0.001)
	assert_float(east.x).is_greater(here.x)
	assert_float(east.y).is_equal_approx(here.y, 0.001)
	assert_float(deeper.distance_to(here)).is_equal_approx(0.0, 0.001)


func test_the_section_stretches_depth_by_its_exaggeration_and_leaves_distance_along_it_true() -> void:
	var onward := _heading(30.0, 0.0)
	var true_scale := ScanDisplay.section_place(Vector3.DOWN * 50.0 + onward * 50.0, 30.0)
	var stretched := ScanDisplay.section_place(Vector3.DOWN * 50.0 + onward * 50.0, 30.0, 4.0)

	assert_float(stretched.x).is_equal_approx(true_scale.x, 0.001)
	assert_float(stretched.y).is_equal_approx(true_scale.y * 4.0, 0.001)


func test_in_the_section_a_dive_s_returns_lie_below_and_mid_turn_ahead_as_well() -> void:
	var diving := _diving()
	var below: Array[Vector2] = []
	for point in _pulse(diving):
		below.append(ScanDisplay.section_place(point.position - diving.head_position(),
				diving.heading_degrees()))
	var turning := _mid_turn()
	var onward: Array[Vector2] = []
	for point in _pulse(turning):
		onward.append(ScanDisplay.section_place(point.position - turning.head_position(),
				turning.heading_degrees()))

	assert_float(_mean(below).y).is_greater(0.0)
	assert_float(_mean(onward).y).is_greater(0.0)
	assert_float(_mean(onward).x).is_greater(0.0)
	assert_float(_mean(onward).x).is_greater(_mean(below).x)


# --- The world-up 3D view ---------------------------------------------------

func test_in_the_world_up_view_deeper_is_always_straight_down_the_screen() -> void:
	for bearing in BEARINGS:
		var here := ScanDisplay.world_up_place(Vector3(30.0, -40.0, 70.0), bearing)
		var deeper := ScanDisplay.world_up_place(Vector3(30.0, -140.0, 70.0), bearing)

		assert_float(deeper.y).is_greater(here.y)
		assert_float(deeper.x).is_equal_approx(here.x, 0.001)


func test_the_world_up_view_turns_with_the_compass_heading_and_shows_ahead_to_the_right() -> void:
	var north := Vector3.FORWARD * 100.0

	var heading_north := ScanDisplay.world_up_place(north, 0.0)
	var heading_east := ScanDisplay.world_up_place(north, 90.0)

	assert_float(heading_north.distance_to(heading_east)).is_greater(1.0)
	for bearing in BEARINGS:
		# Ahead along the compass heading: to the right, as on the section.
		assert_float(ScanDisplay.world_up_place(_heading(bearing, 0.0) * 100.0, bearing).x).is_greater(0.0)


func test_in_the_world_up_view_a_dive_s_returns_lie_below_the_vessel() -> void:
	for sim: DiveSimulation in [_diving(), _mid_turn()]:
		var places: Array[Vector2] = []
		for point in _pulse(sim):
			places.append(ScanDisplay.world_up_place(point.position - sim.head_position(),
					sim.heading_degrees()))

		assert_float(_mean(places).y).is_greater(0.0)


# --- All three --------------------------------------------------------------

func test_every_candidate_view_has_a_name_of_its_own_for_the_screen() -> void:
	var sim := DiveSimulation.new(MediumLayout.first_dive())
	var names := {}

	for view in sim.scan_views():
		var name := ScanDisplay.title(view)
		assert_str(name).is_not_empty()
		names[name] = true

	assert_int(names.size()).is_equal(sim.scan_views().size())


func test_the_display_names_the_candidate_the_simulation_holds() -> void:
	var sim := _diving()
	var display: ScanDisplay = auto_free(ScanDisplay.new())
	display.sim = sim
	add_child(display)
	var first := display.caption()

	sim.debug_next_scan_view()

	assert_str(first).contains(ScanDisplay.title(sim.scan_views()[0]))
	assert_str(display.caption()).contains(ScanDisplay.title(sim.scan_view()))
	assert_str(display.caption()).is_not_equal(first)


## The display's own source, for the checks that read it.
static func _display_source() -> String:
	return (load("res://view/scan_display.gd") as GDScript).source_code


func test_the_display_reads_the_scan_and_never_the_layout_or_a_clock() -> void:
	# Every view is drawn from the simulation's queries alone, and nothing in
	# it runs on its own time, so a view changes only as the vessel does.
	var source: String = _display_source()
	for word in ["MediumLayout", "_layout", "medium_at", "boundary_depths", "Time.", "get_ticks", "randf", "randi"]:
		assert_bool(source.contains(word)) \
				.override_failure_message("scan_display.gd names %s" % word) \
				.is_false()


# --- The Beam's width and the scope's range ---------------------------------

## The size of Navigation's scan display in the game: its picture on the
## pair's right panel (#197).
static func _game_display_px() -> Vector2i:
	return NavigationDetail.picture_px()


## Sets a display up as Navigation's pair shows it (#197): unframed, in the
## pair's type, `px` of its own.
static func _as_on_the_pair(display: ScanDisplay, px: Vector2i) -> void:
	display.framed = false
	display.font_size = StationTheme.PANEL_FONT_TINY
	display.font = StationTheme.font()
	display.set_pixels(px)


## A quiet vessel straight down with a Boundary this many metres below the
## Head, three clean pulses sent, and a display of the game's own size
## reading it.
func _boundary_below(metres: float) -> Array:
	var start := DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock(1.0))).depth()
	var sim := DiveSimulation.new(MediumLayout.layered([[0.0, DiveTestKit.rock(1.0)],
			[start + metres, DiveTestKit.basalt(4.0, 1.0, 0.02)]]))
	DiveTestKit.quiet_scan(sim)
	var display: ScanDisplay = auto_free(ScanDisplay.new())
	display.size = _game_display_px()
	display.sim = sim
	add_child(display)
	display._process(0.0)
	return [sim, display]


func test_the_display_names_the_beam_s_width_in_every_view() -> void:
	var sim := _diving()
	var display: ScanDisplay = auto_free(ScanDisplay.new())
	display.sim = sim
	add_child(display)

	for view in sim.scan_views():
		var shown := {}
		for width in DiveSimulation.BEAM_WIDTHS:
			sim.set_beam_width(width)
			assert_str(display.beam_label().to_lower()).contains(String(width))
			shown[display.beam_label()] = true
		assert_int(shown.size()).is_equal(DiveSimulation.BEAM_WIDTHS.size())
		sim.debug_next_scan_view()


func test_while_the_beam_pulses_by_itself_the_display_counts_down_to_its_next_pulse() -> void:
	# #171: the deed "Switch on the Beam's own pulsing" waits for, seen coming.
	var sim := DiveSimulation.new(_banded())
	sim.set_power(1.0)
	var display: ScanDisplay = auto_free(ScanDisplay.new())
	display.sim = sim
	add_child(display)
	assert_str(display.beam_label()).not_contains("PULSE IN")

	sim.set_beam_pulsing(true)
	var first := display.beam_label()
	assert_str(first).contains("PULSE IN %d m" % ceili(sim.beam_next_pulse_in()))
	var before := sim.pulses_sent()
	var half := sim.beam_next_pulse_in() / 2.0
	while sim.pulses_sent() == before and sim.beam_next_pulse_in() > half:
		sim.advance(0.1)
	assert_int(sim.pulses_sent()).is_equal(before)
	assert_str(display.beam_label()).contains("PULSE IN %d m" % ceili(sim.beam_next_pulse_in()))
	assert_str(display.beam_label()).is_not_equal(first)

	# At the game's size it fits the strip whole, aimed and narrow too.
	display.size = _game_display_px()
	sim.set_beam_width(DiveSimulation.BEAM_NARROW)
	sim.set_beam_aim(-45.0, -30.0)
	assert_str(display.tool_labels()[1][0]).contains("PULSE IN")

	sim.set_beam_pulsing(false)
	assert_str(display.beam_label()).not_contains("PULSE IN")


func test_navigation_s_beam_line_counts_down_to_the_next_pulse_as_the_strip_does() -> void:
	# #201, the developer's ruling: the status line shows the strip's countdown.
	var sim := DiveSimulation.new(_banded())
	sim.set_power(1.0)
	assert_str(NavigationStation._beam_line(sim)).not_contains("next pulse")

	sim.set_beam_pulsing(true)
	var first := NavigationStation._beam_line(sim)
	assert_str(first).contains("next pulse in %d m" % ceili(sim.beam_next_pulse_in()))
	var before := sim.pulses_sent()
	var half := sim.beam_next_pulse_in() / 2.0
	while sim.pulses_sent() == before and sim.beam_next_pulse_in() > half:
		sim.advance(0.1)
	assert_str(NavigationStation._beam_line(sim)).contains("next pulse in %d m" % ceili(sim.beam_next_pulse_in()))
	assert_str(NavigationStation._beam_line(sim)).is_not_equal(first)


func test_navigation_s_listening_line_shows_the_transducer_heating_and_cooling() -> void:
	# #192: Navigation's screen shows the transducer heat.
	var sim := DiveSimulation.new(_banded())
	sim.set_quiet_ship(true)
	var cool := NavigationStation._listening_line(sim)
	assert_str(cool[0]).contains("transducer 0%")
	assert_that(cool[1]).is_equal(StationTheme.NOW)

	var tries := 0
	while sim.transducer_heat() <= sim.transducer_mark() and tries < 100:
		sim.pulse()
		sim.advance(0.05)
		tries += 1
	var hot := NavigationStation._listening_line(sim)
	assert_str(hot[0]).contains("transducer %d%%" % roundi(sim.transducer_heat() * 100.0))
	assert_that(hot[1]).is_equal(StationTheme.CAUTION)

	tries = 0
	while not sim.transducer_locked() and tries < 200:
		sim.pulse()
		sim.advance(0.05)
		tries += 1
	assert_bool(sim.transducer_locked()).is_true()
	assert_str(NavigationStation._listening_line(sim)[0]).contains("TRANSDUCER HOT: COOLING")


func test_the_display_names_the_sweep_s_range_and_how_far_a_running_one_has_got() -> void:
	var sim := DiveSimulation.new(_banded())
	var display: ScanDisplay = auto_free(ScanDisplay.new())
	display.sim = sim
	add_child(display)
	var shown := {}
	for metres in DiveSimulation.SWEEP_RANGES:
		sim.set_sweep_range(metres)
		assert_str(display.sweep_label()).contains("%d m" % roundi(metres))
		shown[display.sweep_label()] = true
	assert_int(shown.size()).is_equal(DiveSimulation.SWEEP_RANGES.size())

	sim.start_sweep()
	DiveTestKit.run(sim, sim.sweep_duration() * 0.2, 0.5)
	var early := display.sweep_label()
	DiveTestKit.run(sim, sim.sweep_duration() * 0.4, 0.5)

	assert_str(early).contains("%")
	assert_str(display.sweep_label()).is_not_equal(early)
	assert_str(display.sweep_label()).contains("%d%%" % floori(sim.sweep_progress() * 100.0))


func test_the_scope_steps_in_for_a_nearer_boundary_and_out_with_none_ahead() -> void:
	var ranges := {}
	var last := 0.0
	for ahead in range(5, 250, 5):
		var shown := ScanDisplay.scope_range(ahead).x
		# A Boundary further ahead never shows on a shorter range, and the one
		# it was chosen for is in view.
		assert_float(shown).is_greater_equal(last)
		assert_float(shown).is_greater(ahead)
		last = shown
		ranges[shown] = true

	# It steps: more than two ranges between a near Boundary and a far one.
	assert_int(ranges.size()).is_greater(2)
	assert_float(ScanDisplay.scope_range(INF).x).is_greater_equal(last)
	assert_float(ScanDisplay.scope_range(30.0).x).is_less(ScanDisplay.scope_range(INF).x)


func test_a_boundary_30_m_ahead_is_drawn_clear_of_the_vessel_s_marker() -> void:
	var staged := _boundary_below(30.0)
	var display: ScanDisplay = staged[1]
	var pane := display.single_pane()

	var shown := 30.0 * ScanDisplay.scope_scale(pane, display.scope_shown().x)
	var at_the_furthest := 30.0 * ScanDisplay.scope_scale(pane, ScanDisplay.scope_range(INF).x)

	assert_float(display.scope_shown().x).is_less(ScanDisplay.scope_range(INF).x)
	assert_float(shown).is_greater(at_the_furthest)
	assert_float(shown).is_greater(4.0 * ScanDisplay.VESSEL_PX)


func test_the_scope_s_range_changes_only_on_a_pulse() -> void:
	# A Boundary well ahead, then the vessel closes on it with no pulse: the
	# range holds until the next pulse, which steps it in.
	var staged := _boundary_below(150.0)
	var sim: DiveSimulation = staged[0]
	var display: ScanDisplay = staged[1]
	var before := display.scope_shown()
	sim.set_autopilot(DiveSimulation.STATION_THERMAL, true)
	sim.set_power(1.0)
	var start := sim.depth()
	while sim.depth() < start + 120.0:
		sim.advance(0.5)
		display._process(0.0)
		assert_vector(display.scope_shown()).is_equal(before)

	DiveTestKit.quiet_scan(sim)
	display._process(0.0)

	assert_float(display.scope_shown().x).is_less(before.x)


# --- The rock's density (#175) -------------------------------------------------

## Each pane's density colours as the display has them now: [pane index,
## the pane's rectangle, its areas (ScanDisplay._density_areas())].
func _density_panes(display: ScanDisplay) -> Array:
	display._lay_out_panes()
	var found := []
	for index in display._panes.size():
		var pane: Control = display._panes[index]
		if not pane.visible:
			continue
		var frame: Dictionary = display._frame(index, pane.size)
		found.append([index, Rect2(pane.position, pane.size), display._density_areas(frame.place, pane.size)])
	return found


## The middle of a polygon, the mean of its corners.
static func _middle(polygon: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for corner in polygon:
		sum += corner
	return sum / maxf(polygon.size(), 1.0)


func test_the_rock_either_side_of_a_boundary_is_coloured_denser_where_it_is_denser_in_every_view() -> void:
	var staged := _boundary_below(30.0)
	var sim: DiveSimulation = staged[0]
	var display: ScanDisplay = staged[1]
	for view in sim.scan_views():
		var coloured := 0
		for pane: Array in _density_panes(display):
			for rock: Dictionary in pane[2]:
				coloured += 1
				# Under the Boundary is the harder, tighter rock: deeper areas
				# read denser than the shallower above them.
				if rock.depth > -sim.head_position().y + 30.0:
					assert_int(DensityPalette.chip(rock.density)) \
							.is_greater(DensityPalette.chip(sim.density_at(sim.head_position()).x))
		assert_int(coloured).override_failure_message("%s colours no rock" % view).is_greater(0)
		sim.debug_next_scan_view()
		display._process(0.0)


func test_the_point_cloud_and_the_ground_report_colour_by_one_palette() -> void:
	# Denser reads as another chip, and each chip is the palette's one colour.
	assert_int(DensityPalette.chip(2.7)).is_greater(DensityPalette.chip(1.8))
	assert_int(DensityPalette.chip(NAN)).is_equal(-1)
	var seen := {}
	for i in DensityPalette.chips():
		seen[StationTheme.DENSITY_COLOURS[i]] = true
	assert_int(seen.size()).is_equal(DensityPalette.chips())
	for colour: Color in StationTheme.DENSITY_COLOURS:
		for meaning in StationTheme.MEANINGS:
			assert_bool(colour.is_equal_approx(StationTheme.colour(meaning))).is_false()
	# Both of Navigation's displays take their colours of the rock from it alone.
	for file in ["res://view/scan_display.gd"]:
		var source := (load(file) as GDScript).source_code
		assert_bool(source.contains("DensityPalette.colour(")) \
				.override_failure_message("%s does not colour by the density palette" % file).is_true()
		assert_bool(source.contains("DENSITY_COLOURS")) \
				.override_failure_message("%s reads the palette's colours past it" % file).is_false()


func test_the_centre_dot_on_a_colour_lists_the_rocks_it_could_be_likeliest_first() -> void:
	var staged := _boundary_below(30.0)
	var sim: DiveSimulation = staged[0]
	var display: ScanDisplay = staged[1]
	var pane: Array = _density_panes(display)[0]
	var rock: Dictionary = pane[2][0]
	var at: Vector2 = (pane[1] as Rect2).position + _middle(rock.polygon)
	display.hover(at)

	var lines := display.hover_lines()
	var under := display.rock_under(at)
	assert_bool(under.is_empty()).is_false()
	var candidates: Array = sim.candidate_rocks(under.density, under.spread, under.depth)
	assert_int(lines.size()).is_equal(candidates.size() + 1)
	assert_str(lines[0]).contains(DensityPalette.UNIT)
	assert_str(lines[1]).starts_with(String(candidates[0].name).to_upper())
	# The card is laid out with the display's words, whole on the display.
	var texts := []
	for word: Array in display.label_boxes().labels:
		texts.append(word[0])
		if word[0] in lines:
			assert_bool(Rect2(Vector2.ZERO, Vector2(display.size)).encloses(word[1])).is_true()
	for line in lines:
		assert_array(texts).contains([line])

	# Off the colours, nothing is listed.
	display.hover(Vector2.INF)
	assert_array(display.hover_lines()).is_empty()


func test_navigation_gives_the_density_beyond_the_boundary_ahead_not_words_of_harder_or_softer() -> void:
	var staged := _boundary_below(30.0)
	var sim: DiveSimulation = staged[0]
	var line := ScanDisplay.rock_label(sim)
	assert_str(line).contains(DensityPalette.UNIT)
	assert_str(line).contains("%.2f" % sim.density_ahead().x)
	assert_str(line).contains("%d%%" % roundi(sim.density_ahead().z * 100.0))
	for word in ["HARDER", "SOFTER", "DENSER", "POROUS"]:
		assert_str(line).not_contains(word)

	var unscanned := DiveSimulation.new(MediumLayout.first_dive())
	assert_str(ScanDisplay.rock_label(unscanned)).not_contains(DensityPalette.UNIT)
	# The bands of strokes and dots and their words are gone from the display.
	var source: String = _display_source()
	for word in ["HARDER", "SOFTER", "rock_hatched", "rock_marks"]:
		assert_bool(source.contains(word)).override_failure_message("scan_display.gd names %s" % word).is_false()


func test_a_rock_is_named_only_as_surface_control_s_expectation_until_the_column_shows_it() -> void:
	var guess := {name = &"granite", depth = 604.0, confirmed = false}
	var shown := {name = &"granite", depth = 604.0, confirmed = true}

	assert_str(ScanDisplay.expected_label(guess)).contains("GRANITE")
	assert_str(ScanDisplay.expected_label(guess)).contains("EXPECTED")
	assert_str(ScanDisplay.expected_label(shown)).contains("GRANITE")
	assert_str(ScanDisplay.expected_label(shown)).not_contains("EXPECTED")
	# Shortened for a narrow pane, still marked as a guess.
	assert_str(ScanDisplay.expected_label(guess, true)).contains("?")
	assert_str(ScanDisplay.expected_label(shown, true)).not_contains("?")
	# The display has no other way to a rock's name: not the Medium the Head
	# is in, not the Column, not the Bore Station's record.
	var source: String = _display_source()
	for word in ["medium()", "column_at", "survey()", "composition"]:
		assert_bool(source.contains(word)) \
				.override_failure_message("scan_display.gd names %s" % word) \
				.is_false()


func test_the_scope_s_range_follows_the_boundary_ahead_of_the_vessel_however_the_beam_is_aimed() -> void:
	# The Boundary 30 m dead ahead steps the scope in; the Beam then aimed
	# square across and pulsed there finds no Boundary along its aim, and the
	# scope keeps to the one ahead of the vessel.
	var staged := _boundary_below(30.0)
	var sim: DiveSimulation = staged[0]
	var display: ScanDisplay = staged[1]
	var before := display.scope_shown()
	assert_float(before.x).is_less(ScanDisplay.scope_range(INF).x)

	sim.set_beam_aim(90.0, 0.0)
	DiveTestKit.quiet_scan(sim)
	display._process(0.0)

	assert_vector(display.scope_shown()).is_equal(before)


## The area an outline on the screen covers, square pixels.
func _area(outline: PackedVector2Array) -> float:
	var twice := 0.0
	for i in outline.size():
		twice += outline[i].cross(outline[(i + 1) % outline.size()])
	return absf(twice) * 0.5


func test_a_target_s_region_is_drawn_in_every_view_round_its_middle_and_smaller_as_it_narrows() -> void:
	var head := Vector3(0.0, -400.0, 0.0)
	var wide := TargetRegion.new(&"A", head + Vector3(20.0, -60.0, 10.0), Vector3(20.0, 30.0, 20.0))
	var narrow := TargetRegion.new(&"A", wide.centre, Vector3(6.0, 5.0, 6.0))
	var down := _heading(0.0, 90.0)
	var views: Array[Callable] = [
		func(offset: Vector3) -> Vector2: return ScanDisplay.scope_place(offset, down, 0.0),
		func(offset: Vector3) -> Vector2: return ScanDisplay.plan_place(offset),
		func(offset: Vector3) -> Vector2: return ScanDisplay.section_place(offset, 0.0),
		func(offset: Vector3) -> Vector2: return ScanDisplay.world_up_place(offset, 0.0),
	]
	for place in views:
		var outline := ScanDisplay.region_outline(wide, head, place, 1.0)
		assert_int(outline.size()).is_greater(2)
		assert_bool(Geometry2D.is_point_in_polygon(place.call(wide.centre - head), outline)).is_true()
		assert_float(_area(ScanDisplay.region_outline(narrow, head, place, 1.0))).is_less(_area(outline))
		# Its inner shares lie inside its rim, so the fill builds toward the middle.
		assert_float(_area(ScanDisplay.region_outline(wide, head, place, 0.5))).is_less(_area(outline))


# --- The words on the display (#151) ----------------------------------------

## The crowded states the words must keep clear in, each a simulation: a
## dive with its pulses in; mid-turn; the narrow Beam aimed with a Sweep
## running; the First dive above the granite surface control expects; and
## the same with the Boundary there heard; and the Prospecting drill's target,
## before and after a pulse.
func _crowded() -> Array[DiveSimulation]:
	var diving := _diving()
	_pulse(diving)
	_pulse(diving)
	var turning := _mid_turn()
	_pulse(turning)
	var aimed := _diving()
	aimed.set_beam_width(&"narrow")
	aimed.set_beam_aim(45.0, 30.0)
	aimed.set_beam_pulsing(true)  # The Beam's longest label: its next pulse too.
	_pulse(aimed)
	aimed.set_sweep_range(DiveSimulation.SWEEP_RANGES[0])
	aimed.start_sweep()
	DiveTestKit.run(aimed, aimed.sweep_duration() * 0.4, 0.5)
	assert_bool(aimed.sweep_running()).is_true()
	var expecting := Scenario.first_dive().start()
	expecting.start_below(400.0)
	# The play test's own state (#173, finding 11): surface control's rock
	# names over a scan that has heard the Boundary they lie under.
	var expecting_heard := Scenario.first_dive().start()
	expecting_heard.start_below(400.0)
	DiveTestKit.quiet_scan(expecting_heard)
	var target := Scenario.prospecting_drill().start()
	target.read_orders()
	var prospected := Scenario.prospecting_drill().start()
	prospected.read_orders()
	_pulse(prospected)
	return [diving, turning, aimed, expecting, expecting_heard, target, prospected]


## Every word laid out on a display this big reading `sim`, in each view:
## [view, ScanDisplay.label_boxes()] for each.
func _laid_out_in_every_view(sim: DiveSimulation, px: Vector2i) -> Array:
	var display: ScanDisplay = auto_free(ScanDisplay.new())
	_as_on_the_pair(display, px)
	display.sim = sim
	add_child(display)
	var laid := []
	for view in sim.scan_views():
		while sim.scan_view() != view:
			sim.debug_next_scan_view()
		display._process(0.0)
		laid.append([view, display.label_boxes()])
	while sim.scan_view() != sim.scan_views()[0]:
		sim.debug_next_scan_view()
	remove_child(display)
	return laid


func test_no_word_on_the_scan_display_overlaps_another_a_marker_or_the_scan_in_any_view() -> void:
	# At the game's own size and in a narrow pane, every label lies wholly on
	# the display, clear of every other label (the scales' numbers and the
	# titles among them) and of the vessel's and the aim's marks; the tools'
	# labels lie off every pane, so never over the scan; and each view keeps
	# its titles, the caption and both tools' labels.
	var game: Vector2i = _game_display_px()
	var titles := {
		DiveSimulation.SCAN_VIEW_FORWARD_SCOPE: ["AHEAD  m"],
		DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION: ["PLAN  N UP", "SECTION  ALONG THE COURSE"],
		DiveSimulation.SCAN_VIEW_WORLD_UP: ["N"],
	}
	for sim in _crowded():
		for px: Vector2i in [game, Vector2i(int(game.x * 0.6), game.y)]:
			for shown: Array in _laid_out_in_every_view(sim, px):
				var laid: Dictionary = shown[1]
				var words: Array = laid.labels
				var texts := words.map(func(word: Array) -> String: return word[0])
				var where := "%s at %s" % [shown[0], px]
				# The pair's display has no tools' strip: its strips say what the tools do.
				assert_int(laid.tools.size()).override_failure_message("tools' labels in %s" % where).is_equal(0)
				assert_array(texts).override_failure_message("titles in %s: %s" % [where, texts]) \
						.contains(titles[shown[0]])
				# The scope never loses its range: a ring's number stays.
				if shown[0] == DiveSimulation.SCAN_VIEW_FORWARD_SCOPE:
					assert_bool(texts.any(func(text: String) -> bool: return text.is_valid_int())) \
							.override_failure_message("no range on the scope in %s: %s" % [where, texts]).is_true()
				for i in words.size():
					var box: Rect2 = words[i][1]
					assert_bool(Rect2(Vector2.ZERO, Vector2(px)).encloses(box)) \
							.override_failure_message("%s off the display in %s" % [words[i][0], where]).is_true()
					for j in range(i + 1, words.size()):
						assert_bool(box.intersects(words[j][1])) \
								.override_failure_message("%s overlaps %s in %s" % [words[i][0], words[j][0], where]) \
								.is_false()
					for marker: Rect2 in laid.markers:
						assert_bool(box.intersects(marker)) \
								.override_failure_message("%s over a marker in %s" % [words[i][0], where]).is_false()
				for tool: Rect2 in laid.tools:
					for pane: Rect2 in laid.panes:
						assert_bool(tool.intersects(pane)) \
								.override_failure_message("a tool's label over the scan in %s" % where).is_false()


func test_the_density_key_lies_on_the_plan_alone_clear_of_every_word() -> void:
	# #197: the moving map is gone, the plan zoomed out is the map, so the
	# density palette's key moved to the plan's top right.
	var game: Vector2i = _game_display_px()
	for sim in _crowded():
		for shown: Array in _laid_out_in_every_view(sim, game):
			var laid: Dictionary = shown[1]
			var key: Rect2 = laid.key
			if shown[0] != DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION:
				assert_bool(key.has_area()).override_failure_message("a key in %s" % shown[0]).is_false()
				continue
			assert_bool(key.has_area()).is_true()
			var plan: Rect2 = laid.panes[0]
			assert_bool(plan.encloses(key)).is_true()
			assert_float(key.get_center().x).is_greater(plan.get_center().x)
			assert_float(key.get_center().y).is_less(plan.get_center().y)
			for word: Array in laid.labels:
				assert_bool((word[1] as Rect2).intersects(key)) \
						.override_failure_message("%s over the density key" % word[0]).is_false()


func test_no_word_lies_over_the_scan_s_own_marks_but_a_title_or_the_scope_s_range() -> void:
	# #173 (finding 11): "SANDSTONE EXPECTED" lay over the forward scope's
	# returns. A word goes over the points or a Boundary only when it must
	# show and nowhere else is clear: a pane's title, or one ring's range.
	var game: Vector2i = _game_display_px()
	var titles := ["AHEAD  m", "PLAN  N UP", "SECTION  ALONG THE COURSE", "N"]
	# The plan's and the section's own words must show too (#197): the span, the
	# exaggeration, the true pitch on the path, a pending Course.
	var must := func(text: String) -> bool:
		return text.ends_with(" across") or text.begins_with("V.E.") or text.ends_with(" true") \
				or text.begins_with("PENDING")
	for sim in _crowded():
		for px: Vector2i in [game, Vector2i(int(game.x * 0.6), game.y)]:
			for shown: Array in _laid_out_in_every_view(sim, px):
				var over: PackedStringArray = shown[1].over_scan
				var covering := []
				for word: Array in shown[1].labels:
					if over.has(word[0]):
						continue
					for mark: Vector2 in shown[1].scan:
						if (word[1] as Rect2).has_point(mark):
							covering.append(word[0])
							break
				assert_array(covering).override_failure_message("over the scan in %s at %s: %s" % [shown[0], px, covering]) \
						.is_empty()
				var ranges := 0
				for text in over:
					assert_bool(titles.has(text) or text.is_valid_int() or must.call(text)) \
							.override_failure_message("%s over the scan in %s at %s" % [text, shown[0], px]).is_true()
					if text.is_valid_int():
						ranges += 1
				assert_int(ranges).is_less_equal(1)


func test_the_scan_s_words_keep_off_its_marks_and_only_a_must_goes_over_them() -> void:
	var labels := ScanLabels.new(Rect2(0, 0, 200, 100), 14)
	var mark := Vector2(20.0, 20.0)
	labels.avoid(PackedVector2Array([mark]), 3.0)
	var over := labels.box_at(Vector2(10.0, 25.0), "ROCK")
	assert_bool(over.has_point(mark)).is_true()
	assert_bool(labels.over_data(over)).is_true()
	# Over the mark is passed by for the next clear place.
	assert_bool(labels.place("ROCK", [Vector2(10.0, 25.0), Vector2(10.0, 80.0)], Color.WHITE)).is_true()
	assert_bool(labels.boxes()[0].has_point(mark)).is_false()
	# With nowhere else, a lesser word is left out, but one that must show goes over it.
	assert_bool(labels.place("LESSER", [Vector2(10.0, 25.0)], Color.WHITE)).is_false()
	assert_bool(labels.place("TITLE", [Vector2(10.0, 25.0)], Color.WHITE, 0, true)).is_true()
	assert_array(labels.over_scan()).is_equal([false, true])


## Places from the Head on a world-up pane this big, as the display lays it.
func _world_up(area: Vector2, bearing: float) -> Callable:
	var vessel := area * ScanDisplay.WORLD_VESSEL_AT
	var span: float = ScanDisplay.ZOOM_STEPS_M[1]
	var scale := minf(area.x / span, area.y * (1.0 - ScanDisplay.WORLD_VESSEL_AT.y) / (span * ScanDisplay.WORLD_BELOW_SHARE))
	return func(offset: Vector3) -> Vector2: return vessel + ScanDisplay.world_up_place(offset, bearing) * scale


func test_on_world_up_the_surface_ring_is_drawn_whole_or_not_at_all() -> void:
	# #201: the ring was cut by the pane's top edge as the Head went deeper.
	var area := Vector2(300.0, 130.0)
	var whole := Rect2(Vector2.ZERO, area)
	var shown := 0
	var hidden := 0
	for bearing in BEARINGS:
		var place := _world_up(area, bearing)
		for depth: float in [0.0, 20.0, 60.0, 120.0, 250.0, 600.0]:
			var ring := ScanDisplay.surface_ring(place, Vector3(0.0, -depth, 0.0), area)
			for at in ring:
				assert_bool(whole.grow(0.01).has_point(at)) \
						.override_failure_message("the ring is cut at %s m, bearing %s" % [depth, bearing]).is_true()
			if ring.is_empty():
				hidden += 1
			else:
				shown += 1
		# Shallow it shows; deep it does not.
		assert_bool(ScanDisplay.surface_ring(place, Vector3.ZERO, area).is_empty()).is_false()
		assert_bool(ScanDisplay.surface_ring(place, Vector3(0.0, -600.0, 0.0), area).is_empty()).is_true()
	assert_int(shown).is_greater(0)
	assert_int(hidden).is_greater(0)


func test_on_world_up_mid_turn_north_keeps_off_the_point_cloud() -> void:
	# #201, the looker's tile "world-up 3D, mid-turn" (navigation.txt): N sat
	# on the cloud, though only a title may, and only where nowhere is clear.
	var habitat := DiveTestKit.staged_shot(self, ["--look", "Navigation", "--time", "85", "--out", "unused.png",
			"--do", "0 debug_next_scan_view", "--do", "0 debug_next_scan_view", "--do", "0 set_power 1",
			"--do", "0 set_steering_effort 1", "--do", "0 set_autopilot thermal true", "--do", "60 set_course 90 0",
			"--do", "75 pulse", "--do", "80 pulse", "--do", "84 pulse"])
	var displays := habitat.find_children("*", "ScanDisplay", true, false)
	assert_int(displays.size()).is_equal(1)
	var display: ScanDisplay = displays[0]
	# The debug key's candidate turns the pair's 3D view on (#197).
	assert_str(String(display.view())).is_equal(String(DiveSimulation.SCAN_VIEW_WORLD_UP))
	display._process(0.0)
	var laid := display.label_boxes()
	assert_int(laid.scan.size()).is_greater(0)

	var texts: Array = laid.labels.map(func(word: Array) -> String: return word[0])
	assert_array(texts).contains(["N"])
	assert_array(Array(laid.over_scan)).not_contains(["N"])
