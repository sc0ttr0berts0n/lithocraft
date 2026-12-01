# Navigation as one scope (#246, design 41's pick): one 16:9 panel round the
# plan and the section (or the 3D view in the section's place), its controls
# docked round them; the Beam set and fired on the scope, its cone dragged;
# ARC and ROSE; the zoom's steps; NEXT BOUNDARY and the expected crossing;
# the Course's dials, COURSE TO TARGET and EXEC under the Drive's autopilot;
# a Glide plot that never pends. Driven as the crew drives it, by keys and
# clicks in a staged Habitat; the geometry tested directly. Assert
# relationships, never tuned constants (ADR 0001).
extends GdUnitTestSuite


## A Habitat seated at Navigation in `scenario` (the First dive when null),
## stepped long enough for its panel to fold out, and laid out.
func _seated(scenario: Scenario = null) -> Node3D:
	var habitat := DiveTestKit.staged_habitat(self, scenario)
	habitat.seat_at(DiveSimulation.STATION_NAVIGATION)
	for i in 180:
		habitat._physics_process(1.0 / 60.0)
	await DiveTestKit.laid_out(self)
	_step(habitat)
	return habitat


func _station(habitat: Node3D) -> GimballedStation:
	return DiveTestKit.station(habitat, "Navigation")


func _view(habitat: Node3D) -> NavigationStation:
	for view in habitat._views:
		if view is NavigationStation:
			return view
	return null


## Steps the room once and brings the screen and the point cloud up to the
## simulation.
func _step(habitat: Node3D) -> void:
	habitat._physics_process(1.0 / 60.0)
	_view(habitat).screen().refresh()
	_view(habitat).scan_view._process(0.0)


## Looks onto Navigation's control named `reading` and clicks.
func _click(habitat: Node3D, reading: StringName) -> bool:
	var station := _station(habitat)
	var index := _reading(station, reading)
	assert_int(index).override_failure_message("Navigation has no %s" % reading).is_greater_equal(0)
	habitat.look_onto(station.reading_point(index))
	return habitat.press_under_dot()


func _reading(station: GimballedStation, reading: StringName) -> int:
	for i in station.face().readings.size():
		if station.instrument(i) == reading:
			return i
	return -1


## Presses the key of `action` at Navigation (`index` which of its keys).
func _press(habitat: Node3D, action: StringName, index := 0) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KeyMap.binding(action).keys[index]
	key.pressed = true
	habitat._unhandled_input(key)


## A wheel's notch at Navigation, as the Habitat gets it.
func _wheel(habitat: Node3D, button: MouseButton) -> void:
	var notch := InputEventMouseButton.new()
	notch.button_index = button
	notch.pressed = true
	habitat._unhandled_input(notch)


func _words(habitat: Node3D) -> String:
	return "\n".join(_view(habitat).screen().texts())


## Puts the centre dot on the scope's pane `pane` (0 the plan, 1 the
## section) over the place `offset` metres from the Head.
func _dot_over(view: NavigationStation, pane: int, offset: Vector3) -> void:
	var at := view.scan_view.pane_place(pane, offset)
	view.dot_on(NavigationScreen.PICTURES[pane], at / view.scan_view.pane_rects()[pane].size)


# --- One wide panel ---------------------------------------------------------------

func test_navigation_is_one_wide_panel_as_wide_as_a_pair_with_no_right_panel_or_key_list() -> void:
	var habitat := await _seated()
	var station := _station(habitat)

	assert_object(station.right_panel()).is_null()
	assert_object(station.key_list()).is_null()
	var panels := station.panels()
	assert_int(panels.size()).is_equal(1)
	assert_float(panels[0].size.x / panels[0].size.y).is_equal_approx(16.0 / 9.0, 0.01)
	assert_float(panels[0].size.x).is_equal_approx(GimballedStation.pair_bounds().size.x, 0.001)
	# The other Stations keep their pairs.
	assert_object(DiveTestKit.station(habitat, "Drive").right_panel()).is_not_null()
	# No tabs: prospecting is on the same scope.
	assert_str(_words(habitat)).not_contains("SCOPE")
	for button in _view(habitat).screen().buttons():
		assert_str(button.command.get(&"action", &"")).is_not_equal(&"navigation_strip")


