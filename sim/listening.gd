## Listening: Navigation's sense of the rock ahead from the echoes of the
## Head's own cutting. Always on while the Head cuts, it hears the next
## Boundary along the Head's line from about 150 m in rock that carries sound
## well (less where it carries worse, scaled as the Beam's reach is), blurry
## at first and sharper as the vessel nears it, and hears nothing while the
## Head does not cut (idle, Quiet Ship, a Glide). The harder the Head cuts,
## the further and the surer it hears.
##
## It is told the truth (where the Head's line meets the next Boundary, the
## Boundary's lie there and which way the rock changes across it) and gives
## back only what the Head's echo can tell of it: where it lies, off the truth
## by a share of its doubt fixed by which Boundary it is (so it sharpens and
## never jitters), its shape just ahead (flattened square to the line while
## far, the true lie as it nears), and whether the next rock is harder or
## softer. The look-ahead takes what it hears beside the scan's patches
## (LookAhead.look()), so it firms STANDBY's guess a little, always far less
## than a pulse.
##
## Real basis: seismic surveys that take the cutting tool's own noise at the
## rock face as their source; a lone Head hearing its own echo is far weaker than a surface
## array, the echo fading out and back, so it hears only the next Boundary
## and only near.
##
## Owned by the simulation, which answers for it (a subsystem: see
## docs/conventions/simulation-interface.md).
class_name Listening
extends RefCounted

## How far, metres, the Head cutting as hard as it can hears a Boundary through
## rock that carries sound perfectly (sound-carrying 1); it goes as the
## sound-carrying, as the Beam's reach does, and as the square root of how
## hard the Head cuts. Tuned for play (ADR 0001): about 150 m in granite, an
## eighth of the Beam's reach, so pulsing stays the way to see far.
const _REACH_M := 165.0
## How far either way a Boundary heard may lie, as a share of the metres to
## it: about 20 m at 150 m. Tuned for play (ADR 0001).
const _DOUBT_SHARE := 0.13
## The least that doubt can be, metres: a few metres, by about 30 m. Tuned
## for play (ADR 0001).
const _DOUBT_LEAST_M := 3.0
## How far off the truth a Boundary is heard, as a share of the doubt: under
## 1, so the truth always lies inside it. Tuned for play (ADR 0001).
const _ERROR_SHARE := 0.6
## The confidence of a Boundary heard right at the Head with the Head cutting
## as hard as it can: far less than one pulse's patches give, so a pulse
## firms STANDBY's guess more than listening's whole approach. Tuned for play
## (ADR 0001).
const _MOST_SURE := 0.12
## How wide, metres either way across the Boundary, its shape is heard, as a
## share of the metres to it, and at least: the echo comes back from a patch
## that grows with the distance (the Fresnel zone). Tuned for play (ADR 0001).
const _EXTENT_SHARE := 0.3
const _EXTENT_LEAST_M := 15.0

var _heard := Heard.new()


## What listening hears of the next Boundary ahead.
class Heard:
	extends RefCounted
	## Metres to it along the Head's line, as heard: INF when nothing is.
	var metres := INF
	## How far either way of `metres` it may truly lie, metres.
	var doubt := INF
	## How sure listening is of it, 0 to 1.
	var confidence := 0.0
	## Where it is heard, in the world frame: NAN when nothing is.
	var place := Vector3(NAN, NAN, NAN)
	## The Head's line it is heard along, unit length: `doubt` lies along it.
	var along := Vector3.ZERO
	## Its shape just ahead: the heard surface's normal there, unit length,
	## facing the Head.
	var normal := Vector3.ZERO
	## How far either way across the surface, metres, its shape is heard.
	var extent := 0.0
	## 1 when the rock beyond is harder, -1 when softer, 0 when nothing is heard.
	var harder := 0

	func hears() -> bool:
		return not is_inf(metres)


## Listens along `direction` (a unit vector) from `origin`, the Head cutting
## `cutting` hard (0 idle to 1 as hard as it can) through rock carrying sound
## this well (0 to 1). The truth: the next Boundary the Head's line meets is
## `metres` ahead (INF for none), its surface there facing `normal`, the rock
## beyond harder (`contrast` positive) or softer than the rock the Head is in;
## `boundary_seed` fixes which way it is heard off the truth. A Boundary
## between rocks that carry sound alike (no contrast) returns no echo.
func hear(cutting: float, sound_carrying: float, origin: Vector3, direction: Vector3, metres: float,
		normal: Vector3, contrast: float, boundary_seed: int) -> void:
	_heard = Heard.new()
	var far := reach(cutting, sound_carrying)
	if is_inf(metres) or metres > far or far <= 0.0 or is_zero_approx(contrast):
		return  # Out of hearing, or a Boundary that returns no echo.
	var near := 1.0 - metres / far
	_heard.doubt = maxf(_DOUBT_LEAST_M, _DOUBT_SHARE * metres)
	_heard.metres = maxf(0.0, metres + _heard.doubt * _ERROR_SHARE * WobbleGuess.error_of(boundary_seed))
	_heard.confidence = _MOST_SURE * near
	_heard.place = origin + direction * _heard.metres
	_heard.along = direction
	var facing := normal if normal.dot(direction) <= 0.0 else -normal
	_heard.normal = (-direction).lerp(facing, near).normalized()
	_heard.extent = maxf(_EXTENT_LEAST_M, _EXTENT_SHARE * metres)
	_heard.harder = 1 if contrast > 0.0 else -1


## What was heard last.
func heard() -> Heard:
	return _heard


## How far, metres, the Head cutting this hard (0 to 1) hears a Boundary
## through rock carrying sound this well (0 to 1): 0 at idle.
static func reach(cutting: float, sound_carrying: float) -> float:
	return _REACH_M * clampf(sound_carrying, 0.0, 1.0) * sqrt(clampf(cutting, 0.0, 1.0))
