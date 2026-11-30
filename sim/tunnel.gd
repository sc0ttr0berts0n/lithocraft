## The tunnel behind the Tail and the link up it to the surface.
##
## The Tail leaves the tunnel behind it: open in porous Medium, lined with
## glass where the Head crawled and rough where it glided; filled with melt in
## dense Medium, however it was cut, since the melt has nowhere else to go.
## Once filled, it stays filled: no continuous open tunnel reaches the surface
## again this dive. The filled metres are counted, for a rescue to cut
## through, and the rough ones, for the light up the open tunnel.
##
## The link: light up the open tunnel is fast, the more so the less of it a
## Glide left rough (a rough-walled light guide loses light where it begins
## and along its length); once sealed, it is sound through the rock, a
## trickle that follows how well the Medium carries sound.
##
## It is told where the Tail is and the porosity of the rock it leaves, and
## asks where a Glide ran through a Callable for that one call; it knows
## nothing of the path or the layout.
##
## Owned by the simulation, which answers for it (a subsystem: see
## docs/conventions/simulation-interface.md).
class_name Tunnel
extends RefCounted

## The walls of the tunnel behind (walls()): lined with glass by the Crawl in
## porous rock, left lumpy and rough by a Glide in porous rock, or filled with
## melt in dense rock, however it was cut.
const GLASS := &"glass"
const ROUGH := &"rough"
const SEALED := &"sealed"
## The link's mode (link_mode()): light guided up the open tunnel, or sound
## carried through the rock once the tunnel is sealed.
const LINK_LIGHT := &"light"
const LINK_SOUND := &"sound"

## Below this porosity the Medium has no pore space to take the melt as a
## glass lining, so the melt is pumped aft and fills the tunnel. Sandstone is
## above it and granite below. Tuned for play (ADR 0001).
const _SEAL_POROSITY := 0.1
## Survey metres per second the light link up an open, glass-lined tunnel
## carries. Tuned for play (ADR 0001).
const _FAST_LINK_RATE := 2.0
## Survey metres per second sound through rock carries, in a Medium whose
## sound_carrying is 1. Far below the fast link. Tuned for play (ADR 0001).
const _SLOW_LINK_RATE := 0.02
## The light a glass-lined tunnel carries is guided as down a fibre; a Glide's
## lumpy walls scatter it. The share of the light that gets past each rough run
## of tunnel at its start, and the metres of rough wall over which what is left
## falls by a factor of e. Real basis: a rough-walled light guide loses light
## where it begins and along its length. Tuned for play (ADR 0001): a Glide of a
## few hundred metres leaves about 80% (the developer's "80% quality vs 100%
## glass perfection"), and each one more a little less.
const _ROUGH_RUN_SHARE := 0.9
const _ROUGH_SCATTER_M := 4000.0

## True once the melt has filled the tunnel somewhere behind.
var _sealed := false
## Metres of the tunnel behind the Tail the melt has filled, and how far along
## the path the Tail has left the tunnel so far.
var _sealed_metres := 0.0
var _tail_at := 0.0
## The tunnel behind, from where the Tail first left it to the Tail, as pieces
## of one wall each (GLASS, ROUGH, SEALED): where each begins and ends by path
## distance, and its wall. A new piece starts only where the wall changes.
var _wall_from := PackedFloat64Array()
var _wall_to := PackedFloat64Array()
var _wall_kind: Array[StringName] = []
## Metres of open rough (glided) wall behind the Tail, and how many runs of it
## there are, each begun where glass or the surface gave way to rough.
var _rough_metres := 0.0
var _rough_runs := 0
## Path distance at which the Head entered Medium that will seal the tunnel
## when the Tail leaves it, or NAN while none is coming.
var _seal_coming_at := NAN
## True once the seal coming has been called: a Glide can carry the Tail into
## the dense rock within the step the Head entered it, and the call is still
## made, once.
var _seal_called := false


## The Tail has moved on to path distance `tail`, leaving rock of this
## `porosity` there; `glided_within(from, to)` gives where a Glide ran between
## two path distances (Glide.glided_within()). Raises &"tunnel_sealed" into
## `events` the first time the melt fills it. Nothing while the Tail has not
## moved on.
func leave(tail: float, porosity: float, glided_within: Callable, events: Array[Dictionary]) -> void:
	if tail <= _tail_at:
		return  # The Tail has not yet left the surface, or not moved.
	var from := _tail_at
	_tail_at = tail
	if porosity >= _SEAL_POROSITY:
		var rough: PackedFloat64Array = glided_within.call(from, tail)
		_lay_wall(from, rough[0], GLASS)
		_lay_wall(rough[0], rough[1], ROUGH)
		_lay_wall(rough[1], tail, GLASS)
		return
	_sealed_metres += tail - from
	_lay_wall(from, tail, SEALED)
	if not _sealed:
		_sealed = true
		events.append({type = &"tunnel_sealed", distance = tail})


