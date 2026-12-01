# The Reactor's spot shot in section on its right panel (#221, SpotShotSection
# in ReactorDetail): what is drawn is what the simulation would send. The
# cone's width and aim, the crossing and the Boundary are the simulation's.
# Plain view logic over the simulation; relationships, not tuned constants.
extends GdUnitTestSuite


## Test values only: one rock down to 160 m, then a Boundary every 20 m.
func _banded() -> MediumLayout:
	var layers := [[0.0, _rock(&"lighter", 2.0)]]
	for i in 60:
		layers.append([160.0 + i * 20.0, _rock(&"lighter", 2.0) if i % 2 == 1 else _rock(&"denser", 3.0)])
	return MediumLayout.layered(layers)


func _rock(rock_name: StringName, hardness: float) -> Medium:
	return Medium.new(rock_name, hardness, 2.0, 0.3, 300.0, 1.0, {&"quartz": 1.0}, 0.5)


## Under way and turning, with a first look at the Boundary below.
func _curving() -> DiveSimulation:
	var sim := DiveSimulation.new(_banded())
	sim.start_below(100.0)
	sim.set_autopilot(DiveSimulation.STATION_THERMAL, true)
	sim.set_autopilot(DiveSimulation.STATION_REACTOR, true)
	sim.set_power(1.0)
	sim.set_steering_effort(1.0)
	sim.set_course(90.0, 20.0)
	DiveTestKit.run(sim, 20.0, 0.5)
	sim.pulse()
	sim.advance(0.1)
	return sim


## The right panel at the pair's size, its left panel beside it, brought up
## to the simulation.
func _detail(sim: DiveSimulation) -> ReactorDetail:
	var display: PlasmaDisplay = auto_free(PlasmaDisplay.new())
	var detail: ReactorDetail = auto_free(ReactorDetail.new())
	display.sim = sim
	detail.sim = sim
	detail.display = display
	display.detail = detail
	display.size = Vector2(GimballedStation.PAIR_LEFT_PX.x, 300.0)
	detail.size = Vector2(GimballedStation.PAIR_RIGHT_PX)
	detail.theme = StationTheme.theme()
	add_child(display)
	add_child(detail)
	display.refresh()
	return detail


func test_the_cone_is_drawn_at_the_width_the_shot_would_go_out_at() -> void:
	var sim := _curving()
	var section := _detail(sim).section()
	var cone := section.shot_cone()

	assert_int(cone.size()).is_equal(3)
	var drawn := rad_to_deg((cone[1] - cone[0]).angle_to(cone[2] - cone[0])) / 2.0
	assert_float(absf(drawn)).is_equal_approx(sim.spot_shot_half_angle(), 0.01)


func test_the_cone_is_aimed_where_the_simulation_aims_it_at_the_drawn_crossing() -> void:
	var sim := _curving()
	var section := _detail(sim).section()
	var cone := section.shot_cone()
	var at := section.crossing_px()

	assert_bool(is_nan(at.x)).is_false()
	var middle := ((cone[1] + cone[2]) / 2.0 - cone[0]).normalized()
	assert_float(middle.angle_to(at - cone[0])).is_less(1e-3)
	assert_bool(Rect2(Vector2.ZERO, section.size).has_point(at)).is_true()


func test_the_boundary_is_drawn_through_the_crossing_across_the_section() -> void:
	var sim := _curving()
	var section := _detail(sim).section()
	var line := section.boundary_px()
	var at := section.crossing_px()

	assert_int(line.size()).is_greater(2)
	assert_float(line[0].x).is_less_equal(1.0)
	assert_float(line[line.size() - 1].x).is_greater_equal(section.size.x - 1.0)
	var nearest := INF
	for i in range(1, line.size()):
		nearest = minf(nearest, Geometry2D.get_closest_point_to_segment(at, line[i - 1], line[i]).distance_to(at))
	assert_float(nearest).is_less(2.0)


func test_the_spot_shot_is_shown_with_standby_selected_and_not_with_active() -> void:
	var sim := _curving()
	var detail := _detail(sim)

	assert_bool(detail.shows_spot_shot()).is_true()
	assert_bool(detail.readings().has(&"spot_shot_section")).is_true()
	assert_str(" | ".join(detail.texts())).contains("SPOT SHOT")
	assert_str(" | ".join(detail.texts())).contains(
			ReactorDetail.heat_figure_text(sim.transducer_heat(), sim.spot_shot_firming()))

	sim.select_channel(DiveSimulation.CHANNEL_ACTIVE)
	detail.display.refresh()

	assert_bool(detail.shows_spot_shot()).is_false()
	assert_bool(detail.section().visible).is_false()
	assert_str(" | ".join(detail.texts())).not_contains("SPOT SHOT")


func test_the_spot_shot_sits_between_the_readout_and_the_bars_with_no_words_overlapping() -> void:
	var detail := _detail(_curving())
	var shot := detail.section_rect()

	assert_float(shot.position.y).is_greater(detail.plot_rect().end.y)
	assert_float(detail.heat_bar().end.y).is_less(detail.readings()[&"band"].position.y)
	var shown: Array[Label] = detail.labels().filter(func(l: Label) -> bool: return l.is_visible_in_tree() \
			and not l.text.is_empty() and l.get_parent() == detail)
	var sim := detail.sim
	var mine := ["SPOT SHOT",
			PlasmaDisplay.transducer_text(sim.transducer_heat(), sim.transducer_mark(), sim.transducer_locked()),
			ReactorDetail.heat_figure_text(sim.transducer_heat(), sim.spot_shot_firming())]
	for i in shown.size():
		var a := Rect2(shown[i].position, shown[i].get_minimum_size())
		assert_bool(a.intersects(shot)).override_failure_message("%s lies on the section" % shown[i].text) \
				.is_false()
		for j in range(i + 1, shown.size()):
			if not (shown[i].text in mine or shown[j].text in mine):
				continue  # The readout's own layout is not this ticket's.
			var b := Rect2(shown[j].position, shown[j].get_minimum_size())
			assert_bool(a.intersects(b)).override_failure_message(
					"%s overlaps %s" % [shown[i].text, shown[j].text]).is_false()


func test_with_nothing_on_the_scan_the_cone_goes_dead_ahead_and_no_boundary_is_drawn() -> void:
	var sim := DiveSimulation.new(_banded())
	sim.set_power(0.5)
	sim.advance(0.1)
	var section := _detail(sim).section()

	assert_bool(is_nan(section.crossing_px().x)).is_true()
	assert_int(section.boundary_px().size()).is_equal(0)
	var cone := section.shot_cone()
	var middle := ((cone[1] + cone[2]) / 2.0 - cone[0]).normalized()
	assert_float(middle.angle_to(section.way_px(sim.heading()))).is_less(1e-3)


func test_refreshed_before_its_first_layout_it_draws_the_boundary_once_laid_out() -> void:
	var sim := _curving()
	var section: SpotShotSection = auto_free(SpotShotSection.new())
	section.sim = sim
	add_child(section)
	section.refresh()  # No size yet: nothing to fit, nothing fetched.

	section.size = Vector2(GimballedStation.PAIR_RIGHT_PX.x, 200.0)
	section.refresh()

	var line := section.boundary_px()
	assert_int(line.size()).is_greater(1)
	for at in line:
		assert_bool(is_finite(at.x) and is_finite(at.y)).override_failure_message("drawn at %s" % at).is_true()
