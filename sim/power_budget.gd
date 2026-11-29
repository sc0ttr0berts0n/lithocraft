## Power between the systems: the Reactor's output shared among them each
## step, and what each asked for and was given, in the units of set_power().
##
## Every system has a power priority from 1 (kept longest) to 5 (shed first):
## by default 1 the Reactor at idle, the Arm, Navigation and Thermal, 2 Comms,
## 3 the Bore Station, 4 the Habitat lights and 5 the Fabricator. The Reactor
## is the supply, so its priority is only that it is never shed.
##
## The shortfall rule: the systems are served in priority order, each given
## all it asks for while power lasts, the next whatever is left, so a shortage
## sheds the lowest priority first. Within a priority the order is fixed (the
## Arm, Navigation, Thermal, then the rest as listed). The Drive is served
## last, from whatever the systems leave: asking more of the Drive only
## throttles the Drive, while a system asking more takes power from the
## Drive, and only a Reactor short of even the systems' needs starves them.
## Systems of a priority past the one the simulation keeps powered (Quiet Ship
## keeps priority 1 alone, keep_powered_to()) are switched off: they draw
## nothing and ask nothing.
##
## In a Glide the jet takes the whole output, which builds with its thrust far
## past the Crawl's, but for the systems' base loads: Navigation keeps its
## draw (its screens; the scanner is deaf in the jet all the same) and Thermal
## its base draw and no more, there being no Column to pump heat into. None is
## starved.
##
## It is told the plasma's steadiness, the Head's activity and the Stations'
## settings on each call; it knows nothing of the path, the rock or the Glide.
##
## Owned by the simulation, which answers for it (a subsystem: see
## docs/conventions/simulation-interface.md).
class_name PowerBudget
extends RefCounted

## The systems that draw from the budget besides the Drive, in their order of
## service within a priority, and the Reactor, which supplies it.
const ARM := &"arm"
const NAVIGATION := &"navigation"
const THERMAL := &"thermal"
const COMMS := &"comms"
const BORE := &"bore"
const HABITAT_LIGHTS := &"habitat_lights"
const FABRICATOR := &"fabricator"
const REACTOR := &"reactor"
const SYSTEMS: Array[StringName] = [ARM, NAVIGATION, THERMAL, COMMS, BORE, HABITAT_LIGHTS, FABRICATOR]
## The lowest priority, shed first; 1 is kept longest.
const LOWEST_PRIORITY := 5
## Each system's priority until the crew reorders them. The design's defaults
## (docs/design/24-after-first-full-dive.md, round 3), not tuned.
const _DEFAULT_PRIORITIES := {REACTOR: 1, ARM: 1, NAVIGATION: 1, THERMAL: 1, COMMS: 2, BORE: 3,
		HABITAT_LIGHTS: 4, FABRICATOR: 5}
## Navigation's power request: the scanner's draw while it listens, with the
## cost of its pulses averaged in. Tuned for play (ADR 0001).
const _NAVIGATION_DRAW := 0.05
## What the systems that ask a steady draw ask: the Arm's motors held ready,
## Comms' link, the Bore Station's instruments, the Habitat's lights and the
## Fabricator's machines, the loudest. Tuned for play (ADR 0001).
const _STEADY_DRAWS := {ARM: 0.001, COMMS: 0.002, BORE: 0.002, HABITAT_LIGHTS: 0.002, FABRICATOR: 0.004}
## The Reactor's output with the Head running steadily, and with it idling
## under Quiet Ship. Sized so the Drive at full and every system at its base
## draw just fit while the Head runs, and pumping heat into the Column does
## not. Tuned for play (ADR 0001).
const _REACTOR_FULL_OUTPUT := 1.11
const _REACTOR_IDLE_OUTPUT := 0.1
## Thermal's power request: its pumps always run, and pumping heat into the
## Column costs more for each share of heat sent there. Tuned for play
## (ADR 0001).
const _THERMAL_BASE_DRAW := 0.03
const _THERMAL_COLUMN_DRAW := 0.2
## Extra Drive power at full steering, as a share of its setting: the hot side
## of the Head runs hotter than the cool side is eased, and that extra goes
## into heat, not push. Tuned for play.
const _STEER_HEAT := 0.5

## Each system's priority now (1 to LOWEST_PRIORITY).
var _priorities := _DEFAULT_PRIORITIES.duplicate()
## The systems in the order they are served: by priority, then SYSTEMS' order.
var _order: Array[StringName] = SYSTEMS.duplicate()
## The budget during the last step: the Reactor's output, what each system
## would ask if switched on, what it was given, and what the Drive asked for
## and was given.
var _reactor_output := 0.0
var _asks := {}
var _draws := {}
var _powered_to := LOWEST_PRIORITY
var _drive_request := 0.0
var _drive_draw := 0.0
## What the Reactor had left for the Drive in the last step, once the systems
## were served: the most the Drive could have drawn.
var _drive_supply := 0.0


