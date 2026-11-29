## Quiet Ship's calm, ordered power-down and its wake: the lowest power
## priority kept switched on, stepped down one priority at a time from
## PowerBudget.LOWEST_PRIORITY to 1 over about _SHED_S seconds while Quiet
## Ship is set (by default the Fabricator, the Habitat lights, the Bore
## Station's shutters, then Comms paused), and back up in reverse once it is
## not. A priority no system holds is passed over at once, unheard.
##
## It also says whether the low power now is planned: while Quiet Ship is set,
## while it restores, while the Head is held at idle (Quiet Ship, or the idle
## after a Glide), and while the Head spins back up from such an idle. A
## planned low power is the crew's choice, so a Station short of power under
## it only reports (the simulation decides, against the Habitat's need).
## Real basis: a vessel's load-shedding schedule, the least needed loads first,
## each switched in turn so the supply never sees a step it cannot take.
##
## It knows nothing of the systems, the Head or the Glide: each step is told
## whether Quiet Ship is set, whether the Head is held at idle, how hard the
## Head runs and which priorities have a system in them.
##
## Owned by the simulation, which answers for it (a subsystem: see
## docs/conventions/simulation-interface.md).
class_name PowerShed
extends RefCounted

## About how long the whole shed takes, from the first priority switched off
## to the last, and the restore the same in reverse. The design's "about two
## seconds" (docs/design/24-after-first-full-dive.md); tuned for play
## (ADR 0001).
const _SHED_S := 2.0

## The lowest priority kept switched on now, 1 to PowerBudget.LOWEST_PRIORITY.
var _powered_to := PowerBudget.LOWEST_PRIORITY
## Seconds until the next priority may switch; 0 or less, at once.
var _until_next := 0.0
## Whether the Head is spinning back up from an idle the crew held.
var _waking := false
## Whether the last step's low power was planned.
var _planned := false


## One step of `dt` seconds: steps the priorities kept switched on toward 1
## while `quiet` (Quiet Ship is set), toward PowerBudget.LOWEST_PRIORITY
## while not, one priority of `occupied` (each priority a system holds) each
## step of the sequence, raising &"power_stepped" {powered_to, shedding,
## priority} into `events` for each. `idle_held` says the Head is held at idle
## (Quiet Ship, or the idle after a Glide), `head_activity` how hard it runs
## (0 idle to 1 running).
func step(dt: float, quiet: bool, idle_held: bool, head_activity: float, occupied: Array[int],
		events: Array[Dictionary]) -> void:
	_waking = idle_held or (_waking and head_activity < 1.0)
	var target := 1 if quiet else PowerBudget.LOWEST_PRIORITY
	if _powered_to == target:
		_until_next = 0.0
	else:
		_until_next -= dt
		while _until_next <= 0.0 and _powered_to != target:
			var shedding := target < _powered_to
			# Shedding switches off the lowest priority kept; restoring
			# switches on the next one past it.
			var priority := _powered_to if shedding else _powered_to + 1
			_powered_to += -1 if shedding else 1
			if priority in occupied:
				events.append({type = &"power_stepped", powered_to = _powered_to,
						shedding = shedding, priority = priority})
				_until_next += _SHED_S / (PowerBudget.LOWEST_PRIORITY - 2)
	_planned = quiet or idle_held or _waking or _powered_to < PowerBudget.LOWEST_PRIORITY


## The lowest priority kept switched on now: PowerBudget.LOWEST_PRIORITY with
## nothing shed, 1 with Quiet Ship's shed done.
func powered_to() -> int:
	return _powered_to


## Whether the low power in the last step was planned: Quiet Ship, its
## restore, the Head held at idle or spinning back up from it.
func planned() -> bool:
	return _planned
