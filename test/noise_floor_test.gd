# The vessel's own noise floor and a pulse's clarity over it, tested at the
# simulation's interface. Assert relationships, never tuned constants
# (ADR 0001).
extends GdUnitTestSuite

## An echo of middling strength, for comparing how clearly it is heard.
const _ECHO := 0.3


func _layout() -> MediumLayout:
	return MediumLayout.layered([[0.0, DiveTestKit.soft()], [80.0, DiveTestKit.basalt(4.0, 1.0, 0.02)]])


func _sim() -> DiveSimulation:
	var sim := DiveSimulation.new(_layout())
	sim.set_power(1.0)
	return sim


## Quiet Ship on until the Head idles, then a moment more.
func _go_quiet(sim: DiveSimulation) -> void:
	sim.set_quiet_ship(true)
	for i in 600:
		sim.advance(0.1)
		if sim.speed() == 0.0 and sim.noise() == 0.0:
			break
	sim.advance(0.5)


func _total_confidence(sim: DiveSimulation, pulses: int) -> float:
	var total := 0.0
	for i in pulses:
		sim.pulse()
		sim.advance(0.1)
	for point in sim.points():
		total += point.confidence
	return total


func test_quiet_is_never_silence() -> void:
	var sim := _sim()
	_go_quiet(sim)

	assert_float(sim.noise()).is_equal(0.0)
	assert_float(sim.noise_floor()).is_greater(0.0)


func test_a_moving_head_is_by_far_the_loudest_thing_aboard() -> void:
	var under_way := DiveTestKit.run(_sim(), 5.0, 0.5)
	var quiet := _sim()
	quiet.set_power_priority(&"fabricator", 1)
	quiet.set_power_priority(&"bore", 1)
	quiet.set_power_priority(&"habitat_lights", 1)
	quiet.set_power_priority(&"comms", 1)
	_go_quiet(quiet)

	# Everything but the moving Head, all kept running, is quieter than the
	# Head alone.
	assert_float(under_way.noise()).is_greater(quiet.noise_floor())
	assert_float(under_way.noise_floor()).is_greater(under_way.noise())


func test_keeping_a_system_up_through_quiet_ship_makes_the_vessel_louder() -> void:
	var quiet := _sim()
	var kept := _sim()
	kept.set_power_priority(&"fabricator", 1)
	_go_quiet(quiet)
	_go_quiet(kept)

	assert_float(kept.noise_floor()).is_greater(quiet.noise_floor())


func test_a_louder_vessel_gives_a_noisier_pulse() -> void:
	var quiet := _sim()
	var louder := _sim()
	for system in [&"fabricator", &"bore", &"comms"]:
		louder.set_power_priority(system, 1)
	_go_quiet(quiet)
	_go_quiet(louder)

	assert_float(louder.echo_clarity(_ECHO)).is_less(quiet.echo_clarity(_ECHO))
	assert_float(_total_confidence(louder, 3)).is_less(_total_confidence(quiet, 3))


func test_an_under_way_pulse_is_heard_less_clearly_than_a_quiet_one() -> void:
	var under_way := DiveTestKit.run(_sim(), 5.0, 0.5)
	var quiet := _sim()
	_go_quiet(quiet)

	assert_float(under_way.echo_clarity(_ECHO)).is_less(quiet.echo_clarity(_ECHO))


func test_a_stronger_echo_is_heard_more_clearly_through_the_same_noise() -> void:
	var sim := DiveTestKit.run(_sim(), 5.0, 0.5)

	assert_float(sim.echo_clarity(_ECHO * 2.0)).is_greater(sim.echo_clarity(_ECHO))
	assert_float(sim.echo_clarity(0.0)).is_equal(0.0)


func test_a_better_pulse_module_hears_cleanly_through_more_noise() -> void:
	# The same louder vessel, two pulse modules.
	var first := _sim()
	var better := _sim()
	better.fit_pulse_module(2)
	for sim in [first, better]:
		sim.set_power_priority(&"fabricator", 1)
		_go_quiet(sim)
	var quiet_first := _sim()
	_go_quiet(quiet_first)

	assert_float(better.noise_floor()).is_equal_approx(first.noise_floor(), 1e-9)
	assert_float(better.echo_clarity(_ECHO)).is_greater(first.echo_clarity(_ECHO))
	# Through the louder vessel it hears better than the first grade through
	# the quiet one.
	assert_float(better.echo_clarity(_ECHO)).is_greater(quiet_first.echo_clarity(_ECHO))
	assert_float(_total_confidence(better, 3)).is_greater(_total_confidence(first, 3))


func test_a_better_pulse_module_is_kept_into_the_next_dive() -> void:
	var first := _sim()
	var better := _sim()
	better.fit_pulse_module(3)
	better.new_dive()
	first.new_dive()
	for sim in [first, better]:
		sim.set_power(1.0)
		DiveTestKit.run(sim, 5.0, 0.5)

	assert_float(better.echo_clarity(_ECHO)).is_greater(first.echo_clarity(_ECHO))
