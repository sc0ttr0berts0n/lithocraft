# The autopilot's pending set (#195), as a Boeing flight management
# computer's modified route and EXEC key: while the Drive's autopilot holds,
# a new Course waits, pending, until EXEC makes it live; hand-flying (the
# autopilot off) it acts at once. A Glide plot never pends (#240): a Glide does
# not happen when EXEC is pressed, so it is plotted at once and started at the Drive. Throttle and steering
# effort are levers: they act at once and leave the autopilot engaged.
# Tested at the simulation's interface. Assert relationships, never tuned
# constants (ADR 0001).
extends GdUnitTestSuite


## Diving under power in plain rock, the Drive's autopilot engaged or not.
func _sim(engaged: bool) -> DiveSimulation:
	var sim := DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock(1.0)))
	sim.set_power(0.5)
	if engaged:
		sim.set_autopilot(DiveSimulation.STATION_DRIVE, true)
	sim.take_events()
	return sim


func _of(events: Array, type: StringName) -> Array:
	return events.filter(func(e: Dictionary) -> bool: return e.type == type)


# --- Hand-flying: direct --------------------------------------------------------

func test_with_the_drives_autopilot_off_a_course_acts_at_once_and_nothing_pends() -> void:
	var sim := _sim(false)

	sim.set_course(30.0, 45.0)

	assert_float(sim.course_heading()).is_equal(30.0)
	assert_float(sim.course_pitch()).is_equal(45.0)
	assert_bool(sim.has_pending()).is_false()
	assert_int(_of(sim.take_events(), &"course_plotted").size()).is_equal(1)


func test_with_the_drives_autopilot_off_a_glide_plot_acts_at_once() -> void:
	var sim := _sim(false)

	sim.plot_glide(100.0)

	assert_float(sim.glide_plotted()).is_greater(0.0)
	assert_bool(sim.has_pending()).is_false()


# --- Under the autopilot: pending until EXEC --------------------------------------

func test_under_the_drives_autopilot_a_course_pends_and_the_live_one_holds() -> void:
	var sim := _sim(true)
	var live := Vector2(sim.course_heading(), sim.course_pitch())

	sim.set_course(30.0, 45.0)

	assert_vector(Vector2(sim.course_heading(), sim.course_pitch())).is_equal(live)
	assert_bool(sim.has_pending()).is_true()
	assert_bool(sim.has_pending_course()).is_true()
	assert_float(sim.pending_course_heading()).is_equal(30.0)
	assert_float(sim.pending_course_pitch()).is_equal(45.0)
	var events := sim.take_events()
	assert_array(_of(events, &"course_plotted")).is_empty()
	assert_int(_of(events, &"course_pending").size()).is_equal(1)
	assert_bool(sim.autopilot(DiveSimulation.STATION_DRIVE)).is_true()


func test_a_pending_course_is_held_to_real_headings_and_pitches() -> void:
	var sim := _sim(true)

	sim.set_course(-45.0, 200.0)

	assert_float(sim.pending_course_heading()).is_equal(315.0)
	assert_float(sim.pending_course_pitch()).is_equal(90.0)


func test_the_dials_show_the_pending_course_while_there_is_one_and_the_live_one_otherwise() -> void:
	var sim := _sim(true)
	assert_float(sim.dialled_heading()).is_equal(sim.course_heading())
	assert_float(sim.dialled_pitch()).is_equal(sim.course_pitch())

	sim.set_course(30.0, 45.0)

	assert_float(sim.dialled_heading()).is_equal(30.0)
	assert_float(sim.dialled_pitch()).is_equal(45.0)


func test_the_drive_does_not_steer_for_a_pending_course() -> void:
	var waiting := _sim(true)
	var steady := _sim(true)
	waiting.set_course(90.0, 0.0)
	DiveTestKit.run(waiting, 60.0)
	DiveTestKit.run(steady, 60.0)

	assert_float(waiting.heading().angle_to(steady.heading())).is_less(0.001)


func test_exec_makes_the_pending_course_live_and_the_drive_turns_onto_it() -> void:
	var sim := _sim(true)
	sim.set_course(90.0, 0.0)
	sim.take_events()

	sim.exec_pending()

	assert_float(sim.course_heading()).is_equal(90.0)
	assert_float(sim.course_pitch()).is_equal(0.0)
	assert_bool(sim.has_pending()).is_false()
	var events := sim.take_events()
	assert_int(_of(events, &"course_plotted").size()).is_equal(1)
	assert_int(_of(events, &"pending_executed").size()).is_equal(1)
	assert_bool(sim.autopilot(DiveSimulation.STATION_DRIVE)).is_true()
	DiveTestKit.run(sim, 6000.0)
	assert_float(sim.course_direction().angle_to(sim.heading())).is_less(0.01)


func test_dialling_back_to_the_live_course_leaves_nothing_pending() -> void:
	var sim := _sim(true)
	var live := Vector2(sim.course_heading(), sim.course_pitch())
	sim.set_course(30.0, 45.0)

	sim.set_course(live.x + 360.0, live.y)

	assert_bool(sim.has_pending()).is_false()


