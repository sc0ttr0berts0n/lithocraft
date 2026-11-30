# Navigation as a pair of panels (#197, design 32): PLOT's three strips,
# SCOPE, BEAM and GLIDE PLOT, and PROSPECT's, SWEEP, TARGETS and TARGET; the
# plan over the section with its zoom steps, the section along the Course
# with the Beam's width and its exaggeration labelled; the Course's dials,
# COURSE TO TARGET and EXEC under the Drive's autopilot; the world-up 3D view
# dragged round and springing back; PROSPECT's look down the path. Driven as
# the crew drives it, by keys and clicks in a staged Habitat; the geometry
# tested directly. Assert relationships, never tuned constants (ADR 0001).
extends GdUnitTestSuite


## A Habitat seated at Navigation in `scenario` (the First dive when null),
## stepped long enough for its panels to fold out, and laid out.
func _seated(scenario: Scenario = null) -> Node3D:
	var habitat := DiveTestKit.staged_habitat(self, scenario)
	habitat.seat_at(DiveSimulation.STATION_NAVIGATION)
	for i in 180:
		habitat._physics_process(1.0 / 60.0)
	await DiveTestKit.laid_out(self)
	return habitat


func _station(habitat: Node3D) -> GimballedStation:
	return DiveTestKit.station(habitat, "Navigation")


func _view(habitat: Node3D) -> NavigationStation:
	for view in habitat._views:
		if view is NavigationStation:
			return view
	return null


## Steps the room once and brings both panels up to the simulation.
func _step(habitat: Node3D) -> void:
	habitat._physics_process(1.0 / 60.0)
	_view(habitat).strips().refresh()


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


func _words(habitat: Node3D) -> String:
	var view := _view(habitat)
	return "\n".join(view.strips().texts() + view.detail().texts())


# --- The pair -------------------------------------------------------------------

func test_navigation_is_a_pair_with_plot_and_prospect_tabs_and_no_key_list() -> void:
	var habitat := await _seated()
	var station := _station(habitat)

	assert_object(station.right_panel()).is_not_null()
	assert_object(station.key_list()).is_null()
	var words := _words(habitat)
	for name in ["PLOT", "PROSPECT", "SCOPE", "BEAM", "GLIDE PLOT"]:
		assert_str(words).contains(name)
	assert_str(words).not_contains("MAP")

	_press(habitat, &"navigation_tab")
	_step(habitat)

	words = _words(habitat)
	for name in ["SWEEP", "TARGETS", "TARGET"]:
		assert_str(words).contains(name)


func test_every_navigation_key_is_on_a_control() -> void:
	var habitat := await _seated()
	var view := _view(habitat)
	var shown := {}
	for strip in NavigationStation.TABS[0] + NavigationStation.TABS[1]:
		view._key_navigation_strip(strip)
		for three_d in [false, true]:
			view.three_d = three_d
			_step(habitat)
			for button: PanelButton in view.strips().buttons() + view.detail().buttons():
				if button.is_visible_in_tree() and not button.key_text().is_empty():
					shown[button.key_text()] = true
	for binding in KeyMap.bindings_at(DiveSimulation.STATION_NAVIGATION):
		for i in binding.keys.size():
			if binding.keys[i] < 0:
				continue  # The mouse's wheel turns the dials themselves (#226), no control of its own.
			var key := KeyMap.label(binding.action, i) if binding.keys.size() > 1 else KeyMap.label(binding.action)
			assert_bool(shown.has(key)).override_failure_message("%s is on no control" % key).is_true()


func test_a_click_on_a_strip_picks_it_and_shows_its_close_up() -> void:
	var habitat := await _seated()
	var view := _view(habitat)
	assert_int(view.strip()).is_equal(NavigationStation.SCOPE)

	assert_bool(_click(habitat, &"pick_beam")).is_true()
	_step(habitat)

	assert_int(view.strip()).is_equal(NavigationStation.BEAM)
	assert_str("\n".join(view.detail().texts())).contains("THE BEAM")


func test_the_tab_turns_on_a_click_on_the_other_tab_as_on_its_key() -> void:
	var habitat := await _seated()
	var view := _view(habitat)

	assert_bool(_click(habitat, &"navigation_tab")).is_true()
	_step(habitat)

	assert_int(view.tab).is_equal(NavigationStation.TAB_PROSPECT)
	assert_int(view.strip()).is_equal(NavigationStation.SWEEP)


