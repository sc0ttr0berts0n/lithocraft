# The Reactor as a pair of panels in the Habitat (#184): folding out from the
# ring while the crew is at it, its controls clicked with the centre dot from
# the Arm doing what their keys do.
extends GdUnitTestSuite

const ACTIVE := DiveSimulation.CHANNEL_ACTIVE
const STANDBY := DiveSimulation.CHANNEL_STANDBY


## A Habitat seated at `station`, stepped long enough for the panels to
## fold to where they go, and laid out.
func _seated_at(station: String) -> Node3D:
	var habitat := DiveTestKit.staged_habitat(self)
	habitat.simulation().set_power(0.5)
	habitat.seat_at(DiveTestKit.station_sim_name(station))
	for i in 180:
		habitat._physics_process(1.0 / 60.0)
	await DiveTestKit.laid_out(self)
	return habitat


## Looks onto the Reactor's control named `reading` and clicks.
func _click(habitat: Node3D, reading: StringName) -> bool:
	var reactor := DiveTestKit.station(habitat, "Reactor")
	var index := -1
	for i in reactor.face().readings.size():
		if reactor.instrument(i) == reading:
			index = i
	assert_int(index).override_failure_message("the Reactor has no %s" % reading).is_greater_equal(0)
	habitat.look_onto(reactor.reading_point(index))
	return habitat.press_under_dot()


func test_the_reactor_is_a_pair_of_panels_with_its_keys_on_its_controls() -> void:
	var habitat := DiveTestKit.staged_habitat(self)
	var reactor := DiveTestKit.station(habitat, "Reactor")

	assert_object(reactor.right_panel()).is_not_null()
	assert_object(reactor.key_list()).is_null()
	# Since #197 every Station is a pair: none keeps a key list.
	assert_object(DiveTestKit.station(habitat, "Navigation").key_list()).is_null()
	# Navigation's is a wide one (#246): one panel, no right panel.
	assert_object(DiveTestKit.station(habitat, "Navigation").right_panel()).is_null()


func test_the_panels_fold_out_while_the_crew_is_at_the_reactor_and_back_when_not() -> void:
	var at := await _seated_at("Reactor")
	var reactor := DiveTestKit.station(at, "Reactor")
	assert_float(reactor.folded().x).is_less(0.05)
	assert_float(reactor.folded().y).is_less(0.05)

	at.seat_at(DiveSimulation.STATION_DRIVE)
	at._physics_process(1.0 / 60.0)
	at._physics_process(1.0 / 60.0)
	# Folding, the right panel behind the left.
	assert_float(reactor.folded().x).is_greater(reactor.folded().y)
	for i in 240:
		at._physics_process(1.0 / 60.0)
	assert_float(reactor.folded().x).is_greater(GimballedStation.FOLD_REST * 0.9)


func test_a_pair_lies_whole_on_its_face_open_and_its_readings_are_on_it() -> void:
	var habitat := await _seated_at("Reactor")
	var reactor := DiveTestKit.station(habitat, "Reactor")
	var face := reactor.face()

	assert_float(face.bounds.size.x).is_equal_approx(GimballedStation.SCREEN_SIZE.x
			+ GimballedStation.KEYS_GAP + GimballedStation.KEYS_WIDTH, 0.001)
	for i in face.readings.size():
		assert_bool(face.bounds.grow(0.001).encloses(face.readings[i])).is_true()


func test_clicking_shift_swaps_the_channels_as_its_key_does() -> void:
	var habitat := await _seated_at("Reactor")
	var sim: DiveSimulation = habitat.simulation()
	DiveTestKit.tune(sim, STANDBY, Vector2(2.4, 0.4))
	var standby := sim.counter_wave_frequency(STANDBY)

	assert_bool(_click(habitat, &"shift")).is_true()
	habitat._physics_process(1.0 / 60.0)

	assert_float(sim.counter_wave_frequency(ACTIVE)).is_equal_approx(standby, 0.0001)


func test_clicking_frequency_up_tunes_the_selected_channel_one_step() -> void:
	var habitat := await _seated_at("Reactor")
	var sim: DiveSimulation = habitat.simulation()
	var before := sim.counter_wave_frequency(sim.selected_channel())

	assert_bool(_click(habitat, &"tune_frequency_1")).is_true()

	assert_float(sim.counter_wave_frequency(sim.selected_channel())) \
			.is_equal_approx(before * (1.0 + ReactorStation.FREQUENCY_STEP), 0.0001)


