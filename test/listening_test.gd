# Listening: the Head's own cutting heard back off the next Boundary, tested
# at the simulation's interface. Assert relationships, never tuned constants
# (ADR 0001).
extends GdUnitTestSuite

## Depth of the test layouts' one Boundary, metres: the vessel starts at the
## surface diving straight down, so it is this far off when a dive begins.
const BOUNDARY_M := 260.0
## Rock that carries sound well, and rock that carries it worse.
const CARRIES_WELL := 0.9
const CARRIES_WORSE := 0.4


## Diving straight down at this power through soft rock carrying sound this
## well, toward one Boundary into hard rock.
func _dive(power := 1.0, carrying := CARRIES_WELL) -> DiveSimulation:
	var sim := DiveSimulation.new(MediumLayout.layered([[0.0, DiveTestKit.soft(carrying)],
			[BOUNDARY_M, DiveTestKit.hard(carrying)]]))
	sim.set_power(power)
	return sim


## Metres still to go to the Boundary (the dive goes straight down).
func _to_go(sim: DiveSimulation) -> float:
	return BOUNDARY_M - sim.depth()


## Runs until the Boundary is no more than `metres` off.
func _run_to(sim: DiveSimulation, metres: float) -> void:
	for i in 20000:
		if _to_go(sim) <= metres:
			return
		sim.advance(0.1)


func test_nearer_a_boundary_listening_places_it_more_surely() -> void:
	var sim := _dive()
	_run_to(sim, 110.0)
	var far := sim.listening()
	var far_truth := _to_go(sim)
	_run_to(sim, 35.0)
	var near := sim.listening()
	var near_truth := _to_go(sim)
	assert_float(near_truth).is_less_equal(35.0)

	assert_bool(far.hears()).is_true()
	assert_bool(near.hears()).is_true()
	assert_float(near.doubt).is_less(far.doubt)
	assert_float(near.confidence).is_greater(far.confidence)
	# The truth lies inside what it hears, both times.
	assert_float(absf(far.metres - far_truth)).is_less_equal(far.doubt)
	assert_float(absf(near.metres - near_truth)).is_less_equal(near.doubt)


## Metres still to go when listening first hears the Boundary on this dive:
## 0 when it never does.
func _first_heard(sim: DiveSimulation) -> float:
	for i in 20000:
		if sim.listening().hears():
			return _to_go(sim)
		if _to_go(sim) <= 0.0:
			return 0.0
		sim.advance(0.1)
	return 0.0


func test_it_hears_further_in_rock_that_carries_sound_better() -> void:
	var well := _first_heard(_dive(1.0, CARRIES_WELL))
	var worse := _first_heard(_dive(1.0, CARRIES_WORSE))

	assert_float(worse).is_greater(0.0)
	assert_float(well).is_greater(worse)


func test_the_harder_the_head_cuts_the_further_and_surer_it_hears() -> void:
	var hard := _dive(1.0)
	var gentle := _dive(0.3)

	assert_float(_first_heard(hard)).is_greater(_first_heard(_dive(0.3)))
	_run_to(hard, 50.0)
	_run_to(gentle, 50.0)
	assert_float(hard.listening_reach()).is_greater(gentle.listening_reach())
	assert_float(hard.listening().confidence).is_greater(gentle.listening().confidence)


func test_it_hears_nothing_at_idle() -> void:
	var sim := _dive()
	_run_to(sim, 60.0)
	assert_bool(sim.listening().hears()).is_true()

	sim.set_power(0.0)
	DiveTestKit.run(sim, 10.0, 0.1)

	assert_bool(sim.listening().hears()).is_false()
	assert_float(sim.listening_reach()).is_equal(0.0)


func test_it_hears_nothing_in_quiet_ship() -> void:
	var sim := _dive()
	_run_to(sim, 60.0)

	sim.set_quiet_ship(true)
	DiveTestKit.run(sim, 30.0, 0.1)

	assert_bool(sim.listening().hears()).is_false()


func test_it_hears_nothing_in_a_glide() -> void:
	var sim := _dive()
	_run_to(sim, 120.0)
	assert_bool(sim.listening().hears()).is_true()

	sim.plot_glide(100.0)
	sim.start_glide()
	var heard_in_glide := false
	var glided := false
	for i in 600:
		sim.advance(0.1)
		if sim.gliding():
			glided = true
			heard_in_glide = heard_in_glide or sim.listening().hears()

	assert_bool(glided).is_true()
	assert_bool(heard_in_glide).is_false()