## Shares the Reactor's output for a step of the Crawl: the plasma's
## `stability`, the Head's `head_activity` (0 idle to 1 running), the Drive's
## power setting and how hard the Head steers, Thermal's heat split, and the
## lowest priority kept switched on (`powered_to`: 1 under Quiet Ship).
func share(stability: float, head_activity: float, drive_power: float, steering: float,
		heat_split: float, powered_to := LOWEST_PRIORITY) -> void:
	_reactor_output = stability * lerpf(_REACTOR_IDLE_OUTPUT, _REACTOR_FULL_OUTPUT, head_activity)
	_drive_supply = _serve(_THERMAL_BASE_DRAW + _THERMAL_COLUMN_DRAW * heat_split, powered_to)
	_drive_request = drive_power * head_activity * (1.0 + _STEER_HEAT * steering)
	_drive_draw = minf(_drive_request, _drive_supply)


## Shares the Reactor's output for a step of a Glide, `output` all the Reactor
## gives with the jet as it is (the plasma's steadiness taken in).
func share_in_glide(output: float, powered_to := LOWEST_PRIORITY) -> void:
	_reactor_output = output
	_drive_supply = _serve(_THERMAL_BASE_DRAW, powered_to)
	_drive_request = _drive_supply
	_drive_draw = _drive_supply


## Gives this system the priority (clamped to 1 to LOWEST_PRIORITY), from the
## next share. The Reactor's stays 1.
func set_priority(system: StringName, priority: int) -> void:
	if not system in SYSTEMS:
		return
	_priorities[system] = clampi(priority, 1, LOWEST_PRIORITY)
	_order = SYSTEMS.duplicate()
	_order.sort_custom(func(a: StringName, b: StringName) -> bool:
		return _priorities[a] < _priorities[b] or (_priorities[a] == _priorities[b]
				and SYSTEMS.find(a) < SYSTEMS.find(b)))


## The systems their asks in priority order from the Reactor's output,
## Thermal asking `thermal_ask`; those past `powered_to` are switched off.
## Gives back what is left for the Drive.
func _serve(thermal_ask: float, powered_to: int) -> float:
	_powered_to = powered_to
	var left := _reactor_output
	for system in _order:
		var ask: float = thermal_ask if system == THERMAL else _NAVIGATION_DRAW if system == NAVIGATION \
				else _STEADY_DRAWS[system]
		_asks[system] = ask
		_draws[system] = minf(ask, left) if _priorities[system] <= powered_to else 0.0
		left -= _draws[system]
	return left


## The Reactor's output with its plasma steady and the Head running.
static func full_output() -> float:
	return _REACTOR_FULL_OUTPUT


## The share of this much Drive power that pushes while the Head steers this
## hard (0 to 1); the rest heats one side of the Head harder.
static func pushing(drive_power: float, steering: float) -> float:
	return drive_power / (1.0 + _STEER_HEAT * steering)


## What Thermal's pumps draw at this heat split to send heat into the Column,
## per second, beyond their base draw: what they draw from the emergency store
## while stranded.
static func cooling_draw(heat_split: float) -> float:
	return _THERMAL_COLUMN_DRAW * heat_split


func reactor_output() -> float:
	return _reactor_output


## What the Drive and every system switched on asked for in the last step.
func requested() -> float:
	var total := _drive_request
	for system in SYSTEMS:
		if switched_on(system):
			total += _asks.get(system, 0.0)
	return total


func drawn() -> float:
	var total := _drive_draw
	for system in SYSTEMS:
		total += draw(system)
	return total


## This system's priority, 1 (kept longest) to LOWEST_PRIORITY (shed first).
func priority(system: StringName) -> int:
	return _priorities.get(system, LOWEST_PRIORITY)


## Whether this system was switched on in the last step (its priority kept
## powered); the Reactor always is.
func switched_on(system: StringName) -> bool:
	return priority(system) <= _powered_to


## What this system drew in the last step.
func draw(system: StringName) -> float:
	return _draws.get(system, 0.0)


## The share of what this system asks that it was given in the last step, 0
## (shed, or switched off) to 1. The Reactor, the supply, is 1.
func supplied(system: StringName) -> float:
	if system == REACTOR:
		return 1.0
	return _supplied(draw(system), _asks.get(system, 0.0))


func drive_request() -> float:
	return _drive_request


func thermal_request() -> float:
	return _asks.get(THERMAL, 0.0)


func navigation_request() -> float:
	return _asks.get(NAVIGATION, 0.0)


func drive_draw() -> float:
	return _drive_draw


func thermal_draw() -> float:
	return draw(THERMAL)


func navigation_draw() -> float:
	return draw(NAVIGATION)


## What the Reactor had left for the Drive in the last step.
func drive_supply() -> float:
	return _drive_supply


func drive_supplied() -> float:
	return _supplied(_drive_draw, _drive_request)


func thermal_supplied() -> float:
	return supplied(THERMAL)


func navigation_supplied() -> float:
	return supplied(NAVIGATION)


static func _supplied(drawn_power: float, requested_power: float) -> float:
	return 1.0 if requested_power <= 0.0 else drawn_power / requested_power
