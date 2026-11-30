# A Glide's reach is set by heat, not the scan's Boundaries (ticket #172):
# the melt soaks heat into the Head faster than Thermal's pumps draw it out,
# so a Glide runs until the Head must stop and cool. Tested at the
# simulation's interface; relationships, never tuned constants (ADR 0001).
extends GdUnitTestSuite

const SOFT_TO := 400.0


## One rock all the way down: nothing for the scan to show.
func _uniform() -> MediumLayout:
	return MediumLayout.layered([[0.0, DiveTestKit.soft()]])


## Soft rock over hard: the heat a metre takes climbs at the Boundary.
func _soft_over_hard() -> MediumLayout:
	return MediumLayout.layered([[0.0, DiveTestKit.soft()], [SOFT_TO, DiveTestKit.hard()]])


## A dive at the surface, the Reactor's autopilot engaged as a crew would
## leave it, surveyed or not.
func _dive(layout: MediumLayout, surveyed := false) -> DiveSimulation:
	var sim := DiveSimulation.new(layout)
	if surveyed:
		sim.start_surveyed()
	sim.set_autopilot(DiveSimulation.STATION_REACTOR, true)
	sim.advance(0.1)
	return sim


## Plots `metres` (held to the reach) and flies the Glide to its end by a
## careful hand, so nothing slaps the sheath; returns its &"glide_ended".
func _glide_flown(sim: DiveSimulation, metres: float, seen: Array = []) -> Dictionary:
	sim.plot_glide(metres)
	sim.start_glide()
	return DiveTestKit.fly_glide(sim, true, Vector2.ZERO, seen)


func test_a_glide_through_uniform_rock_is_allowed() -> void:
	var sim := _dive(_uniform(), true)
	assert_float(sim.glide_scan_shows()).is_equal(0.0)

	sim.plot_glide(200.0)

	assert_float(sim.glide_plotted()).is_equal(200.0)
	assert_str(sim.glide_refusal()).is_equal(&"")
	var ended := _glide_flown(sim, 200.0)
	assert_str(ended.by).is_equal(&"plotted_length")
	assert_float(ended.glided).is_equal_approx(200.0, 0.05)


func test_better_cooling_gives_a_longer_reach() -> void:
	var first := _dive(_uniform())
	var best := _dive(_uniform())
	best.fit_cooling(Heat.BEST_COOLING_GRADE)

	assert_float(first.glide_reach()).is_greater(0.0)
	assert_float(best.glide_reach()).is_greater(first.glide_reach())


func test_the_cooling_grade_is_kept_between_dives() -> void:
	var sim := _dive(_uniform())
	sim.fit_cooling(Heat.BEST_COOLING_GRADE)
	var reach := sim.glide_reach()

	sim.new_dive()
	sim.advance(0.1)

	assert_int(sim.cooling_grade()).is_equal(Heat.BEST_COOLING_GRADE)
	assert_float(sim.glide_reach()).is_equal_approx(reach, reach * 0.01)


func test_harder_rock_allows_a_shorter_reach() -> void:
	var soft := _dive(MediumLayout.layered([[0.0, DiveTestKit.soft()]]))
	var hard := _dive(MediumLayout.layered([[0.0, DiveTestKit.hard()]]))

	assert_float(hard.glide_reach()).is_less(soft.glide_reach())


func test_the_plot_cannot_pass_the_reach_heat_allows() -> void:
	var sim := _dive(_uniform())
	var reach := sim.glide_reach()

	sim.plot_glide(reach * 10.0)

	assert_float(sim.glide_plotted()).is_equal(reach)
	assert_float(reach).is_less(INF)


func test_a_glide_climbs_the_heads_heat_and_after_it_the_head_cools() -> void:
	var sim := _dive(_uniform())
	var cool := sim.head_heat()
	sim.plot_glide(300.0)
	sim.start_glide()
	DiveTestKit.run(sim, 3.0, 0.1)
	var gliding := sim.head_heat()
	DiveTestKit.fly_glide(sim, true)
	var after := sim.head_heat()
	DiveTestKit.run(sim, 30.0, 0.5)

	assert_float(gliding).is_greater(cool)
	assert_float(after).is_greater(gliding)
	assert_float(sim.head_heat()).is_less(after)


func test_just_after_a_glide_the_reach_is_shorter_until_the_head_cools() -> void:
	var sim := _dive(_uniform())
	var before := sim.glide_reach()
	_glide_flown(sim, 500.0)
	var after := sim.glide_reach()
	DiveTestKit.run(sim, 60.0, 0.5)

	assert_float(after).is_less(before)
	assert_float(sim.glide_reach()).is_greater(after)


func test_a_glide_to_the_whole_reach_in_one_rock_ends_at_its_length_not_its_heat() -> void:
	# The plot's cap is honest: a Glide flown to all the heat allows in the
	# rock it was plotted in arrives, never cut short by the heat.
	var sim := _dive(MediumLayout.layered([[0.0, DiveTestKit.hard()]]))
	var reach := sim.glide_reach()
	var ended := _glide_flown(sim, reach)

	assert_str(ended.by).is_equal(&"plotted_length")
	assert_float(ended.glided).is_equal_approx(reach, 0.5)
	assert_float(sim.head_heat()).is_less_equal(1.0)


