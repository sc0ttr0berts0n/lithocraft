# The Lithocraft's roll about its Bore (#204), tested at the simulation's
# interface: held upright to gravity by default, rolled by the Drive's roll
# nudges in any attitude, in the Crawl and the Glide, and put back upright.
# Assert relationships, never tuned constants (ADR 0001).
extends GdUnitTestSuite

const NEAR := 1e-4


## A Lithocraft that has turned from its dive to travel level, heading 0,
## with the Drive attended. Thermal's autopilot keeps the hull whole.
func _level() -> DiveSimulation:
	var sim := DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock(1.0)))
	sim.set_power(1.0)
	sim.set_autopilot(DiveSimulation.STATION_THERMAL, true)
	sim.set_course(0.0, 0.0)
	DiveTestKit.run(sim, 3000.0)
	sim.set_attended(DiveSimulation.STATION_DRIVE, true)
	return sim


## A Lithocraft at the surface, Head straight down, the Drive attended.
func _diving() -> DiveSimulation:
	var sim := DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock(1.0)))
	sim.set_attended(DiveSimulation.STATION_DRIVE, true)
	return sim


## Long enough for any roll to finish, however fast it is tuned.
func _settle(sim: DiveSimulation) -> void:
	DiveTestKit.run(sim, 60.0, 0.1)


## The compass heading of a level direction, degrees -180..180.
func _compass(way: Vector3) -> float:
	return rad_to_deg(atan2(way.x, -way.z))


# --- Upright by default -------------------------------------------------------

func test_a_dive_starts_held_upright() -> void:
	var sim := _diving()

	assert_bool(sim.held_upright()).is_true()
	assert_float(sim.roll()).is_equal_approx(0.0, NEAR)


func test_upright_and_level_the_top_is_up_and_the_crew_fall_to_the_underside() -> void:
	var sim := _level()

	assert_float(sim.roll()).is_equal_approx(0.0, 0.5)
	assert_float(sim.vessel_top().dot(Vector3.UP)).is_greater(0.999)
	assert_float(absf(sim.vessel_right().y)).is_less(0.01)
	var down := sim.felt_acceleration().normalized()
	assert_float(down.dot(DiveSimulation.TOWARD_UNDERSIDE)).is_greater(0.99)


func test_the_top_and_right_are_square_to_the_way_the_head_points() -> void:
	for sim in [_diving(), _level()]:
		assert_float(sim.vessel_top().dot(sim.heading())).is_equal_approx(0.0, NEAR)
		assert_float(sim.vessel_right().dot(sim.heading())).is_equal_approx(0.0, NEAR)
		assert_float(sim.vessel_right().dot(sim.vessel_top())).is_equal_approx(0.0, NEAR)


# --- Rolled off upright --------------------------------------------------------

func test_off_vertical_a_roll_nudge_rolls_the_vessel_that_way_and_leaves_upright() -> void:
	for direction: float in [1.0, -1.0]:
		var sim := _level()

		sim.nudge_roll(direction)
		_settle(sim)

		assert_bool(sim.held_upright()).is_false()
		assert_float(sim.roll() * direction).is_greater(0.0)
		assert_float(absf(sim.roll())).is_equal_approx(sim.roll_nudge_degrees(), 0.5)


func test_it_rolls_at_a_limited_rate() -> void:
	var sim := _level()
	for i in 4:
		sim.nudge_roll(1.0)

	sim.advance(0.1)
	var early := sim.roll()
	_settle(sim)

	assert_float(early).is_greater(0.0)
	assert_float(early).is_less(sim.roll())


func test_rolled_right_the_crew_fall_toward_the_right_side() -> void:
	var sim := _level()
	for i in 2:
		sim.nudge_roll(1.0)
	_settle(sim)

	var felt := sim.felt_acceleration()

	assert_float(felt.x).is_greater(0.0)
	assert_float(felt.y).is_less(0.0)
	# Gravity is no stronger for the roll.
	assert_float(felt.length()).is_equal_approx(_level().felt_acceleration().length(), 0.01)


func test_a_roll_never_turns_the_way_the_head_points() -> void:
	var rolled := _level()
	var upright := _level()
	for i in 3:
		rolled.nudge_roll(-1.0)

	for sim in [rolled, upright]:
		DiveTestKit.run(sim, 30.0, 0.1)

	assert_vector(rolled.heading()).is_equal_approx(upright.heading(), Vector3.ONE * NEAR)
	assert_vector(rolled.head_position()).is_equal_approx(upright.head_position(), Vector3.ONE * 0.01)


func test_the_roll_holds_off_upright_through_a_turn() -> void:
	var sim := _level()
	sim.nudge_roll(1.0)
	_settle(sim)
	var held := sim.roll()

	sim.set_course(90.0, 20.0)
	DiveTestKit.run(sim, 300.0)

	assert_float(sim.roll()).is_equal_approx(held, 0.5)


func test_putting_the_default_back_rolls_it_upright_again() -> void:
	var sim := _level()
	for i in 3:
		sim.nudge_roll(1.0)
	_settle(sim)

	sim.hold_upright()
	_settle(sim)

	assert_bool(sim.held_upright()).is_true()
	assert_float(sim.roll()).is_equal_approx(0.0, 0.5)


func test_engaging_the_drive_s_autopilot_puts_the_default_back() -> void:
	var sim := _level()
	sim.nudge_roll(1.0)

	sim.set_autopilot(DiveSimulation.STATION_DRIVE, true)

	assert_bool(sim.held_upright()).is_true()


