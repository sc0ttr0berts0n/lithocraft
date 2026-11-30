# Thermal as a pair of panels (#196, the prototype's Heat flow pick): its
# strips on the left, each clicked to put its close-up on the right; the heat
# flow with the Column down the middle sized by its share; the survey value
# lost; GLIDE HEAT, STRANDING and EMERGENCY STORE only when they apply; and
# self-destruct as a guarded switch. Relationships, never tuned values.
extends GdUnitTestSuite

const STEP := 1.0 / 60.0


## A Habitat seated at Thermal, stepped long enough for its panels to fold
## out, and laid out.
func _seated_at_thermal() -> Node3D:
	var habitat := DiveTestKit.staged_habitat(self)
	habitat.simulation().set_power(0.5)
	habitat.seat_at(DiveSimulation.STATION_THERMAL)
	for i in 180:
		habitat._physics_process(STEP)
	await DiveTestKit.laid_out(self)
	return habitat


## Looks onto Thermal's reading or control named `reading` and clicks.
func _click(habitat: Node3D, reading: StringName) -> bool:
	var thermal := DiveTestKit.station(habitat, "Thermal")
	var index := -1
	for i in thermal.face().readings.size():
		if thermal.instrument(i) == reading:
			index = i
	assert_int(index).override_failure_message("Thermal has no %s" % reading).is_greater_equal(0)
	habitat.look_onto(thermal.reading_point(index))
	return habitat.press_under_dot()


## Steps the Habitat for `seconds`, then lays it out again.
func _step(habitat: Node3D, seconds: float) -> void:
	for i in roundi(seconds / STEP):
		habitat._physics_process(STEP)
	await DiveTestKit.laid_out(self)


func _strips(sim: DiveSimulation) -> ThermalStrips:
	var strips: ThermalStrips = auto_free(ThermalStrips.new())
	strips.sim = sim
	return strips


## A dive under way with this share of the heat sent into the Column.
func _flowing(to_column: float, power := 0.6) -> DiveSimulation:
	return DiveTestKit.run(DiveTestKit.heating(power, to_column), 10.0, 0.5)


# --- The pair --------------------------------------------------------------------

func test_thermal_is_a_pair_of_panels_with_its_strips_and_the_selected_close_up() -> void:
	var habitat := await _seated_at_thermal()
	var thermal := DiveTestKit.station(habitat, "Thermal")

	assert_object(thermal.right_panel()).is_not_null()
	assert_object(thermal.key_list()).is_null()
	assert_int(thermal.screen().root().find_children("*", "ThermalStrips", true, false).size()).is_equal(1)
	assert_object(thermal.right_panel().instrument()).is_instanceof(ThermalDetail)
	# Every reading lies whole on the pair, folded out.
	var face := thermal.face()
	for i in face.readings.size():
		assert_bool(face.bounds.grow(0.001).encloses(face.readings[i])).is_true()


func test_clicking_a_strip_selects_it_and_puts_its_close_up_on_the_right() -> void:
	var habitat := await _seated_at_thermal()
	var detail: ThermalDetail = DiveTestKit.station(habitat, "Thermal").right_panel().instrument()
	assert_int(detail.showing()).is_equal(ThermalStrips.HULL)
	assert_bool(detail.gauge().is_visible_in_tree()).is_true()

	assert_bool(_click(habitat, &"heat_split")).is_true()
	await _step(habitat, STEP)

	assert_int(detail.showing()).is_equal(ThermalStrips.SPLIT)
	assert_bool(detail.flow().is_visible_in_tree()).is_true()
	assert_bool(detail.gauge().is_visible_in_tree()).is_false()
	assert_str("\n".join(detail.texts())).contains("survey value lost")


func test_clicking_in_on_the_split_close_up_sends_more_heat_into_the_column() -> void:
	var habitat := await _seated_at_thermal()
	var sim: DiveSimulation = habitat.simulation()
	_click(habitat, &"heat_split")
	await _step(habitat, STEP)
	var before := sim.heat_split()

	assert_bool(_click(habitat, &"heat_split_1")).is_true()

	assert_float(sim.heat_split()).is_greater(before)


