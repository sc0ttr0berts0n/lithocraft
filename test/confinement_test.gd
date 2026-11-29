# The plasma's energy confinement time: how long its stored heat rides out a
# Residual outside the Band before the mismatch takes hold, and so how near
# the Head's crossing a Shift must be to be on time (#170). Tested at the
# simulation's interface; relationships only, never tuned constants (ADR 0001).
extends GdUnitTestSuite

const ACTIVE := DiveSimulation.CHANNEL_ACTIVE
const STANDBY := DiveSimulation.CHANNEL_STANDBY
## The game's own step.
const _STEP := 1.0 / 60.0


## Soft rock over hard, under way, STANDBY pretuned to the hard rock's
## Wobble exactly; the Head worn to `wear` first.
func _prepared(wear := 0.0) -> DiveSimulation:
	var sim := DiveSimulation.new(MediumLayout.layered([[0.0, DiveTestKit.soft()], [20.0, DiveTestKit.hard()]]))
	if wear > 0.0:
		DiveTestKit.wear_head_gently(sim, wear)
	DiveTestKit.tune(sim, STANDBY, DiveTestKit.wobble_in(DiveTestKit.hard()))
	sim.set_power(0.5)
	return sim


## Steps `sim` at the game's own step, at time rate `rate`, until a step
## crosses a Boundary; returns the dive time that step began at.
func _crossing_begins(sim: DiveSimulation, rate := 1.0) -> float:
	for i in 60 * 600:
		sim.set_time_rate(rate)
		var began := sim.dive_time()
		sim.advance(_STEP)
		if &"boundary_crossed" in DiveTestKit.types(sim.take_events()):
			return began
	return INF


## A dive made by `make`, Shifted `lead` dive seconds before the step that
## crosses (negative: after it), at time rate `rate`; returns the Shift's
## judgement with the Medium it was judged in (`medium`), the Head's wear a
## few seconds on (`wear`), and the dive itself (`sim`).
func _shifted(make: Callable, lead: float, rate := 1.0) -> Dictionary:
	var crossing := _crossing_begins(make.call(), rate)
	var sim: DiveSimulation = make.call()
	while sim.dive_time() < crossing - lead - 1e-6:
		sim.set_time_rate(rate)
		sim.advance(_STEP)
	sim.take_events()
	sim.shift()
	var result := {}
	for i in 600:
		sim.set_time_rate(rate)
		sim.advance(_STEP)
		for event in sim.take_events():
			if event.type == &"shift_result" and result.is_empty():
				result = event.duplicate()
				result.medium = sim.medium().name
		if not result.is_empty() and sim.dive_time() > crossing + 3.0:
			break
	result.wear = sim.head_wear()
	result.sim = sim
	return result


# --- The plasma rides a mismatch out ------------------------------------------------

func test_a_residual_outside_the_band_wears_nothing_until_the_confinement_time_has_passed() -> void:
	var sim := DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock()))
	sim.advance(0.1)
	DiveTestKit.tune(sim, ACTIVE, DiveTestKit.wobble(sim) + Vector2(0.0, 2.0 * sim.band()))
	var held := sim.confinement_time()

	DiveTestKit.run(sim, held * 0.8, _STEP)

	assert_bool(sim.out_of_band()).is_true()
	assert_float(sim.head_wear()).is_equal(0.0)
	assert_float(sim.plasma_stability()).is_equal(1.0)
	assert_float(sim.shudder()).is_equal(0.0)

	DiveTestKit.run(sim, held, _STEP)

	assert_float(sim.head_wear()).is_greater(0.0)
	assert_float(sim.plasma_stability()).is_less(1.0)


func test_a_worn_head_holds_its_heat_less_long() -> void:
	var fresh := _prepared()
	var worn := _prepared(0.5)

	assert_float(worn.confinement_time()).is_greater(0.0)
	assert_float(worn.confinement_time()).is_less(fresh.confinement_time())


# --- A Shift either side of the crossing --------------------------------------------

func test_a_shift_within_the_confinement_time_before_the_crossing_is_on_time() -> void:
	var lead := _prepared().confinement_time() / 2.0
	var shift := _shifted(_prepared, lead)

	assert_bool(shift.clean).is_true()
	assert_bool(shift.on_time).is_true()
	assert_str(String(shift.medium)).is_equal("hard")
	assert_float(shift.wear).is_equal(0.0)