## Seals the whole tunnel behind, if it is not already: the melt fills it from
## the surface to the Tail. Raises &"tunnel_sealed".
func seal_all(events: Array[Dictionary]) -> void:
	if _sealed:
		return
	_sealed = true
	_sealed_metres = _tail_at
	_wall_from = PackedFloat64Array([0.0])
	_wall_to = PackedFloat64Array([_tail_at])
	_wall_kind = [SEALED]
	events.append({type = &"tunnel_sealed", distance = _tail_at})


## A Boundary crossed at path distance `distance`, from rock of porosity
## `from` into rock of porosity `to`: dense rock entered from porous will seal
## the tunnel when the Tail leaves it.
func crossed(from: float, to: float, distance: float) -> void:
	if not _sealed and to < _SEAL_POROSITY and from >= _SEAL_POROSITY:
		_seal_coming_at = distance


## How near the Tail is to sealing the tunnel, for Comms' call:
## the last chance for a fast transmission, since the seal ends the light up
## the tunnel and cuts the link (SurveyLink.lose_transmission()). 0 as the
## Head enters the dense rock to 1 as the Tail does, with the Head at
## `distance` and the Tail `vessel_length` behind it; NAN when no call is due.
## Sealed within the step the seal began coming (a Glide is that fast), the
## call is made at its most urgent for that one step.
func seal_call(distance: float, vessel_length: float) -> float:
	var share := NAN
	if not is_nan(_seal_coming_at) and not (_sealed and _seal_called):
		share = 1.0 if _sealed else (distance - _seal_coming_at) / vessel_length
		_seal_called = true
	if _sealed:
		_seal_coming_at = NAN
	return share


## Metres the vessel has still to go before its Tail leaves the tunnel in the
## dense rock the Head has entered and seals it, with the Head at `distance`
## and the Tail `vessel_length` behind; NAN while no seal is coming (the dense
## rock not yet reached, or already sealed). O(1).
func seal_in(distance: float, vessel_length: float) -> float:
	if _sealed or is_nan(_seal_coming_at):
		return NAN
	return maxf(_seal_coming_at + vessel_length - distance, 0.0)


## Adds the tunnel from `from` to `to` behind the Tail, with this wall,
## lengthening the newest piece when it has the same wall. A rough piece adds
## its metres, and one that follows another wall (or none) begins a new rough
## run.
func _lay_wall(from: float, to: float, wall: StringName) -> void:
	if to <= from:
		return
	if wall == ROUGH:
		_rough_metres += to - from
	var newest := _wall_kind.size() - 1
	if newest >= 0 and _wall_kind[newest] == wall:
		_wall_to[newest] = to
		return
	if wall == ROUGH:
		_rough_runs += 1
	_wall_from.append(from)
	_wall_to.append(to)
	_wall_kind.append(wall)


func sealed() -> bool:
	return _sealed


## How far along the path the Tail has left the tunnel.
func tail_at() -> float:
	return _tail_at


func sealed_metres() -> float:
	return _sealed_metres


## Metres of the tunnel behind still open, above where the melt filled it.
func open_metres() -> float:
	return _tail_at - _sealed_metres


static func seal_porosity() -> float:
	return _SEAL_POROSITY


## How fast the link could carry, in metres of survey per second: light up the
## open tunnel, or once sealed sound through the Medium `medium.call()` gives,
## asked only then.
func link_capacity(medium: Callable) -> float:
	if not _sealed:
		return _FAST_LINK_RATE * link_light_share()
	return _SLOW_LINK_RATE * (medium.call() as Medium).sound_carrying


## LINK_LIGHT while the tunnel is open, LINK_SOUND once sealed.
func link_mode() -> StringName:
	return LINK_SOUND if _sealed else LINK_LIGHT


func link_light_share() -> float:
	if _sealed:
		return 0.0
	return pow(_ROUGH_RUN_SHARE, _rough_runs) * exp(-_rough_metres / _ROUGH_SCATTER_M)


func rough_metres() -> float:
	return _rough_metres


func rough_runs() -> int:
	return _rough_runs


func walls() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for i in _wall_kind.size():
		found.append({from = _wall_from[i], to = _wall_to[i], wall = _wall_kind[i]})
	return found


func wall_count() -> int:
	return _wall_kind.size()
