## The Thermal Station's view logic (StationView): its gauge, its status
## lines, the heat split and the self-destruct hold.
class_name ThermalStation
extends StationView

## How much one press moves the heat split.
const HEAT_SPLIT_STEP := 0.1
## Hull creep as the screen shows it, percent of the hull a minute, per unit
## of hull_creep_rate() (a share of the hull a second).
const PERCENT_PER_MIN := 100.0 * 60.0

## The Thermal Station's setting: share of heat sent into the Column.
var heat_split := 0.0
## True while the crew holds K here to arm self-destruct.
var holding_self_destruct := false


## The hull's temperature on a gauge against what the hull bears, and the
## heat split drawn as a split. The Scenario set the split (a drill may start
## under way): the copy follows the simulation's.
func build(_room: Node3D) -> void:
	heat_split = sim.heat_split()
	var gauge := ThermalGauge.new()
	gauge.sim = sim
	station.screen().set_instrument(gauge)


## Each step before the simulation's: the self-destruct hold goes on while K
## stays held and the crew is at the Station (`at`); the simulation counts it.
func hold(at: bool) -> void:
	holding_self_destruct = holding_self_destruct and KeyMap.held(&"self_destruct")[0]
	sim.hold_self_destruct(holding_self_destruct and at)


## Self-destruct has started: the hold that armed it is done.
func self_destruct_started() -> void:
	holding_self_destruct = false


## The Thermal Station's status lines, under its gauge (which shows the
## hull's temperature and where the heat is going): its power, and the
## hull's integrity and how fast it is creeping. It calls with its light
## while the simulation warns of heat damage. Thermal's autopilot may have
## moved the heat split, so the copy follows it.
func show(_at: bool) -> void:
	heat_split = sim.heat_split()
	station.set_supplied(sim.thermal_supplied())
	var warning := sim.heat_warning()
	var creeping := sim.hull_creep_rate() > 0.0
	var lines := [
		power_line(sim, sim.thermal_request(), sim.thermal_draw()),
	]
	if sim.gliding():
		lines.append(["GLIDE: the jet carries the heat away, no Column", StationTheme.LEGEND])
	lines.append_array([
		["Integrity %.1f%%  creep %.2f%%/min" % [
			sim.hull_integrity() * 100.0, sim.hull_creep_rate() * PERCENT_PER_MIN],
			StationTheme.WARNING if creeping else StationTheme.NOW],
	])
	if sim.stranded():
		lines.append(["Pumps on store %d%%" % roundi(heat_split * 100.0), StationTheme.SELECTED])
	if sim.stranded() or sim.tunnel_sealed():
		lines.append(_race_line())
	var self_destruct := _self_destruct_line()
	if not self_destruct.is_empty():
		lines.append(self_destruct)
	if sim.dead():
		lines.append(["%s" % death_headline(sim), StationTheme.WARNING])
	elif creeping:
		lines.append(["HULL CREEPING  over %.0f K" % (
			sim.vessel_temperature() - sim.hull_damage_temperature()), StationTheme.WARNING])
	elif warning:
		lines.append(["HEAT WARNING", StationTheme.CAUTION])
	station.show_lines(lines)


## Self-destruct: the hold filling while K is held, the running self-destruct
## and how to cancel it, how to arm it, or why it cannot be (stranded with the
## store empty: nothing to dump). Empty once the dive is over.
func _self_destruct_line() -> Array:
	if sim.self_destructing():
		return ["SELF-DESTRUCT  %s cancel" % KeyMap.label(&"self_destruct"), StationTheme.WARNING]
	if sim.surfaced() or sim.dead():
		return []
	if not sim.can_self_destruct():
		return ["Self-destruct: store empty, nothing to dump into the hull", StationTheme.LEGEND]
	var held := sim.self_destruct_hold()
	if held > 0.0:
		return ["ARMING SELF-DESTRUCT %s  keep holding %s" % [bar(1.0, held),
				KeyMap.label(&"self_destruct")], StationTheme.WARNING]
	return ["Self-destruct: hold %s %.0f s" % [KeyMap.label(&"self_destruct"),
			sim.self_destruct_hold_length()], StationTheme.LEGEND]


## The stranding clock beside the rescue time, live: while stranded the race
## itself (a warning when the hull would fail first); sealed in but under
## way, what it would be if the plasma went now.
func _race_line() -> Array:
	var clock := sim.stranding_clock()
	var rescue := sim.rescue_time()
	var line := "Hull lasts %s | Rescue %s" % [DiveNotices.duration(clock), DiveNotices.duration(rescue)]
	if not sim.stranded():
		return ["If stranded: " + line, StationTheme.NOW]
	if rescue < clock:
		return [line + "  RESCUE FIRST", StationTheme.NOW]
	return [line + "  CLOCK FIRST", StationTheme.WARNING]


## The heat split, held to whole steps.
func _split_heat(to_column: float) -> void:
	heat_split = clampf(snappedf(to_column, HEAT_SPLIT_STEP), 0.0, 1.0)
	sim.set_heat_split(heat_split)


## Heat outward (C) / into the Column (V).
func _key_heat_split(index: int) -> void:
	_split_heat(heat_split + minus_plus(index) * HEAT_SPLIT_STEP)


## Pressed, starts holding to arm self-destruct (released, the hold stops:
## see hold()); pressed while it runs, cancels it.
func _key_self_destruct(_index: int) -> void:
	if sim.self_destructing():
		sim.cancel_self_destruct()
	else:
		holding_self_destruct = true


func _key_autopilot_thermal(_index: int) -> void:
	_switch_autopilot()
