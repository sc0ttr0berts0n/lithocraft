# Each survey record goes up the link as one transmission, all or nothing
# (#178): paid only once all of it is up, held where it is by a pause (Quiet
# Ship), lost by a cut link (stopped, or the tunnel sealing). Tested at the
# simulation's interface; relationships only, never tuned constants.
extends GdUnitTestSuite


## Test values only: rock full of pore space for a glass-lined tunnel, and rock
## with none, which seals it.
func _pumice() -> Medium:
	return Medium.new(&"pumice", 1.0, 0.5, 0.9, 300.0, 1.0, {&"quartz": 1.0}, 0.5)


func _hornfels() -> Medium:
	return Medium.new(&"hornfels", 1.0, 0.5, 0.0, 300.0, 1.0, {&"quartz": 1.0}, 0.5)


## Sealed in from the start, so the slow link has stretches waiting, then
## stopped where it is with a transmission part-way up.
func _sealed_mid_transmission() -> DiveSimulation:
	var sim := DiveSimulation.new(MediumLayout.uniform(_hornfels()))
	sim.set_power(0.5)
	DiveTestKit.run(sim, 300.0)
	sim.set_power(0.0)
	_advance_until(sim, func() -> bool: return _part_way(sim), 100000.0)
	assert_bool(_part_way(sim)).is_true()
	return sim


func _part_way(sim: DiveSimulation) -> bool:
	var record := sim.transmission()
	return record != null and sim.transmission_sent() > 0.0 and sim.transmission_sent() < record.length


func _advance_until(sim: DiveSimulation, condition: Callable, limit: float, step := 1.0) -> float:
	var t := 0.0
	while t < limit and not condition.call():
		sim.advance(step)
		t += step
	return t


func test_a_record_pays_only_once_all_of_its_transmission_is_up() -> void:
	var sim := _sealed_mid_transmission()
	var record := sim.transmission()
	var paid_before := sim.paid()

	_advance_until(sim, func() -> bool: return sim.transmission_sent() > record.length / 2.0, 100000.0)
	assert_object(sim.transmission()).is_same(record)
	assert_float(sim.paid()).is_equal(paid_before)

	_advance_until(sim, func() -> bool: return sim.uploaded_survey().has(record), 100000.0)
	assert_float(sim.paid()).is_equal_approx(paid_before + record.value(), 0.0001)
	assert_object(sim.transmission()).is_not_same(record)


func test_a_pause_holds_the_transmission_and_loses_nothing() -> void:
	var sim := _sealed_mid_transmission()
	var record := sim.transmission()
	# The pause comes once Quiet Ship's shed reaches Comms.
	sim.set_quiet_ship(true)
	_advance_until(sim, func() -> bool: return sim.transmission_paused(), 30.0, 0.05)
	var sent := sim.transmission_sent()
	var paid := sim.paid()
	assert_bool(_part_way(sim)).is_true()

	DiveTestKit.run(sim, 200.0)
	assert_bool(sim.transmission_paused()).is_true()
	assert_float(sim.link_rate()).is_equal(0.0)
	assert_object(sim.transmission()).is_same(record)
	assert_float(sim.transmission_sent()).is_equal(sent)
	assert_float(sim.paid()).is_equal(paid)

	sim.set_quiet_ship(false)
	sim.advance(1.0)
	assert_bool(sim.transmission_paused()).is_false()
	assert_object(sim.transmission()).is_same(record)
	assert_float(sim.transmission_sent()).is_greater(sent)


func test_stopping_the_link_loses_the_transmission_in_flight() -> void:
	var sim := _sealed_mid_transmission()
	var record := sim.transmission()
	var paid := sim.paid()

	sim.set_uploading(false)
	assert_object(sim.transmission()).is_null()
	sim.set_uploading(true)

	# The same record goes again, from its start; it stays aboard, unpaid.
	assert_object(sim.transmission()).is_same(record)
	assert_float(sim.transmission_sent()).is_equal(0.0)
	assert_bool(sim.unsold_survey().has(record)).is_true()
	assert_float(sim.paid()).is_equal(paid)


func test_a_cut_link_pays_later_than_one_left_running() -> void:
	var cut := _sealed_mid_transmission()
	var running := _sealed_mid_transmission()
	cut.set_uploading(false)
	cut.set_uploading(true)
	var record := cut.transmission()

	var cut_took := _advance_until(cut, func() -> bool: return cut.uploaded_survey().has(record), 100000.0)
	var running_took := _advance_until(running,
			func() -> bool: return running.uploaded_survey().size() == cut.uploaded_survey().size(), 100000.0)

	assert_float(cut_took).is_greater(running_took)


func test_the_tunnel_sealing_loses_the_fast_transmission_in_flight() -> void:
	var boundary := 100.0
	var sim := DiveSimulation.new(MediumLayout.layered([[0.0, _pumice()], [boundary, _hornfels()]]))
	sim.set_power(0.5)
	# The link off, so stretches wait aboard, until the Tail is moments from
	# leaving the dense rock behind it.
	sim.set_uploading(false)
	_advance_until(sim, func() -> bool:
		var tail := sim.distance() - sim.vessel_length()
		return sim.speed() > 0.0 and (boundary - tail) / sim.speed() < 2.0, 10000.0, 0.1)
	assert_bool(sim.tunnel_sealed()).is_false()
	sim.set_uploading(true)

	var sent_before := 0.0
	var record: SurveyStretch = null
	while not sim.tunnel_sealed():
		record = sim.transmission()
		sent_before = sim.transmission_sent()
		sim.advance(0.1)
	assert_float(sent_before).is_greater(0.0)
	assert_bool(sim.uploaded_survey().has(record)).is_false()

	# The light up the tunnel is gone and with it what it had carried: the
	# record starts again over sound through the rock.
	assert_object(sim.transmission()).is_same(record)
	assert_float(sim.transmission_sent()).is_less(sent_before)



# Wave 3's seam between #177 and #178: the pause is Comms switched off by Quiet
# Ship's shed, so it follows the shed's order, not the switch.
func test_the_pause_follows_quiet_ships_shed_of_comms() -> void:
	var sim := _sealed_mid_transmission()
	sim.set_quiet_ship(true)
	var paused_while_comms_on := false
	var on_while_comms_off := false
	for i in 60:
		sim.advance(0.1)
		var comms_on := sim.power_switched_on(PowerBudget.COMMS)
		paused_while_comms_on = paused_while_comms_on or (comms_on and sim.transmission_paused())
		on_while_comms_off = on_while_comms_off or (not comms_on and not sim.transmission_paused())
	assert_bool(sim.power_switched_on(PowerBudget.COMMS)).is_false()
	assert_bool(sim.transmission_paused()).is_true()
	assert_bool(paused_while_comms_on).is_false()
	assert_bool(on_while_comms_off).is_false()


func test_comms_shed_sooner_holds_the_transmission_sooner() -> void:
	var late := _sealed_mid_transmission()
	var soon := _sealed_mid_transmission()
	late.set_power_priority(PowerBudget.COMMS, 2)
	soon.set_power_priority(PowerBudget.COMMS, 5)  # The shed starts at the highest.
	late.set_quiet_ship(true)
	soon.set_quiet_ship(true)
	var late_took := _advance_until(late, func() -> bool: return late.transmission_paused(), 30.0, 0.05)
	var soon_took := _advance_until(soon, func() -> bool: return soon.transmission_paused(), 30.0, 0.05)
	assert_bool(late.transmission_paused()).is_true()
	assert_float(soon_took).is_less(late_took)
