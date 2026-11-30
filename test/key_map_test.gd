# Tests at the key map's seam: the one list of keys that the Habitat's input,
# each Station's screen and the F1 controls all read. What a key does where
# the crew stands is what the map says is shown there, so screen and input
# cannot disagree. Plain data, no scene.
extends GdUnitTestSuite

const STATIONS_IN_USE: Array[StringName] = [
	DiveSimulation.STATION_REACTOR,
	DiveSimulation.STATION_DRIVE,
	DiveSimulation.STATION_THERMAL,
	DiveSimulation.STATION_NAVIGATION,
	DiveSimulation.STATION_BORE,
	DiveSimulation.STATION_COMMS,
]


func test_every_station_in_use_has_keys_to_show() -> void:
	for station in STATIONS_IN_USE:
		assert_bool(KeyMap.bindings_at(station).is_empty()).override_failure_message(
				"%s has no keys" % station).is_false()


func test_a_key_pressed_at_a_station_does_what_its_screen_shows() -> void:
	for station in STATIONS_IN_USE:
		for binding in KeyMap.bindings_at(station):
			for i in binding.keys.size():
				var found := KeyMap.find(binding.keys[i], [KeyMap.ANYWHERE, station])
				assert_str(String(found.get(&"action", &""))).override_failure_message(
						"%s at %s runs %s, not %s" % [KeyMap.name_of(binding.keys[i]), station,
						found.get(&"action", &"nothing"), binding.action]).is_equal(String(binding.action))
				assert_int(found.index).is_equal(i)


func test_a_key_shown_anywhere_works_anywhere() -> void:
	for binding in KeyMap.bindings_at(KeyMap.ANYWHERE):
		if binding.held:
			continue
		for i in binding.keys.size():
			for station in STATIONS_IN_USE:
				var found := KeyMap.find(binding.keys[i], [KeyMap.ANYWHERE, station])
				assert_str(String(found.get(&"action", &""))).override_failure_message(
						"%s at %s is taken by the Station" % [KeyMap.name_of(binding.keys[i]), station]
						).is_equal(String(binding.action))


func test_a_station_key_does_nothing_away_from_its_station() -> void:
	for binding in KeyMap.bindings_at(DiveSimulation.STATION_REACTOR):
		for code in binding.keys:
			var found := KeyMap.find(code, [KeyMap.ANYWHERE, DiveSimulation.STATION_BORE])
			assert_str(String(found.get(&"action", &""))).is_not_equal(String(binding.action))


func test_held_keys_are_read_while_held_not_run_on_a_press() -> void:
	var walk: Dictionary = KeyMap.binding(&"walk")
	assert_bool(walk.held).is_true()
	for code in walk.keys:
		assert_str(String(KeyMap.find(code, [KeyMap.ANYWHERE]).get(&"action", &""))).is_not_equal("walk")


## Every key runs `_key_<action>(index)`, found by name (Habitat.run_key()):
## a Station's key on that Station's view logic (its StationView, the
## Cockpit's on the Drive's), every other on the Habitat or a part of the room
## it hands keys to; and no action is handled twice, so which one runs never
## depends on the order they are asked in.
func test_the_habitat_runs_every_action_on_the_map() -> void:
	var habitat := load("res://view/habitat.gd") as Script
	var by_place := {}
	for row in habitat.STATIONS:
		if row[5] != null:
			by_place[row[2]] = [row[5]]
	if by_place.has(DiveSimulation.STATION_DRIVE):
		by_place[KeyMap.COCKPIT] = by_place[DiveSimulation.STATION_DRIVE]
	var room: Array = [habitat]
	room.append_array(habitat.ROOM_KEY_HANDLERS)
	var handlers: Array = room.duplicate()
	for row in habitat.STATIONS:
		if row[5] != null:
			handlers.append(row[5])
	for binding in KeyMap.bindings():
		if binding.held:
			continue
		var method := "_key_%s" % binding.action
		var owners: Array = by_place.get(binding.where, room).filter(func(s: Script) -> bool: return _has(s, method))
		assert_int(owners.size()).override_failure_message(
				"no handler of %s has %s" % [binding.where, method]).is_equal(1)
		var all: Array = handlers.filter(func(s: Script) -> bool: return _has(s, method))
		assert_int(all.size()).override_failure_message("%s is handled twice" % method).is_equal(1)


