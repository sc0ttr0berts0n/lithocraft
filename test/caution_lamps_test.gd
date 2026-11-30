# Caution lamps (CautionLamps): each Station's labelled lamps, lit and
# cleared by the simulation's state alone.
extends GdUnitTestSuite


func _lit(sim: DiveSimulation, station: StringName) -> Array:
	var lit := []
	for lamp in CautionLamps.of(sim, station):
		if lamp.lit:
			lit.append(lamp.label)
	return lit


func _labels(sim: DiveSimulation, station: StringName) -> Array:
	return CautionLamps.of(sim, station).map(func(lamp: Dictionary) -> String: return lamp.label)


func test_a_fresh_dive_lights_no_lamp_at_any_station() -> void:
	var sim := Scenario.first_dive().start()

	for station in DiveSimulation.STATIONS:
		assert_array(_lit(sim, station)).is_empty()


func test_the_reactor_lamp_for_a_worn_head_is_dark_on_a_whole_head_and_lights_as_the_head_wears() -> void:
	var sim := Scenario.first_dive().start()
	assert_array(_labels(sim, DiveSimulation.STATION_REACTOR)).contains([CautionLamps.HEAD_WORN])
	assert_array(_lit(sim, DiveSimulation.STATION_REACTOR)).not_contains([CautionLamps.HEAD_WORN])

	DiveTestKit.wear_head_gently(sim, 0.3)

	assert_array(_lit(sim, DiveSimulation.STATION_REACTOR)).contains([CautionLamps.HEAD_WORN])


func test_a_stations_lamps_keep_their_places_lit_or_not() -> void:
	var sim := Scenario.first_dive().start()
	var before := {}
	for station in DiveSimulation.STATIONS:
		before[station] = _labels(sim, station)

	DiveTestKit.wear_head_gently(sim, 0.3)
	sim.set_power(1.0)
	DiveTestKit.run(sim, 20.0, 0.1)

	assert_array(_lit(sim, DiveSimulation.STATION_REACTOR)).is_not_empty()
	for station in DiveSimulation.STATIONS:
		assert_array(_labels(sim, station)).is_equal(before[station])


func test_only_the_reactor_shows_the_worn_head() -> void:
	var sim := Scenario.first_dive().start()
	for station in DiveSimulation.STATIONS:
		if station != DiveSimulation.STATION_REACTOR:
			assert_array(_labels(sim, station)).not_contains([CautionLamps.HEAD_WORN])


func test_the_reactors_out_of_band_lamp_lights_past_a_boundary_and_clears_once_the_wobble_is_cancelled() -> void:
	var sim := Scenario.first_dive().start()
	sim.set_power(0.5)
	assert_array(_labels(sim, DiveSimulation.STATION_REACTOR)).contains([CautionLamps.OUT_OF_BAND])
	DiveTestKit.run_until(sim, &"boundary_crossed", 600.0, [], 0.25)

	assert_array(_lit(sim, DiveSimulation.STATION_REACTOR)).contains([CautionLamps.OUT_OF_BAND])

	DiveTestKit.cancel_wobble(sim)
	assert_array(_lit(sim, DiveSimulation.STATION_REACTOR)).not_contains([CautionLamps.OUT_OF_BAND])


func test_the_reactors_hot_lamp_lights_only_while_the_hot_hulls_narrower_band_tells() -> void:
	var sim := DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock()))
	var cool_band := DiveTestKit.run(DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock())), 1.0).band()
	sim.set_power(1.0)
	DiveTestKit.run(sim, 300.0)
	# Hot, the Band narrowed, but the Residual flat: nothing to caution.
	assert_float(sim.band()).is_less(cool_band)
	assert_array(_lit(sim, DiveSimulation.STATION_REACTOR)).is_empty()

	# A Residual a cool Head would bear, outside this one's Band.
	DiveTestKit.tune(sim, DiveSimulation.CHANNEL_ACTIVE, DiveTestKit.wobble(sim) + Vector2(0.0, (sim.band() + cool_band) / 2.0))

	assert_array(_lit(sim, DiveSimulation.STATION_REACTOR)).contains_exactly_in_any_order(
			[CautionLamps.HOT, CautionLamps.OUT_OF_BAND])

	# The hull cools, the Band eases round the same Residual, and both clear.
	sim.set_power(0.0)
	DiveTestKit.run(sim, 900.0)
	assert_array(_lit(sim, DiveSimulation.STATION_REACTOR)).is_empty()