func test_every_thermal_key_is_on_a_control_that_shows_it() -> void:
	var sim := _flowing(0.3)
	var strips := _strips(sim)
	var detail: ThermalDetail = auto_free(ThermalDetail.new())
	detail.sim = sim
	detail.strips = strips
	strips.selected = ThermalStrips.SPLIT
	add_child(strips)
	add_child(detail)
	strips.refresh()
	detail.refresh()
	var commands := {}
	for button: PanelButton in strips.buttons() + detail.buttons():
		if button.command.has("action") and not button.key_text().is_empty():
			commands[[button.command.action, button.command.index]] = button.key_text()

	for binding in KeyMap.bindings_at(DiveSimulation.STATION_THERMAL):
		for index in binding.keys.size():
			var key: String = commands.get([binding.action, index], "")
			assert_str(key).override_failure_message("no control does %s %d" % [binding.action, index]) \
					.is_not_empty()
			assert_str(key).is_equal(KeyMap.label(binding.action, index) if binding.keys.size() > 1
					else KeyMap.label(binding.action))
	remove_child(strips)
	remove_child(detail)


# --- Which strips apply ------------------------------------------------------------

func test_under_way_only_the_hull_and_the_split_show() -> void:
	var strips := _strips(_flowing(0.3))

	assert_array(strips.shown()).contains_exactly([ThermalStrips.HULL, ThermalStrips.SPLIT])


func test_a_strip_that_does_not_apply_hands_its_close_up_back_to_the_hull() -> void:
	var strips := _strips(_flowing(0.3))
	strips.selected = ThermalStrips.STRANDING

	assert_int(strips.current()).is_equal(ThermalStrips.HULL)


func test_glide_heat_shows_while_the_head_holds_a_glides_heat_climbing_then_cooling() -> void:
	var sim := DiveSimulation.new(MediumLayout.first_dive())
	sim.set_autopilot(DiveSimulation.STATION_REACTOR, true)
	sim.advance(0.1)
	var strips := _strips(sim)
	assert_bool(ThermalStrips.GLIDE_HEAT in strips.shown()).is_false()
	var cool := strips.head_fill()
	sim.plot_glide(2000.0)
	sim.start_glide()
	DiveTestKit.run(sim, 4.0, 0.05)
	var gliding := strips.head_fill()
	var words := strips.head_words()
	assert_bool(ThermalStrips.GLIDE_HEAT in strips.shown()).is_true()
	DiveTestKit.fly_glide(sim, true)
	var after := strips.head_fill()
	DiveTestKit.run(sim, 30.0, 0.5)

	assert_float(gliding).is_greater(cool)
	assert_float(after).is_greater(gliding)
	assert_float(strips.head_fill()).is_less(after)
	assert_str(words[0]).contains("CLIMBING")
	assert_str(strips.head_words()[0]).contains("COOLING")
	assert_str(strips.head_words()[1]).contains("GLIDE REACH")
	assert_bool(ThermalStrips.GLIDE_HEAT in strips.shown()).is_true()


func test_stranding_shows_once_sealed_in_and_the_store_only_once_stranded() -> void:
	# Plain rock fills the tunnel in behind.
	var sim := DiveTestKit.heating(0.5)
	var strips := _strips(sim)
	for i in 6000:
		if sim.tunnel_sealed():
			break
		sim.advance(1.0)
	assert_bool(sim.tunnel_sealed()).is_true()
	assert_bool(ThermalStrips.STRANDING in strips.shown()).is_true()
	assert_bool(ThermalStrips.EMERGENCY_STORE in strips.shown()).is_false()
	assert_str(strips.clock_words()[0]).contains("if stranded")

	DiveTestKit.lose_plasma(sim)

	assert_bool(sim.stranded()).is_true()
	assert_bool(ThermalStrips.STRANDING in strips.shown()).is_true()
	assert_bool(ThermalStrips.EMERGENCY_STORE in strips.shown()).is_true()
	assert_str(strips.clock_words()[0]).not_contains("if stranded")


# --- The heat flow ----------------------------------------------------------------