func test_a_crew_that_never_pulses_reaches_the_boundary_warning_with_a_guess_in_standby() -> void:
	var sim := _dive()
	assert_bool(sim.beam_pulsing()).is_false()
	assert_bool(is_nan(sim.wobble_ahead_frequency())).is_true()

	assert_dict(DiveTestKit.run_until(sim, &"boundary_approaching", 2000.0)).is_not_empty()

	assert_int(sim.pulses_sent()).is_equal(0)
	assert_bool(is_nan(sim.wobble_ahead_frequency())).is_false()
	assert_float(sim.wobble_ahead_confidence()).is_greater(0.0)
	assert_bool(is_inf(sim.boundary_countdown())).is_false()


func test_one_pulse_firms_standbys_guess_more_than_listenings_whole_approach() -> void:
	var listened := _dive()
	var most_heard := 0.0
	for i in 20000:
		if _to_go(listened) <= 1.0:
			break
		listened.advance(0.1)
		most_heard = maxf(most_heard, listened.wobble_ahead_confidence())
	var pulsed := _dive()
	_run_to(pulsed, 140.0)
	pulsed.set_power(0.0)
	DiveTestKit.run(pulsed, 10.0, 0.1)
	assert_float(pulsed.wobble_ahead_confidence()).is_equal(0.0)
	pulsed.pulse()
	pulsed.advance(0.1)

	assert_float(most_heard).is_greater(0.0)
	assert_float(pulsed.wobble_ahead_confidence()).is_greater(most_heard)


func test_it_hears_whether_the_next_rock_is_harder_or_softer() -> void:
	var into_hard := _dive()
	var into_soft := DiveSimulation.new(MediumLayout.layered([[0.0, DiveTestKit.hard(CARRIES_WELL)],
			[BOUNDARY_M, DiveTestKit.soft(CARRIES_WELL)]]))
	into_soft.set_power(1.0)
	_first_heard(into_hard)
	_first_heard(into_soft)

	assert_int(into_hard.listening().harder).is_equal(1)
	assert_int(into_soft.listening().harder).is_equal(-1)


func test_it_hears_the_boundarys_shape_square_to_its_line_while_far_and_its_true_lie_as_it_nears() -> void:
	# A Boundary leaning off square to the Head's line, heard from far and near.
	var lie := Vector3(0.5, 1.0, 0.0).normalized()
	var far := Listening.new()
	var near := Listening.new()
	far.hear(1.0, CARRIES_WELL, Vector3.ZERO, Vector3.DOWN, 120.0, lie, 0.5, 3)
	near.hear(1.0, CARRIES_WELL, Vector3.ZERO, Vector3.DOWN, 10.0, lie, 0.5, 3)
	var far_shape := far.heard()
	var near_shape := near.heard()

	assert_bool(far_shape.hears()).is_true()
	assert_bool(near_shape.hears()).is_true()
	for shape in [far_shape, near_shape]:
		assert_float(shape.normal.length()).is_equal_approx(1.0, 1e-5)
		assert_float(shape.normal.dot(Vector3.DOWN)).is_less(0.0)  # It faces the Head.
	assert_float(near_shape.normal.angle_to(lie)).is_less(far_shape.normal.angle_to(lie))
	assert_float(far_shape.normal.angle_to(Vector3.UP)).is_less(near_shape.normal.angle_to(Vector3.UP))
	# The echo comes back off a wider patch the further it is.
	assert_float(far_shape.extent).is_greater(near_shape.extent)


func test_the_shape_it_hears_faces_the_head_whichever_way_the_boundary_is_given() -> void:
	var lie := Vector3(0.5, 1.0, 0.0).normalized()
	var up := Listening.new()
	var down := Listening.new()
	up.hear(1.0, CARRIES_WELL, Vector3.ZERO, Vector3.DOWN, 10.0, lie, 0.5, 3)
	down.hear(1.0, CARRIES_WELL, Vector3.ZERO, Vector3.DOWN, 10.0, -lie, 0.5, 3)

	assert_bool(up.heard().normal.is_equal_approx(down.heard().normal)).is_true()