func test_a_commanded_drop_out_wears_nothing_beyond_the_glide_so_far() -> void:
	var sim := _dive(_uniform())
	sim.plot_glide(2000.0)
	sim.start_glide()
	DiveTestKit.fly_glide(sim, true, Vector2.ZERO, [], 0.02, [], 4.0)
	assert_bool(sim.gliding()).is_true()
	var head := sim.head_wear()
	var hull := sim.vessel_wear()

	sim.drop_out_of_glide()
	var ended := DiveTestKit.fly_glide(sim, true)

	assert_str(ended.by).is_equal(&"crew")
	assert_float(sim.head_wear()).is_equal(head)
	assert_float(sim.vessel_wear()).is_equal(hull)
	assert_bool(sim.plasma_lost()).is_false()
	assert_str(sim.glide_state()).is_equal(DiveSimulation.GLIDE_IDLE)


func test_a_glide_forced_to_end_at_the_heat_limit_costs_only_the_heat_taken() -> void:
	# Plotted to all the heat allows in the soft rock, it meets hard rock that
	# takes more heat a metre: the heat cuts the jet before its end. The halt
	# is a drop out's, wearing nothing; the heat is in the Head, and the hull
	# wears only as heat wears it.
	var sim := _dive(_soft_over_hard())
	var reach := sim.glide_reach()
	var head := sim.head_wear()
	var hull := sim.vessel_wear()
	var ended := _glide_flown(sim, reach)

	assert_str(ended.by).is_equal(&"heat_limit")
	assert_float(ended.glided).is_less(reach)
	assert_float(ended.glided).is_greater(SOFT_TO)
	assert_float(sim.head_heat()).is_greater_equal(1.0)
	assert_float(sim.head_wear()).is_equal(head)
	assert_float(sim.hull_creep_rate()).is_equal(0.0)
	assert_float(sim.vessel_wear()).is_equal(hull)
	assert_bool(sim.plasma_lost()).is_false()
	assert_str(sim.glide_state()).is_equal(DiveSimulation.GLIDE_IDLE)
	# Until the Head cools, no Glide starts, and the refusal says why.
	sim.shift()
	sim.plot_glide(100.0)
	assert_str(sim.glide_refusal()).is_equal(&"head_too_hot")


func test_a_glide_ending_past_what_the_scan_showed_leaves_standbys_guess_unsure() -> void:
	# The same Glide in the same rock, crossing nothing: scanned far beyond
	# where it stops, or not at all.
	var layout := MediumLayout.layered([[0.0, DiveTestKit.soft()], [SOFT_TO, DiveTestKit.hard()]])
	var scanned := _dive(layout, true)
	var blind := _dive(layout)
	assert_float(scanned.glide_scan_shows()).is_greater(100.0)
	assert_float(blind.glide_scan_shows()).is_equal(0.0)

	for sim: DiveSimulation in [scanned, blind]:
		var seen := []
		_glide_flown(sim, 100.0, seen)
		assert_array(DiveTestKit.types(seen)).not_contains([&"boundary_crossed"])

	assert_float(blind.wobble_ahead_confidence()).is_less(scanned.wobble_ahead_confidence())


func test_a_climbing_glide_still_stops_short_of_the_surface() -> void:
	var sim := DiveSimulation.new(_uniform())
	sim.start_below(300.0)
	sim.set_autopilot(DiveSimulation.STATION_REACTOR, true)
	sim.set_autopilot(DiveSimulation.STATION_THERMAL, true)
	sim.set_power(1.0)
	sim.set_course(0.0, -90.0)
	DiveTestKit.fly_until(sim, func(s: DiveSimulation) -> bool: return s.straight_on_course(), 6000.0)
	assert_bool(sim.straight_on_course()).is_true()

	assert_float(sim.glide_reach()).is_less(sim.depth())


func test_a_refused_glide_names_its_real_reason_and_never_says_no_rock() -> void:
	var reasons := [&"dive_over", &"stranded", &"plasma_lost", &"gliding", &"not_plotted",
			&"quiet_ship", &"off_the_course", &"head_too_hot", &"near_the_surface"]
	var said := {}
	for reason: StringName in reasons:
		var words: String = StationView.glide_refusal_words(reason)
		assert_str(words).is_not_empty()
		assert_str(words.to_lower()).not_contains("no rock")
		said[words] = true
	assert_int(said.size()).is_equal(reasons.size())
	assert_str(StationView.glide_refusal_words(&"head_too_hot").to_lower()).contains("heat")
	assert_str(StationView.glide_refusal_words(&"near_the_surface").to_lower()).contains("surface")


func test_navigation_s_glide_line_never_says_no_rock_in_unscanned_rock() -> void:
	var sim := _dive(_uniform())
	var line: Array = _Habitat._glide_plot_line(sim)

	assert_str(String(line[0]).to_lower()).not_contains("no rock")
	assert_str(String(line[0])).contains("none plotted")


const _Habitat := preload("res://view/habitat.gd")
