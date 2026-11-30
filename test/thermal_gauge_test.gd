# The hull close up on Thermal's right panel (ThermalGauge): the hull's temperature on
# a scale against what the hull bears, which way it is going, and where the
# heat is sent. Read from the simulation; relationships, never tuned values.
extends GdUnitTestSuite


func _gauge(sim: DiveSimulation) -> ThermalGauge:
	var gauge: ThermalGauge = auto_free(ThermalGauge.new())
	gauge.sim = sim
	return gauge


## Runs at full power, all heat outward, until the hull is at least this hot.
func _heated_to(kelvin: float) -> DiveSimulation:
	var sim := DiveTestKit.heating(1.0)
	for i in 3000:
		if sim.vessel_temperature() >= kelvin:
			break
		sim.advance(0.1)
	assert_float(sim.vessel_temperature()).is_greater_equal(kelvin)
	return sim


func test_a_hotter_hull_stands_further_along_the_scale() -> void:
	var cool := _gauge(DiveTestKit.heating(0.0))
	var warm := _gauge(DiveTestKit.run(DiveTestKit.heating(1.0), 30.0))
	var hot := _gauge(DiveTestKit.run(DiveTestKit.heating(1.0), 90.0))

	assert_float(cool.needle()).is_between(0.0, 1.0)
	assert_float(warm.needle()).is_greater(cool.needle())
	assert_float(hot.needle()).is_greater(warm.needle())


func test_the_needle_is_the_simulations_hull_temperature_on_the_scale() -> void:
	var sim := DiveTestKit.run(DiveTestKit.heating(1.0), 30.0)
	var gauge := _gauge(sim)

	assert_float(gauge.needle()).is_equal_approx(gauge.place(sim.vessel_temperature()), 0.0001)
	assert_float(gauge.kelvin_at(gauge.needle())).is_equal_approx(sim.vessel_temperature(), 0.01)


func test_the_amber_and_red_ranges_start_at_the_simulations_own_thresholds() -> void:
	var sim := DiveTestKit.heating(0.0)
	var gauge := _gauge(sim)

	assert_float(gauge.caution_from()).is_equal_approx(gauge.place(sim.hull_warning_temperature()), 0.0001)
	assert_float(gauge.warning_from()).is_equal_approx(gauge.place(sim.hull_damage_temperature()), 0.0001)
	# Cool, then amber, then red, with room on the scale for each.
	assert_float(gauge.needle()).is_less(gauge.caution_from())
	assert_float(gauge.caution_from()).is_less(gauge.warning_from())
	assert_float(gauge.warning_from()).is_less(1.0)


func test_the_hull_reads_in_the_colour_of_the_range_it_is_in() -> void:
	var probe := DiveTestKit.heating(0.0)
	var cool := _gauge(probe)
	var caution := _gauge(_heated_to(probe.hull_warning_temperature()))
	var warning := _gauge(_heated_to(probe.hull_damage_temperature() + 1.0))

	assert_that(cool.meaning()).is_equal(StationTheme.NOW)
	assert_bool(caution.sim.hull_creep_rate() > 0.0).is_false()
	assert_that(caution.meaning()).is_equal(StationTheme.CAUTION)
	assert_bool(warning.sim.hull_creep_rate() > 0.0).is_true()
	assert_that(warning.meaning()).is_equal(StationTheme.WARNING)


func test_a_hull_past_the_end_of_the_scale_is_pinned_there() -> void:
	var gauge := _gauge(DiveTestKit.heating(0.0))

	assert_float(gauge.place(gauge.scale_to() + 500.0)).is_equal(1.0)
	assert_float(gauge.place(gauge.scale_from() - 500.0)).is_equal(0.0)


func test_a_rising_and_a_falling_hull_are_told_apart() -> void:
	var rising := _gauge(DiveTestKit.run(DiveTestKit.heating(1.0), 30.0))
	var falling_sim := DiveTestKit.run(DiveTestKit.heating(1.0), 60.0)
	falling_sim.set_power(0.0)
	var falling := _gauge(DiveTestKit.run(falling_sim, 5.0))
	var steady := _gauge(DiveTestKit.run(DiveTestKit.heating(0.0), 1200.0))

	assert_int(rising.trend()).is_equal(1)
	assert_int(falling.trend()).is_equal(-1)
	assert_int(steady.trend()).is_equal(0)
	# The trend mark points from the needle to where the hull is heading.
	assert_float(rising.trend_place()).is_greater(rising.needle())
	assert_float(falling.trend_place()).is_less(falling.needle())
	assert_float(steady.trend_place()).is_equal(steady.needle())


func test_a_faster_warming_hull_has_a_longer_trend_mark() -> void:
	var gentle := _gauge(DiveTestKit.run(DiveTestKit.heating(0.4), 20.0))
	var hard := _gauge(DiveTestKit.run(DiveTestKit.heating(1.0), 20.0))

	assert_float(hard.trend_place() - hard.needle()).is_greater(gentle.trend_place() - gentle.needle())


func test_the_hull_reads_its_wear_as_a_warning_only_while_it_creeps() -> void:
	var probe := DiveTestKit.heating(0.0)
	var cool := _gauge(probe)
	var creeping := _gauge(_heated_to(probe.hull_damage_temperature() + 1.0))

	assert_that(cool.wear_meaning()).is_equal(StationTheme.NOW)
	assert_that(creeping.wear_meaning()).is_equal(StationTheme.WARNING)
	assert_str(creeping.integrity_words()).contains("INTEGRITY")
	assert_str(cool.trend_words()).is_equal("STEADY")
	assert_str(_gauge(DiveTestKit.run(DiveTestKit.heating(1.0), 30.0)).trend_words()).contains("RISING")


func test_the_gauge_lies_whole_on_the_right_panel_cool_and_hot() -> void:
	var probe := DiveTestKit.heating(0.0)
	for sim: DiveSimulation in [probe, _heated_to(probe.hull_damage_temperature() + 1.0)]:
		var panel: StationPanel = auto_free(StationPanel.new(GimballedStation.PAIR_RIGHT_PX))
		add_child(panel)
		var detail := ThermalDetail.new()
		detail.sim = sim
		panel.set_instrument(detail)
		await get_tree().process_frame
		detail.refresh()
		await get_tree().process_frame

		var gauge := detail.gauge()
		assert_bool(gauge.is_visible_in_tree()).is_true()
		var whole := Rect2(Vector2.ZERO, detail.size)
		# Every part of the gauge lies whole inside the panel's frame.
		for part: Rect2 in gauge.parts():
			assert_bool(whole.grow(0.5).encloses(Rect2(gauge.position + part.position, part.size))) \
					.override_failure_message("%s lies off the panel (%s)" % [part, detail.size]).is_true()
		assert_bool(whole.grow(0.5).encloses(Rect2(gauge.position + gauge.wear_bar().position,
				gauge.wear_bar().size))).is_true()