func test_the_columns_branch_runs_down_the_middle_as_wide_as_its_share() -> void:
	var little: HeatFlow = auto_free(HeatFlow.new())
	little.sim = _flowing(0.2)
	var much: HeatFlow = auto_free(HeatFlow.new())
	much.sim = _flowing(0.7)
	for flow: HeatFlow in [little, much]:
		flow.big = true
		flow.size = Vector2(472.0, 220.0)
	var narrow: Rect2 = little.parts().column
	var wide: Rect2 = much.parts().column

	assert_float(wide.size.x).is_greater(narrow.size.x)
	assert_float(narrow.get_center().x).is_equal_approx(little.size.x / 2.0, 0.01)
	# Its width is its share of the Head's: the heat's own division.
	assert_float(wide.size.x / much.parts().head.size.x).is_equal_approx(HeatFlow.column_share(much.sim), 0.001)
	# The hull's branches narrow as the Column's widens.
	assert_float(much.parts().left.size.y).is_less(little.parts().left.size.y)
	assert_float(much.parts().left.size.y).is_equal_approx(much.parts().right.size.y, 0.001)


func test_starved_pumps_show_a_column_narrower_than_the_setting() -> void:
	var sim := _flowing(0.6)

	assert_float(HeatFlow.column_share(sim)).is_equal_approx(
			sim.heat_to_column() / sim.heat_produced(), 0.0001)
	assert_float(HeatFlow.column_share(sim)).is_less_equal(sim.heat_split() + 0.0001)


func test_more_heat_into_the_column_drips_more_survey_value_and_none_drips_with_none_in() -> void:
	var none: HeatFlow = auto_free(HeatFlow.new())
	none.sim = _flowing(0.0)
	var some: HeatFlow = auto_free(HeatFlow.new())
	some.sim = _flowing(0.3)
	var most: HeatFlow = auto_free(HeatFlow.new())
	most.sim = _flowing(0.9)
	for flow: HeatFlow in [none, some, most]:
		flow.big = true

	assert_int(none.drips()).is_equal(0)
	assert_int(some.drips()).is_greater(0)
	assert_int(most.drips()).is_greater(some.drips())


# --- What the split costs, from the simulation --------------------------------------

func test_more_heat_into_the_column_loses_more_of_the_surveys_value() -> void:
	var none := _flowing(0.0)
	var some := _flowing(0.3)
	var most := _flowing(0.9)

	assert_float(none.column_record_lost()).is_equal(0.0)
	assert_float(some.column_record_lost()).is_greater(0.0)
	assert_float(most.column_record_lost()).is_greater(some.column_record_lost())
	assert_float(most.column_record_lost()).is_less_equal(1.0)


func test_less_heat_into_the_column_settles_the_hull_hotter() -> void:
	var outward := _flowing(0.0)
	var inward := _flowing(0.8)

	assert_float(outward.hull_settling_temperature()).is_greater(inward.hull_settling_temperature())
	assert_float(inward.hull_settling_temperature()).is_greater_equal(inward.surroundings_temperature())


func test_nothing_draws_on_the_store_under_way_and_harder_cooling_draws_more_stranded() -> void:
	var under_way := _flowing(0.5)
	for draw: float in ThermalStrips.store_draws(under_way).values():
		assert_float(draw).is_equal(0.0)

	var gentle := DiveTestKit.heating(0.5)
	DiveTestKit.strand(gentle)
	gentle.set_heat_split(0.2)
	var hard := DiveTestKit.heating(0.5)
	DiveTestKit.strand(hard)
	hard.set_heat_split(0.8)
	assert_bool(hard.stranded()).is_true()

	assert_float(hard.store_draw(DiveSimulation.STATION_THERMAL)).is_greater(gentle.store_draw(DiveSimulation.STATION_THERMAL))
	assert_float(ThermalStrips.store_lasts(hard)).is_less(ThermalStrips.store_lasts(gentle))


# --- Self-destruct's guarded switch ---------------------------------------------------

func test_self_destruct_cannot_be_started_without_raising_the_guard() -> void:
	var habitat := await _seated_at_thermal()
	var sim: DiveSimulation = habitat.simulation()
	var view: ThermalStation = habitat._thermal
	view.pressing = func() -> bool: return true

	# Covered: the click lands on the cover and raises it; the switch is not held.
	assert_bool(_click(habitat, &"self_destruct_cover")).is_true()
	await _step(habitat, sim.self_destruct_hold_length() + 0.5)
	assert_bool(sim.self_destructing()).is_false()
	assert_float(sim.self_destruct_hold()).is_equal(0.0)
	assert_bool(view.cover_open).is_true()

	# Raised, the switch held three seconds starts it.
	assert_bool(_click(habitat, &"self_destruct")).is_true()
	await _step(habitat, sim.self_destruct_hold_length() + 0.5)
	assert_bool(sim.self_destructing()).is_true()

	# A click on the switch while it runs cancels it.
	assert_bool(_click(habitat, &"self_destruct")).is_true()
	assert_bool(sim.self_destructing()).is_false()


