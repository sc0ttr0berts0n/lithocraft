# Comms (#191): the seventh Station, the link split off the Bore Station.
# Its readings are the link's mode (the tunnel's physics, shown and warned of,
# never chosen), surface control's messages, and while stranded the rescue's
# progress. Read from the simulation and from the Habitat's screens.
extends GdUnitTestSuite

const Habitat := preload("res://view/habitat.gd")


func _written(lines: Array) -> String:
	return "\n".join(lines.map(func(line: Variant) -> String:
		return line if line is String else line[0]))


## Test values only: porous rock over rock dense enough to seal the tunnel.
func _sealing() -> DiveSimulation:
	var porous := Medium.new(&"porous", 1.0, 3.0, 0.3, 300.0, 1.0, {&"quartz": 1.0}, 0.5)
	var dense := Medium.new(&"dense", 4.0, 3.0, 0.01, 300.0, 1.0, {&"feldspar": 1.0}, 0.5)
	var sim := DiveSimulation.new(MediumLayout.layered([[0.0, porous], [30.0, dense]]))
	sim.set_power(0.5)
	return sim


func test_comms_is_a_station_with_its_own_place_call_and_autopilot() -> void:
	assert_array(DiveSimulation.STATIONS).contains([DiveSimulation.STATION_COMMS])
	assert_int(DiveTestKit.station_place("Comms")).is_not_equal(-1)
	var calls := {}
	for station in Habitat.STATIONS:
		if station[2] != &"":
			calls["%s/%s" % [station[3], station[4]]] = station[0]
	# No two Stations' calls sound alike.
	assert_int(calls.size()).is_equal(DiveSimulation.STATIONS.size())

	var sim := DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock()))
	sim.set_autopilot(DiveSimulation.STATION_COMMS, true)
	assert_bool(sim.autopilot(DiveSimulation.STATION_COMMS)).is_true()
	assert_bool(sim.autopilot(DiveSimulation.STATION_BORE)).is_false()


func test_surface_controls_messages_show_on_comms() -> void:
	var sim := Scenario.first_dive().start()
	sim.read_orders()
	sim.set_power(0.5)
	assert_bool(DiveTestKit.fly_until(sim, func(s: DiveSimulation) -> bool:
		return not s.surface_messages().is_empty(), 1200.0, 0.5)).is_true()

	var newest: String = sim.surface_messages().back()
	assert_str(_written(Habitat.comms_reading(sim))).contains(newest)


func test_the_links_mode_shows_light_while_open_and_sound_once_sealed() -> void:
	var sim := _sealing()
	DiveTestKit.run(sim, 5.0)
	assert_str(_written(Habitat.comms_reading(sim))).contains("LIGHT")

	DiveTestKit.run_until(sim, &"boundary_crossed")
	DiveTestKit.cancel_wobble(sim)  # The Reactor's crew sees to the new Wobble.
	sim.advance(0.1)
	# Warned before it changes: the light still up, the seal coming.
	var warned := _written(Habitat.comms_reading(sim))
	assert_str(warned).contains("LIGHT")
	assert_str(warned).contains("TUNNEL SEALS")

	DiveTestKit.run_until(sim, &"tunnel_sealed")
	sim.advance(0.1)
	assert_str(_written(Habitat.comms_reading(sim))).contains("SOUND")


func test_stranded_comms_shows_the_rescues_progress() -> void:
	var sim := Scenario.stranded_in_the_granite().start()
	sim.advance(0.5)
	assert_bool(sim.stranded()).is_true()

	assert_str(_written(Habitat.comms_reading(sim)).to_lower()).contains("rescue")


func test_the_comms_screen_shows_the_link_and_the_bore_station_does_not() -> void:
	var habitat := DiveTestKit.staged_shot(self, ["--look", "Comms", "--time", "2", "--out", "unused.png"])
	await DiveTestKit.laid_out(self)
	var comms := "\n".join(DiveTestKit.station(habitat, "Comms").screen().texts())
	var bore := "\n".join(DiveTestKit.station(habitat, "Bore Station").screen().texts())

	assert_str(comms).contains("Link LIGHT")
	assert_str(bore).not_contains("Link LIGHT")
	assert_bool(habitat.simulation().attended(DiveSimulation.STATION_COMMS)).is_true()


func test_the_link_and_transmission_lines_fit_whole_on_comms_while_quiet_ship_holds_it() -> void:
	# The looker's case: a transmission held by Quiet Ship, whose link line
	# was cut off on the Bore Station's screen.
	var habitat := DiveTestKit.staged_shot(self, ["--look", "Comms", "--time", "20", "--out", "unused.png",
			"--do", "0 set_power 0.5", "--do", "10 pulse", "--do", "15 set_quiet_ship true"])
	await DiveTestKit.laid_out(self)
	var sim: DiveSimulation = habitat.simulation()
	assert_bool(sim.transmission_paused()).is_true()
	var panels := DiveTestKit.station(habitat, "Comms").screen().root().find_children("*", "TunnelPanel", true, false)
	assert_int(panels.size()).is_equal(1)
	var panel: TunnelPanel = panels[0]
	var font := panel.get_theme_default_font()

	var lines := panel.header_lines()
	assert_str(lines[1].text).contains("PAUSED")
	for line: Dictionary in lines:
		var wide := font.get_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, line.points).x
		assert_float(wide).override_failure_message("'%s' is cut off" % line.text).is_less_equal(line.width)
		assert_float(line.at.x + wide).is_less_equal(panel.size.x)
