# The scan's estimate of the rock's density between Boundaries (#175): each
# layer's sound speed from its echoes' times (the Dix interval velocity),
# density from speed (Gardner's rule), and the rocks a density could be,
# ranked by how likely each is at that depth. Tested at the simulation's
# interface. Assert relationships, never tuned constants (ADR 0001).
extends GdUnitTestSuite


## Soft rock with a layer of hard rock in it, `top` to `bottom` metres down.
static func _sandwich(top := 30.0, bottom := 70.0) -> MediumLayout:
	return MediumLayout.layered([[0.0, DiveTestKit.soft()], [top, DiveTestKit.hard()],
			[bottom, DiveTestKit.soft()]])


## Hard rock with a layer of soft rock in it.
static func _soft_sandwich(top := 30.0, bottom := 70.0) -> MediumLayout:
	return MediumLayout.layered([[0.0, DiveTestKit.hard()], [top, DiveTestKit.soft()],
			[bottom, DiveTestKit.hard()]])


## A sure scan: halted at Quiet Ship, a few clean pulses.
static func _sure(layout: MediumLayout) -> DiveSimulation:
	var sim := DiveSimulation.new(layout)
	DiveTestKit.quiet_scan(sim)
	return sim


## An unsure scan: under way at full power, the vessel's own noise loud, a
## few pulses sent as it goes.
static func _unsure(layout: MediumLayout) -> DiveSimulation:
	var sim := DiveSimulation.new(layout)
	sim.set_power(1.0)
	sim.advance(2.0)
	for i in 3:
		sim.pulse()
		sim.advance(0.2)
	return sim


## The density the scan puts this many metres down, straight under the start.
static func _density_down(sim: DiveSimulation, depth: float) -> Vector3:
	return sim.density_at(Vector3(0.0, -depth, 0.0))


## The density of rock that sound crosses as fast as it does a Medium: what a
## perfect scan would read.
static func _truth(medium: Medium) -> float:
	return RockSound.density_of(RockSound.speed_of(medium))


func test_denser_rock_reads_denser_whichever_lies_above() -> void:
	var hard_in_soft := _sure(_sandwich())
	var above := _density_down(hard_in_soft, 15.0)
	var within := _density_down(hard_in_soft, 50.0)
	var below := _density_down(hard_in_soft, 90.0)
	for estimate in [above, within, below]:
		assert_bool(is_nan(estimate.x)).is_false()
	assert_float(within.x).is_greater(above.x)
	assert_float(within.x).is_greater(below.x)

	var soft_in_hard := _sure(_soft_sandwich())
	assert_float(_density_down(soft_in_hard, 50.0).x).is_less(_density_down(soft_in_hard, 15.0).x)
	assert_float(_density_down(soft_in_hard, 50.0).x).is_less(_density_down(soft_in_hard, 90.0).x)


func test_the_estimate_sharpens_with_clean_pulses() -> void:
	var truth := _truth(DiveTestKit.hard())
	var sure := _density_down(_sure(_sandwich()), 50.0)
	var unsure := _density_down(_unsure(_sandwich()), 50.0)
	assert_bool(is_nan(unsure.x)).is_false()

	assert_float(sure.y).is_less(unsure.y)
	assert_float(absf(sure.x - truth)).is_less(absf(unsure.x - truth))
	# A clean scan's estimate is within its own spread of the truth, or near it.
	assert_float(absf(sure.x - truth)).is_less(3.0 * sure.y + 0.05)


func test_a_scan_that_has_heard_nothing_says_nothing_of_the_rock() -> void:
	var unscanned := DiveSimulation.new(_sandwich())
	var estimate := _density_down(unscanned, 50.0)

	assert_bool(is_nan(estimate.x)).is_true()
	assert_float(estimate.z).is_equal(0.0)
	assert_bool(is_nan(unscanned.density_ahead().x)).is_true()


func test_the_density_beyond_the_boundary_ahead_is_the_rock_it_leads_into() -> void:
	var sim := _sure(_sandwich())
	var ahead := sim.density_ahead()

	# Diving in the soft rock onto the hard: beyond the Boundary ahead is the
	# hard rock, as the scan reads it there.
	assert_float(ahead.x).is_greater(_density_down(sim, 15.0).x)
	assert_float(ahead.x).is_equal_approx(_density_down(sim, 35.0).x, 0.05)
	assert_float(ahead.z).is_greater(0.0)


func test_candidates_are_ranked_likeliest_first_and_never_more_than_certain() -> void:
	var sim := DiveSimulation.new(_sandwich())
	for depth in [20.0, 300.0, 900.0]:
		for density in [1.8, 2.3, 2.7]:
			var ranked := sim.candidate_rocks(density, 0.05, depth)
			assert_int(ranked.size()).is_greater_equal(2)
			var total := 0.0
			for i in ranked.size():
				total += ranked[i].share
				if i > 0:
					assert_float(ranked[i].share).is_less_equal(ranked[i - 1].share)
			assert_float(total).is_less_equal(1.0 + 1e-6)
	assert_array(sim.candidate_rocks(NAN, NAN, 100.0)).is_empty()


func test_the_first_dive_s_rocks_read_as_themselves_at_their_depths() -> void:
	var sim := DiveSimulation.new(MediumLayout.first_dive())
	for rock: Array in [[Medium.sand(), 50.0], [Medium.sandstone(), 300.0], [Medium.granite(), 700.0]]:
		var medium: Medium = rock[0]
		var ranked := sim.candidate_rocks(_truth(medium), 0.03, rock[1])
		assert_str(String(ranked[0].name)).is_equal(String(medium.name))


func test_the_same_density_ranks_its_rocks_by_how_common_each_is_at_that_depth() -> void:
	var sim := DiveSimulation.new(MediumLayout.first_dive())
	var density := 2.05
	var shallow := sim.candidate_rocks(density, 0.05, 30.0)
	var deep := sim.candidate_rocks(density, 0.05, 800.0)

	assert_str(String(shallow[0].name)).is_not_equal(String(deep[0].name))


func test_a_surer_density_names_its_likeliest_rock_more_surely() -> void:
	var sim := DiveSimulation.new(MediumLayout.first_dive())
	var density := _truth(Medium.granite())
	var sure := sim.candidate_rocks(density, 0.01, 700.0)
	var unsure := sim.candidate_rocks(density, 0.3, 700.0)

	assert_float(sure[0].share).is_greater(unsure[0].share)


func test_a_dive_in_the_sand_reads_sand_about_it_and_sandstone_below() -> void:
	var sim := DiveSimulation.new(MediumLayout.first_dive())
	sim.start_below(70.0)
	DiveTestKit.quiet_scan(sim)
	var head := sim.head_position()
	var here := sim.density_at(head + Vector3.DOWN * 10.0)
	var below := sim.density_at(head + Vector3.DOWN * 60.0)

	assert_str(String(sim.candidate_rocks(here.x, here.y, -head.y)[0].name)).is_equal("sand")
	assert_str(String(sim.candidate_rocks(below.x, below.y, 60.0 - head.y)[0].name)).is_equal("sandstone")