func _has(script: Script, method: String) -> bool:
	for found in script.get_script_method_list():
		if found.name == method:
			return true
	return false


func test_every_key_on_the_map_has_a_prompt() -> void:
	for binding in KeyMap.bindings():
		for code in binding.keys:
			assert_object(KeyPrompt.texture(code)).override_failure_message(
					"no prompt for %s" % KeyMap.name_of(code)).is_not_null()


func test_a_key_without_its_own_picture_shows_its_glyph_on_a_blank() -> void:
	assert_str(KeyPrompt.glyph(KEY_PERIOD)).is_equal(".")
	assert_str(KeyPrompt.glyph(KEY_COMMA)).is_equal(",")
	assert_object(KeyPrompt.texture(KEY_PERIOD)).is_equal(KeyPrompt.texture(KEY_COMMA))
	assert_str(KeyPrompt.glyph(KEY_T)).is_empty()
	assert_object(KeyPrompt.texture(KEY_T)).is_not_equal(KeyPrompt.texture(KEY_G))


func test_two_keys_that_look_the_same_are_shown_once() -> void:
	assert_int(KeyPrompt.distinct([KEY_ENTER, KEY_KP_ENTER]).size()).is_equal(1)
	assert_int(KeyPrompt.distinct([KEY_T, KEY_G]).size()).is_equal(2)
	assert_int(KeyPrompt.distinct([KEY_PERIOD, KEY_COMMA]).size()).is_equal(2)


func test_a_label_names_every_key_of_its_action() -> void:
	var label := KeyMap.label(&"tune_frequency")
	for code in KeyMap.binding(&"tune_frequency").keys:
		assert_str(label).contains(KeyMap.name_of(code))


func test_a_label_for_one_key_names_only_that_key() -> void:
	var keys: Array = KeyMap.binding(&"power_step").keys
	var label := KeyMap.label(&"power_step", 0)
	assert_str(label).contains(KeyMap.name_of(keys[0]))
	assert_str(label).not_contains(KeyMap.name_of(keys[1]))


func test_the_debug_menu_opens_from_anywhere() -> void:
	assert_str(String(KeyMap.binding(&"debug_menu").where)).is_equal(String(KeyMap.ANYWHERE))
	assert_bool(KeyMap.bindings_at(KeyMap.DEBUG).is_empty()).is_false()


func test_a_debug_key_does_what_the_debug_menu_shows_wherever_the_crew_stands() -> void:
	for binding in KeyMap.bindings_at(KeyMap.DEBUG):
		for i in binding.keys.size():
			for station in STATIONS_IN_USE:
				var found := KeyMap.find(binding.keys[i], [KeyMap.ANYWHERE, station, KeyMap.DEBUG])
				assert_str(String(found.get(&"action", &""))).override_failure_message(
						"%s in the debug menu at %s runs %s" % [KeyMap.name_of(binding.keys[i]),
						station, found.get(&"action", &"nothing")]).is_equal(String(binding.action))


func test_debug_keys_do_nothing_while_the_debug_menu_is_closed() -> void:
	var everywhere: Array = [KeyMap.ANYWHERE]
	everywhere.append_array(STATIONS_IN_USE)
	for binding in KeyMap.bindings_at(KeyMap.DEBUG):
		for code in binding.keys:
			assert_str(String(KeyMap.find(code, everywhere).get(&"action", &""))).is_not_equal(
					String(binding.action))


func test_the_numpad_keys_show_as_numpad_prompts() -> void:
	assert_str(KeyPrompt.glyph(KEY_KP_7)).is_empty()
	assert_str(KeyPrompt.glyph(KEY_KP_SUBTRACT)).is_empty()
	assert_str(KeyPrompt.glyph(KEY_KP_PERIOD)).is_equal(".")
	assert_object(KeyPrompt.texture(KEY_KP_ADD, true)).is_not_equal(KeyPrompt.texture(KEY_KP_ADD))
	assert_str(KeyMap.label(&"debug_menu")).contains("Num")


func test_no_two_keys_at_one_place_clash() -> void:
	for where in KeyMap.places():
		var seen := {}
		for binding in KeyMap.bindings_at(where):
			if binding.held:
				continue
			for code in binding.keys:
				assert_bool(seen.has(code)).override_failure_message("%s twice at %s" % [
						KeyMap.name_of(code), where]).is_false()
				seen[code] = true


