## Each Station's Caution lamps: a labelled lamp, lit while one cause is
## pulling the Station's system down (GLOSSARY.md), each cause its own lamp.
## Real basis: an airliner's annunciator panel, one labelled light per fault.
##
## Plain view logic over the simulation's queries: of() is what a Station's
## header strip shows (StationScreen.show_lamps()). A lamp keeps its place
## whether lit or not, so the crew learn where each one is.
##
## A new lamp is one line in of(): its label and the query that lights it.
## The Reactor's are the causes the simulation names for an unsteady plasma
## (DiveSimulation.steadiness_causes()), one lamp each.
##
## LOW POWER is lit amber while its Station is short of power, and blue
## (`planned`) instead while the Lithocraft is at a planned low power
## (DiveSimulation.planned_low_power(): Quiet Ship, the idle after a Glide),
## whether or not its own Station is short: the Lithocraft powered down as the crew
## chose, safe and expected.
class_name CautionLamps
extends RefCounted

const HEAD_WORN := "HEAD WORN"
const HOT := "HOT"
const OUT_OF_BAND := "OUT OF BAND"
const SLIPPING := "SLIPPING"
const HULL_HOT := "HULL HOT"
const LOW_POWER := "LOW POWER"
const TUNNEL_SEALING := "TUNNEL SEALING"
## The Drive's (#195): lit while the autopilot's pending set waits for EXEC,
## as a flight management computer's EXEC key lights.
const EXEC := "EXEC"
## The Bore Station's (#199, as its prototype): ARM LOCKED while the Arm is
## locked on to a feature, NEAR THE TAIL while that feature is in the last
## NEAR_TAIL_SHARE of the Bore, its reading about to end. CORING and
## REFILLING wait for coring.
const ARM_LOCKED := "ARM LOCKED"
const NEAR_THE_TAIL := "NEAR THE TAIL"
## The prototype's last 5 m of its 30 m Bore, as a share of the vessel.
const NEAR_TAIL_SHARE := 1.0 / 6.0


## The lamps of a Station (the simulation's name for it), left to right: each
## {label = the words on it, lit = whether its cause holds now, planned =
## whether it is lit for a planned low power, so drawn blue}.
static func of(sim: DiveSimulation, station: StringName) -> Array[Dictionary]:
	match station:
		DiveSimulation.STATION_REACTOR:
			var causes := sim.steadiness_causes()
			return [_lamp(HEAD_WORN, DiveSimulation.CAUSE_WORN in causes),
					_lamp(HOT, DiveSimulation.CAUSE_HOT in causes),
					_lamp(OUT_OF_BAND, DiveSimulation.CAUSE_OUT_OF_BAND in causes)]
		DiveSimulation.STATION_DRIVE:
			return [_lamp(SLIPPING, sim.slip() > 0.0), _lamp(EXEC, sim.has_pending()),
					_low_power(sim, sim.drive_supplied())]
		DiveSimulation.STATION_THERMAL:
			return [_lamp(HULL_HOT, sim.heat_warning()), _low_power(sim, sim.thermal_supplied())]
		DiveSimulation.STATION_NAVIGATION:
			return [_low_power(sim, sim.navigation_supplied())]
		DiveSimulation.STATION_BORE:
			return [_lamp(ARM_LOCKED, sim.observed_feature() >= 0), _lamp(NEAR_THE_TAIL, near_the_tail(sim)),
					_low_power(sim, sim.power_supplied_to(PowerBudget.BORE))]
		DiveSimulation.STATION_COMMS:
			return [_lamp(TUNNEL_SEALING,
					sim.call_reason(DiveSimulation.STATION_COMMS) == &"tunnel_about_to_seal"),
					_low_power(sim, sim.power_supplied_to(PowerBudget.COMMS))]
	return []


## Whether the feature the Arm is locked on to is in the last
## NEAR_TAIL_SHARE of the Bore; false with none.
static func near_the_tail(sim: DiveSimulation) -> bool:
	for feature in sim.features_in_column():
		if feature.id == sim.observed_feature():
			var behind_head := sim.distance() - feature.at
			return behind_head > DiveSimulation.VESSEL_LENGTH_M * (1.0 - NEAR_TAIL_SHARE)
	return false


static func _lamp(label: String, lit: bool, planned := false) -> Dictionary:
	return {label = label, lit = lit, planned = planned}


## The LOW POWER lamp of a Station given `supplied` of what it asks: blue
## through a planned low power, amber while short otherwise.
static func _low_power(sim: DiveSimulation, supplied: float) -> Dictionary:
	var planned := sim.planned_low_power()
	return _lamp(LOW_POWER, planned or supplied < 1.0, planned)
