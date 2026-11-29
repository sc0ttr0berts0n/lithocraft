# Power priorities: a shortage sheds the lowest first, and Quiet Ship keeps
# priority 1 alone, tested at the simulation's interface.
# Assert relationships, never tuned constants (ADR 0001).
extends GdUnitTestSuite

const _SYSTEMS: Array[StringName] = [&"arm", &"navigation", &"thermal", &"comms", &"bore",
		&"habitat_lights", &"fabricator"]


func _sim() -> DiveSimulation:
	var sim := DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock()))
	sim.set_power(1.0)
	return sim


## Quiet Ship on until the Head idles.
func _idle(sim: DiveSimulation) -> void:
	sim.set_quiet_ship(true)
	for i in 600:
		sim.advance(0.1)
		if sim.head_activity() == 0.0:
			return


## Whether, in the last step, no system was given any power while one of a
## higher priority (a lower number) went short.
func _shed_lowest_first(sim: DiveSimulation) -> bool:
	for kept in _SYSTEMS:
		for shed in _SYSTEMS:
			if sim.power_priority(kept) < sim.power_priority(shed) \
					and sim.power_supplied_to(kept) < 1.0 and sim.power_supplied_to(shed) > 0.0:
				return false
	return true


func _short_and_fed(sim: DiveSimulation) -> Array[int]:
	var short := 0
	var fed := 0
	for system in _SYSTEMS:
		if sim.power_supplied_to(system) < 1.0:
			short += 1
		else:
			fed += 1
	return [short, fed]


func test_every_system_and_the_reactor_has_a_priority_from_one_to_five() -> void:
	var sim := _sim()
	sim.advance(0.1)
	for system in _SYSTEMS + [&"reactor"]:
		assert_int(sim.power_priority(system)).is_between(1, 5)
	assert_int(sim.power_priority(&"reactor")).is_equal(1)


func test_with_power_to_spare_every_system_is_fed() -> void:
	var sim := DiveTestKit.run(_sim(), 5.0, 0.5)

	for system in _SYSTEMS:
		assert_float(sim.power_supplied_to(system)).is_equal(1.0)


func test_a_shortage_sheds_the_lowest_priority_first() -> void:
	# The Head spins up from idle with Thermal pumping hard: the Reactor's
	# output climbs through every shortage from deep to none.
	var sim := _sim()
	sim.set_heat_split(1.0)
	_idle(sim)
	sim.set_quiet_ship(false)
	var partly_shed := 0
	for i in 600:
		sim.advance(0.01)
		assert_bool(_shed_lowest_first(sim)).override_failure_message(
				"a system was fed while one of a higher priority went short").is_true()
		var counts := _short_and_fed(sim)
		if counts[0] > 0 and counts[1] > 0:
			partly_shed += 1
	assert_int(partly_shed).is_greater(1)


func test_a_system_raised_in_priority_is_kept_over_one_lowered() -> void:
	var by_default := _sim()
	var reordered := _sim()
	reordered.set_power_priority(&"fabricator", 2)
	reordered.set_power_priority(&"comms", 5)
	for sim in [by_default, reordered]:
		sim.set_heat_split(1.0)
		_idle(sim)
		sim.set_quiet_ship(false)
	# Find a moment of shortage the default order meets, the Fabricator shed
	# and Comms fed; the reordered one, the same moment, feeds the Fabricator
	# first.
	for i in 600:
		by_default.advance(0.01)
		reordered.advance(0.01)
		if by_default.power_supplied_to(&"comms") == 1.0 and by_default.power_supplied_to(&"fabricator") == 0.0:
			assert_float(reordered.power_supplied_to(&"fabricator")).is_greater(
					reordered.power_supplied_to(&"comms"))
			return
	fail("the default order never fed Comms and shed the Fabricator")


func test_quiet_ship_sheds_everything_below_priority_one() -> void:
	var sim := _sim()
	_idle(sim)
	sim.advance(1.0)

	for system in _SYSTEMS:
		if sim.power_priority(system) == 1:
			assert_float(sim.power_supplied_to(system)).override_failure_message(
					"%s is priority 1 but went short at Quiet Ship" % system).is_equal(1.0)
		else:
			assert_float(sim.power_supplied_to(system)).override_failure_message(
					"%s is below priority 1 but ran at Quiet Ship" % system).is_equal(0.0)


func test_leaving_quiet_ship_brings_every_system_back() -> void:
	var sim := _sim()
	_idle(sim)
	sim.set_quiet_ship(false)
	DiveTestKit.run(sim, 10.0, 0.5)

	for system in _SYSTEMS:
		assert_float(sim.power_supplied_to(system)).is_equal(1.0)


func test_a_system_kept_at_priority_one_runs_through_quiet_ship() -> void:
	var sim := _sim()
	sim.set_power_priority(&"fabricator", 1)
	_idle(sim)
	sim.advance(1.0)

	assert_float(sim.power_supplied_to(&"fabricator")).is_greater(0.0)
	assert_float(sim.power_supplied_to(&"habitat_lights")).is_equal(0.0)


# --- Normal running: the Drive at priority 2 sheds nothing (#191) -------------

func test_the_drive_at_full_power_steering_hard_onto_a_course_sheds_nothing() -> void:
	# Ordinary use: full throttle, full steering effort, a turn from the dive
	# onto a level Course, Thermal at its base draw.
	var sim := _sim()
	sim.set_steering_effort(1.0)
	sim.set_course(90.0, 0.0)
	var steered := false
	for i in 1200:
		sim.advance(0.5)
		steered = steered or sim.steering() > 0.5
		for system in _SYSTEMS:
			assert_float(sim.power_supplied_to(system)).override_failure_message(
					"%s went short in normal running" % system).is_equal(1.0)
		assert_float(sim.drive_supplied()).override_failure_message(
				"the Drive went short in normal running").is_equal(1.0)
	assert_bool(steered).is_true()


func test_steering_hard_at_part_power_still_draws_more_than_steering_gently() -> void:
	var hard := DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock()))
	var gentle := DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock()))
	for sim in [hard, gentle]:
		sim.set_power(0.5)
		sim.set_course(90.0, 0.0)
	hard.set_steering_effort(1.0)
	gentle.set_steering_effort(0.2)
	DiveTestKit.run(hard, 30.0, 0.5)
	DiveTestKit.run(gentle, 30.0, 0.5)

	assert_float(hard.drive_draw()).is_greater(gentle.drive_draw())


func test_thermal_pumping_hard_with_the_drive_at_full_is_a_real_shortage_shedding_below_the_drive() -> void:
	var sim := _sim()
	sim.set_heat_split(1.0)
	DiveTestKit.run(sim, 30.0, 0.5)

	assert_float(sim.power_supplied_to(&"thermal")).is_equal(1.0)
	assert_float(sim.power_supplied_to(&"comms")).is_equal(1.0)
	assert_float(sim.power_supplied_to(&"bore")).is_less(1.0)
	assert_float(sim.power_supplied_to(&"fabricator")).is_less(1.0)
	assert_bool(sim.planned_low_power()).is_false()