func test_the_plan_lies_beside_the_section_and_the_3d_view_takes_the_section_s_place() -> void:
	var habitat := await _seated()
	var view := _view(habitat)
	var panes := view.scan_view.pane_rects()

	assert_bool(panes[0].has_area()).is_true()
	assert_bool(panes[1].has_area()).is_true()
	assert_float(panes[0].end.x).is_less_equal(panes[1].position.x)
	assert_float(panes[0].size.y).is_greater(panes[1].size.y)

	_press(habitat, &"scope_3d")
	_step(habitat)
	assert_str(view.scan_view.pane_view(0)).is_equal(DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION)
	assert_str(view.scan_view.pane_view(1)).is_equal(DiveSimulation.SCAN_VIEW_WORLD_UP)


func test_every_navigation_key_is_on_a_control_but_those_kept_for_the_keyboard() -> void:
	var habitat := await _seated()
	var view := _view(habitat)
	var shown := {}
	for button: PanelButton in view.screen().buttons():
		if button.is_visible_in_tree() and not button.key_text().is_empty():
			shown[button.key_text()] = true
	# Kept for keyboard players beside dragging the cone (#246), the Sweep's
	# range, and the autopilot, which the header shows.
	var keyboard: Array[StringName] = [&"beam_aim_across", &"beam_aim_up", &"sweep_range", &"autopilot_navigation"]
	for binding in KeyMap.bindings_at(DiveSimulation.STATION_NAVIGATION):
		if binding.action in keyboard:
			continue
		for i in binding.keys.size():
			if binding.keys[i] < 0:
				continue  # The wheel turns the dials themselves.
			var key := KeyMap.label(binding.action, i) if binding.keys.size() > 1 else KeyMap.label(binding.action)
			assert_bool(shown.has(key)).override_failure_message("%s is on no control" % key).is_true()


# --- The zoom, ARC and ROSE ------------------------------------------------------------

func test_the_zoom_steps_out_and_in_and_stops_at_its_ends() -> void:
	var habitat := await _seated()
	var view := _view(habitat)
	var seen: Array[float] = [view.span_m]
	for i in ScanDisplay.ZOOM_STEPS_M.size() + 1:
		_press(habitat, &"scope_zoom")
		seen.append(view.span_m)
	for i in range(1, seen.size()):
		assert_float(seen[i]).is_greater_equal(seen[i - 1])
	assert_float(seen[-1]).is_equal(ScanDisplay.ZOOM_STEPS_M[-1])

	for i in ScanDisplay.ZOOM_STEPS_M.size() + 1:
		assert_bool(_click(habitat, &"scope_zoom_1")).is_true()
	assert_float(view.span_m).is_equal(ScanDisplay.ZOOM_STEPS_M[0])
	_step(habitat)
	assert_str(_words(habitat)).contains(ScanDisplay.span_words(view.span_m))
	assert_array(Array(ScanDisplay.ZOOM_STEPS_M)).contains([250.0])


func test_the_section_is_true_near_and_exaggerated_further_out() -> void:
	var display: ScanDisplay = auto_free(ScanDisplay.new())
	add_child(display)
	var stretches: Array[float] = []
	for step in ScanDisplay.ZOOM_STEPS_M:
		display.span_m = step
		stretches.append(display.exaggeration())

	assert_float(stretches[0]).is_equal(1.0)
	for i in range(1, stretches.size()):
		assert_float(stretches[i]).is_greater_equal(stretches[i - 1])
	assert_float(stretches[-1]).is_greater(stretches[0])


func test_in_arc_the_vessel_sits_back_opposite_its_heading_and_rose_centres_it() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	var plan := view.scan_view.pane_rects()[0]
	var ahead := view.scan_view.pane_place(0, sim.heading() * 10.0) - view.scan_view.pane_place(0, Vector3.ZERO)
	var vessel := view.scan_view.pane_place(0, Vector3.ZERO)

	assert_bool(view.arc).is_true()
	assert_float(vessel.distance_to(plan.size * 0.5)).is_greater(plan.size.x * 0.1)
	if ahead.length() > 0.01:
		assert_float((vessel - plan.size * 0.5).dot(ahead)).is_less(0.0)

	_press(habitat, &"scope_arc")
	_step(habitat)

	assert_bool(view.arc).is_false()
	assert_vector(view.scan_view.pane_place(0, Vector3.ZERO)).is_equal_approx(plan.size * 0.5, Vector2.ONE)
	assert_str(_words(habitat)).contains("ROSE")


