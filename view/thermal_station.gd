## The Thermal Station's view logic (StationView): its pair of panels (#196),
## the heat split, the strip selected, and self-destruct's guarded switch.
class_name ThermalStation
extends StationView

## How much one press moves the heat split.
const HEAT_SPLIT_STEP := 0.1

## The Thermal Station's setting: share of heat sent into the Column.
var heat_split := 0.0
## The strip selected on the left panel (ThermalStrips.HULL ...).
var selected := ThermalStrips.HULL
## Whether self-destruct's cover is raised: the switch can be held only then.
var cover_open := false
## True while the crew holds the switch (K, or a click held on it) to arm
## self-destruct.
var holding_self_destruct := false
## Whether the click that pressed the switch is still held down. The mouse's
## button by default; a test hands in its own.
var pressing: Callable = func() -> bool: return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)

## The hull's temperature over the last minutes, for the HULL close-up's
## chart (#223): view state, sampled each step whether or not the crew is
## at Thermal.
var hull_history := ReadingHistory.new()

var _strips: ThermalStrips


func paired() -> bool:
	return true


## The Thermal Station's pair of panels (#196, the prototype's Heat flow):
## on the left, in the body of its screen, its strips and self-destruct's
## guarded switch (ThermalStrips); on the right the selected strip's close-up
## (ThermalDetail). The Scenario set the split (a drill may start under way):
## the copy follows the simulation's.
func build(_room: Node3D) -> void:
	heat_split = sim.heat_split()
	var strips := ThermalStrips.new()
	strips.sim = sim
	var detail := ThermalDetail.new()
	detail.sim = sim
	detail.strips = strips
	detail.history = hull_history
	strips.detail = detail
	station.screen().set_instrument(strips)
	station.right_panel().set_instrument(detail)
	_strips = strips


## The left panel: its strips and the guard.
func strips() -> ThermalStrips:
	return _strips


## Each step before the simulation's: the self-destruct hold goes on while K
## or the click on the switch stays held, the cover is up and the crew is at
## the Station (`at`); the simulation counts it.
func hold(at: bool) -> void:
	holding_self_destruct = holding_self_destruct and cover_open \
			and (KeyMap.held(&"self_destruct")[0] or pressing.call())
	sim.hold_self_destruct(holding_self_destruct and at)


## Self-destruct has started: the hold that armed it is done.
func self_destruct_started() -> void:
	holding_self_destruct = false


## Each step: the hull's temperature goes into its history, the panels fold
## out while the crew is at Thermal, the strip
## selected and the cover's state go to the left panel, and the screen dims
## while Thermal is starved. Thermal's autopilot may have moved the heat
## split, so the copy follows it. Its readings are all on the panels: no
## status lines.
func show(at: bool) -> void:
	hull_history.note(sim.dive_time(), sim.vessel_temperature())
	station.set_open(at)
	heat_split = sim.heat_split()
	station.set_supplied(sim.thermal_supplied())
	if _strips:
		_strips.selected = selected
		_strips.guard().open = cover_open


## The heat split, held to whole steps.
func _split_heat(to_column: float) -> void:
	heat_split = clampf(snappedf(to_column, HEAT_SPLIT_STEP), 0.0, 1.0)
	sim.set_heat_split(heat_split)


## Heat outward (C) / into the Column (V); stranded, the pumps' cooling on
## the store down / up.
func _key_heat_split(index: int) -> void:
	_split_heat(heat_split + minus_plus(index) * HEAT_SPLIT_STEP)


## Pressed (K, or a click on the switch), raises the cover and starts holding
## to arm self-destruct (released, the hold stops: see hold()); pressed while
## it runs, cancels it.
func _key_self_destruct(_index: int) -> void:
	if sim.self_destructing():
		sim.cancel_self_destruct()
	else:
		cover_open = true
		holding_self_destruct = true


## A click on the cover: raises it, or closes it again, which lets go of any
## hold. It stays up while self-destruct runs, so the switch can cancel it.
func _key_self_destruct_cover(_index: int) -> void:
	if sim.self_destructing():
		return
	cover_open = not cover_open
	if not cover_open:
		holding_self_destruct = false


## A click on a strip of the left panel selects it: its close-up goes on the
## right panel.
func _key_thermal_strip(index: int) -> void:
	selected = index


func _key_autopilot_thermal(_index: int) -> void:
	_switch_autopilot()