func test_a_roll_nudge_is_the_crew_at_the_drive_taking_its_controls() -> void:
	var sim := _level()
	sim.set_autopilot(DiveSimulation.STATION_DRIVE, true)
	sim.take_events()

	sim.nudge_roll(1.0)

	assert_bool(sim.autopilot(DiveSimulation.STATION_DRIVE)).is_false()
	assert_array(DiveTestKit.types(sim.take_events())).contains([&"autopilot_off"])


func test_with_nobody_at_the_drive_a_roll_nudge_does_nothing() -> void:
	var sim := _level()
	sim.set_attended(DiveSimulation.STATION_DRIVE, false)

	sim.nudge_roll(1.0)
	_settle(sim)

	assert_bool(sim.held_upright()).is_true()
	assert_float(sim.roll()).is_equal_approx(0.0, 0.5)


# --- Straight up or down --------------------------------------------------------

func test_straight_down_a_roll_turns_the_lean_and_the_vessel_rolls_its_top_to_it() -> void:
	for direction: float in [1.0, -1.0]:
		var sim := _diving()
		var lean := sim.lean()
		var steered := Vector2(sim.steered_heading(), sim.steered_pitch())

		sim.nudge_roll(direction)
		_settle(sim)

		var turned := wrapf(sim.lean() - lean, -180.0, 180.0)
		assert_float(turned * direction).is_greater(0.0)
		# The top faces the Lean, so the vessel has rolled the same way.
		assert_float(wrapf(_compass(sim.vessel_top()) - sim.lean(), -180.0, 180.0)).is_equal_approx(0.0, 0.5)
		assert_float(sim.roll() * direction).is_greater(0.0)
		# The Drive steers for what it did, straight down, and upright holds.
		assert_vector(Vector2(sim.steered_heading(), sim.steered_pitch())).is_equal(steered)
		assert_bool(sim.overriding()).is_false()
		assert_bool(sim.held_upright()).is_true()


func test_straight_down_upright_the_top_faces_onward_along_the_heading() -> void:
	var sim := _diving()

	assert_float(wrapf(_compass(sim.vessel_top()) - sim.heading_degrees(), -180.0, 180.0)).is_equal_approx(0.0, NEAR)


func test_pulled_out_of_the_vertical_toward_the_lean_it_comes_out_upright() -> void:
	var sim := DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock(1.0)))
	sim.start_below(100.0)
	sim.set_power(1.0)
	sim.set_autopilot(DiveSimulation.STATION_THERMAL, true)
	sim.set_attended(DiveSimulation.STATION_DRIVE, true)
	for i in 4:
		sim.nudge_roll(1.0)
	_settle(sim)
	assert_float(absf(sim.roll())).is_greater(30.0)

	sim.set_course(sim.lean(), 0.0)
	DiveTestKit.run(sim, 3000.0)

	assert_float(sim.pitch()).is_equal_approx(0.0, 1.0)
	assert_float(sim.roll()).is_equal_approx(0.0, 0.5)
	assert_float(sim.vessel_top().dot(Vector3.UP)).is_greater(0.999)


# --- In a Glide ------------------------------------------------------------------

func test_in_a_glide_a_roll_rolls_the_vessel_and_leaves_the_glide_and_the_lean() -> void:
	var sim := DiveSimulation.new(MediumLayout.layered([[0.0, DiveTestKit.soft()],
			[60.0, DiveTestKit.hard()], [400.0, DiveTestKit.soft()]]))
	sim.start_surveyed()
	sim.set_autopilot(DiveSimulation.STATION_REACTOR, true)
	sim.advance(0.1)
	sim.plot_glide(sim.glide_scan_shows())
	sim.start_glide()
	sim.advance(0.5)
	assert_bool(sim.gliding()).is_true()
	sim.set_attended(DiveSimulation.STATION_DRIVE, true)
	var lean := sim.lean()
	var heading := sim.heading()

	sim.nudge_roll(1.0)
	DiveTestKit.run(sim, 5.0, 0.05)

	assert_bool(sim.held_upright()).is_false()
	assert_float(sim.roll()).is_greater(0.0)
	assert_float(sim.lean()).is_equal(lean)
	assert_float(sim.heading().angle_to(heading)).is_less(deg_to_rad(1.0))


# --- The Beam's aim rolls with the vessel ------------------------------------------

func test_the_beam_s_aim_follows_the_roll() -> void:
	var rolled := _level()
	var upright := _level()
	for i in 6:
		rolled.nudge_roll(1.0)
	_settle(rolled)
	for sim in [rolled, upright]:
		sim.set_beam_aim(0.0, 45.0)

	# Aimed toward the top, rolled well over to the right the Beam looks off
	# to the world's right, less up than upright.
	assert_float(upright.beam_axis().dot(Vector3.UP)).is_greater(0.5)
	assert_float(rolled.beam_axis().dot(Vector3.UP)).is_less(upright.beam_axis().dot(Vector3.UP))
	assert_float(rolled.beam_axis().dot(rolled.vessel_top())).is_equal_approx(
			upright.beam_axis().dot(upright.vessel_top()), NEAR)
	assert_float(rolled.beam_axis().angle_to(rolled.heading())).is_equal_approx(
			upright.beam_axis().angle_to(upright.heading()), NEAR)