## The Course is plotted at Navigation alone: the Drive only nudges off it
## and comes back to it (ticket #65).
func test_the_drive_has_no_key_that_sets_dive_level_or_climb() -> void:
	var drive := [KeyMap.ANYWHERE, DiveSimulation.STATION_DRIVE]
	var navigation := [KeyMap.ANYWHERE, DiveSimulation.STATION_NAVIGATION]
	for action: StringName in [&"plot_pitch_step", &"plot_pitch_fine", &"dial_wheel"]:
		for code in KeyMap.binding(action).keys:
			assert_str(String(KeyMap.find(code, navigation).get(&"action", &""))).is_equal(String(action))
			assert_str(String(KeyMap.find(code, drive).get(&"action", &""))).is_not_equal(String(action))
	for binding in KeyMap.bindings_at(DiveSimulation.STATION_DRIVE):
		for word in ["dive", "level", "climb"]:
			assert_str((binding.does as String).to_lower()).not_contains(word)
	assert_dict(KeyMap.binding(&"end_override")).is_not_empty()


## The Drive's panel is the glance from the Arm (#195): no Nudge is worked
## from it; the Cockpit's keys nudge.
func test_no_nudge_is_worked_from_the_drive_s_panel() -> void:
	for binding in KeyMap.bindings_at(DiveSimulation.STATION_DRIVE):
		assert_str((binding.does as String).to_lower()).not_contains("nudge")
		assert_str((binding.does as String).to_lower()).not_contains("roll left")
	for action: StringName in [&"cockpit_pitch", &"cockpit_yaw", &"cockpit_roll"]:
		assert_str(String(KeyMap.binding(action).where)).is_equal(String(KeyMap.COCKPIT))


## In the Cockpit (#180): its keys, then the Drive's, where the crew sit.
func test_in_the_cockpit_its_keys_do_what_f1_shows() -> void:
	var seated := [KeyMap.ANYWHERE, KeyMap.COCKPIT, DiveSimulation.STATION_DRIVE]
	for binding in KeyMap.bindings_at(KeyMap.COCKPIT):
		for i in binding.keys.size():
			var found := KeyMap.find(binding.keys[i], seated)
			assert_str(String(found.get(&"action", &""))).override_failure_message(
					"%s in the Cockpit runs %s, not %s" % [KeyMap.name_of(binding.keys[i]),
					found.get(&"action", &"nothing"), binding.action]).is_equal(String(binding.action))


func test_in_the_cockpit_steering_is_wasd_and_qe() -> void:
	assert_array(KeyMap.binding(&"cockpit_pitch").keys).is_equal([KEY_W, KEY_S])
	assert_array(KeyMap.binding(&"cockpit_yaw").keys).is_equal([KEY_A, KEY_D])
	assert_array(KeyMap.binding(&"cockpit_roll").keys).is_equal([KEY_Q, KEY_E])
	assert_array(KeyMap.binding(&"leave_cockpit").keys).is_equal([KEY_F])
	assert_array(KeyMap.binding(&"enter_cockpit").keys).is_equal([KEY_F])
	assert_str(String(KeyMap.binding(&"enter_cockpit").where)).is_equal(String(DiveSimulation.STATION_DRIVE))


func test_in_the_cockpit_every_drive_key_it_does_not_take_still_works() -> void:
	var seated := [KeyMap.ANYWHERE, KeyMap.COCKPIT, DiveSimulation.STATION_DRIVE]
	var taken := {}
	for binding in KeyMap.bindings_at(KeyMap.COCKPIT):
		for code in binding.keys:
			taken[code] = true
	for binding in KeyMap.bindings_at(DiveSimulation.STATION_DRIVE):
		for i in binding.keys.size():
			if taken.has(binding.keys[i]):
				continue
			assert_str(String(KeyMap.find(binding.keys[i], seated).get(&"action", &""))).is_equal(
					String(binding.action))


func test_the_cockpit_keys_do_nothing_out_of_it() -> void:
	for station in STATIONS_IN_USE:
		for binding in KeyMap.bindings_at(KeyMap.COCKPIT):
			for code in binding.keys:
				var found := KeyMap.find(code, [KeyMap.ANYWHERE, station])
				assert_str(String(found.get(&"action", &""))).is_not_equal(String(binding.action))