func test_the_switch_under_a_closed_cover_does_nothing() -> void:
	var habitat := await _seated_at_thermal()
	var sim: DiveSimulation = habitat.simulation()
	var view: ThermalStation = habitat._thermal
	view.pressing = func() -> bool: return true
	var guard := view.strips().guard()

	# The cover lies over the switch while closed.
	assert_bool(guard.cover_rect().encloses(guard.base_rect())).is_true()
	# Raised, it stands clear of the switch.
	_click(habitat, &"self_destruct_cover")
	await _step(habitat, STEP)
	assert_bool(guard.cover_rect().intersects(guard.base_rect())).is_false()
	# Closed again, a hold stops and the switch is out of reach.
	_click(habitat, &"self_destruct")
	await _step(habitat, 0.5)
	assert_float(sim.self_destruct_hold()).is_greater(0.0)
	_click(habitat, &"self_destruct_cover")
	await _step(habitat, sim.self_destruct_hold_length())
	assert_bool(view.cover_open).is_false()
	assert_bool(sim.self_destructing()).is_false()
	assert_float(sim.self_destruct_hold()).is_equal(0.0)


func test_k_raises_the_cover_itself_and_holds() -> void:
	var habitat := await _seated_at_thermal()
	var sim: DiveSimulation = habitat.simulation()
	var view: ThermalStation = habitat._thermal
	view.pressing = func() -> bool: return true

	habitat.run_key(&"self_destruct", 0)
	await _step(habitat, sim.self_destruct_hold_length() + 0.5)

	assert_bool(view.cover_open).is_true()
	assert_bool(sim.self_destructing()).is_true()


# --- °C and the hull's history (#223) ------------------------------------------

func _thermal_view(habitat: Node3D) -> ThermalStation:
	for view: StationView in habitat.get(&"_views"):
		if view is ThermalStation:
			return view
	return null


func test_the_hull_reads_in_degrees_celsius_the_simulations_kelvin_less_the_ice_point() -> void:
	var sim := DiveTestKit.run(DiveTestKit.heating(0.6), 30.0)
	var strips := _strips(sim)

	assert_str(strips.hull_text()).is_equal("%d" % roundi(sim.vessel_temperature() - 273.15))
	assert_float(ThermalGauge.celsius(sim.vessel_temperature())).is_less(sim.vessel_temperature())


func test_the_hull_close_up_plots_the_hull_warming_over_the_last_minutes() -> void:
	var habitat := await _seated_at_thermal()
	habitat.simulation().set_power(1.0)
	await _step(habitat, 20.0)
	var history := _thermal_view(habitat).hull_history
	var detail: ThermalDetail = DiveTestKit.station(habitat, "Thermal").right_panel().instrument()
	detail.refresh()

	assert_int(history.size()).is_greater(1)
	var kept := history.values()
	assert_float(kept[kept.size() - 1]).is_greater(kept[0])
	assert_float(kept[kept.size() - 1]).is_equal_approx(habitat.simulation().vessel_temperature(), 5.0)
	assert_bool(detail.chart().has_area()).is_true()
	# The chart lies under the gauge, inside the panel.
	assert_float(detail.chart().position.y).is_greater_equal(detail.gauge().position.y + detail.gauge().size.y)
	assert_float(detail.chart().end.y).is_less_equal(detail.size.y)


func test_the_history_is_on_the_hull_close_up_alone() -> void:
	var habitat := await _seated_at_thermal()
	var detail: ThermalDetail = DiveTestKit.station(habitat, "Thermal").right_panel().instrument()
	_click(habitat, &"heat_split")
	await _step(habitat, STEP)
	detail.refresh()

	assert_bool(detail.chart().has_area()).is_false()
