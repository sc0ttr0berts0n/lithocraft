# The Drive as a pair of panels (#195, the Elite glance): the glance from
# the Arm. Its nav compass's dot is filled ahead and hollow behind, placed by
# where the Course lies from the Head; clicking a strip shows its close-up;
# every Drive key is on a control and no control works a Nudge; EXEC lights
# while the autopilot's pending set waits and clicking it makes it live.
extends GdUnitTestSuite

const NUDGES: Array[StringName] = [&"nudge_pitch", &"nudge_heading", &"roll", &"cockpit_pitch",
		&"cockpit_yaw", &"cockpit_roll"]


## A Habitat seated at the Drive, stepped long enough for its panels to fold
## out, and laid out.
func _seated() -> Node3D:
	var habitat := DiveTestKit.staged_habitat(self)
	habitat.simulation().set_power(0.5)
	habitat.seat_at(DiveSimulation.STATION_DRIVE)
	for i in 180:
		habitat._physics_process(1.0 / 60.0)
	await DiveTestKit.laid_out(self)
	return habitat


func _drive(habitat: Node3D) -> GimballedStation:
	return DiveTestKit.station(habitat, "Drive")


func _glance(habitat: Node3D) -> DriveGlance:
	return _drive(habitat).screen().find_children("*", "DriveGlance", true, false)[0]


func _detail(habitat: Node3D) -> DriveDetail:
	return _drive(habitat).right_panel().instrument() as DriveDetail


## Looks onto the Drive's control named `reading` and clicks.
func _click(habitat: Node3D, reading: StringName) -> bool:
	var drive := _drive(habitat)
	var index := -1
	for i in drive.face().readings.size():
		if drive.instrument(i) == reading:
			index = i
	assert_int(index).override_failure_message("the Drive has no %s" % reading).is_greater_equal(0)
	habitat.look_onto(drive.reading_point(index))
	return habitat.press_under_dot()


## Steps the room once, so the panels show what the simulation is now.
func _step(habitat: Node3D) -> void:
	habitat._physics_process(1.0 / 60.0)
	_glance(habitat).refresh()


# --- The nav compass ------------------------------------------------------------

func test_the_compass_dot_is_filled_ahead_and_hollow_behind() -> void:
	var forward := Vector3.FORWARD
	var right := Vector3.RIGHT
	var top := Vector3.UP
	var ahead := DriveGlance.compass_place(Vector3(0.3, 0.0, -1.0).normalized(), forward, right, top)
	var behind := DriveGlance.compass_place(Vector3(0.3, 0.0, 1.0).normalized(), forward, right, top)

	assert_bool(DriveGlance.compass_dot(ahead, Vector2.ZERO, 50.0).ahead).is_true()
	assert_bool(DriveGlance.compass_dot(behind, Vector2.ZERO, 50.0).ahead).is_false()


func test_the_compass_dot_lies_the_way_the_course_lies_from_the_head() -> void:
	var forward := Vector3.FORWARD
	var right := Vector3.RIGHT
	var top := Vector3.UP
	var centre := Vector2(100.0, 100.0)
	var dead_ahead := DriveGlance.compass_dot(DriveGlance.compass_place(forward, forward, right, top), centre, 50.0)
	var right_up := DriveGlance.compass_dot(DriveGlance.compass_place(
			Vector3(0.4, 0.3, -1.0).normalized(), forward, right, top), centre, 50.0)
	var further := DriveGlance.compass_dot(DriveGlance.compass_place(
			Vector3(0.8, 0.0, -1.0).normalized(), forward, right, top), centre, 50.0)

	assert_vector(dead_ahead.at).is_equal_approx(centre, Vector2(0.001, 0.001))
	# The panel's y runs down: up the vessel is up the compass.
	assert_float(right_up.at.x).is_greater(centre.x)
	assert_float(right_up.at.y).is_less(centre.y)
	assert_float((further.at - centre).length()).is_greater((right_up.at - centre).length() * 0.9)


func test_the_compass_turns_with_the_vessel_s_roll() -> void:
	var course := Vector3(0.4, 0.0, -1.0).normalized()
	var upright := DriveGlance.compass_place(course, Vector3.FORWARD, Vector3.RIGHT, Vector3.UP)
	# Rolled a quarter turn right: the vessel's right is the world's down.
	var rolled := DriveGlance.compass_place(course, Vector3.FORWARD, Vector3.DOWN, Vector3.RIGHT)

	assert_float(upright.x).is_greater(0.0)
	assert_float(rolled.y).is_greater(0.0)
	assert_float(absf(rolled.x)).is_less(0.001)


func test_in_the_dive_a_course_behind_the_head_shows_hollow_and_one_ahead_filled() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	# Straight down from the surface: a Course straight up lies behind.
	assert_bool(_glance(habitat).dot().ahead).is_true()

	sim.set_course(0.0, -90.0)
	_step(habitat)

	assert_bool(_glance(habitat).dot().ahead).is_false()


# --- The pair --------------------------------------------------------------------

func test_the_drive_is_a_pair_of_panels_with_no_key_list() -> void:
	var habitat := DiveTestKit.staged_habitat(self)
	var drive := _drive(habitat)

	assert_object(drive.right_panel()).is_not_null()
	assert_object(drive.key_list()).is_null()


