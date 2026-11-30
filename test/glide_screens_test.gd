# The Glide on the Stations' screens (ticket #123): Navigation's and the
# Drive's show the plotted Glide, the range left and the Glide's state; the
# Reactor says no Wobble reaches the plasma and, after, that the Head idles;
# the Bore Station that there is no Column to read. Staged as a screenshot's
# tile is, on the First dive, which starts surveyed.
extends GdUnitTestSuite


func _staged(look: String, seconds: float, commands: Array) -> Node:
	var args := ["--look", look, "--time", str(seconds), "--out", "unused.png"]
	for command: String in commands:
		args.append_array(["--do", command])
	var habitat := DiveTestKit.staged_shot(self, args)
	await DiveTestKit.laid_out(self)
	return habitat


## Every word a Station writes: its screen's, and a pair's right panel's
## (the Reactor's power lines are on its POWER tab, #194).
func _written(habitat: Node, station_name: String) -> String:
	var station := DiveTestKit.station(habitat, station_name)
	var words := station.screen().texts()
	if station.right_panel() and station.right_panel().instrument().has_method(&"texts"):
		words.append_array(station.right_panel().instrument().call(&"texts"))
	# Navigation's one screen (#246) writes on its one panel.
	for screen in station.screen().root().find_children("*", "NavigationScreen", true, false):
		words.append_array((screen as NavigationScreen).texts())
	return "\n".join(words)


## Turns the Reactor's left panel to its POWER tab, where its power lines
## are since #194, and gives the words it shows.
func _power_tab(habitat: Node) -> PackedStringArray:
	var display: PlasmaDisplay = habitat.find_children("*", "PlasmaDisplay", true, false)[0]
	display.tab = PlasmaDisplay.TAB_POWER
	display.refresh()
	return display.texts()


func test_a_plotted_glide_shows_on_navigation_and_the_drive() -> void:
	var habitat := await _staged("Drive", 3.0, ["1 plot_glide 300"])
	var sim: DiveSimulation = habitat.simulation()
	assert_float(sim.glide_plotted()).is_equal(300.0)

	# Navigation's GLIDE PLOT shows its length (#246).
	assert_str(_written(habitat, "Navigation")).contains("300 m")
	assert_str(_written(habitat, "Drive").to_lower()).contains("glide 300 m plotted")


func test_a_glide_plotted_under_the_drives_autopilot_shows_plotted_with_nothing_pending() -> void:
	var habitat := await _staged("Drive", 3.0, ["1 set_autopilot drive true", "2 plot_glide 300"])
	var sim: DiveSimulation = habitat.simulation()
	assert_bool(sim.autopilot(DiveSimulation.STATION_DRIVE)).is_true()

	var drive := _written(habitat, "Drive")
	assert_str(drive.to_lower()).contains("glide 300 m plotted")
	assert_str(drive.to_upper()).contains("NOTHING PENDING")
	assert_str(drive.to_upper()).not_contains("PENDING ·")
	assert_str(_written(habitat, "Navigation").to_upper()).not_contains("PENDING ·")


func test_a_running_glide_shows_its_range_left_and_state() -> void:
	var habitat := await _staged("Drive", 3.0, ["1 plot_glide 300", "1 start_glide"])
	var sim: DiveSimulation = habitat.simulation()
	assert_bool(sim.gliding()).is_true()
	var left := "%d m left" % roundi(sim.glide_range_left())

	# Navigation's GLIDE ENDS reads the range left (#246).
	assert_str(_written(habitat, "Navigation")).contains(NavigationScreen.metres_words(sim.glide_range_left()))
	assert_str(_written(habitat, "Drive")).contains("GLIDE  " + left)
	assert_str("\n".join(_power_tab(habitat))).contains("GLIDE: no Wobble")
	assert_str(_written(habitat, "Reactor").to_lower()).not_contains("nan")
	assert_str(_written(habitat, "Bore Station")).contains("NO COLUMN")


func test_after_a_glide_the_screens_say_the_head_is_at_idle() -> void:
	var habitat := await _staged("Drive", 12.0, ["1 plot_glide 150", "1 start_glide"])
	var sim: DiveSimulation = habitat.simulation()
	assert_str(sim.glide_state()).is_equal(DiveSimulation.GLIDE_IDLE)

	assert_str(_written(habitat, "Drive")).contains("HEAD AT IDLE")
	assert_str("\n".join(_power_tab(habitat))).contains("AT IDLE")


func test_a_running_glide_s_line_to_hold_is_a_place_on_the_drive_s_ball() -> void:
	var habitat := await _staged("Drive", 3.0, ["1 plot_glide 300", "1 start_glide"])
	var sim: DiveSimulation = habitat.simulation()
	assert_bool(sim.gliding()).is_true()
	var aim := sim.glide_aim()
	var ball := AttitudeBall.new(sim.pitch(), sim.heading_degrees())

	assert_bool(ball.on_face(aim.x, aim.y)).is_true()
	assert_float(ball.place(aim.x, aim.y).length()).is_less(0.5)


func test_after_a_glide_the_bore_station_says_why_the_link_is_slower() -> void:
	var habitat := await _staged("Bore Station", 12.0, ["1 plot_glide 150", "1 start_glide"])
	var sim: DiveSimulation = habitat.simulation()
	assert_bool(sim.tunnel_sealed()).is_false()
	var panel: TunnelPanel = habitat.find_children("*", "TunnelPanel", true, false)[0]

	assert_str(panel.link_line()).contains("1 rough stretch")
	assert_str(panel.link_line()).contains("%d%%" % roundi(100.0 * sim.link_light_share()))
	assert_str(panel.link_line()).contains("%.2f m/s" % sim.link_rate())


## Presses the key of `action` at Navigation in a staged Habitat, as the
## crew would.
func _press_at_navigation(habitat: Node3D, action: StringName) -> void:
	for binding in KeyMap.bindings_at(DiveSimulation.STATION_NAVIGATION):
		if binding.action == action:
			var key := InputEventKey.new()
			key.physical_keycode = binding.keys[0]
			key.pressed = true
			habitat._unhandled_input(key)
			return
	fail("no key for %s at Navigation" % action)


func test_m_plots_a_glide_and_m_again_undoes_it() -> void:
	# Finding 13: M pressed by accident is undone by M.
	var habitat := DiveTestKit.staged_habitat(self, Scenario.first_dive())
	var sim: DiveSimulation = habitat.simulation()
	habitat.seat_at(DiveSimulation.STATION_NAVIGATION)
	habitat._physics_process(1.0 / 60.0)

	_press_at_navigation(habitat, &"plot_glide_all")
	assert_float(sim.glide_plotted()).is_greater(0.0)
	assert_float(sim.glide_plotted()).is_less_equal(sim.glide_reach())
	_press_at_navigation(habitat, &"plot_glide_all")

	assert_float(sim.glide_plotted()).is_equal(0.0)


func test_navigation_says_what_the_heat_allows_and_what_the_scan_shows() -> void:
	var habitat := await _staged("Navigation", 3.0, ["1 plot_glide 300"])
	var written := _written(habitat, "Navigation")

	var sim: DiveSimulation = habitat.simulation()
	assert_str(written).contains("300 m")
	assert_str(written).contains("REACH")
	assert_str(written).contains(NavigationScreen.metres_words(sim.glide_reach()))
	assert_str(written.to_lower()).not_contains("no rock")
