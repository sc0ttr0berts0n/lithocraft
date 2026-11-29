## Power between the Stations: the Reactor's output shared among them each
## step, and what each asked for and was given, in the units of set_power().
##
## The shortfall rule: when the Stations ask for more than the Reactor
## supplies, they are served in a fixed order, Navigation, then Thermal, then
## the Drive, each given all it asks for while power lasts, the next whatever
## is left. So asking more of the Drive only throttles the Drive, while
## Thermal or Navigation asking more takes power from the Drive, and only a
## Reactor short of even their needs starves them.
##
## In a Glide the jet takes the whole output, which builds with its thrust far
## past the Crawl's, but for the Stations' base loads: Navigation keeps its
## draw (its screens; the scanner is deaf in the jet all the same) and Thermal
## its base draw and no more, there being no Column to pump heat into. Neither
## is starved.
##
## It is told the plasma's steadiness, the Head's activity and the Stations'
## settings on each call; it knows nothing of the path, the rock or the Glide.
##
## Owned by the simulation, which answers for it (a subsystem: see
## docs/conventions/simulation-interface.md).
class_name PowerBudget
extends RefCounted

## Navigation's power request: the scanner's draw while it listens, with the
## cost of its pulses averaged in. Tuned for play (ADR 0001).
const _NAVIGATION_DRAW := 0.05
## The Reactor's output with the Head running steadily, and with it idling
## under Quiet Ship. Sized so the Drive at full, Navigation and Thermal's base
## pumps just fit while the Head runs, and pumping heat into the Column does
## not. Tuned for play (ADR 0001).
const _REACTOR_FULL_OUTPUT := 1.1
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

## The budget during the last step: the Reactor's output, and what each
## Station asked for and was given.
var _reactor_output := 0.0
var _drive_request := 0.0
var _thermal_request := 0.0
var _navigation_request := 0.0
var _drive_draw := 0.0
## What the Reactor had left for the Drive in the last step, once Navigation
## and Thermal were served: the most the Drive could have drawn.
var _drive_supply := 0.0
var _thermal_draw := 0.0
var _navigation_draw := 0.0


## Shares the Reactor's output for a step of the Crawl: the plasma's
## `stability`, the Head's `head_activity` (0 idle to 1 running), the Drive's
## power setting and how hard the Head steers, and Thermal's heat split.
func share(stability: float, head_activity: float, drive_power: float, steering: float,
		heat_split: float) -> void:
	_reactor_output = stability * lerpf(_REACTOR_IDLE_OUTPUT, _REACTOR_FULL_OUTPUT, head_activity)
	_navigation_request = _NAVIGATION_DRAW
	_thermal_request = _THERMAL_BASE_DRAW + _THERMAL_COLUMN_DRAW * heat_split
	_drive_request = drive_power * head_activity * (1.0 + _STEER_HEAT * steering)
	var left := _reactor_output
	_navigation_draw = minf(_navigation_request, left)
	left -= _navigation_draw
	_thermal_draw = minf(_thermal_request, left)
	left -= _thermal_draw
	_drive_supply = left
	_drive_draw = minf(_drive_request, left)


## Shares the Reactor's output for a step of a Glide, `output` all the Reactor
## gives with the jet as it is (the plasma's steadiness taken in).
func share_in_glide(output: float) -> void:
	_reactor_output = output
	_navigation_request = _NAVIGATION_DRAW
	_thermal_request = _THERMAL_BASE_DRAW
	_navigation_draw = minf(_navigation_request, _reactor_output)
	_thermal_draw = minf(_thermal_request, _reactor_output - _navigation_draw)
	_drive_supply = _reactor_output - _navigation_draw - _thermal_draw
	_drive_request = _drive_supply
	_drive_draw = _drive_supply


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


func requested() -> float:
	return _drive_request + _thermal_request + _navigation_request


func drawn() -> float:
	return _drive_draw + _thermal_draw + _navigation_draw


func drive_request() -> float:
	return _drive_request


func thermal_request() -> float:
	return _thermal_request


func navigation_request() -> float:
	return _navigation_request


func drive_draw() -> float:
	return _drive_draw


func thermal_draw() -> float:
	return _thermal_draw


func navigation_draw() -> float:
	return _navigation_draw


## What the Reactor had left for the Drive in the last step.
func drive_supply() -> float:
	return _drive_supply


func drive_supplied() -> float:
	return _supplied(_drive_draw, _drive_request)


func thermal_supplied() -> float:
	return _supplied(_thermal_draw, _thermal_request)


func navigation_supplied() -> float:
	return _supplied(_navigation_draw, _navigation_request)


static func _supplied(drawn_power: float, requested_power: float) -> float:
	return 1.0 if requested_power <= 0.0 else drawn_power / requested_power
