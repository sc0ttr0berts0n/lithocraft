# The next Boundary as Navigation's one scope reads it (#246): how far off it
# lies once listening or an echo has found it, and the expected crossing, its
# unsureness wide on listening alone and tight once echoes firm it. Tested at
# the simulation's interface. Assert relationships, never tuned constants
# (ADR 0001).
extends GdUnitTestSuite

## Depth of the test layout's one Boundary, metres: the vessel starts at the
## surface diving straight down.
const BOUNDARY_M := 260.0


func _dive() -> DiveSimulation:
	var sim := DiveSimulation.new(MediumLayout.layered([[0.0, DiveTestKit.soft(0.9)],
			[BOUNDARY_M, DiveTestKit.hard(0.9)]]))
	sim.set_power(1.0)
	return sim


func _to_go(sim: DiveSimulation) -> float:
	return BOUNDARY_M - sim.depth()


func _run_to(sim: DiveSimulation, metres: float) -> void:
	for i in 20000:
		if _to_go(sim) <= metres:
			return
		sim.advance(0.1)


func test_nothing_has_found_the_next_boundary_while_it_is_far_and_never_pulsed() -> void:
	var sim := _dive()
	DiveTestKit.run(sim, 2.0, 0.1)

	assert_bool(sim.listening().hears()).is_false()
	assert_float(sim.boundary_ahead_m()).is_equal(INF)
	assert_bool(sim.expected_crossing().is_finite()).is_false()


func test_once_listening_hears_it_its_distance_and_the_crossing_are_known_the_truth_inside_the_doubt() -> void:
	var sim := _dive()
	_run_to(sim, 60.0)

	var ahead := sim.boundary_ahead_m()
	assert_float(ahead).is_less(INF)
	assert_float(absf(ahead - _to_go(sim))).is_less_equal(sim.boundary_ahead_doubt_m())
	var crossing := sim.expected_crossing()
	assert_bool(crossing.is_finite()).is_true()
	# Straight down: the crossing lies below the Head, about as far as the Boundary.
	assert_float(crossing.y).is_less(sim.head_position().y)
	assert_float(absf(-crossing.y - BOUNDARY_M)).is_less_equal(sim.expected_crossing_doubt_m())


func test_echoes_firm_the_crossing_tighter_than_listening_alone() -> void:
	var listened := _dive()
	_run_to(listened, 100.0)
	var pulsed := _dive()
	_run_to(pulsed, 100.0)
	# A burst of pulses on the approach, as the crew hammers it for a tighter look.
	for i in 6:
		pulsed.pulse()
		DiveTestKit.run(pulsed, 1.0, 0.1)
		DiveTestKit.run(listened, 1.0, 0.1)

	assert_bool(listened.expected_crossing().is_finite()).is_true()
	assert_bool(pulsed.expected_crossing().is_finite()).is_true()
	assert_float(pulsed.expected_crossing_doubt_m()).is_less(listened.expected_crossing_doubt_m())


func test_no_crossing_is_expected_in_a_glide() -> void:
	var sim := _dive()
	_run_to(sim, 120.0)
	assert_bool(sim.expected_crossing().is_finite()).is_true()

	sim.plot_glide(100.0)
	sim.start_glide()
	var seen_in_glide := false
	for i in 600:
		sim.advance(0.1)
		if sim.gliding():
			seen_in_glide = seen_in_glide or sim.expected_crossing().is_finite()

	assert_bool(seen_in_glide).is_false()