func test_in_arc_the_section_s_path_runs_through_its_middle() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	sim.set_course(40.0, 30.0)
	var section := view.scan_view.pane_rects()[1]
	var vessel := view.scan_view.pane_place(1, Vector3.ZERO)
	var on := view.scan_view.pane_place(1, sim.course_direction() * view.span_m * 0.5)

	# Set back toward an edge, its path heading for the middle.
	assert_float(vessel.distance_to(section.size * 0.5)).is_greater(section.size.y * 0.2)
	var to_middle := section.size * 0.5 - vessel
	assert_float(rad_to_deg((on - vessel).angle_to(to_middle))).is_less(5.0)


func test_a_pending_course_turns_the_section_to_it() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	sim.set_course(0.0, 45.0)
	sim.set_autopilot(DiveSimulation.STATION_DRIVE, true)

	_press(habitat, &"plot_heading_step", 1)
	_press(habitat, &"plot_heading_step", 1)
	_step(habitat)

	assert_bool(sim.has_pending_course()).is_true()
	assert_float(view.scan_view.section_heading()).is_equal_approx(sim.pending_course_heading(), 0.01)
	assert_float(view.scan_view.section_heading()).is_not_equal(sim.course_heading())


# --- The Beam on the scope ------------------------------------------------------------

func test_b_cycles_the_beam_s_width_and_its_control_lights_the_current() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	var seen: Array[StringName] = [sim.beam_width()]
	var lit: Array[String] = [view.screen().width_lit()]
	for i in DiveSimulation.BEAM_WIDTHS.size():
		_press(habitat, &"beam_width")
		_step(habitat)
		seen.append(sim.beam_width())
		lit.append(view.screen().width_lit())

	assert_str(seen[-1]).is_equal(seen[0])
	assert_array(seen.slice(0, DiveSimulation.BEAM_WIDTHS.size())).contains_exactly_in_any_order(
			Array(DiveSimulation.BEAM_WIDTHS))
	for i in lit.size() - 1:
		assert_str(lit[i]).is_not_equal(lit[i + 1])
	assert_bool(_click(habitat, &"beam_width")).is_true()
	assert_str(sim.beam_width()).is_not_equal(seen[-1])


## How far, degrees, the Beam's axis as pane `pane` draws it lies from the
## way to `at` (the pane's pixels) from the vessel.
func _axis_off(view: NavigationStation, sim: DiveSimulation, pane: int, at: Vector2) -> float:
	var vessel := view.scan_view.pane_place(pane, Vector3.ZERO)
	var axis := view.scan_view.pane_place(pane, sim.beam_axis() * view.span_m * 0.25) - vessel
	return rad_to_deg(absf(axis.angle_to(at - vessel)))


func test_the_cone_dragged_on_the_plan_or_the_section_swings_the_beam_to_point_at_the_dot() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	var held := [true]
	view.pressing = func() -> bool: return held[0]
	sim.set_course(0.0, 20.0)
	for i in 120:
		habitat._physics_process(1.0 / 60.0)
	_step(habitat)
	assert_vector(sim.beam_aim()).is_equal(Vector2.ZERO)

	# The section always shows the cone side-on; the plan, unless it dives straight down.
	assert_dict(view.scan_view.beam_handles(1)).is_not_empty()
	for pane in 2:
		if view.scan_view.beam_handles(pane).is_empty():
			continue
		var rect := view.scan_view.pane_rects()[pane]
		var vessel := view.scan_view.pane_place(pane, Vector3.ZERO)
		var tip: Vector2 = view.scan_view.beam_handles(pane).tip
		# Grabbed by its disc, then dragged a quarter turn's third round the vessel.
		view.dot_on(NavigationScreen.PICTURES[pane], tip / rect.size)
		view._key_scope_click(pane)
		var to := vessel + (tip - vessel).rotated(deg_to_rad(30.0))
		assert_float(_axis_off(view, sim, pane, to)).is_greater(20.0)
		view.dot_on(NavigationScreen.PICTURES[pane], to / rect.size)

		assert_float(_axis_off(view, sim, pane, to)).is_less(3.0)
		held[0] = false
		view.dot_on(NavigationScreen.PICTURES[pane], Vector2(0.5, 0.5))
		held[0] = true
	assert_vector(sim.beam_aim()).is_not_equal(Vector2.ZERO)

	_press(habitat, &"beam_aim_ahead")
	assert_vector(sim.beam_aim()).is_equal(Vector2.ZERO)


