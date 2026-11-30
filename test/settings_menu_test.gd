# The settings menu over the dive (#230): Esc opens it wherever the crew are
# (on foot, at a Station, in the Cockpit), the dive takes no steps while it is
# open, and Esc or Resume closes it. Its mouse sensitivity slider turns the
# look at once and is kept (PlayerSettings) for the next run. In a real
# Habitat, keys sent as the engine sends them; each test keeps its own
# settings file, never the player's.
extends GdUnitTestSuite

const STEP := 1.0 / 60.0

var _path := ""


func before_test() -> void:
	_path = "user://test_settings_%d.cfg" % Time.get_ticks_usec()


func after_test() -> void:
	get_tree().paused = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_path))


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	return event


func _habitat() -> Node3D:
	var habitat := DiveTestKit.staged_habitat(self, Scenario.first_dive())
	habitat.settings_menu().settings_path = _path
	habitat._physics_process(STEP)
	return habitat


func _esc(habitat: Node3D) -> void:
	# The menu hears keys first while it is open (the dive is paused then).
	var menu: SettingsMenu = habitat.settings_menu()
	if menu.is_open():
		menu._unhandled_input(_key(KEY_ESCAPE))
	else:
		habitat._unhandled_input(_key(KEY_ESCAPE))


func _steps(habitat: Node3D, count: int) -> void:
	for i in count:
		habitat._physics_process(STEP)


func _in_the_cockpit() -> Node3D:
	var habitat := _habitat()
	habitat.seat_at(DiveSimulation.STATION_DRIVE)
	habitat._physics_process(STEP)
	habitat._unhandled_input(_key(KEY_F))
	_steps(habitat, 300)
	assert_bool(habitat.in_cockpit()).is_true()
	return habitat


func test_esc_opens_the_menu_on_foot_at_every_station_and_in_the_cockpit() -> void:
	var places: Array[Node3D] = [_habitat()]
	for name: StringName in [DiveSimulation.STATION_REACTOR, DiveSimulation.STATION_DRIVE,
			DiveSimulation.STATION_NAVIGATION, DiveSimulation.STATION_THERMAL,
			DiveSimulation.STATION_BORE, DiveSimulation.STATION_COMMS]:
		var at := _habitat()
		at.seat_at(name)
		at._physics_process(STEP)
		places.append(at)
	places.append(_in_the_cockpit())
	for habitat in places:
		_esc(habitat)
		assert_bool(habitat.settings_menu().is_open()).is_true()
		_esc(habitat)
		assert_bool(habitat.settings_menu().is_open()).is_false()


func test_while_the_menu_is_open_the_dive_takes_no_steps() -> void:
	var habitat := _habitat()
	var sim: DiveSimulation = habitat.simulation()
	_esc(habitat)
	var opened_at := sim.dive_time()

	_steps(habitat, 30)

	assert_float(sim.dive_time()).is_equal(opened_at)
	assert_bool(get_tree().paused).is_true()


func test_closing_the_menu_lets_the_dive_run_again() -> void:
	var habitat := _habitat()
	var sim: DiveSimulation = habitat.simulation()
	_esc(habitat)
	_esc(habitat)
	var closed_at := sim.dive_time()

	_steps(habitat, 30)

	assert_float(sim.dive_time()).is_greater(closed_at)
	assert_bool(get_tree().paused).is_false()


func test_resume_closes_the_menu_as_esc_does() -> void:
	var habitat := _habitat()
	_esc(habitat)

	habitat.settings_menu().resume()

	assert_bool(habitat.settings_menu().is_open()).is_false()
	assert_bool(get_tree().paused).is_false()


func test_in_the_cockpit_esc_opens_the_menu_and_keeps_the_crew_seated() -> void:
	var habitat := _in_the_cockpit()

	_esc(habitat)
	_esc(habitat)
	_steps(habitat, 300)

	assert_bool(habitat.in_cockpit()).is_true()


func test_in_the_cockpit_f_alone_leaves_the_seat() -> void:
	assert_array(KeyMap.binding(&"leave_cockpit").keys).is_equal([KEY_F])


func test_moving_the_slider_turns_the_look_at_once_and_keeps_it() -> void:
	var habitat := _habitat()
	var menu: SettingsMenu = habitat.settings_menu()
	_esc(habitat)
	var lower := PlayerSettings.SENSITIVITY_DEFAULT * 0.5

	menu.set_sensitivity(lower)

	assert_float(habitat._crew.sensitivity).is_equal_approx(lower, 0.0001)
	# A fresh read of the file, as the next run makes.
	assert_float(PlayerSettings.mouse_sensitivity(_path)).is_equal_approx(lower, 0.0001)


func test_the_slider_runs_the_whole_kept_range_in_equal_ratios() -> void:
	var slider := SettingsMenu.sensitivity_slider(_path)
	auto_free(slider)

	assert_float(slider.min_value).is_equal(PlayerSettings.SENSITIVITY_LEAST)
	assert_float(slider.max_value).is_equal(PlayerSettings.SENSITIVITY_MOST)
	# The default sits between its ends, and each step along it changes the
	# feel by the same ratio.
	assert_float(PlayerSettings.SENSITIVITY_DEFAULT).is_between(slider.min_value, slider.max_value)
	assert_bool(slider.exp_edit).is_true()


func test_the_menu_writes_the_sensitivity_as_a_multiple() -> void:
	assert_str(SettingsMenu.sensitivity_words(0.5)).contains("0.5")
	assert_str(SettingsMenu.sensitivity_words(1.25)).contains("1.25")
