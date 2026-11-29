# Quiet Ship as a calm, ordered power-down (#177): its shed in order over
# about two seconds and its restore in reverse, the Drive's own priority, and
# a planned low power that reports rather than warns, tested at the
# simulation's interface.
# Assert relationships, never tuned constants (ADR 0001).
extends GdUnitTestSuite

## The systems Quiet Ship sheds, in the order the design gives.
const _SHED_ORDER: Array[StringName] = [&"fabricator", &"habitat_lights", &"bore", &"comms"]
## The systems that stay up through it.
const _KEPT: Array[StringName] = [&"arm", &"navigation", &"thermal", &"reactor"]
const _STEP_S := 0.05


func _sim() -> DiveSimulation:
	var sim := DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock()))
	sim.set_power(1.0)
	DiveTestKit.run(sim, 2.0, 0.5)
	sim.take_events()
	return sim


## Runs in short steps until `done` holds of the simulation, noting the dive
## time at which each system in `systems` first reads `switched_on`, and the
## &"power_stepped" events raised. Gives back {times, events, seconds}.
func _watch(sim: DiveSimulation, systems: Array[StringName], switched_on: bool) -> Dictionary:
	var times := {}
	var events: Array = []
	var seconds := 0.0
	for i in 400:
		sim.advance(_STEP_S)
		seconds += _STEP_S
		for event in sim.take_events():
			if event.type == &"power_stepped":
				events.append(event)
		for system in systems:
			if not times.has(system) and sim.power_switched_on(system) == switched_on:
				times[system] = seconds
		if times.size() == systems.size():
			break
	return {times = times, events = events, seconds = seconds}


func test_quiet_ship_sheds_the_fabricator_the_lights_the_bore_station_then_comms_in_turn() -> void:
	var sim := _sim()
	sim.set_quiet_ship(true)
	var watched := _watch(sim, _SHED_ORDER, false)

	assert_int(watched.times.size()).is_equal(_SHED_ORDER.size())
	for i in range(1, _SHED_ORDER.size()):
		assert_float(watched.times[_SHED_ORDER[i]]).override_failure_message(
				"%s went before %s" % [_SHED_ORDER[i], _SHED_ORDER[i - 1]]).is_greater(
				watched.times[_SHED_ORDER[i - 1]])
	# One sound's worth each: a step event for every system shed.
	assert_int(watched.events.size()).is_equal(_SHED_ORDER.size())
	for event in watched.events:
		assert_bool(event.shedding).is_true()
	assert_int(sim.powered_to()).is_equal(1)


func test_the_shed_is_over_in_seconds_far_sooner_than_the_head_spins_down() -> void:
	var sim := _sim()
	sim.set_quiet_ship(true)
	var watched := _watch(sim, _SHED_ORDER, false)

	assert_float(sim.head_activity()).is_greater(0.0)
	assert_float(watched.times[&"comms"] - watched.times[&"fabricator"]).is_greater(0.0)


func test_leaving_quiet_ship_restores_the_systems_in_reverse() -> void:
	var sim := _sim()
	sim.set_quiet_ship(true)
	_watch(sim, _SHED_ORDER, false)
	sim.set_quiet_ship(false)
	var reverse := _SHED_ORDER.duplicate()
	reverse.reverse()
	var watched := _watch(sim, reverse, true)

	for i in range(1, reverse.size()):
		assert_float(watched.times[reverse[i]]).is_greater(watched.times[reverse[i - 1]])
	for event in watched.events:
		assert_bool(event.shedding).is_false()
	assert_int(watched.events.size()).is_equal(reverse.size())


func test_the_arm_the_reactor_thermal_and_navigation_stay_up_through_the_shed() -> void:
	var sim := _sim()
	sim.set_quiet_ship(true)
	for i in 200:
		sim.advance(_STEP_S)
		for system in _KEPT:
			assert_bool(sim.power_switched_on(system)).override_failure_message(
					"%s was switched off at Quiet Ship" % system).is_true()


func test_the_bore_station_shutters_only_as_the_shed_reaches_it() -> void:
	var sim := _sim()
	sim.set_quiet_ship(true)
	sim.advance(_STEP_S)
	assert_bool(sim.power_switched_on(&"fabricator")).is_false()
	assert_bool(sim.shuttered()).is_false()

	_watch(sim, [&"bore"], false)
	assert_bool(sim.shuttered()).is_true()