# --- The scope: plan over section, the zoom ------------------------------------------

func test_one_key_steps_the_zoom_through_its_steps_for_plan_and_section_alike_and_round_again() -> void:
	var habitat := await _seated()
	var view := _view(habitat)
	var seen: Array[float] = [view.scan_view.span_m]

	for i in ScanDisplay.ZOOM_STEPS_M.size():
		_press(habitat, &"scope_zoom")
		_step(habitat)
		seen.append(view.scan_view.span_m)

	assert_float(seen[-1]).is_equal(seen[0])
	for i in range(1, seen.size() - 1):
		assert_float(seen[i]).is_not_equal(seen[i - 1])
	assert_array(seen.slice(0, ScanDisplay.ZOOM_STEPS_M.size())).contains_exactly_in_any_order(
			Array(ScanDisplay.ZOOM_STEPS_M))
	assert_str(_words(habitat)).contains("ZOOM %s" % ScanDisplay.span_words(seen[-1]))


func test_the_plan_lies_over_the_section() -> void:
	var habitat := await _seated()
	var panes := _view(habitat).scan_view.pane_rects()

	assert_bool(panes[0].has_area()).is_true()
	assert_bool(panes[1].has_area()).is_true()
	assert_float(panes[0].end.y).is_less_equal(panes[1].position.y)


func test_the_section_is_true_at_the_nearest_step_and_exaggerated_more_at_each_wider_one() -> void:
	var display: ScanDisplay = auto_free(ScanDisplay.new())
	add_child(display)
	var stretches: Array[float] = []
	for step in ScanDisplay.ZOOM_STEPS_M:
		display.span_m = step
		stretches.append(display.exaggeration())

	assert_float(stretches[0]).is_equal(1.0)
	for i in range(1, stretches.size()):
		assert_float(stretches[i]).is_greater(stretches[i - 1])


func test_the_section_labels_its_exaggeration_and_prints_the_true_pitch_on_the_path() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	sim.set_course(0.0, 45.0)
	while view.span_m != ScanDisplay.ZOOM_STEPS_M[-1]:
		_press(habitat, &"scope_zoom")
	_step(habitat)
	view.scan_view._process(0.0)

	var texts := (view.scan_view.label_boxes().labels as Array).map(func(word: Array) -> String: return word[0])

	assert_array(texts).contains(["V.E. x%d" % roundi(view.scan_view.exaggeration())])
	assert_array(texts).contains(["%s true" % ScanDisplay.signed_degrees(sim.steered_pitch())])


func test_the_section_turns_with_the_course_s_heading() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	var east := Vector3.RIGHT * 50.0
	var place := func() -> Vector2:
		var panes := view.scan_view.pane_rects()
		return view.scan_view._frame(1, panes[1].size).place.call(east)
	sim.set_course(0.0, 0.0)
	var along_north: Vector2 = place.call()
	sim.set_course(90.0, 0.0)
	var along_east: Vector2 = place.call()

	assert_float(along_east.x).is_greater(along_north.x)


func test_a_point_beyond_the_beams_width_of_the_slice_is_not_on_the_section_and_one_within_it_faint() -> void:
	var half := 40.0
	var on := ScanDisplay.slice_weight(0.0, half)
	var within := ScanDisplay.slice_weight(half * 0.8, half)
	var beyond := ScanDisplay.slice_weight(half * 1.5, half)

	assert_float(on).is_equal(1.0)
	assert_float(within).is_greater(0.0)
	assert_float(within).is_less(on)
	assert_float(beyond).is_equal(0.0)


func test_a_click_on_the_plan_turns_the_course_toward_it_and_on_the_section_pitches_it() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	sim.set_course(0.0, 90.0)
	_step(habitat)

	# East of the vessel on the plan: a heading of 90.
	view.dot_on(&"scope_plan", Vector2(0.9, 0.5))
	view._key_plot_click(0)
	assert_float(sim.course_heading()).is_equal_approx(90.0, 1.0)

	# Level ahead on the section, then below ahead.
	var vessel := ScanDisplay.PAIR_VESSEL_AT
	view.dot_on(&"scope_section", Vector2(0.9, vessel.y))
	view._key_plot_click(1)
	assert_float(sim.course_pitch()).is_equal_approx(0.0, 1.0)
	view.dot_on(&"scope_section", Vector2(0.9, 0.95))
	view._key_plot_click(1)
	assert_float(sim.course_pitch()).is_greater(0.0)
	assert_float(sim.course_heading()).is_equal_approx(90.0, 1.0)