func test_the_cone_is_widened_by_its_ring_or_the_wheel_over_it() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	view.pressing = func() -> bool: return true
	sim.set_course(0.0, 20.0)
	for i in 60:
		habitat._physics_process(1.0 / 60.0)
	sim.set_beam_width(DiveSimulation.BEAM_NARROW)
	_step(habitat)

	var handles := view.scan_view.beam_handles(1)
	assert_dict(handles).is_not_empty()
	view.dot_on(&"scope_section", handles.ring / view.scan_view.pane_rects()[1].size)
	view._key_scope_click(1)
	var widest := DiveSimulation.BEAM_WIDTHS[0]
	var wide_edge := (sim.beam_axis() * cos(deg_to_rad(Beam.half_angle_of(widest)))
			+ view.scan_view.cone_square(1) * sin(deg_to_rad(Beam.half_angle_of(widest)))) * view.span_m * 0.25
	_dot_over(view, 1, wide_edge)
	assert_str(sim.beam_width()).is_equal(widest)

	view.pressing = func() -> bool: return false
	_dot_over(view, 1, sim.beam_axis() * view.span_m * 0.2)
	_wheel(habitat, MOUSE_BUTTON_WHEEL_UP)
	assert_str(sim.beam_width()).is_not_equal(widest)


func test_a_click_on_a_target_s_diamond_picks_it() -> void:
	var habitat := await _seated(Scenario.prospecting_drill())
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	_step(habitat)
	var regions := sim.target_regions()
	assert_int(regions.size()).is_greater(0)
	var last := regions.size() - 1
	view.span_m = ScanDisplay.ZOOM_STEPS_M[-1]
	view.three_d = false
	view._pass_state()
	view.scan_view._process(0.0)
	view.target_index = 0 if last > 0 else 0

	_dot_over(view, 0, regions[last].centre - sim.head_position())
	view._key_scope_click(0)

	assert_int(view.target_index).is_equal(last)
	assert_str(view.scan_view.picked_target).is_equal(regions[last].label)


# --- What the top row reads ------------------------------------------------------------

func test_a_figure_with_nothing_to_say_reads_a_dash_and_one_found_reads_metres_and_time() -> void:
	assert_str(NavigationScreen.distance_words(INF, 1.6)).is_equal(NavigationScreen.NONE)
	assert_str(NavigationScreen.distance_words(38.0, 1.6)).contains("38 m").contains("0:24")
	assert_str(NavigationScreen.distance_words(38.0, 0.0)).is_equal("38 m")

	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	var screen := _view(habitat).screen()
	assert_str(screen.readout("NEXT BOUNDARY")).is_equal(
			NavigationScreen.distance_words(sim.boundary_ahead_m(), sim.speed()))
	assert_str(screen.readout("GLIDE ENDS")).is_equal(NavigationScreen.NONE)


func test_in_a_glide_glide_ends_reads_the_metres_and_time_to_its_end() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	sim.set_power(1.0)
	for i in 600:
		habitat._physics_process(1.0 / 60.0)
	sim.plot_glide(300.0)
	sim.start_glide()
	for i in 1200:
		if sim.gliding() and sim.speed() > 1.0:
			break
		habitat._physics_process(1.0 / 60.0)
	_step(habitat)
	assert_bool(sim.gliding()).is_true()

	var shown := _view(habitat).screen().readout("GLIDE ENDS")
	assert_str(shown).is_not_equal(NavigationScreen.NONE)
	assert_str(shown).is_equal(NavigationScreen.distance_words(sim.glide_range_left(), sim.speed()))
	assert_str(shown).contains(" m")
	assert_float(sim.glide_range_left()).is_greater(0.0)
	assert_float(sim.glide_range_left()).is_less_equal(300.0)


func test_the_boundary_s_time_is_a_caution_under_half_a_minute_and_a_warning_under_five_seconds() -> void:
	assert_str(ScanDisplay.boundary_meaning(60.0)).is_equal(StationTheme.NOW)
	assert_str(ScanDisplay.boundary_meaning(20.0)).is_equal(StationTheme.CAUTION)
	assert_str(ScanDisplay.boundary_meaning(3.0)).is_equal(StationTheme.WARNING)


# --- The Glide plot --------------------------------------------------------------------

