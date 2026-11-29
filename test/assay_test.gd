# The Assay (#193): locking on to a feature from the Arm reads it through the
# glass, a laser spot's element lines building into a reading for as long as
# it is held, until the feature reaches the Tail; the record pays through the
# link. Tested at the simulation's interface. Assert relationships, never
# tuned constants (ADR 0001).
extends GdUnitTestSuite

const FEATURE_DEPTH := 20.0


## Test values only: a feature to find.
func _curiosity() -> ColumnFeature:
	return ColumnFeature.new(&"curiosity", 0.3, 50.0)


func _sim() -> DiveSimulation:
	return DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock(1.0, 1.0, 0.1)) \
			.with_features([[FEATURE_DEPTH, _curiosity()]]))


func _advance_until_found(sim: DiveSimulation) -> int:
	for i in 100000:
		sim.advance(0.05)
		var found := sim.features_in_column()
		if not found.is_empty():
			return found[0].id
	fail("The feature was never found")
	return -1


## Advances in small steps until the feature has left the Column, gathering
## the events raised on the way.
func _advance_until_gone(sim: DiveSimulation, id: int) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for i in 100000:
		sim.advance(0.05)
		events.append_array(sim.take_events())
		if sim.features_in_column().all(func(f: ColumnFeature) -> bool: return f.id != id):
			return events
	fail("The feature never left the Column")
	return events


func _ended(events: Array[Dictionary]) -> Array[Dictionary]:
	return events.filter(func(e: Dictionary) -> bool: return e.type == &"assay_ended")


## Stops with the feature in the Column, locks on, and holds it this long.
func _held(seconds: float) -> DiveSimulation:
	var sim := _sim()
	sim.set_power(0.5)
	var id := _advance_until_found(sim)
	sim.set_power(0.0)
	sim.advance(5.0)
	sim.set_observed_feature(id)
	sim.advance(seconds)
	return sim


func test_with_nothing_locked_on_there_is_no_assay() -> void:
	var sim := _sim()
	sim.set_power(0.5)
	_advance_until_found(sim)
	assert_object(sim.assay()).is_null()


func test_an_assay_held_on_a_feature_longer_is_surer() -> void:
	var brief := _held(1.0).assay()
	var longer := _held(4.0).assay()

	assert_float(brief.sureness).is_greater(0.0)
	assert_float(longer.sureness).is_greater(brief.sureness)
	assert_float(longer.sureness).is_less_equal(1.0)


func test_its_element_lines_build_as_it_is_held() -> void:
	var brief := _held(1.0).assay()
	var longer := _held(4.0).assay()

	assert_dict(longer.lines).is_not_empty()
	for element in longer.lines:
		assert_float(longer.lines[element]).is_greater(brief.lines[element])
	# Each line, read in full, is the share of that element in the feature:
	# together they never come to more than all of it.
	var total := 0.0
	for element in longer.lines:
		total += longer.lines[element]
	assert_float(total).is_less_equal(longer.sureness + 0.0001)


func test_the_assay_reads_what_the_feature_is_made_of() -> void:
	# Iron concretions are mostly iron oxide; a quartz vein is nearly all
	# silicon and oxygen, with next to no iron.
	var concretions := ColumnFeature.iron_concretions().elements()
	var vein := ColumnFeature.quartz_vein().elements()
	assert_float(concretions.get(&"Fe", 0.0)).is_greater(vein.get(&"Fe", 0.0))
	assert_float(vein.get(&"Si", 0.0)).is_greater(concretions.get(&"Si", 0.0))


func test_the_assay_says_how_long_until_the_feature_reaches_the_tail() -> void:
	var halted := _held(1.0)
	assert_bool(is_inf(halted.assay().seconds_to_tail)).is_true()

	var slow := _held(1.0)
	slow.set_power(0.2)
	slow.advance(2.0)
	var later := slow.assay().seconds_to_tail
	assert_float(later).is_greater(0.0)
	slow.advance(2.0)
	assert_float(slow.assay().seconds_to_tail).is_less(later)