func test_the_section_s_click_reads_the_true_pitch_whatever_the_exaggeration() -> void:
	var habitat := await _seated()
	var view := _view(habitat)
	var display := view.scan_view
	var panes := display.pane_rects()
	var at := panes[1].position + panes[1].size * Vector2(0.9, 0.9)
	var pitches: Array[float] = []
	for step in [ScanDisplay.ZOOM_STEPS_M[0], ScanDisplay.ZOOM_STEPS_M[-1]]:
		display.span_m = step
		var frame := display._frame(1, panes[1].size)
		var off: Vector2 = at - panes[1].position - frame.vessel
		pitches.append(display.course_at(at).y)
		# What the drawing would show at that place, unstretched.
		assert_float(display.course_at(at).y).is_equal_approx(
				rad_to_deg(atan2(off.y / frame.vertical, off.x / frame.scale)), 0.01)

	# The same place on a stretched section is a shallower true pitch.
	assert_float(pitches[1]).is_less(pitches[0])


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


## A wheel's notch at Navigation, as the Habitat gets it.
func _wheel(habitat: Node3D, button: MouseButton) -> void:
	var notch := InputEventMouseButton.new()
	notch.button_index = button
	notch.pressed = true
	habitat._unhandled_input(notch)


func test_the_wheel_over_a_dial_turns_it_fine_and_with_shift_coarse_and_off_the_dials_nothing() -> void:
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

	assert_float(fine).is_greater(0.0)  # Up turns the heading clockwise.
	assert_float(coarse).is_greater(fine)
	assert_float(sim.course_pitch()).is_equal(30.0)

	shift[0] = false
	view.dot_on(&"dial_pitch", Vector2(0.5, 0.5))
	_wheel(habitat, MOUSE_BUTTON_WHEEL_UP)
	assert_float(sim.course_pitch()).is_less(30.0)  # Up turns the bug up, toward climbing.
	var pitch := sim.course_pitch()
	_wheel(habitat, MOUSE_BUTTON_WHEEL_DOWN)
	assert_float(sim.course_pitch()).is_greater(pitch)

	var heading := sim.course_heading()
	pitch = sim.course_pitch()
	view.dot_on(&"scope_plan", Vector2(0.5, 0.5))
	_wheel(habitat, MOUSE_BUTTON_WHEEL_UP)
	assert_float(sim.course_heading()).is_equal(heading)
	assert_float(sim.course_pitch()).is_equal(pitch)


func test_a_dial_turns_as_it_is_dragged_and_stops_when_let_go() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	var held := [true]
	view.pressing = func() -> bool: return held[0]
	view.coarse = func() -> bool: return false
	sim.set_course(100.0, 30.0)
	_step(habitat)
	var station := _station(habitat)
	assert_bool(station.buttons().any(func(b: PanelButton) -> bool: return b.reading_name == &"dial_heading")).is_true()

	# A click on the heading dial, then the dot dragged right across it.
	view.dot_on(&"dial_heading", Vector2(0.3, 0.5))
	view._key_dial_drag(0)
	view.dot_on(&"dial_heading", Vector2(0.5, 0.5))
	var a_little := sim.course_heading() - 100.0
	view.dot_on(&"dial_heading", Vector2(0.7, 0.5))
	var further := sim.course_heading() - 100.0
	assert_float(a_little).is_greater(0.0)
	assert_float(further).is_greater(a_little)

	# Back to where it began: back to where the Course was.
	view.dot_on(&"dial_heading", Vector2(0.3, 0.5))
	assert_float(sim.course_heading()).is_equal_approx(100.0, 0.01)

	# Dragged up, the pitch's bug follows it up, toward climbing.
	view.dot_on(&"dial_pitch", Vector2(0.5, 0.6))
	view._key_dial_drag(1)
	view.dot_on(&"dial_pitch", Vector2(0.5, 0.2))
	assert_float(sim.course_pitch()).is_less(30.0)

	held[0] = false
	var pitch := sim.course_pitch()
	view.dot_on(&"dial_pitch", Vector2(0.5, 0.0))
	view.dot_on(&"dial_pitch", Vector2(0.5, 0.0))
	assert_float(sim.course_pitch()).is_equal(pitch)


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


