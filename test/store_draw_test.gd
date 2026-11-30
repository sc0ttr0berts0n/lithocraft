# What each Station draws from the emergency store while stranded (#194), the
# Reactor's EMERGENCY STORE strip's reading, tested at the simulation's
# interface. Assert relationships, never tuned constants (ADR 0001).
extends GdUnitTestSuite

const THERMAL := DiveSimulation.STATION_THERMAL
const COMMS := DiveSimulation.STATION_COMMS
const REACTOR := DiveSimulation.STATION_REACTOR


## Test values only. Dense rock the melt fills behind the Tail, so the tunnel
## seals at once, and which carries sound, so the link still sends sealed in.
func _dense() -> Medium:
	return Medium.new(&"dense", 1.0, 3.0, 0.0, 450.0, 1.0, {&"quartz": 1.0}, 1.0)


## A dive straight down a while at full power, its heat sent into the Column,
## then stranded where it stands, with survey aboard to send.
func _stranded() -> DiveSimulation:
	var sim := DiveSimulation.new(MediumLayout.uniform(_dense()))
	sim.set_attended(THERMAL, true)
	sim.set_heat_split(1.0)
	sim.set_power(1.0)
	DiveTestKit.run(sim, 60.0, 0.5)
	DiveTestKit.lose_plasma(sim)
	sim.take_events()
	assert_bool(sim.stranded()).is_true()
	return sim


## Every Station's draw on the store, summed.
func _total(sim: DiveSimulation) -> float:
	var total := 0.0
	for station in DiveSimulation.STATIONS:
		total += sim.store_draw(station)
	return total


func test_nothing_draws_on_the_store_while_the_plasma_holds() -> void:
	var sim := DiveSimulation.new(MediumLayout.uniform(_dense()))
	sim.set_heat_split(1.0)
	sim.set_power(1.0)
	DiveTestKit.run(sim, 10.0, 0.5)

	assert_float(_total(sim)).is_equal(0.0)


func test_thermal_draws_more_the_harder_its_pumps_cool_the_hull() -> void:
	var sim := _stranded()
	sim.set_heat_split(1.0)
	var hard := sim.store_draw(THERMAL)
	sim.set_heat_split(0.3)
	var soft := sim.store_draw(THERMAL)
	sim.set_heat_split(0.0)

	assert_float(hard).is_greater(soft)
	assert_float(soft).is_greater(0.0)
	assert_float(sim.store_draw(THERMAL)).is_equal(0.0)


func test_comms_draws_while_the_link_sends_and_nothing_once_stopped() -> void:
	var sim := _stranded()
	assert_float(sim.link_rate()).is_greater(0.0)
	assert_float(sim.store_draw(COMMS)).is_greater(0.0)

	sim.set_uploading(false)

	assert_float(sim.store_draw(COMMS)).is_equal(0.0)


func test_the_reactor_draws_nothing_but_a_relights_pulse() -> void:
	var sim := _stranded()

	assert_float(sim.store_draw(REACTOR)).is_equal(0.0)
	assert_float(sim.relight_cost()).is_greater(0.0)


func test_the_store_falls_by_every_stations_draw() -> void:
	var sim := _stranded()
	var total := _total(sim)
	var before := sim.emergency_store()
	assert_float(total).is_greater(0.0)

	sim.advance(0.5)

	assert_float(before - sim.emergency_store()).is_equal_approx(total * 0.5, total * 0.5 * 0.01)

