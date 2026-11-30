## The Lithocraft's roll about its Bore (#204): which way its top faces round
## the way the Head points. By default it is held upright to gravity: its top
## the up turned square to the way the Head points (onward along the compass
## heading straight down, back along it straight up). A roll Nudge leaves that
## default, as a heading or pitch Nudge leaves the Course, and holds its own
## roll off upright until the default is put back (hold_upright()).
##
## Real basis: a vessel in a round bore can turn about its own axis freely,
## as a drill string does; only how fast it rolls is tuned for play (ADR
## 0001). No exception to the ground rules is needed.
##
## Straight up or down, where gravity names no top, upright means the top
## faces the Lean (straight down; straight up, its underside does), so a pitch
## Nudge toward the Lean pulls the Head the way the vessel's top faces, as a
## stick pulled back does, and comes out of the vertical upright. The
## simulation says what upright is from the Head and the Lean (default_roll
## is handed in); this class only holds the top and rolls it.
##
## The top is held as a world direction, carried round as the Head turns (the
## least turn that takes the old way the Head points to the new), then rolled
## toward where it should be at no more than _ROLL_RATE_DEG_S. Its roll is
## read against the reference frame: the vessel's right level and square to
## its compass heading (the last one straight up or down), its top that right
## turned square to the way the Head points.
##
## Owned by the simulation, which answers for it (a subsystem: see
## docs/conventions/simulation-interface.md). It knows nothing of the layout,
## the Drive or the Stations.
class_name VesselRoll
extends RefCounted

## How fast the vessel rolls, degrees per second: brisk beside a turn, which
## takes minutes, slow enough to watch the ball turn. Tuned for play (ADR
## 0001); tests never read it.
const _ROLL_RATE_DEG_S := 20.0
## One roll Nudge, degrees: as a heading or pitch Nudge. Tuned for play (ADR
## 0001); tests read nudge_degrees().
const _NUDGE_DEG := 15.0

## The vessel's top in the world frame, square to the way the Head points; zero
## until first stepped or read, meaning the reference top.
var _top := Vector3.ZERO
## Whether the default holds it upright; otherwise _offset holds.
var _held := true
## The crew's roll off upright, degrees, + to the right.
var _offset := 0.0


## One roll Nudge, `degrees` to the right (negative, the left), from the roll
## it is held at now: the first leaves the default.
func nudge(degrees: float) -> void:
	_offset = wrapf((0.0 if _held else _offset) + degrees, -180.0, 180.0)
	_held = false


## Puts the default back: the vessel rolls upright again.
func hold_upright() -> void:
	_held = true
	_offset = 0.0


## Whether it is held upright, the default.
func held_upright() -> bool:
	return _held


## The roll it is held at off upright, degrees (+ right); 0 while upright.
func offset() -> float:
	return 0.0 if _held else _offset


## The roll now, degrees -180..180, + to the right (the vessel turned
## clockwise as seen from behind, looking the way the Head points): its top
## against the reference top for `direction` and `bearing`.
func roll(direction: Vector3, bearing: float) -> float:
	var t := top(direction, bearing)
	var t0 := reference_top(direction, bearing)
	var r0 := direction.cross(t0)
	return rad_to_deg(atan2(t.dot(r0), t.dot(t0)))


## The vessel's top in the world frame, unit length and square to `direction`.
func top(direction: Vector3, bearing: float) -> Vector3:
	var t := _top - direction * _top.dot(direction)
	if t.length() < 0.5:
		return reference_top(direction, bearing)
	return t.normalized()


## The vessel's right in the world frame: square to its top and the way the
## Head points.
func right(direction: Vector3, bearing: float) -> Vector3:
	return direction.cross(top(direction, bearing)).normalized()


## One step: the Head turned from `before` to `direction`, carrying the top
## round with it, then the top rolls toward `default_roll` (degrees off the
## reference, where upright is now) plus the crew's offset, at most
## _ROLL_RATE_DEG_S for dt seconds.
func step(dt: float, before: Vector3, direction: Vector3, bearing: float, default_roll: float) -> void:
	var carried := top(before, bearing)
	if not before.is_equal_approx(direction) and before.dot(direction) > -0.999:
		carried = Quaternion(before.normalized(), direction.normalized()) * carried
	_top = carried
	var now := roll(direction, bearing)
	var to := wrapf(default_roll + offset() - now, -180.0, 180.0)
	var rolled := now + clampf(to, -_ROLL_RATE_DEG_S * dt, _ROLL_RATE_DEG_S * dt)
	_top = rolled_top(direction, bearing, rolled)


## The top rolled `degrees` to the right of the reference top.
static func rolled_top(direction: Vector3, bearing: float, degrees: float) -> Vector3:
	var t0 := reference_top(direction, bearing)
	var r := deg_to_rad(degrees)
	return (t0 * cos(r) + direction.cross(t0) * sin(r)).normalized()


## The reference right: level and square to the compass heading `bearing`.
static func reference_right(bearing: float) -> Vector3:
	var b := deg_to_rad(bearing)
	return Vector3(cos(b), 0.0, sin(b))


## The reference top: the reference right turned square to `direction`. Off
## vertical it is the up turned square to the way the Head points.
static func reference_top(direction: Vector3, bearing: float) -> Vector3:
	return reference_right(bearing).cross(direction).normalized()


## The roll that holds the vessel upright with the Head along `direction`,
## degrees off the reference: none off vertical, where gravity names the
## top; straight up or down, where the top faces the Lean (`lean`, a compass
## heading; straight up the underside faces it).
static func upright_roll(direction: Vector3, bearing: float, lean: float) -> float:
	if Vector2(direction.x, direction.z).length() > 1e-4:
		return 0.0
	# Straight down the reference top faces the bearing and a roll to the right
	# turns it clockwise from above; straight up it faces back along the
	# bearing and the same roll turns it the other way.
	return wrapf((lean - bearing) * (1.0 if direction.y < 0.0 else -1.0), -180.0, 180.0)


static func nudge_degrees() -> float:
	return _NUDGE_DEG