func test_under_the_drives_autopilot_a_glide_plot_acts_at_once_and_nothing_pends() -> void:
	var sim := _sim(true)

	sim.plot_glide(100.0)

	assert_float(sim.glide_plotted()).is_greater(0.0)
	assert_bool(sim.has_pending()).is_false()
	assert_int(_of(sim.take_events(), &"glide_plotted").size()).is_equal(1)
	assert_bool(sim.autopilot(DiveSimulation.STATION_DRIVE)).is_true()


func test_under_the_drives_autopilot_a_plotted_glide_starts_with_no_exec() -> void:
	var sim := _sim(true)
	sim.set_attended(DiveSimulation.STATION_DRIVE, true)
	sim.plot_glide(100.0)

	sim.start_glide()

	assert_str(String(sim.glide_state())).is_equal(String(DiveSimulation.GLIDE_GLIDING))


func test_a_glide_plot_under_the_autopilot_is_held_to_the_reach_as_one_hand_flown_is() -> void:
	var held := _sim(true)
	var flown := _sim(false)

	held.plot_glide(1.0e6)
	flown.plot_glide(1.0e6)

	assert_float(held.glide_plotted()).is_equal_approx(flown.glide_plotted(), 0.001)


func test_a_dialled_course_still_pends_after_a_glide_is_plotted() -> void:
	var sim := _sim(true)
	sim.plot_glide(100.0)

	sim.set_course(90.0, 30.0)

	assert_bool(sim.has_pending_course()).is_true()
	assert_float(sim.glide_plotted()).is_greater(0.0)


func test_exec_making_a_new_course_live_gives_up_the_glide_plotted_along_the_old_one() -> void:
	var sim := _sim(true)
	sim.set_course(90.0, 30.0)
	sim.plot_glide(100.0)

	sim.exec_pending()

	assert_float(sim.course_heading()).is_equal(90.0)
	assert_float(sim.glide_plotted()).is_equal(0.0)


func test_exec_with_nothing_pending_does_nothing() -> void:
	var sim := _sim(true)
	var live := Vector2(sim.course_heading(), sim.course_pitch())

	sim.exec_pending()

	assert_vector(Vector2(sim.course_heading(), sim.course_pitch())).is_equal(live)
	assert_array(sim.take_events()).is_empty()


# --- The autopilot off drops the pending set -------------------------------------

func test_switching_the_drives_autopilot_off_drops_the_pending_set_and_says_so() -> void:
	var sim := _sim(true)
	var live := Vector2(sim.course_heading(), sim.course_pitch())
	sim.set_course(30.0, 45.0)
	sim.take_events()

	sim.set_autopilot(DiveSimulation.STATION_DRIVE, false)

	assert_bool(sim.has_pending()).is_false()
	assert_vector(Vector2(sim.course_heading(), sim.course_pitch())).is_equal(live)
	var dropped := _of(sim.take_events(), &"pending_dropped")
	assert_int(dropped.size()).is_equal(1)
	assert_str(String(dropped[0].cause)).is_equal(String(DiveSimulation.AUTOPILOT_OFF_BY_SWITCH))


func test_a_command_that_lets_the_drives_autopilot_go_drops_the_pending_set_too() -> void:
	var sim := _sim(true)
	sim.set_attended(DiveSimulation.STATION_DRIVE, true)
	sim.set_course(30.0, 45.0)
	sim.take_events()

	sim.nudge_pitch(1.0)

	assert_bool(sim.has_pending()).is_false()
	var dropped := _of(sim.take_events(), &"pending_dropped")
	assert_int(dropped.size()).is_equal(1)
	assert_str(String(dropped[0].cause)).is_equal(String(DiveSimulation.AUTOPILOT_OFF_BY_COMMAND))


func test_switching_off_with_nothing_pending_says_nothing_of_it() -> void:
	var sim := _sim(true)

	sim.set_autopilot(DiveSimulation.STATION_DRIVE, false)

	assert_array(_of(sim.take_events(), &"pending_dropped")).is_empty()


func test_once_the_autopilot_is_off_the_course_acts_at_once_again() -> void:
	var sim := _sim(true)
	sim.set_course(30.0, 45.0)
	sim.set_autopilot(DiveSimulation.STATION_DRIVE, false)

	sim.set_course(60.0, 10.0)

	assert_float(sim.course_heading()).is_equal(60.0)
	assert_bool(sim.has_pending()).is_false()


# --- Levers act at once ---------------------------------------------------------

func test_throttle_and_steering_effort_act_at_once_and_leave_the_autopilot_and_its_pending_set() -> void:
	var sim := _sim(true)
	sim.set_course(30.0, 45.0)
	sim.take_events()

	sim.set_power(0.8)
	sim.set_steering_effort(0.2)

	assert_float(sim.power()).is_equal(0.8)
	assert_float(sim.steering_effort()).is_equal(0.2)
	assert_bool(sim.autopilot(DiveSimulation.STATION_DRIVE)).is_true()
	assert_bool(sim.has_pending()).is_true()
	assert_array(_of(sim.take_events(), &"autopilot_off")).is_empty()


func test_back_to_the_course_leaves_the_autopilot_engaged() -> void:
	var sim := _sim(true)

	sim.end_override()

	assert_bool(sim.autopilot(DiveSimulation.STATION_DRIVE)).is_true()

