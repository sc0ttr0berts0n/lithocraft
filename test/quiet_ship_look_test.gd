# Quiet Ship seen (#177): the planned power-down drawn in blue on the
# Stations' screens, never as a caution, and the Habitat's lights dimming to
# blue as the shed reaches them and back as the restore does.
extends GdUnitTestSuite

const _STEP := 1.0 / 60.0


func _quiet(sim: DiveSimulation, on := true) -> void:
	sim.set_quiet_ship(on)
	DiveTestKit.run(sim, 10.0, 0.1)


func _lamp(sim: DiveSimulation, station: StringName, label: String) -> Dictionary:
	for lamp in CautionLamps.of(sim, station):
		if lamp.label == label:
			return lamp
	return {}


func test_at_quiet_ship_the_low_power_lamps_are_lit_blue_not_amber() -> void:
	var sim := Scenario.first_dive().start()
	sim.set_heat_split(1.0)  # Thermal short as well: still planned.
	_quiet(sim)

	for station in [DiveSimulation.STATION_DRIVE, DiveSimulation.STATION_THERMAL,
			DiveSimulation.STATION_NAVIGATION, DiveSimulation.STATION_BORE, DiveSimulation.STATION_COMMS]:
		var lamp := _lamp(sim, station, CautionLamps.LOW_POWER)
		assert_bool(lamp.lit).override_failure_message("%s's LOW POWER dark" % station).is_true()
		assert_bool(lamp.planned).override_failure_message("%s's LOW POWER amber" % station).is_true()


func test_a_shortage_no_plan_explains_lights_the_lamp_amber() -> void:
	var sim := DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock()))
	sim.set_power(1.0)
	sim.set_heat_split(1.0)  # The Drive at full and the pumps hard: short.
	DiveTestKit.run(sim, 5.0, 0.1)

	var lamp := _lamp(sim, DiveSimulation.STATION_DRIVE, CautionLamps.LOW_POWER)
	assert_bool(lamp.lit).is_true()
	assert_bool(lamp.planned).is_false()


func test_the_lamps_go_dark_once_the_ship_is_back_up() -> void:
	var sim := Scenario.first_dive().start()
	_quiet(sim)
	_quiet(sim, false)

	for station in DiveSimulation.STATIONS:
		for lamp in CautionLamps.of(sim, station):
			if lamp.label == CautionLamps.LOW_POWER:
				assert_bool(lamp.lit).is_false()


func test_the_planned_state_is_drawn_blue_on_the_screens_of_the_habitat() -> void:
	var habitat := DiveTestKit.staged_habitat(self)
	_quiet(habitat.simulation())
	habitat._physics_process(_STEP)

	var navigation := DiveTestKit.station(habitat, "Navigation").screen()
	assert_array(Array(navigation.planned_lamps())).contains([CautionLamps.LOW_POWER])
	assert_array(Array(navigation.lit_lamps())).contains([CautionLamps.LOW_POWER])


func test_a_lamp_lit_for_a_planned_low_power_is_blue_and_one_lit_for_a_caution_amber() -> void:
	var screen: StationScreen = auto_free(StationScreen.new())
	screen.set_station_name("Test")
	add_child(screen)
	var lamps: Array[Dictionary] = [{label = "LOW POWER", lit = true, planned = true},
			{label = "HOT", lit = true, planned = false}]
	screen.show_lamps(lamps)

	assert_array(Array(screen.planned_lamps())).is_equal(["LOW POWER"])
	assert_array(Array(screen.lit_lamps())).is_equal(["LOW POWER", "HOT"])
	assert_that(StationTheme.colour(StationTheme.PLANNED)).is_not_equal(
			StationTheme.colour(StationTheme.CAUTION))


func test_the_habitat_lights_dim_to_blue_as_the_shed_reaches_them_and_come_back() -> void:
	var habitat := DiveTestKit.staged_habitat(self)
	var lights: HabitatLights = habitat.room_lights()
	var sim: DiveSimulation = habitat.simulation()
	assert_float(HabitatLights.lit_share(sim)).is_equal(1.0)

	_quiet(sim)
	assert_float(HabitatLights.lit_share(sim)).is_equal(0.0)
	for i in 120:
		lights._process(_STEP)
	assert_float(lights.level()).is_equal(0.0)

	_quiet(sim, false)
	for i in 120:
		lights._process(_STEP)
	assert_float(lights.level()).is_equal(1.0)


func test_the_lights_fade_rather_than_blink() -> void:
	var habitat := DiveTestKit.staged_habitat(self)
	var lights: HabitatLights = habitat.room_lights()
	_quiet(habitat.simulation())
	lights._process(_STEP)

	assert_float(lights.level()).is_between(0.01, 0.99)


func test_each_step_of_the_shed_sounds_lower_than_the_one_before() -> void:
	for priority in range(2, PowerBudget.LOWEST_PRIORITY + 1):
		assert_float(PowerStepSound.pitch_for(priority - 1)).is_less(PowerStepSound.pitch_for(priority))
