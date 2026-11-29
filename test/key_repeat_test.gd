# Holding a key (#173, the play test's finding 7): the Reactor's tuning keys
# repeat as the keyboard repeats a held key; every other key acts once a
# press. Sent to a real Habitat as the engine sends them: a press, then the
# keyboard's repeats of it (echoes).
extends GdUnitTestSuite


func _key(code: Key, echo: bool) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	event.echo = echo
	return event


func _at_the_reactor() -> Node3D:
	var habitat := DiveTestKit.staged_habitat(self, Scenario.first_dive())
	habitat.seat_at(DiveSimulation.STATION_REACTOR)
	habitat._physics_process(1.0 / 60.0)
	return habitat


func test_holding_a_tuning_key_keeps_tuning() -> void:
	var habitat := _at_the_reactor()
	var sim: DiveSimulation = habitat.simulation()
	var code: Key = KeyMap.binding(&"tune_frequency").keys[1]
	var amplitude_code: Key = KeyMap.binding(&"tune_amplitude").keys[1]
	var channel := sim.selected_channel()

	habitat._unhandled_input(_key(code, false))
	var pressed := sim.counter_wave_frequency(channel)
	habitat._unhandled_input(_key(code, true))
	var once := sim.counter_wave_frequency(channel)
	habitat._unhandled_input(_key(code, true))

	assert_float(once).is_greater(pressed)
	assert_float(sim.counter_wave_frequency(channel)).is_greater(once)

	var amplitude := sim.counter_wave_amplitude(channel)
	habitat._unhandled_input(_key(amplitude_code, true))
	assert_float(sim.counter_wave_amplitude(channel)).is_greater(amplitude)


func test_holding_any_other_key_acts_once() -> void:
	var habitat := _at_the_reactor()
	var sim: DiveSimulation = habitat.simulation()
	var select: Key = KeyMap.binding(&"select_channel").keys[0]

	habitat._unhandled_input(_key(select, false))
	var chosen := sim.selected_channel()
	habitat._unhandled_input(_key(select, true))
	habitat._unhandled_input(_key(select, true))

	# A held C does not flip the channel back and forth.
	assert_str(String(sim.selected_channel())).is_equal(String(chosen))


func test_only_stepping_keys_repeat() -> void:
	var habitat_script: GDScript = load("res://view/habitat.gd")
	var repeating: Array = habitat_script.get_script_constant_map()["REPEATING"]

	for action: StringName in repeating:
		assert_bool(KeyMap.binding(action).is_empty()).is_false()
	for never in [&"shift", &"select_channel", &"relight", &"self_destruct", &"new_dive", &"arm"]:
		assert_bool(repeating.has(never)).is_false()
