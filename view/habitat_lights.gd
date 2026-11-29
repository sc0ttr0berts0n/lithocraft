## The Habitat's lights: the lamps along the Bore's axis and the room's
## ambient light, at full while the Habitat lights are powered, dimming to a
## dim blue minimum as Quiet Ship's shed switches them off (or a shortage
## starves them), and back as they return. Reads only
## DiveSimulation.power_supplied_to(&"habitat_lights").
## Real basis: a naval vessel's darkened lighting at night, a dim blue kept on an
## emergency circuit once the main lighting is shed, enough to move by.
##
## It changes the ambient light's energy only; its colour is BoreMelt's.
class_name HabitatLights
extends Node

## The lamps' colour and energy at full, and the dim blue left once shed.
const FULL_COLOUR := Color(1.0, 1.0, 1.0)
const FULL_ENERGY := 1.2
const DIM_COLOUR := Color(0.35, 0.5, 1.0)
const DIM_ENERGY := 0.15
## The ambient light's energy at full and once shed.
const AMBIENT_FULL := 0.6
const AMBIENT_DIM := 0.12
## How fast the lights follow their power, per second: a fade of about half
## a second, so the room dims as a step of the shed, not a blink.
const FADE_RATE := 2.0

var sim: DiveSimulation

var _lamps: Array[OmniLight3D] = []
var _environment: Environment
## How lit the room is now, 0 (the dim blue) to 1 (full).
var _level := 1.0


## Puts a lamp in the lights' charge, set to full.
func add_lamp(lamp: OmniLight3D) -> void:
	_lamps.append(lamp)
	_show()


## The room's environment, whose ambient energy the lights set.
func set_environment(environment: Environment) -> void:
	_environment = environment
	_show()


func _process(delta: float) -> void:
	if sim == null:
		return
	_level = move_toward(_level, lit_share(sim), FADE_RATE * delta)
	_show()


## How lit the Habitat should be now, 0 (the dim blue) to 1 (full): the share
## of their power the Habitat lights were given in the last step.
static func lit_share(of: DiveSimulation) -> float:
	return clampf(of.power_supplied_to(PowerBudget.HABITAT_LIGHTS), 0.0, 1.0)


## How lit the room is now, 0 (the dim blue) to 1 (full).
func level() -> float:
	return _level


func _show() -> void:
	for lamp in _lamps:
		lamp.light_color = DIM_COLOUR.lerp(FULL_COLOUR, _level)
		lamp.light_energy = lerpf(DIM_ENERGY, FULL_ENERGY, _level)
	if _environment:
		_environment.ambient_light_energy = lerpf(AMBIENT_DIM, AMBIENT_FULL, _level)