func test_scope_has_no_pitch_presets_and_pulse_and_quiet_ship_are_on_it() -> void:
	var habitat := await _seated()
	var view := _view(habitat)
	_step(habitat)

	for name: StringName in [&"dive", &"level", &"climb"]:
		assert_object(view.detail().control(name)).is_null()
	for binding in KeyMap.bindings_at(DiveSimulation.STATION_NAVIGATION):
		for word in ["dive / level", "level / climb"]:
			assert_str((binding.does as String).to_lower()).not_contains(word)
	for name: StringName in [&"pulse", &"quiet_ship"]:
		assert_bool(view.detail().control(name).is_visible_in_tree()).is_true()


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
	var exec := view.detail().control(&"exec")
	assert_bool(exec.lit).is_true()
	assert_str(exec.lit_meaning).is_equal(StationTheme.CAUTION)
	assert_bool(view.detail().dials()[0].pending()).is_true()
	assert_str(_words(habitat)).contains("PEND")

	assert_bool(_click(habitat, &"exec_navigation")).is_true()
	_step(habitat)

	assert_bool(sim.has_pending()).is_false()
	assert_float(sim.course_heading()).is_not_equal(heading)
	assert_bool(view.detail().control(&"exec").lit).is_false()


func test_hand_flying_the_dials_act_at_once_and_exec_is_dim() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	var heading := sim.course_heading()

	_press(habitat, &"plot_heading_step", 1)
	_step(habitat)

	assert_float(sim.course_heading()).is_not_equal(heading)
	assert_bool(view.detail().control(&"exec").enabled).is_false()


func test_course_to_target_aims_the_course_at_the_picked_target() -> void:
	var habitat := await _seated(Scenario.prospecting_drill())
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	var target := view.target()
	assert_object(target).is_not_null()

	assert_bool(_click(habitat, &"course_to_target")).is_true()

	var aimed := DriveSteering.direction_of(sim.dialled_heading(), sim.dialled_pitch())
	assert_float(rad_to_deg(aimed.angle_to(target.centre - sim.head_position()))).is_less(0.5)


# --- The 3D view -------------------------------------------------------------------

func test_the_3d_view_is_a_toggle_on_scope_dragged_round_and_springs_back_when_let_go() -> void:
	var habitat := await _seated()
	var view := _view(habitat)
	var held := [true]
	view.pressing = func() -> bool: return held[0]

	_press(habitat, &"scope_3d")
	_step(habitat)
	assert_str(view.scan_view.view()).is_equal(DiveSimulation.SCAN_VIEW_WORLD_UP)
	assert_bool(_station(habitat).buttons().any(func(b: PanelButton) -> bool: return b.reading_name == &"scope_3d")) \
			.is_true()

	view.dot_on(&"scope_3d", Vector2(0.5, 0.5))
	view._key_scope_orbit(0)
	view.dot_on(&"scope_3d", Vector2(0.8, 0.4))
	var dragged := view.scan_view.orbit
	assert_float(dragged.length()).is_greater(1.0)
	view.scan_view.spring_back(1.0)
	assert_vector(view.scan_view.orbit).is_equal(dragged)

	held[0] = false
	view.dot_on(&"scope_3d", Vector2(0.8, 0.4))
	view.scan_view.spring_back(0.2)
	var easing := view.scan_view.orbit
	view.scan_view.spring_back(2.0)

	assert_float(easing.length()).is_less(dragged.length())
	assert_float(view.scan_view.orbit.length()).is_less(easing.length())

	_press(habitat, &"scope_3d")
	_step(habitat)
	assert_str(view.scan_view.view()).is_equal(DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION)


func test_the_3d_view_s_eye_turns_as_it_is_dragged() -> void:
	var offset := Vector3(30.0, -40.0, -20.0)
	var rest := ScanDisplay.world_up_place(offset, 0.0)
	var round := ScanDisplay.world_up_place(offset, 0.0, Vector2(60.0, 0.0))
	var above := ScanDisplay.world_up_place(offset, 0.0, Vector2(0.0, 40.0))

	assert_float(round.distance_to(rest)).is_greater(1.0)
	assert_float(above.distance_to(rest)).is_greater(1.0)
	# Up stays up the screen however it is turned.
	for turned: Vector2 in [Vector2.ZERO, Vector2(60.0, 0.0), Vector2(0.0, 40.0)]:
		var up := ScanDisplay.world_up_place(Vector3.UP * 10.0, 0.0, turned)
		assert_float(up.y).is_less(0.0)