func test_a_feature_that_reaches_the_tail_ends_its_assay_with_what_was_read() -> void:
	var sim := _sim()
	sim.set_power(1.0)
	var id := _advance_until_found(sim)
	sim.set_observed_feature(id)
	var events := _advance_until_gone(sim, id)

	var ended := _ended(events)
	assert_int(ended.size()).is_equal(1)
	assert_float(ended[0].sureness).is_between(0.0001, 0.9999)
	assert_bool(ended[0].complete).is_false()
	assert_object(sim.assay()).is_null()
	# What was read joins the data aboard as the feature's record.
	var records := sim.unsold_survey().filter(
			func(s: SurveyStretch) -> bool: return s.is_feature_record())
	if records.is_empty():  # Or it is already up the link.
		records = sim.uploaded_survey().filter(
				func(s: SurveyStretch) -> bool: return s.is_feature_record())
	assert_int(records.size()).is_equal(1)


## Dives past the feature at this power, locked on to it as it is found, and
## stops once it has left, then lets the link send everything up. Returns the
## dive.
func _read_passing_at(power: float, lock_on := true) -> DiveSimulation:
	var sim := _sim()
	sim.set_power(power)
	var id := _advance_until_found(sim)
	if lock_on:
		sim.set_observed_feature(id)
	_advance_until_gone(sim, id)
	sim.set_power(0.0)
	sim.advance(100000.0)
	return sim


func test_a_surer_reading_is_worth_more_once_it_is_up_the_link() -> void:
	var unread := _read_passing_at(1.0, false)
	var rushed := _read_passing_at(1.0)
	var slow := _read_passing_at(0.1)

	# The two at full power covered the same Column; only the reading differs.
	assert_float(rushed.paid()).is_greater(unread.paid())
	var rushed_worth := rushed.paid() - unread.paid()
	var feature_paid := func(sim: DiveSimulation) -> float:
		var worth := 0.0
		for s in sim.uploaded_survey():
			if s.is_feature_record():
				worth += s.value()
		return worth
	assert_float(feature_paid.call(rushed)).is_equal_approx(rushed_worth, 0.0001)
	assert_float(feature_paid.call(slow)).is_greater(feature_paid.call(rushed))


func test_the_assays_record_pays_once_it_is_up_the_link() -> void:
	var sim := _sim()
	sim.set_power(1.0)
	var id := _advance_until_found(sim)
	sim.set_observed_feature(id)
	sim.set_uploading(false)  # The link stopped: nothing goes up.
	_advance_until_gone(sim, id)
	sim.set_power(0.0)
	var unpaid := sim.paid()
	var worth := sim.survey_value()
	sim.advance(60.0)
	assert_float(sim.paid()).is_equal(unpaid)

	sim.set_uploading(true)
	sim.advance(100000.0)
	assert_float(sim.paid()).is_greater(unpaid)
	assert_float(sim.paid()).is_equal_approx(worth, 0.0001)


func test_a_complete_assay_ends_at_once_and_only_once() -> void:
	var sim := _held(0.0)
	var events: Array[Dictionary] = []
	for i in 2000:
		sim.advance(0.5)
		events.append_array(sim.take_events())
	var ended := _ended(events)
	assert_int(ended.size()).is_equal(1)
	assert_bool(ended[0].complete).is_true()
	assert_float(ended[0].sureness).is_equal(1.0)
	# Riding out through the Tail afterwards adds no second record.
	sim.set_power(1.0)
	var later := _advance_until_gone(sim, ended[0].id)
	assert_array(_ended(later)).is_empty()


func test_an_assay_let_go_and_taken_up_again_goes_on_from_what_was_read() -> void:
	var sim := _held(1.0)
	var id := sim.observed_feature()
	var first := sim.assay().sureness
	sim.set_observed_feature(-1)
	sim.advance(5.0)
	sim.set_observed_feature(id)
	assert_float(sim.assay().sureness).is_equal(first)
	sim.advance(1.0)
	assert_float(sim.assay().sureness).is_greater(first)