func test_every_drive_key_is_on_a_control_and_none_works_a_nudge() -> void:
	var habitat := await _seated()
	var glance := _glance(habitat)
	var on_panels := {}
	for strip in DriveGlance.STRIPS:
		glance.select(strip)
		for button: PanelButton in glance.buttons() + _detail(habitat).buttons():
			if button.visible and button.command.has("action"):
				on_panels[button.command.action] = true

	for binding in KeyMap.bindings_at(DiveSimulation.STATION_DRIVE):
		assert_bool(on_panels.has(binding.action)).override_failure_message(
				"%s has no control on the Drive's panels" % binding.action).is_true()
	for nudge in NUDGES:
		assert_bool(on_panels.has(nudge)).override_failure_message(
				"%s is worked from the Drive's panel" % nudge).is_false()


func test_clicking_a_strip_shows_its_close_up_on_the_right() -> void:
	var habitat := await _seated()
	assert_str(String(_detail(habitat).strip())).is_equal(String(DriveGlance.COURSE))

	assert_bool(_click(habitat, &"pick_speed")).is_true()

	assert_str(String(_detail(habitat).strip())).is_equal(String(DriveGlance.SPEED))
	assert_str("\n".join(_detail(habitat).texts())).contains("THROTTLE")


func test_clicking_throttle_up_raises_the_power_one_step_and_leaves_the_autopilot() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	sim.set_autopilot(DiveSimulation.STATION_DRIVE, true)
	_click(habitat, &"pick_speed")
	_step(habitat)
	var before := sim.power()

	assert_bool(_click(habitat, &"power_step_0")).is_true()

	assert_float(sim.power()).is_equal_approx(before + DriveStation.POWER_STEP, 0.0001)
	assert_bool(sim.autopilot(DiveSimulation.STATION_DRIVE)).is_true()


# --- EXEC ------------------------------------------------------------------------

func test_exec_is_lit_while_the_pending_set_waits_and_clicking_it_makes_it_live() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	sim.set_autopilot(DiveSimulation.STATION_DRIVE, true)
	_step(habitat)
	assert_array(Array(_drive(habitat).screen().lit_lamps())).not_contains([CautionLamps.EXEC])

	sim.set_course(90.0, 30.0)
	_step(habitat)

	assert_array(Array(_drive(habitat).screen().lit_lamps())).contains([CautionLamps.EXEC])
	assert_str("\n".join(_glance(habitat).texts())).contains("PENDING")
	assert_bool(_click(habitat, &"exec_drive")).is_true()
	assert_float(sim.course_heading()).is_equal(90.0)
	assert_bool(sim.has_pending()).is_false()
	_step(habitat)
	assert_str("\n".join(_glance(habitat).texts())).contains("EXEC · LIVE")


func test_switching_the_autopilot_off_with_a_set_pending_says_it_was_dropped() -> void:
	var habitat := await _seated()
	var sim: DiveSimulation = habitat.simulation()
	sim.set_autopilot(DiveSimulation.STATION_DRIVE, true)
	sim.set_course(90.0, 30.0)
	_step(habitat)

	assert_bool(_click(habitat, &"autopilot_drive")).is_true()
	_step(habitat)

	assert_str("\n".join(_glance(habitat).texts())).contains("DROPPED")


func test_hand_flying_the_glance_says_course_changes_act_at_once() -> void:
	var sim := DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock(1.0)))

	var line := DriveStation.pending_line(sim, INF, INF)

	assert_str(line[0]).contains("act at once")


# --- The speed and depth histories (#223) ------------------------------------------

func _drive_view(habitat: Node3D) -> DriveStation:
	for view: StationView in habitat.get(&"_views"):
		if view is DriveStation:
			return view
	return null


## The Habitat run on for `seconds`, then the panels brought up to it.
func _run(habitat: Node3D, seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		habitat._physics_process(1.0 / 60.0)
	_glance(habitat).refresh()
	await DiveTestKit.laid_out(self)
	_glance(habitat).refresh()


func test_the_speed_and_depth_close_ups_plot_their_history_and_the_course_none() -> void:
	var habitat := await _seated()
	await _run(habitat, 20.0)
	var detail := _detail(habitat)
	assert_bool(detail.plot().has_area()).is_false()

	for strip: StringName in [DriveGlance.SPEED, DriveGlance.DEPTH]:
		_glance(habitat).select(strip)
		await _run(habitat, 1.0 / 60.0)
		assert_object(detail.plotted()).is_not_null()
		assert_int(detail.plotted().size()).is_greater(1)
		assert_bool(detail.plot().has_area()).override_failure_message("%s has no plot" % strip).is_true()
		assert_float(detail.plot().end.y).is_less_equal(detail.size.y)


func test_the_depth_history_follows_the_dive_down_and_plots_deeper_lower() -> void:
	var habitat := await _seated()
	await _run(habitat, 30.0)
	_glance(habitat).select(DriveGlance.DEPTH)
	await _run(habitat, 1.0 / 60.0)
	var detail := _detail(habitat)
	var kept := _drive_view(habitat).depth_history.values()

	assert_float(kept[kept.size() - 1]).is_greater(kept[0])
	var span := detail.plot_range()
	var shallow := detail.plotted().place(0, kept[0], detail.plot(), span.x, span.y)
	var deep := detail.plotted().place(0, kept[kept.size() - 1], detail.plot(), span.x, span.y)
	assert_float(deep.y).is_greater(shallow.y)


func test_the_speed_plot_runs_from_rest_up() -> void:
	var habitat := await _seated()
	await _run(habitat, 10.0)
	_glance(habitat).select(DriveGlance.SPEED)
	await _run(habitat, 1.0 / 60.0)
	var span := _detail(habitat).plot_range()

	assert_float(span.x).is_equal(0.0)
	assert_float(span.y).is_greater_equal(_drive_view(habitat).speed_history.span().y)
