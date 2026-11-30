## Navigation's transducer, the piezoelectric array every pulse is sent and
## heard through, whichever Station sends it: each pulse heats it (a Sweep's
## rays too, as the train of pulses a Sweep is, #197), and the
## heat bleeds off by itself. Past a mark it weakens, so the margin an echo
## needs over the noise grows and a pulse is heard less clearly; at the top it
## refuses to pulse until it has cooled back to the mark.
##
## Real basis: a piezoelectric ceramic loses its coupling as it nears its
## Curie temperature, and real echo sounders keep to a duty cycle so as not to drive
## it there; heat leaves a body faster the hotter it is (Newton's cooling).
##
## Owned by the simulation, which answers for it (a subsystem: see
## docs/conventions/simulation-interface.md).
class_name Transducer
extends RefCounted

## The heat one pulse adds, as a share of the way from cool to the top. Tuned
## for play (ADR 0001): half a dozen in quick succession under Quiet Ship stays under the
## mark, a dozen reach the top, and one every stretch of
## new ground never comes near it.
const _HEAT_PER_PULSE := 0.08
## Seconds for the heat to bleed to 1/e of itself. Tuned for play (ADR 0001).
const _BLEED_S := 10.0
## The heat past which the transducer weakens, and to which it must cool
## before it pulses again once at the top. Tuned for play (ADR 0001).
const _MARK := 0.5
## How many times over the margin an echo needs over the noise grows from the
## mark to the top. Tuned for play (ADR 0001).
const _WEAKENING_AT_TOP := 3.0

var _heat := 0.0
var _locked := false


## How hot it is, 0 cool to 1 the top.
func heat() -> float:
	return _heat


## The heat past which it weakens, 0 to 1.
static func mark() -> float:
	return _MARK


## True from reaching the top until it has cooled back to the mark: no pulse
## goes out.
func locked() -> bool:
	return _locked


## A pulse went out through it: it is hotter, and at the top it locks.
func fired() -> void:
	heated(_HEAT_PER_PULSE)


## Sound went out through it worth `share` of the way from cool to the top
## (a Sweep's ray, Sweep.heat_per_ray(), #197): it is hotter, and at the top
## it locks.
func heated(share: float) -> void:
	_heat = minf(_heat + maxf(share, 0.0), 1.0)
	if _heat >= 1.0:
		_locked = true


## `dt` seconds pass: the heat bleeds off, and a locked transducer cooled to
## the mark pulses again.
func cool(dt: float) -> void:
	_heat *= exp(-maxf(dt, 0.0) / _BLEED_S)
	if _locked and _heat <= _MARK:
		_locked = false


## How many times over the margin an echo needs over the noise it needs now
## (Echoes.heard_noise()): 1 up to the mark, growing to its most at the top.
func weakening() -> float:
	var past := clampf((_heat - _MARK) / (1.0 - _MARK), 0.0, 1.0)
	return 1.0 + (_WEAKENING_AT_TOP - 1.0) * past