func test_clicking_a_lane_picks_it_and_the_tuning_control_swaps_back() -> void:
	var habitat := await _seated_at("Reactor")
	var sim: DiveSimulation = habitat.simulation()
	assert_str(sim.selected_channel()).is_equal(STANDBY)

	assert_bool(_click(habitat, &"pick_active")).is_true()
	assert_str(sim.selected_channel()).is_equal(ACTIVE)
	# Picking it again keeps it.
	_click(habitat, &"pick_active")
	assert_str(sim.selected_channel()).is_equal(ACTIVE)

	assert_bool(_click(habitat, &"select_channel")).is_true()
	assert_str(sim.selected_channel()).is_equal(STANDBY)


func test_a_control_that_would_do_nothing_takes_the_click_and_does_nothing() -> void:
	var habitat := await _seated_at("Reactor")
	var sim: DiveSimulation = habitat.simulation()
	var store := sim.emergency_store()

	assert_bool(_click(habitat, &"relight")).is_true()

	assert_bool(sim.plasma_lost()).is_false()
	assert_float(sim.emergency_store()).is_equal(store)


func test_a_click_on_the_lanes_writing_or_off_any_control_presses_nothing() -> void:
	var habitat := await _seated_at("Reactor")
	var reactor := DiveTestKit.station(habitat, "Reactor")
	var face := reactor.face()
	# The header strip: the Station's name.
	habitat.look_onto(reactor.reading_point(0))

	assert_bool(habitat.press_under_dot()).is_false()
	assert_object(reactor.button_at(Vector2(face.bounds.end.x + 1.0, 0.0))).is_null()


# --- #194: PULSE, the tabs, a held control ------------------------------------

## The Reactor's left panel in the Habitat.
func _display(habitat: Node3D) -> PlasmaDisplay:
	for node in DiveTestKit.station(habitat, "Reactor").find_children("*", "PlasmaDisplay", true, false):
		return node as PlasmaDisplay
	return null


func test_clicking_pulse_fires_the_spot_shot() -> void:
	var habitat := await _seated_at("Reactor")
	var sim: DiveSimulation = habitat.simulation()
	var cool := sim.transducer_heat()

	assert_bool(_click(habitat, &"spot_shot")).is_true()
	habitat._physics_process(1.0 / 60.0)

	assert_float(sim.transducer_heat()).is_greater(cool)


func test_u_and_a_click_on_the_other_tab_turn_the_left_panel() -> void:
	var habitat := await _seated_at("Reactor")
	var display := _display(habitat)
	assert_str(display.tab).is_equal(PlasmaDisplay.TAB_DIAL)

	habitat.run_key(&"reactor_tab", 0)
	assert_str(display.tab).is_equal(PlasmaDisplay.TAB_POWER)
	habitat._physics_process(1.0 / 60.0)
	assert_array(Array(display.power_texts())).is_not_empty()
	await DiveTestKit.laid_out(self)

	assert_bool(_click(habitat, &"reactor_tab")).is_true()
	assert_str(display.tab).is_equal(PlasmaDisplay.TAB_DIAL)


func test_a_tuning_control_held_repeats_and_stops_when_let_go() -> void:
	var habitat := await _seated_at("Reactor")
	var sim: DiveSimulation = habitat.simulation()
	var before := sim.counter_wave_frequency(sim.selected_channel())
	assert_bool(_click(habitat, &"tune_frequency_1")).is_true()
	var once := sim.counter_wave_frequency(sim.selected_channel())

	habitat._dot.repeat_held(HoldRepeat.DELAY_S * 2.0, true)
	var held := sim.counter_wave_frequency(sim.selected_channel())
	habitat._dot.repeat_held(1.0 / 60.0, false)
	habitat._dot.repeat_held(HoldRepeat.DELAY_S * 2.0, true)

	assert_float(once).is_greater(before)
	assert_float(held).is_greater(once)
	assert_float(sim.counter_wave_frequency(sim.selected_channel())).is_equal(held)


func test_a_held_shift_does_not_repeat() -> void:
	var habitat := await _seated_at("Reactor")
	var sim: DiveSimulation = habitat.simulation()
	DiveTestKit.tune(sim, STANDBY, Vector2(2.4, 0.4))
	var standby := sim.counter_wave_frequency(STANDBY)
	assert_bool(_click(habitat, &"shift")).is_true()

	habitat._dot.repeat_held(HoldRepeat.DELAY_S * 4.0, true)
	habitat._physics_process(1.0 / 60.0)

	assert_float(sim.counter_wave_frequency(ACTIVE)).is_equal_approx(standby, 0.0001)
