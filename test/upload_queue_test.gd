# Comms' QUEUE (#198): the records aboard in the order the link sends them,
# and the crew moving one to change what goes up first. Tested at the
# simulation's interface; relationships only, never tuned constants.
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


func test_the_queue_follows_the_priority() -> void:
	var sim := _sealed_with_records()
	var oldest := sim.upload_queue()
	sim.set_upload_priority(DiveSimulation.UPLOAD_NEWEST_FIRST)
	var newest := sim.upload_queue()
	assert_object(newest[0]).is_same(oldest.back())
	assert_object(sim.transmission()).is_same(newest[0])
	sim.set_upload_priority(DiveSimulation.UPLOAD_MOST_VALUABLE_FIRST)
	var valued := sim.upload_queue()
	for i in valued.size() - 1:
		assert_float(valued[i].value()).is_greater_equal(valued[i + 1].value())
	assert_object(sim.transmission()).is_same(valued[0])


func test_moving_a_record_to_the_top_sends_it_first_and_keeps_the_rest_in_order() -> void:
	var sim := _sealed_with_records()
	var before := sim.upload_queue()
	var last := before.size() - 1
	sim.move_in_queue(last, 0)

	var after := sim.upload_queue()
	assert_object(after[0]).is_same(before[last])
	assert_object(sim.transmission()).is_same(before[last])
	assert_array(after.slice(1)).is_equal(before.slice(0, last))
	assert_str(String(sim.upload_priority())).is_equal(String(DiveSimulation.UPLOAD_CREW_ORDER))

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


func test_moving_a_record_is_the_crew_taking_comms() -> void:
	var sim := _sealed_with_records()
	sim.set_autopilot(DiveSimulation.STATION_COMMS, true)
	sim.move_in_queue(1, 0)
	assert_bool(sim.autopilot(DiveSimulation.STATION_COMMS)).is_false()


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