# --- PROSPECT: the look down the path ----------------------------------------------

func test_a_target_dead_ahead_on_the_path_sits_in_the_bullseye() -> void:
	var path := PackedVector3Array([Vector3.ZERO, Vector3.DOWN * 50.0])
	var seen := DownThePath.offset_of(path, Vector3.DOWN * 300.0, Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD)

	assert_float(seen.off).is_less(0.001)
	assert_float(seen.along).is_equal_approx(300.0, 0.01)
	assert_bool(seen.behind).is_false()


func test_a_target_off_the_path_sits_off_the_bullseye_on_its_side() -> void:
	var path := PackedVector3Array([Vector3.ZERO, Vector3.FORWARD * 50.0])
	var right_and_below := Vector3(40.0, -30.0, -200.0)
	var seen := DownThePath.offset_of(path, right_and_below, Vector3.FORWARD, Vector3.RIGHT, Vector3.UP)

	assert_float(seen.x).is_equal_approx(40.0, 0.01)
	assert_float(seen.y).is_equal_approx(-30.0, 0.01)
	assert_float(seen.off).is_equal_approx(50.0, 0.01)
	assert_float(seen.along).is_equal_approx(200.0, 0.01)


func test_a_target_behind_the_vessel_reads_behind() -> void:
	var path := PackedVector3Array([Vector3.ZERO, Vector3.FORWARD * 50.0])
	var seen := DownThePath.offset_of(path, Vector3.BACK * 100.0, Vector3.FORWARD, Vector3.RIGHT, Vector3.UP)

	assert_bool(seen.behind).is_true()


func test_the_rings_widen_to_hold_a_target_further_off() -> void:
	assert_float(DownThePath.outer_ring(300.0, 10.0)).is_greater(DownThePath.outer_ring(30.0, 10.0))
	assert_float(DownThePath.outer_ring(30.0, 10.0)).is_greater_equal(30.0)


func test_prospect_zooms_on_the_picked_target_down_the_path() -> void:
	var habitat := await _seated(Scenario.prospecting_drill())
	var view := _view(habitat)
	assert_bool(_click(habitat, &"navigation_tab")).is_true()
	_step(habitat)

	assert_bool(_click(habitat, &"pick_target")).is_true()
	_step(habitat)

	assert_int(view.strip()).is_equal(NavigationStation.TARGET)
	assert_object(view.detail().path().target).is_not_null()
	assert_bool(view.detail().path().reading().is_empty()).is_false()
	assert_str(_words(habitat)).contains("TARGET %s" % view.target().label)


# --- The Sweep's heat on the panels ------------------------------------------------

func test_the_sweep_s_close_up_shows_the_transducer_heat_it_adds() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	view._key_navigation_strip(NavigationStation.SWEEP)
	_step(habitat)

	assert_str("\n".join(view.detail().texts())).contains("TRANSDUCER")


# --- The gaps the side-by-side showed (#226) ------------------------------------------

## The angle between the cone's two edges as drawn, degrees.
static func _cone_degrees(cone: BeamCone) -> float:
	var drawn := cone.cone()
	return rad_to_deg((drawn[1] - drawn[0]).angle_to(drawn[2] - drawn[0]))


func test_beam_s_close_up_draws_the_cone_in_section_as_wide_as_the_beam_and_turned_with_its_aim() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	view._key_navigation_strip(NavigationStation.BEAM)
	_step(habitat)
	var cone := view.detail().cone()
	assert_bool(cone.is_visible_in_tree()).is_true()

	sim.set_beam_width(DiveSimulation.BEAM_WIDTHS[0])
	var wide := _cone_degrees(cone)
	sim.set_beam_width(DiveSimulation.BEAM_WIDTHS[-1])
	var narrow := _cone_degrees(cone)
	assert_float(wide).is_greater(narrow)
	assert_float(narrow).is_equal_approx(2.0 * sim.beam_half_angle(), 0.5)

	# Its axis as drawn follows the aim: aimed up, the cone's middle turns.
	var ahead := cone.cone()
	sim.set_beam_aim(0.0, 45.0)
	var up := cone.cone()
	var middle := func(drawn: PackedVector2Array) -> Vector2: return (drawn[1] + drawn[2]) * 0.5 - drawn[0]
	assert_float(rad_to_deg(absf(middle.call(ahead).angle_to(middle.call(up))))).is_greater(10.0)


