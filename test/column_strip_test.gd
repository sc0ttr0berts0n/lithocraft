# The Column strip as it scrolls (#173, the play test's flicker): drawn on
# whole pixels in the Bore, with the part of a pixel left given to the
# Column's shader, and shown between the simulation's last two steps while
# the game runs its own. A strip outside the tree, read for where it draws,
# never for its pixels.
extends GdUnitTestSuite

const STEP := 1.0 / 60.0


## A dive under way, and a strip of the Bore's kind reading it.
func _strip(snapped: bool) -> ColumnStrip:
	var sim := DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock(1.0)))
	sim.set_autopilot(DiveSimulation.STATION_THERMAL, true)
	sim.set_autopilot(DiveSimulation.STATION_REACTOR, true)
	sim.set_power(1.0)
	DiveTestKit.run(sim, 20.0)
	var strip: ColumnStrip = auto_free(ColumnStrip.new())
	strip.sim = sim
	strip.pixels_per_metre = 125.0
	strip.size = Vector2(560.0, 1200.0)
	strip.behind_head_m = 3.0
	strip.snap_to_pixels = snapped
	return strip


func test_snapped_the_strip_is_drawn_on_whole_pixels_and_the_shader_moves_it_the_rest() -> void:
	var strip := _strip(true)
	var sim := strip.sim
	var shifts := []
	for i in 30:
		sim.advance(STEP)
		var seen := sim.distance() - strip.behind_head_m
		var drawn_px := strip.drawn_bottom_m() * strip.pixels_per_metre
		# A whole pixel, never ahead of where the Column is seen.
		assert_float(drawn_px - roundf(drawn_px)).is_equal_approx(0.0, 0.0001)
		assert_float(strip.drawn_bottom_m()).is_less_equal(seen + 0.000001)
		# The shader's shift is the rest, less than a pixel.
		var rest_px := strip.shift() * strip.size.y
		assert_float(rest_px).is_between(0.0, 1.0)
		assert_float(strip.drawn_bottom_m() + rest_px / strip.pixels_per_metre).is_equal_approx(seen, 0.000001)
		shifts.append(snappedf(rest_px, 0.01))
	# Under way, the part of a pixel changes as it scrolls.
	assert_int(shifts.filter(func(s: float) -> bool: return s != shifts[0]).size()).is_greater(0)


func test_unsnapped_the_strip_is_drawn_where_it_is_seen_and_asks_no_shift() -> void:
	var strip := _strip(false)
	strip.sim.advance(STEP)

	assert_float(strip.drawn_bottom_m()).is_equal(strip.sim.distance() - strip.behind_head_m)
	assert_float(strip.shift()).is_equal(0.0)


func test_interpolating_the_column_is_shown_between_the_last_two_steps() -> void:
	var strip := _strip(true)
	var sim := strip.sim
	strip.stepped()
	var before := sim.distance()
	sim.advance(STEP)
	strip.stepped()
	strip.interpolate = true

	assert_float(sim.distance()).is_greater(before)
	assert_float(strip.shown_distance()).is_between(before, sim.distance())


func test_stepped_by_hand_or_not_told_of_a_step_the_column_shown_is_the_simulation_s_now() -> void:
	var strip := _strip(true)
	var sim := strip.sim
	strip.stepped()
	sim.advance(STEP)
	strip.stepped()
	assert_float(strip.shown_distance()).is_equal(sim.distance())

	strip.interpolate = true
	sim.advance(STEP)
	# The simulation stepped with no word to the strip: it shows the step's own.
	assert_float(strip.shown_distance()).is_equal(sim.distance())


# --- Finding a feature on the Column from the Arm (#179) ----------------------

## A strip of the Bore's kind over a dive stopped with a feature in the
## Column, every feature turned to a quarter of the way round.
func _strip_with_a_feature() -> ColumnStrip:
	var layout := MediumLayout.uniform(DiveTestKit.rock(1.0)).with_features(
			[[5.0, ColumnFeature.new(&"fulgurite", 0.3, 50.0)]])
	var sim := DiveSimulation.new(layout)
	sim.set_power(0.5)
	# On until it is well into the Habitat's stretch of the Bore, then stopped.
	while sim.features_in_column().is_empty() or sim.distance() - sim.features_in_column()[0].at < 6.0:
		sim.advance(0.1)
	sim.set_power(0.0)
	DiveTestKit.run(sim, 5.0, 0.1)
	var strip: ColumnStrip = auto_free(ColumnStrip.new())
	strip.sim = sim
	strip.pixels_per_metre = 125.0
	strip.size = Vector2(560.0, 1200.0)
	strip.behind_head_m = 3.0
	strip.features_face = 0.25
	return strip


func test_a_feature_is_found_where_it_is_drawn_round_and_along_the_column() -> void:
	var strip := _strip_with_a_feature()
	var feature: ColumnFeature = strip.sim.features_in_column()[0]
	var behind := strip.sim.distance() - feature.at
	assert_float(behind).is_greater(strip.behind_head_m)

	assert_int(strip.feature_under(0.25, behind)).is_equal(feature.id)
	# The other side of the Column, or well along it, is not the feature.
	assert_int(strip.feature_under(0.75, behind)).is_equal(-1)
	assert_int(strip.feature_under(0.25, behind + 1.0)).is_equal(-1)
	assert_int(strip.feature_under(0.25, behind - 1.0)).is_equal(-1)
