## The vessel's own noise, as Navigation hears it: the sum of what runs. The
## moving Head is by far the loudest (its hum while it runs, the grip waves'
## noise per share of Drive power, louder when they slip, or a Glide's jet);
## the Reactor's idle hum and every system's machinery add a little more each,
## in proportion to what it draws. So Quiet is never silence: with the Head
## idle and the systems below priority 1 shed, the noise is as low as what
## still runs allows, and keeping a system up costs a noisier pulse. A pulse's
## clarity is its echo over this floor (Echoes.clarity()).
##
## Real basis: an echo sounder's detection is signal against its own vessel's noise,
## the propulsion loudest, then the pumps and machinery that run.
##
## It is told the Head's working and the power budget on each call; it knows
## nothing of the rock or the path. Owned by the simulation, which answers for
## it (a subsystem: see docs/conventions/simulation-interface.md).
class_name NoiseFloor
extends RefCounted

## The Head's hum while it runs, and the grip waves' noise per share of Drive
## power. Tuned for play (ADR 0001).
const _HEAD_HUM := 0.1
const _DRIVE_NOISE := 0.5
## The Reactor's hum at idle, while it gives any power at all. Tuned for play
## (ADR 0001).
const _REACTOR_IDLE_HUM := 0.004
## Each system's noise per unit of power it draws: the Fabricator's machines
## loudest, the lights all but silent. Tuned for play (ADR 0001).
const _LOUDNESS := {PowerBudget.ARM: 2.0, PowerBudget.NAVIGATION: 0.02, PowerBudget.THERMAL: 0.1,
		PowerBudget.COMMS: 1.5, PowerBudget.BORE: 5.0, PowerBudget.HABITAT_LIGHTS: 0.25,
		PowerBudget.FABRICATOR: 15.0}

## The moving Head's noise, and the whole floor, during the last step.
var _head := 0.0
var _floor := 0.0


## The noise of a step of the Crawl: the Head at `head_activity` (0 idle to 1
## running), `pushing` Drive power with this share of it slipping, and the
## systems as `budget` shared the power.
func crawl(head_activity: float, pushing: float, slip: float, budget: PowerBudget) -> void:
	_head = head_activity * _HEAD_HUM + _DRIVE_NOISE * pushing * (1.0 + slip)
	_floor = _head + _running(budget)


## The noise of a step of a Glide, the jet this loud (`jet`).
func glide(jet: float, budget: PowerBudget) -> void:
	_head = jet + _HEAD_HUM
	_floor = _head + _running(budget)


## The moving Head's noise in the last step: 0 once it has spun down to idle.
func head() -> float:
	return _head


## The whole of the vessel's own noise in the last step, never 0 while the
## Reactor runs.
func total() -> float:
	return _floor


static func _running(budget: PowerBudget) -> float:
	var noise := _REACTOR_IDLE_HUM if budget.reactor_output() > 0.0 else 0.0
	for system in PowerBudget.SYSTEMS:
		noise += budget.draw(system) * _LOUDNESS[system]
	return noise