func test_the_plan_draws_the_survey_s_crosses_only_zoomed_out_and_one_where_many_lie_on_one_spot() -> void:
	var stacked := PackedVector2Array()
	for i in 12:
		stacked.append(Vector2(50.0, 50.0) + Vector2(0.3, 0.2) * i)
	var spread := PackedVector2Array([Vector2(10.0, 10.0), Vector2(200.0, 10.0), Vector2(10.0, 200.0)])

	assert_int(ScanDisplay.calm_crosses(stacked).size()).is_equal(1)
	assert_int(ScanDisplay.calm_crosses(spread).size()).is_equal(spread.size())
	# Near in, the plan draws none: the survey shows through its Boundaries' fills.
	var near := ScanDisplay.plan_crosses(spread, ScanDisplay.ZOOM_STEPS_M[0]).size()
	var wide := ScanDisplay.plan_crosses(spread, ScanDisplay.ZOOM_STEPS_M[-1]).size()
	assert_int(near).is_less(wide)

	var habitat := await _seated()
	var display := _view(habitat).scan_view
	assert_bool(display.pair_plan(0)).is_true()
	assert_bool(display.pair_plan(1)).is_false()
	display.framed = true
	assert_bool(display.pair_plan(0)).is_false()
	display.framed = false


func test_the_plan_shows_the_dunes_and_the_camp_zoomed_out_and_keeps_them_out_of_the_way_zoomed_in() -> void:
	var head := Vector3(30.0, -400.0, -20.0)
	var near := ScanDisplay.ZOOM_STEPS_M[0]
	var wide := ScanDisplay.ZOOM_STEPS_M[-1]
	assert_bool(PlanSurface.shown(near)).is_false()
	assert_bool(PlanSurface.shown(wide)).is_true()
	assert_array(PlanSurface.crests(head, near)).is_empty()
	assert_array(PlanSurface.crests(head, wide)).is_not_empty()

	# Far from where the dive began, the crests still cross the whole plan,
	# on the surface far overhead.
	var far := Vector3(25000.0, -900.0, 40000.0)
	var crests := PlanSurface.crests(far, wide)
	var through := crests.filter(func(crest: PackedVector3Array) -> bool:
		return crest.size() > 1 and crest[0].x <= -wide * 0.5 and crest[-1].x >= wide * 0.5 \
				and absf(crest[crest.size() / 2].z) <= wide * 0.5)
	assert_array(through).is_not_empty()
	assert_float(crests[0][0].y).is_equal_approx(-far.y, 0.001)

	# The camp stays put in the world as the vessel moves.
	assert_vector(PlanSurface.camp(head) + head).is_equal(PlanSurface.camp(far) + far)

	var habitat := await _seated()
	var display := _view(habitat).scan_view
	var texts := func() -> Array:
		return (display.label_boxes().labels as Array).map(func(word: Array) -> String: return word[0])
	display.span_m = wide
	assert_array(texts.call()).contains(["CAMP", "ENTRY", "SURFACE  DUNES ABOVE"])
	display.span_m = near
	assert_array(texts.call()).not_contains(["CAMP"])
	assert_array(texts.call()).not_contains(["ENTRY"])
	assert_array(texts.call()).not_contains(["SURFACE  DUNES ABOVE"])


func test_the_section_draws_the_orders_depth_and_names_it() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	var view := _view(habitat)
	_step(habitat)
	assert_bool(is_nan(sim.target_depth())).is_false()
	var display := view.scan_view
	var panes := display.pane_rects()
	var frame := display._frame(1, panes[1].size)

	# Deeper than the vessel, it lies lower down the section.
	assert_float(display.orders_depth_y(frame.vessel, frame.vertical)).is_greater(frame.vessel.y)
	var texts := (display.label_boxes().labels as Array).map(func(word: Array) -> String: return word[0])
	assert_bool(texts.any(func(word: String) -> bool: return word.begins_with("ORDERS' DEPTH %d m" %
			roundi(sim.target_depth())))).is_true()