func test_a_glide_plot_never_pends_and_has_no_exec_of_its_own() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	sim.set_autopilot(DiveSimulation.STATION_DRIVE, true)

	assert_bool(_click(habitat, &"plot_glide_step_1")).is_true()
	_step(habitat)

	assert_float(sim.glide_plotted()).is_greater(0.0)
	assert_bool(sim.has_pending()).is_false()
	assert_str(view.screen().control(&"plotted").words()).is_equal(NavigationScreen.metres_words(sim.glide_plotted()))
	assert_bool(view.screen().control(&"exec").enabled).is_false()


# --- The dials, COURSE TO TARGET and EXEC --------------------------------------------

func test_the_dials_turn_the_course_coarse_and_fine() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	sim.set_course(100.0, 30.0)

	_press(habitat, &"plot_heading_step", 1)
	var coarse := sim.course_heading() - 100.0
	_press(habitat, &"plot_heading_fine", 1)
	var fine := sim.course_heading() - 100.0 - coarse
	_press(habitat, &"plot_pitch_fine", 0)

	assert_float(coarse).is_greater(fine)
	assert_float(fine).is_greater(0.0)
	assert_float(sim.course_pitch()).is_less(30.0)  # Up climbs.


func test_the_wheel_over_a_dial_turns_it_and_off_the_dials_and_the_cone_nothing() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	var shift := [false]
	view.coarse = func() -> bool: return shift[0]
	sim.set_course(100.0, 30.0)

	view.dot_on(&"dial_heading", Vector2(0.5, 0.5))
	_wheel(habitat, MOUSE_BUTTON_WHEEL_UP)
	var fine := sim.course_heading() - 100.0
	shift[0] = true
	_wheel(habitat, MOUSE_BUTTON_WHEEL_UP)
	var coarse := sim.course_heading() - 100.0 - fine
	assert_float(fine).is_greater(0.0)
	assert_float(coarse).is_greater(fine)

	shift[0] = false
	view.dot_on(&"dial_pitch", Vector2(0.5, 0.5))
	_wheel(habitat, MOUSE_BUTTON_WHEEL_UP)
	assert_float(sim.course_pitch()).is_less(30.0)

	var heading := sim.course_heading()
	var width := sim.beam_width()
	# Behind the vessel on the plan: off the cone.
	_dot_over(view, 1, -sim.heading() * view.span_m * 0.3)
	_wheel(habitat, MOUSE_BUTTON_WHEEL_UP)
	assert_float(sim.course_heading()).is_equal(heading)
	assert_str(sim.beam_width()).is_equal(width)


func test_a_dial_turns_as_it_is_dragged_and_stops_when_let_go() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	var held := [true]
	view.pressing = func() -> bool: return held[0]
	view.coarse = func() -> bool: return false
	sim.set_course(100.0, 30.0)

	view.dot_on(&"dial_heading", Vector2(0.3, 0.5))
	view._key_dial_drag(0)
	view.dot_on(&"dial_heading", Vector2(0.7, 0.5))
	assert_float(sim.course_heading()).is_greater(100.0)
	view.dot_on(&"dial_heading", Vector2(0.3, 0.5))
	assert_float(sim.course_heading()).is_equal_approx(100.0, 0.01)

	held[0] = false
	view.dot_on(&"dial_heading", Vector2(0.9, 0.5))
	assert_float(sim.course_heading()).is_equal_approx(100.0, 0.01)


func test_a_click_on_a_dial_from_the_arm_begins_its_drag() -> void:
	var habitat := await _seated()
	var view := _view(habitat)
	view.pressing = func() -> bool: return true
	var station := _station(habitat)
	var index := _reading(station, &"dial_heading")
	assert_int(index).is_greater_equal(0)
	habitat.look_onto(station.reading_point(index))
	view.hover(habitat._dot.under(), habitat._crew.view())

	assert_bool(habitat.press_under_dot()).is_true()

	assert_dict(view._dial_drag).is_not_empty()


func test_under_the_drives_autopilot_the_dials_pend_and_navigation_s_exec_makes_them_live() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	sim.set_autopilot(DiveSimulation.STATION_DRIVE, true)
	var heading := sim.course_heading()

	_press(habitat, &"plot_heading_step", 1)
	_step(habitat)

	assert_bool(sim.has_pending_course()).is_true()
	assert_float(sim.course_heading()).is_equal(heading)
	var exec := view.screen().control(&"exec")
	assert_bool(exec.lit).is_true()
	assert_str(exec.lit_meaning).is_equal(StationTheme.CAUTION)
	assert_bool(view.screen().dials()[0].pending()).is_true()

	assert_bool(_click(habitat, &"exec_navigation")).is_true()
	_step(habitat)

	assert_bool(sim.has_pending()).is_false()
	assert_float(sim.course_heading()).is_not_equal(heading)
	assert_bool(view.screen().control(&"exec").lit).is_false()