# --- The Bore Station (#199) ----------------------------------------------------

func test_the_bore_station_lights_arm_locked_on_a_lock_and_near_the_tail_only_as_the_feature_nears_the_tail() -> void:
	var sim := Scenario.first_dive().start()
	sim.start_below(131.5)
	sim.set_power(0.0)
	assert_array(_lit(sim, DiveSimulation.STATION_BORE)).not_contains([CautionLamps.ARM_LOCKED])
	var feature: ColumnFeature = sim.features_in_column()[0]
	sim.set_observed_feature(feature.id)
	sim.advance(0.1)

	assert_array(_lit(sim, DiveSimulation.STATION_BORE)).contains([CautionLamps.ARM_LOCKED])
	var near_now := CautionLamps.near_the_tail(sim)
	assert_bool(near_now).is_equal(sim.distance() - feature.at
			> DiveSimulation.VESSEL_LENGTH_M * (1.0 - CautionLamps.NEAR_TAIL_SHARE))
	sim.set_power(0.5)
	var lit_near := false
	for i in 1200:
		sim.advance(0.25)
		if sim.observed_feature() != feature.id:
			break
		lit_near = lit_near or CautionLamps.NEAR_THE_TAIL in _lit(sim, DiveSimulation.STATION_BORE)
	assert_bool(lit_near).is_true()


# --- Comms (#191) and normal running ------------------------------------------

func test_comms_lights_tunnel_sealing_before_the_seal_and_the_bore_station_has_no_such_lamp() -> void:
	# Test values only: porous rock over rock dense enough to seal the tunnel.
	var porous := Medium.new(&"porous", 1.0, 3.0, 0.3, 300.0, 1.0, {&"quartz": 1.0}, 0.5)
	var dense := Medium.new(&"dense", 4.0, 3.0, 0.01, 300.0, 1.0, {&"feldspar": 1.0}, 0.5)
	var sim := DiveSimulation.new(MediumLayout.layered([[0.0, porous], [30.0, dense]]))
	sim.set_power(0.5)
	assert_array(_labels(sim, DiveSimulation.STATION_BORE)).not_contains([CautionLamps.TUNNEL_SEALING])
	assert_array(_labels(sim, DiveSimulation.STATION_COMMS)).contains([CautionLamps.TUNNEL_SEALING])
	DiveTestKit.run_until(sim, &"boundary_crossed", 600.0, [], 0.25)
	sim.advance(0.1)

	assert_bool(sim.tunnel_sealed()).is_false()
	assert_array(_lit(sim, DiveSimulation.STATION_COMMS)).contains([CautionLamps.TUNNEL_SEALING])


func test_normal_running_at_full_power_lights_no_low_power_lamp_anywhere() -> void:
	# The First dive at full throttle and full steering effort, turning onto a
	# level Course: ordinary use, no shortage (#191).
	var sim := Scenario.first_dive().start()
	sim.set_power(1.0)
	sim.set_steering_effort(1.0)
	sim.set_course(90.0, 0.0)
	for i in 240:
		sim.advance(0.5)
		for station in DiveSimulation.STATIONS:
			for lamp in CautionLamps.of(sim, station):
				if lamp.label == CautionLamps.LOW_POWER:
					assert_bool(lamp.lit).override_failure_message(
							"%s's LOW POWER lit in normal running" % station).is_false()