func test_a_shift_on_the_very_step_that_crosses_is_on_time() -> void:
	# Finding 6: the swap is made before the Head moves in a step.
	var shift := _shifted(_prepared, 0.0)

	assert_bool(shift.on_time).is_true()
	assert_str(String(shift.medium)).is_equal("hard")
	assert_float(shift.wear).is_equal(0.0)


func test_a_shift_within_the_confinement_time_after_the_crossing_is_on_time() -> void:
	var lead := -_prepared().confinement_time() / 2.0
	var shift := _shifted(_prepared, lead)

	assert_bool(shift.clean).is_true()
	assert_bool(shift.on_time).is_true()
	assert_float(shift.wear).is_equal(0.0)


func test_a_shift_well_before_the_crossing_is_early_and_wears_the_head() -> void:
	var lead := _prepared().confinement_time() * 4.0
	var shift := _shifted(_prepared, lead)

	assert_bool(shift.clean).is_false()
	assert_bool(shift.on_time).is_false()
	assert_str(String(shift.medium)).is_equal("soft")
	assert_float(shift.wear).is_greater(0.0)


func test_a_shift_well_after_the_crossing_is_late_and_wears_the_head() -> void:
	var lead := -_prepared().confinement_time() * 4.0
	var shift := _shifted(_prepared, lead)

	assert_bool(shift.clean).is_true()
	assert_bool(shift.on_time).is_false()
	assert_float(shift.wear).is_greater(0.0)


func test_a_lead_on_time_for_a_fresh_head_is_early_for_a_worn_one() -> void:
	var worn_head := func() -> DiveSimulation: return _prepared(0.5)
	var worn: DiveSimulation = worn_head.call()
	var lead := (_prepared().confinement_time() + worn.confinement_time()) / 2.0

	assert_bool(_shifted(_prepared, lead).on_time).is_true()
	assert_bool(_shifted(worn_head, lead).on_time).is_false()


func test_the_confinement_time_is_counted_in_dive_seconds_at_any_time_rate() -> void:
	var held := _prepared().confinement_time()
	var fast := 10.0

	var near := _shifted(_prepared, held / 2.0, fast)
	var far := _shifted(_prepared, held * 4.0, fast)

	assert_float(near.sim.time_rate()).is_greater(1.0)
	assert_bool(near.on_time).is_true()
	assert_bool(far.on_time).is_false()


# --- The Checklist ---------------------------------------------------------------------

## The Shift drill with the orders read and STANDBY pretuned to the scan's
## guess, its next step the Shift.
func _drill() -> DiveSimulation:
	var sim := Scenario.shift_drill().start()
	sim.read_orders()
	sim.advance(_STEP)
	DiveTestKit.tune(sim, STANDBY, Vector2(sim.wobble_ahead_frequency(), sim.wobble_ahead_amplitude()))
	sim.advance(_STEP)
	return sim


func _shift_step(sim: DiveSimulation) -> Dictionary:
	for phase in sim.checklist():
		for step: Dictionary in phase.steps:
			if step.id == &"shift":
				return step
	return {}


func test_the_drill_waits_on_its_shift_step_before_the_head_crosses() -> void:
	assert_str(String(_drill().next_step().id)).is_equal("shift")


func test_a_shift_just_before_the_crossing_ticks_the_shift_step() -> void:
	var lead := _drill().confinement_time() / 2.0
	var shift := _shifted(_drill, lead)

	assert_str(String(_shift_step(shift.sim).state)).is_equal(String(DiveSimulation.STEP_DONE))


func test_a_shift_just_after_the_crossing_ticks_the_shift_step() -> void:
	var lead := -_drill().confinement_time() / 2.0
	var shift := _shifted(_drill, lead)

	assert_str(String(_shift_step(shift.sim).state)).is_equal(String(DiveSimulation.STEP_DONE))


func test_a_shift_well_before_the_crossing_leaves_the_shift_step_undone() -> void:
	var lead := _drill().confinement_time() * 4.0
	var shift := _shifted(_drill, lead)

	assert_str(String(_shift_step(shift.sim).state)).is_equal(String(DiveSimulation.STEP_PENDING))
