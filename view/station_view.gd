## One Station's view logic, owned by the Habitat: what its screen is built of,
## its status lines and anything else it shows each step, and the handlers of
## its keys and clicks (`_key_<action>(index)`, found by name by the Habitat's
## dispatch, the same for a key and for a click on its control). Each Station
## has its own subclass (ReactorStation, DriveStation, NavigationStation,
## ThermalStation, BoreStation, CommsStation), so a ticket for one Station's
## screen or panels edits that Station's file; what every Station shares is
## here, in GimballedStation and in StationPanel.
class_name StationView
extends RefCounted

## How much larger than in the debug overlay a panel shown on a Station's
## screen is drawn (the Bore Station's survey, Comms' tunnel), to be read from
## the Arm's hold.
const PANEL_ZOOM := 1.7

var sim: DiveSimulation
## The Station's gimbal and screen in the room.
var station: GimballedStation
## The simulation's name for the Station (DiveSimulation.STATION_...).
var sim_name: StringName
## Which of the Stations in use this is, in order round the ring: the Arm's
## stop for it.
var stop := -1


## Whether the Station is a pair of panels (#184): read before its gimbal
## enters the tree (GimballedStation.paired).
func paired() -> bool:
	return false


## Builds the Station's instrument on its screen, once, after its gimbal is in
## the tree and its keys are shown. A picture drawn in its own SubViewport is
## added under `room`, the Habitat.
func build(_room: Node3D) -> void:
	pass


## Each step, after the simulation's: its status lines and whatever else the
## Station shows. `at` is whether the crew can work it now (Habitat._at()).
func show(_at: bool) -> void:
	pass


## E at the Station: its autopilot's switch, on / off.
func _switch_autopilot() -> void:
	sim.set_autopilot(sim_name, not sim.autopilot(sim_name))


## -1 for the first of a "-/+" pair of keys, +1 for the second.
static func minus_plus(index: int) -> float:
	return -1.0 if index == 0 else 1.0


## A bar of tenths: '#' power drawn, '-' asked for but not given, '.' unused.
static func bar(requested: float, drawn: float) -> String:
	var got := roundi(drawn * 10.0)
	var asked := maxi(got, roundi(requested * 10.0))
	return "[%s%s%s]" % ["#".repeat(got), "-".repeat(asked - got), ".".repeat(maxi(0, 10 - asked))]


## The Course as every screen that writes it does: what the crew has
## selected, in cyan.
static func course_line(sim: DiveSimulation) -> Array:
	return ["Course %03.0f  %+.0f deg" % [sim.course_heading(), sim.course_pitch()],
			StationTheme.SELECTED]


## A Station's power as a status line: set against actual, as shares of the
## Reactor's full output (PowerLine); a caution while starved.
static func power_line(sim: DiveSimulation, requested: float, drawn: float) -> Array:
	var full := sim.reactor_full_output()
	return [PowerLine.text(requested, drawn, full),
			StationTheme.CAUTION if PowerLine.starved(requested, drawn, full) else StationTheme.NOW]


## How the crew died, as the notice heads it: by self-destruct or the heat.
static func death_headline(sim: DiveSimulation) -> String:
	return "SELF-DESTRUCT" if sim.cause_of_death() == &"self_destruct" else "HULL FAILED"


## What a refused Glide's reason (DiveSimulation.glide_refusal()) says on the
## Stations' screens, in words that name the real reason.
static func glide_refusal_words(refusal: StringName) -> String:
	match refusal:
		&"dive_over":
			return "the dive is over"
		&"stranded":
			return "stranded"
		&"plasma_lost":
			return "the plasma is lost"
		&"gliding":
			return "a Glide runs"
		&"not_plotted":
			return "none plotted"
		&"quiet_ship":
			return "Quiet Ship is on"
		&"off_the_course":
			return "not straight on the Course"
		&"head_too_hot":
			return "the Head is at its heat limit: let it cool"
		&"near_the_surface":
			return "too near the surface to climb"
	return String(refusal).replace("_", " ")
