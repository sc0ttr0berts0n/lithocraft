# Comms' QUEUE (#198, #229): the records aboard in the order the link sends
# them, always the crew's: they move one to change what goes up first, or sort
# the whole queue once; it never reorders itself. Tested at the simulation's
# interface; relationships only, never tuned constants.
extends GdUnitTestSuite


## Test values only: rock with no pore space, so the tunnel seals at once and
## the slow link leaves records waiting aboard.
func _sealed_with_records() -> DiveSimulation:
	var dense := Medium.new(&"dense", 1.0, 0.5, 0.0, 300.0, 1.0, {&"quartz": 1.0}, 0.5)
	var sim := DiveSimulation.new(MediumLayout.uniform(dense))
	sim.set_power(0.5)
	DiveTestKit.run(sim, 300.0)
	sim.set_power(0.0)
	assert_int(sim.upload_queue().size()).is_greater(2)
	return sim


func test_the_queue_holds_what_is_aboard_with_the_transmission_first() -> void:
	var sim := _sealed_with_records()
	var queue := sim.upload_queue()
	assert_int(queue.size()).is_equal(sim.unsold_survey().size())
	assert_object(queue[0]).is_same(sim.transmission())


func test_a_sort_orders_the_queue_once() -> void:
	var sim := _sealed_with_records()
	var oldest := sim.upload_queue()
	sim.sort_upload_queue(DiveSimulation.UPLOAD_NEWEST_FIRST)
	var newest := sim.upload_queue()
	assert_object(newest[0]).is_same(oldest.back())
	assert_object(sim.transmission()).is_same(newest[0])
	sim.sort_upload_queue(DiveSimulation.UPLOAD_MOST_VALUABLE_FIRST)
	var valued := sim.upload_queue()
	for i in valued.size() - 1:
		assert_float(valued[i].value()).is_greater_equal(valued[i + 1].value())
	assert_object(sim.transmission()).is_same(valued[0])
	sim.sort_upload_queue(DiveSimulation.UPLOAD_OLDEST_FIRST)
	assert_array(sim.upload_queue()).is_equal(oldest)
	assert_str(String(sim.last_upload_sort())).is_equal(String(DiveSimulation.UPLOAD_OLDEST_FIRST))


## Test values only: a dive still cutting dense rock, so records keep coming
## while the slow link leaves them waiting.
func _recording() -> DiveSimulation:
	var dense := Medium.new(&"dense", 1.0, 0.5, 0.0, 300.0, 1.0, {&"quartz": 1.0}, 0.5)
	var sim := DiveSimulation.new(MediumLayout.uniform(dense))
	sim.set_power(0.5)
	DiveTestKit.run(sim, 300.0)
	assert_int(sim.upload_queue().size()).is_greater(2)
	return sim


## Runs until another record is aboard; the queue as it then stands.
func _after_a_new_record(sim: DiveSimulation) -> Array[SurveyStretch]:
	var count := sim.unsold_survey().size()
	while sim.unsold_survey().size() <= count:
		sim.advance(1.0)
	return sim.upload_queue()


func test_records_arriving_never_reorder_those_waiting() -> void:
	var sim := _recording()
	var before := sim.upload_queue()
	var after := _after_a_new_record(sim)
	var newest: SurveyStretch = sim.unsold_survey().back()
	# Those still waiting keep their order; the new one is at the foot.
	assert_array(after.filter(func(r: SurveyStretch) -> bool: return r != newest)) \
			.is_equal(before.filter(func(r: SurveyStretch) -> bool: return after.has(r)))
	assert_object(after.back()).is_same(newest)


func test_records_arriving_after_a_sort_do_not_reorder_the_queue() -> void:
	for rule: StringName in [DiveSimulation.UPLOAD_NEWEST_FIRST, DiveSimulation.UPLOAD_MOST_VALUABLE_FIRST]:
		var sim := _recording()
		sim.sort_upload_queue(rule)
		var sorted := sim.upload_queue()
		var going_up := sim.transmission()
		var after := _after_a_new_record(sim)
		var newest: SurveyStretch = sim.unsold_survey().back()
		assert_array(after.filter(func(r: SurveyStretch) -> bool: return r != newest)) \
				.is_equal(sorted.filter(func(r: SurveyStretch) -> bool: return after.has(r)))
		assert_object(after.back()).is_same(newest)
		if after.has(going_up):
			assert_object(sim.transmission()).is_same(going_up)


func test_an_unknown_sort_changes_nothing() -> void:
	var sim := _sealed_with_records()
	var before := sim.upload_queue()
	sim.sort_upload_queue(&"no such sort")
	assert_array(sim.upload_queue()).is_equal(before)