func test_f1_lists_the_cockpit_after_the_drive() -> void:
	var places := KeyMap.places()

	assert_int(places.find(KeyMap.COCKPIT)).is_equal(places.find(DiveSimulation.STATION_DRIVE) + 1)
	assert_int(places.count(KeyMap.COCKPIT)).is_equal(1)
	assert_str(String(places[0])).is_equal(String(KeyMap.ANYWHERE))


## The play test's finding 12: the Beam's aim keys are named as they turn it.
func test_the_beams_aim_keys_read_beam_pitch_and_beam_roll() -> void:
	assert_str(KeyMap.binding(&"beam_aim_up").does).contains("beam pitch")
	assert_str(KeyMap.binding(&"beam_aim_across").does).contains("beam roll")


## Observing is a deed from the Arm (#179): a click on a feature in the Column
## locks on, and no key at the Bore Station observes.
func test_no_key_at_the_bore_station_observes_a_feature() -> void:
	assert_dict(KeyMap.binding(&"observe")).is_empty()
	assert_dict(KeyMap.find(KEY_F, [KeyMap.ANYWHERE, DiveSimulation.STATION_BORE])).is_empty()
	assert_str(String(KeyMap.find(KeyMap.MOUSE, [KeyMap.ANYWHERE, DiveSimulation.STATION_BORE]).action)).is_equal("click")


func test_the_bore_station_can_halt_the_drive() -> void:
	assert_str(String(KeyMap.binding(&"drive_halt").where)).is_equal(String(DiveSimulation.STATION_BORE))


func test_held_by_the_arm_wasd_ride_it_round_and_along_the_column() -> void:
	assert_array(KeyMap.binding(&"arm_round").keys).is_equal([KEY_A, KEY_D])
	assert_array(KeyMap.binding(&"arm_along").keys).is_equal([KEY_W, KEY_S])
	assert_bool(KeyMap.binding(&"arm_round").held).is_true()
	assert_bool(KeyMap.binding(&"arm_along").held).is_true()


func test_the_links_keys_work_at_comms_and_not_at_the_bore_station() -> void:
	for action: StringName in [&"link", &"sort_queue"]:
		var binding := KeyMap.binding(action)
		assert_str(String(binding.where)).is_equal(String(DiveSimulation.STATION_COMMS))
		for code in binding.keys:
			var found := KeyMap.find(code, [KeyMap.ANYWHERE, DiveSimulation.STATION_BORE])
			assert_str(String(found.get(&"action", &""))).is_not_equal(String(action))


## The wheel is keys of its own (#226): a notch over Navigation's dials turns
## them; where nothing binds it, a notch presses as a click did before.
func test_a_wheel_notch_is_its_own_key_and_a_click_where_nothing_binds_it() -> void:
	for button in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var notch := InputEventMouseButton.new()
		notch.button_index = button
		notch.pressed = true
		var code := KeyMap.code_of(notch)
		assert_int(code).is_not_equal(KeyMap.MOUSE)
		assert_str(String(KeyMap.find(code, [KeyMap.ANYWHERE, DiveSimulation.STATION_NAVIGATION]).action)).is_equal(
				"dial_wheel")
		assert_str(String(KeyMap.find(code, [KeyMap.ANYWHERE, DiveSimulation.STATION_REACTOR]).action)).is_equal(
				"click")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	assert_int(KeyMap.code_of(click)).is_equal(KeyMap.MOUSE)


func test_a_key_with_shift_is_its_own_key_and_the_key_alone_where_nothing_binds_it() -> void:
	var at_navigation := [KeyMap.ANYWHERE, DiveSimulation.STATION_NAVIGATION]
	var press := InputEventKey.new()
	press.physical_keycode = KEY_C
	press.pressed = true
	assert_dict(KeyMap.find(KeyMap.code_of(press), at_navigation)).is_equal({action = &"scope_zoom", index = 0})
	press.shift_pressed = true
	assert_dict(KeyMap.find(KeyMap.code_of(press), at_navigation)).is_equal({action = &"scope_zoom", index = 1})
	assert_str(KeyMap.label(&"scope_zoom", 1)).contains("Shift")
	press.physical_keycode = KEY_P
	assert_str(String(KeyMap.find(KeyMap.code_of(press), at_navigation).action)).is_equal("pulse")