func test_hand_flying_the_dials_act_at_once_and_exec_is_dim() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	var heading := sim.course_heading()

	_press(habitat, &"plot_heading_step", 1)
	_step(habitat)

	assert_float(sim.course_heading()).is_not_equal(heading)
	assert_bool(view.screen().control(&"exec").enabled).is_false()


func test_course_to_target_aims_the_course_at_the_picked_target() -> void:
	var habitat := await _seated(Scenario.prospecting_drill())
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	var target := view.target()
	assert_object(target).is_not_null()

	assert_bool(_click(habitat, &"course_to_target")).is_true()

	var aimed := DriveSteering.direction_of(sim.dialled_heading(), sim.dialled_pitch())
	assert_float(rad_to_deg(aimed.angle_to(target.centre - sim.head_position()))).is_less(0.5)
	_step(habitat)
	assert_str(_words(habitat)).contains(target.label)


# --- The 3D view -------------------------------------------------------------------

func test_the_3d_view_is_dragged_round_and_springs_back_when_let_go() -> void:
	var habitat := await _seated()
	var view := _view(habitat)
	var held := [true]
	view.pressing = func() -> bool: return held[0]

	_press(habitat, &"scope_3d")
	_step(habitat)
	assert_bool(_station(habitat).buttons().any(func(b: PanelButton) -> bool: return b.reading_name == &"scope_3d")) \
			.is_true()

	view.dot_on(&"scope_3d", Vector2(0.5, 0.5))
	view._key_scope_orbit(0)
	view.dot_on(&"scope_3d", Vector2(0.8, 0.4))
	var dragged := view.scan_view.orbit
	assert_float(dragged.length()).is_greater(1.0)

	held[0] = false
	view.dot_on(&"scope_3d", Vector2(0.8, 0.4))
	view.scan_view.spring_back(2.0)
	assert_float(view.scan_view.orbit.length()).is_less(dragged.length())

	_press(habitat, &"scope_3d")
	_step(habitat)
	assert_str(view.scan_view.pane_view(1)).is_equal(DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION)


# --- Kept from the pair: the calmer plan, the ground above, the Orders' depth ----------

func test_the_plan_shows_the_dunes_and_the_camp_zoomed_out_and_keeps_them_out_of_the_way_zoomed_in() -> void:
	var habitat := await _seated()
	var display := _view(habitat).scan_view
	assert_bool(display.pair_plan(0)).is_true()
	assert_bool(display.pair_plan(1)).is_false()
	var texts := func() -> Array: return (display.label_boxes().labels as Array).map(func(word: Array) -> String: return word[0])
	display.span_m = ScanDisplay.ZOOM_STEPS_M[-1]
	assert_array(texts.call()).contains(["CAMP"])
	display.span_m = ScanDisplay.ZOOM_STEPS_M[0]
	assert_array(texts.call()).not_contains(["CAMP"])


func test_the_section_draws_the_orders_depth_and_names_it() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	var display := _view(habitat).scan_view
	assert_bool(is_nan(sim.target_depth())).is_false()
	var frame := display._frame(1, display.pane_rects()[1].size)

	assert_float(display.orders_depth_y(frame.vessel, frame.vertical)).is_greater(frame.vessel.y)
	var texts := (display.label_boxes().labels as Array).map(func(word: Array) -> String: return word[0])
	assert_bool(texts.any(func(word: String) -> bool: return word.begins_with("ORDERS' DEPTH"))).is_true()


func test_refreshed_before_its_first_layout_it_hands_the_scope_no_panes_of_negative_size() -> void:
	var sim := DiveSimulation.new(MediumLayout.first_dive())
	var screen: NavigationScreen = auto_free(NavigationScreen.new())
	var scan: ScanDisplay = auto_free(ScanDisplay.new())
	scan.sim = sim
	screen.sim = sim
	screen.scan = scan
	add_child(scan)
	add_child(screen)
	screen.refresh()  # No size yet.

	for pane: Rect2 in scan.panes_at:
		assert_bool(pane.size.x >= 0.0 and pane.size.y >= 0.0).override_failure_message(
				"a pane of %s" % pane.size).is_true()