func test_a_sort_sets_aside_the_one_in_flight_keeping_what_it_sent() -> void:
	var sim := _sealed_with_records()
	var record := sim.transmission()
	while sim.transmission_sent() <= 0.0:
		sim.advance(1.0)
	var sent := sim.transmission_sent()
	sim.sort_upload_queue(DiveSimulation.UPLOAD_NEWEST_FIRST)
	assert_object(sim.transmission()).is_not_same(record)
	sim.sort_upload_queue(DiveSimulation.UPLOAD_OLDEST_FIRST)
	assert_object(sim.transmission()).is_same(record)
	assert_float(sim.transmission_sent()).is_equal(sent)


func test_moving_a_record_to_the_top_sends_it_first_and_keeps_the_rest_in_order() -> void:
	var sim := _sealed_with_records()
	var before := sim.upload_queue()
	var last := before.size() - 1
	sim.move_in_queue(last, 0)

	var after := sim.upload_queue()
	assert_object(after[0]).is_same(before[last])
	assert_object(sim.transmission()).is_same(before[last])
	assert_array(after.slice(1)).is_equal(before.slice(0, last))

	# It goes up before the one that was first.
	var paid := sim.uploaded_survey().size()
	while sim.uploaded_survey().size() == paid:
		sim.advance(5.0)
	assert_object(sim.uploaded_survey().back()).is_same(before[last])


func test_moving_the_one_in_flight_down_holds_what_it_sent() -> void:
	var sim := _sealed_with_records()
	var record := sim.transmission()
	while sim.transmission_sent() <= 0.0:
		sim.advance(1.0)
	var sent := sim.transmission_sent()
	sim.move_in_queue(0, 1)
	assert_object(sim.transmission()).is_not_same(record)
	sim.move_in_queue(1, 0)
	assert_object(sim.transmission()).is_same(record)
	assert_float(sim.transmission_sent()).is_equal(sent)


func test_a_new_record_joins_the_foot_of_the_crews_order() -> void:
	var dense := Medium.new(&"dense", 1.0, 0.5, 0.0, 300.0, 1.0, {&"quartz": 1.0}, 0.5)
	var sim := DiveSimulation.new(MediumLayout.uniform(dense))
	sim.set_power(0.5)
	DiveTestKit.run(sim, 300.0)
	var count := sim.upload_queue().size()
	sim.move_in_queue(count - 1, 0)
	var top := sim.upload_queue()[0]
	while sim.upload_queue().size() <= count:
		sim.advance(1.0)
	assert_object(sim.upload_queue()[0]).is_same(top)
	var newest: SurveyStretch = sim.unsold_survey().back()
	assert_object(sim.upload_queue().back()).is_same(newest)


func test_comms_has_no_autopilot_to_engage() -> void:
	var sim := _sealed_with_records()
	assert_bool(sim.has_autopilot(DiveSimulation.STATION_COMMS)).is_false()
	sim.set_autopilot(DiveSimulation.STATION_COMMS, true)
	assert_bool(sim.autopilot(DiveSimulation.STATION_COMMS)).is_false()
	assert_array(sim.take_events().filter(
			func(e: Dictionary) -> bool: return e.type == &"autopilot_off")).is_empty()
	for station in DiveSimulation.STATIONS:
		assert_bool(sim.has_autopilot(station)).is_equal(station != DiveSimulation.STATION_COMMS)


func test_the_link_sends_with_nobody_at_comms() -> void:
	var sim := _sealed_with_records()
	var up := sim.uploaded_survey().size()
	while sim.uploaded_survey().size() == up:
		sim.advance(5.0)
	assert_int(sim.uploaded_survey().size()).is_greater(up)


func test_the_metres_to_the_seal_count_down_as_the_vessel_goes_on() -> void:
	var porous := Medium.new(&"porous", 1.0, 3.0, 0.3, 300.0, 1.0, {&"quartz": 1.0}, 0.5)
	var dense := Medium.new(&"dense", 4.0, 3.0, 0.01, 300.0, 1.0, {&"feldspar": 1.0}, 0.5)
	var sim := DiveSimulation.new(MediumLayout.layered([[0.0, porous], [30.0, dense]]))
	sim.set_power(0.5)
	DiveTestKit.run(sim, 5.0)
	assert_bool(is_nan(sim.metres_to_seal())).is_true()  # The dense rock is not yet reached.

	DiveTestKit.run_until(sim, &"boundary_crossed")
	DiveTestKit.cancel_wobble(sim)
	sim.advance(0.5)
	var first := sim.metres_to_seal()
	assert_float(first).is_greater(0.0)
	assert_float(first).is_less_equal(sim.vessel_length())
	DiveTestKit.run(sim, 5.0)
	assert_float(sim.metres_to_seal()).is_less(first)

	DiveTestKit.run_until(sim, &"tunnel_sealed")
	sim.advance(0.1)
	assert_bool(is_nan(sim.metres_to_seal())).is_true()