func test_reversing_quiet_ship_midway_brings_back_only_what_was_shed() -> void:
	var sim := _sim()
	sim.set_quiet_ship(true)
	_watch(sim, [&"habitat_lights"], false)
	assert_bool(sim.power_switched_on(&"comms")).is_true()
	sim.set_quiet_ship(false)
	var watched := _watch(sim, [&"fabricator"], true)

	assert_bool(sim.power_switched_on(&"habitat_lights")).is_true()
	assert_int(watched.events.size()).is_equal(2)


func test_the_drive_is_priority_two_and_fed_before_the_systems_below_it() -> void:
	var sim := _sim()
	assert_int(sim.power_priority(&"drive")).is_equal(2)
	# The Drive at full beside Thermal pumping hard into the Column asks more
	# than the running Reactor gives: the systems below the Drive go short
	# while it is still fed, and those above it are not.
	sim.set_heat_split(1.0)
	var short_below := false
	for i in 200:
		sim.advance(_STEP_S)
		if sim.drive_supplied() < 1.0:
			short_below = true
			assert_float(sim.power_supplied_to(&"drive")).is_greater(0.0)
			assert_float(sim.power_supplied_to(&"fabricator")).is_equal(0.0)
			assert_float(sim.power_supplied_to(&"comms")).is_equal(1.0)
			assert_float(sim.thermal_supplied()).is_equal(1.0)
	assert_bool(short_below).override_failure_message("nothing ever went short").is_true()


func test_quiet_ship_still_halts_the_vessel() -> void:
	var sim := _sim()
	assert_float(sim.speed()).is_greater(0.0)
	sim.set_quiet_ship(true)
	DiveTestKit.run(sim, 10.0, 0.1)

	assert_float(sim.speed()).is_equal(0.0)
	assert_float(sim.drive_draw()).is_equal(0.0)


func test_a_station_short_at_quiet_ship_only_reports_and_leaves_the_time_rate_free() -> void:
	var sim := _sim()
	sim.set_heat_split(1.0)  # The pumps ask more than the idle Reactor gives.
	sim.set_quiet_ship(true)
	DiveTestKit.run(sim, 10.0, 0.1)

	assert_float(sim.thermal_supplied()).is_less(1.0)
	assert_bool(sim.planned_low_power()).is_true()
	assert_str(sim.call_reason(DiveSimulation.STATION_THERMAL)).is_equal("starved")
	assert_bool(sim.call_warns(DiveSimulation.STATION_THERMAL)).is_false()
	sim.set_time_rate(8.0)
	assert_float(sim.time_rate()).is_greater(1.0)


func test_the_plan_ends_once_the_head_is_back_up_and_every_system_restored() -> void:
	var sim := _sim()
	sim.set_quiet_ship(true)
	DiveTestKit.run(sim, 10.0, 0.1)
	sim.set_quiet_ship(false)
	DiveTestKit.run(sim, 10.0, 0.1)

	assert_float(sim.head_activity()).is_equal(1.0)
	assert_int(sim.powered_to()).is_equal(5)
	assert_bool(sim.planned_low_power()).is_false()


func test_a_planned_low_power_warns_once_the_reactor_gives_less_than_the_habitat_needs() -> void:
	var sim := _sim()
	sim.set_heat_split(1.0)
	sim.set_quiet_ship(true)
	DiveTestKit.run(sim, 10.0, 0.1)
	assert_bool(sim.call_warns(DiveSimulation.STATION_THERMAL)).is_false()

	# An unsteady plasma lowers the idle Reactor's output under the need.
	for i in 200:
		DiveTestKit.tune(sim, DiveSimulation.CHANNEL_ACTIVE,
				DiveTestKit.wobble(sim) + Vector2(0.0, 3.0 * sim.band()))
		sim.advance(0.1)
		if sim.reactor_output() < sim.habitat_power_need():
			break
	assert_float(sim.reactor_output()).is_less(sim.habitat_power_need())
	assert_bool(sim.planned_low_power()).is_false()
	assert_bool(sim.call_warns(DiveSimulation.STATION_THERMAL)).is_true()


func test_the_head_spinning_back_up_after_quiet_ship_is_still_planned() -> void:
	var sim := _sim()
	sim.set_quiet_ship(true)
	DiveTestKit.run(sim, 10.0, 0.1)
	sim.set_quiet_ship(false)
	sim.advance(0.1)

	assert_float(sim.head_activity()).is_less(1.0)
	assert_bool(sim.planned_low_power()).is_true()
