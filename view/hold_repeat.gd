## A control held down repeats, as a held key does (#194, after #173's
## tuning keys): nothing for a moment after the press, then steadily while
## it stays held, stopping the moment it is let go. Counts the repeats due
## each frame; whoever holds the control runs them.
class_name HoldRepeat
extends RefCounted

## How long a control is held before it repeats, and how often then, in
## seconds: about a keyboard's own repeat by default, so a held control and a
## held key step a setting alike.
const DELAY_S := 0.5
const EVERY_S := 0.08

## Seconds held since the press; negative while not held.
var _held_for := -1.0


## The control was pressed: start counting the hold.
func start() -> void:
	_held_for = 0.0


## The hold ends: nothing repeats until the next start().
func stop() -> void:
	_held_for = -1.0


## Whether a hold is being counted.
func holding() -> bool:
	return _held_for >= 0.0


## The repeats due over `delta` seconds of a frame, while `held`: none before
## DELAY_S, then one each EVERY_S. Let go, the hold ends (stop()).
func step(delta: float, held: bool) -> int:
	if not holding():
		return 0
	if not held:
		stop()
		return 0
	var before := _repeats(_held_for)
	_held_for += delta
	return _repeats(_held_for) - before


## Repeats in a hold this long: one at DELAY_S, then one each EVERY_S.
static func _repeats(held_for: float) -> int:
	if held_for < DELAY_S:
		return 0
	return 1 + floori((held_for - DELAY_S) / EVERY_S)
