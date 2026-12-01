## What the crew can know of the Boundary ahead: the Inferred Boundary along
## the Head's direction, the countdown to it with its plus-or-minus, and the
## scan's guess of the Wobble beyond it (WobbleGuess), which STANDBY previews.
##
## Everything here that says where a Boundary is, when it comes or how sure
## that is comes from the patches fitted to Navigation's points
## (BoundaryFit.ahead()) and from the Head's own movement, and from nothing
## else. It is told two more things, both of which the crew have by other
## means: that a crossing was felt (the Wobble on the plasma changed), and the
## Wobble the echoes carry of the rock beyond, which the guess degrades by the
## scan's doubt. It is never told where a Boundary truly lies, so a scan that
## puts one where none is misleads the countdown and the guess alike (design
## record: "Topology is honest").
##
## Real basis: a reflection survey places a reflector by its echoes' travel
## times alone and is wrong by as much as they are; a driller knows a
## formation top was passed by the change at the bit, not from the survey.
##
## Owned by the simulation, which answers for it (a subsystem: see
## docs/conventions/simulation-interface.md).
class_name LookAhead
extends RefCounted

## The Boundary countdown reads as beyond this many seconds when the scan
## cannot say better. Tuned for play (ADR 0001): five minutes.
const _COUNTDOWN_CAP_S := 300.0
## The countdown's plus-or-minus, as a share of the distance to the Inferred
## Boundary ahead when its confidence is nothing; it shrinks to nothing as the
## confidence rises to 1. Tuned for play (ADR 0001): the truth lies inside it.
const _COUNTDOWN_DOUBT := 0.25
## Metres added to that distance, so the doubt does not vanish as the Head
## closes on an Inferred Boundary it is not sure of. Tuned for play (ADR 0001).
const _COUNTDOWN_NEAR_M := 10.0
## How far the scan is allowed to be out, in metres along the path. Run this
## far past where it put a Boundary with no crossing felt, the scan was wrong
## and that Boundary is given up; and a crossing felt spends whatever the scan
## put within this far ahead of it, as the Boundary just crossed. Tuned for
## play (ADR 0001): wider than a worked-at scan's scatter, narrower than the
## Media's layers.
const _SCAN_OUT_M := 15.0
## A sighting this close, in metres, when the line stops meeting it was
## reached, not turned away from. Tuned (ADR 0001): a few steps' travel.
const _REACHED_M := 1.0
## How much of the doubt left in a held guess one pulse heard perfectly
## clearly takes away (firm()). Tuned for play (ADR 0001): a few clean pulses
## at a Glide's idle make an unsure guess sure, more noisy ones are needed.
const _FIRMING := 0.45

## The Inferred Boundary ahead as the scan has it now.
var _sighting := Sighting.new()
## Where along the path (metres since the dive began) the sighting lies.
var _sighting_at := INF
## Path distance up to which what the scan shows is taken for a Boundary
## already crossed.
var _spent_until := -INF
## True from a crossing felt until settle(): the guess stays as it was.
var _holding := false
var _guess := WobbleGuess.of(Vector2.ZERO, 0.0, 0)


## The Inferred Boundary ahead, from the scan alone.
class Sighting:
	extends RefCounted
	## Metres to it along the Head's direction: INF with none ahead, 0 once the
	## Head has come to where the scan put it.
	var metres := INF
	## How sure the scan is of it, 0 to 1.
	var confidence := 0.0
	## The scan's estimate of the rock beyond it against the rock the Head is
	## in (BoundaryFit.ahead()): positive harder and denser, negative softer
	## and more porous; NAN when the scan says nothing of it.
	var contrast := NAN
	## Metres the Head has run past where the scan put it with no crossing
	## felt: it is overdue by this much.
	var overdue := 0.0
	## How far either way of `metres` it may truly lie, before any overdue.
	var doubt := INF

	func seen() -> bool:
		return not is_inf(metres)


## Looks ahead from `origin` along `direction` (a unit vector) with the Head
## `distance` metres along its path, at these patches. `beyond` is the Wobble
## the echoes carry, Vector2(frequency in hertz, amplitude), and
## `beyond_seed` fixes which way the guess of it errs. `crossing` is where the
## projected path crosses the Inferred Boundary ahead (crossing_on()), NAN
## when it crosses none: the guess is as sure as the scan is of the Boundary
## there, where the vessel will cross it, and of the one along `direction`
## without it. Does nothing while a crossing felt is being settled into
## (holding()).
## `heard` is what listening hears along `direction` (Listening.Heard), taken
## beside the patches: a Boundary it hears nearer than any the scan shows is
## the one ahead, as sure as listening is; one it hears where the scan shows
## one makes that surer (_together()). Its confidence is never the layout's,
## only what the Head's echo tells.
func look(patches: Array[BoundaryPatch], origin: Vector3, direction: Vector3, distance: float,
		beyond: Vector2, beyond_seed: int, crossing := Vector3(NAN, NAN, NAN),
		heard: Listening.Heard = null) -> void:
	if _holding:
		return
	var from := spent_ahead(distance)
	if heard != null and (not heard.hears() or heard.metres < from):
		heard = null  # Nothing heard, or the Boundary just crossed.
	var found := BoundaryFit.ahead(patches, origin, direction, from)
	var listened := 0.0
	if heard != null and (is_inf(found.x)
			or heard.metres + heard.doubt < found.x - doubt_metres(found.x, found.y)):
		# Listening hears a Boundary nearer than any the scan shows.
		found = Vector3(heard.metres, 0.0, NAN)
		listened = heard.confidence
	elif heard != null and absf(heard.metres - found.x) <= heard.doubt + doubt_metres(found.x, found.y):
		listened = heard.confidence
	if not is_inf(found.x):
		_sighting.metres = found.x
		_sighting.confidence = _together(found.y, listened)
		_sighting.contrast = found.z
		_sighting.overdue = 0.0
		_sighting.doubt = doubt_metres(found.x, _sighting.confidence)
		if listened > 0.0:
			_sighting.doubt = minf(_sighting.doubt, heard.doubt)
		_sighting_at = distance + found.x
	elif _sighting.seen() and _sighting_at - distance <= _REACHED_M \
			and distance - _sighting_at <= _SCAN_OUT_M:
		# The Head has come to where the scan put it and nothing was felt.
		_sighting.metres = 0.0
		_sighting.overdue = maxf(0.0, distance - _sighting_at)
		_sighting.doubt = minf(_sighting.doubt, doubt_metres(0.0, _sighting.confidence))
	else:
		_sighting = Sighting.new()
		_sighting_at = INF
	var sure := _sighting.confidence
	if not is_nan(crossing.x) and not crossing.is_equal_approx(origin):
		var there := BoundaryFit.ahead(patches, origin, (crossing - origin).normalized(), from)
		if not is_inf(there.x):
			sure = _together(there.y, listened)
	_guess = WobbleGuess.of(beyond, sure, beyond_seed)


## How sure two independent hearings of one Boundary make it together, each
## 0 to 1: surer than either, never sure.
static func _together(one: float, other: float) -> float:
	return 1.0 - (1.0 - clampf(one, 0.0, 1.0)) * (1.0 - clampf(other, 0.0, 1.0))


## Metres ahead of the Head, `distance` metres along its path, within which
## what the scan shows is the Boundary just crossed (felt_crossing()): 0 with
## none just crossed.
func spent_ahead(distance: float) -> float:
	return maxf(0.0, _spent_until - distance)


## Where a path (points joined by straight pieces, the first where the Head
## is, as the simulation's projected path gives it) first crosses one of these
## patches, more than `from` metres along it: [the place, metres along the
## path to it, the confidence of the Inferred Boundary there], or [] when it
## crosses none. The last piece runs on beyond its end. Where the path turns
## off the patches the scan has, the Boundary the Head's line meets is carried
## on as the plane of its nearest patch, and the crossing is where the path
## meets that plane, as sure as nothing (0): the scan has no soundings there.
## Real basis: an interpreter carries a horizon on past its soundings to say
## where a planned well will meet it, and knows that guess for what it is.
static func crossing_on(patches: Array[BoundaryPatch], path: PackedVector3Array, from := 0.0) -> Array:
	var along := 0.0
	for i in range(1, path.size()):
		var piece := path[i] - path[i - 1]
		var length := piece.length()
		if is_zero_approx(length):
			continue
		var way := piece / length
		var met := BoundaryFit.ahead(patches, path[i - 1], way, maxf(0.0, from - along))
		if not is_inf(met.x) and (i == path.size() - 1 or met.x <= length):
			return [path[i - 1] + way * met.x, along + met.x, met.y]
		along += length
	return _crossing_carried_on(patches, path, from)


## crossing_on() where the path meets none of the patches: the path's
## crossing of the plane of the patch nearest where the Head's line meets the
## Boundary ahead, carried on; [] when that line meets none either.
static func _crossing_carried_on(patches: Array[BoundaryPatch], path: PackedVector3Array, from: float) -> Array:
	if path.size() < 2 or path[0].is_equal_approx(path[1]):
		return []
	var way := (path[1] - path[0]).normalized()
	var met := BoundaryFit.ahead(patches, path[0], way, from)
	if is_inf(met.x):
		return []
	var seen := path[0] + way * met.x
	var nearest: BoundaryPatch = null
	for patch in patches:
		if nearest == null or patch.centre.distance_squared_to(seen) < nearest.centre.distance_squared_to(seen):
			nearest = patch
	var plane := Plane(nearest.normal, nearest.centre)
	var along := 0.0
	for i in range(1, path.size()):
		var length := path[i - 1].distance_to(path[i])
		var end := path[i]
		if i == path.size() - 1:
			end = path[i - 1] + (path[i] - path[i - 1]).normalized() * maxf(length, met.x) * 4.0
		var place: Variant = plane.intersects_segment(path[i - 1], end)
		if place != null and along + path[i - 1].distance_to(place) >= from:
			return [place, along + path[i - 1].distance_to(place), 0.0]
		along += length
	return []


## The place `metres` along a path (as crossing_on() takes it), held to the
## path's ends; the last piece runs on beyond its end.
static func place_along(path: PackedVector3Array, metres: float) -> Vector3:
	if path.is_empty():
		return Vector3.ZERO
	var along := 0.0
	for i in range(1, path.size()):
		var length := path[i - 1].distance_to(path[i])
		if metres <= along + length or i == path.size() - 1:
			if is_zero_approx(length):
				return path[i]
			return path[i - 1].lerp(path[i], maxf(metres - along, 0.0) / length)
		along += length
	return path[0]


## How far either way, metres, a Boundary the scan puts `metres` ahead with
## this confidence (0 to 1) may truly lie: the countdown's plus-or-minus
## (countdown_doubt()) in metres, before any overdue.
static func doubt_metres(metres: float, confidence: float) -> float:
	return (maxf(metres, 0.0) + _COUNTDOWN_NEAR_M) * (1.0 - clampf(confidence, 0.0, 1.0)) * _COUNTDOWN_DOUBT


## Where the Reactor's spot shot goes from where the Head is (`path[0]`):
## aimed at where the path crosses these patches (crossing_on(), more than
## `from` metres along it), at the narrowest Beam width whose cone takes in
## the stretch of path where that crossing may truly lie (doubt_metres()
## either way of it, Beam.narrowest_taking_in()); with no crossing, along
## `forward` (the way the Head points) at the narrowest. The one rule the
## shot is sent by and drawn by, so the two never differ.
static func shot_at(patches: Array[BoundaryPatch], path: PackedVector3Array, forward: Vector3,
		from := 0.0) -> Shot:
	var shot := Shot.new()
	var origin := path[0] if not path.is_empty() else Vector3.ZERO
	shot.axis = forward
	var crossing := crossing_on(patches, path, from) if path.size() > 1 else []
	if crossing.is_empty():
		return shot
	shot.crossing = crossing[0]
	shot.along = crossing[1]
	shot.confidence = crossing[2]
	if not shot.crossing.is_equal_approx(origin):
		shot.axis = (shot.crossing - origin).normalized()
	shot.doubt = doubt_metres(shot.along, shot.confidence)
	shot.may_lie = [place_along(path, shot.along - shot.doubt), place_along(path, shot.along + shot.doubt)]
	shot.width = Beam.narrowest_taking_in(origin, shot.axis, shot.may_lie)
	return shot


## The same shot (shot_at()) aimed afresh from where the Head is now,
## `origin`, pointing along `forward`: at the same crossing, at the narrowest
## width whose cone takes in the same stretch of path. No walk of the path or
## the patches: as cheap as one call can be, so it may follow the Head every
## step while shot_at() is worked out only as often as the crossing can move.
static func aimed_from(found: Shot, origin: Vector3, forward: Vector3) -> Shot:
	var shot := Shot.new()
	shot.axis = forward
	if not found.aimed():
		return shot
	shot.crossing = found.crossing
	shot.along = found.along
	shot.doubt = found.doubt
	shot.confidence = found.confidence
	shot.may_lie = found.may_lie
	if not shot.crossing.is_equal_approx(origin):
		shot.axis = (shot.crossing - origin).normalized()
	shot.width = Beam.narrowest_taking_in(origin, shot.axis, shot.may_lie)
	return shot


## The Reactor's spot shot as shot_at() aims it.
class Shot:
	extends RefCounted
	## Its axis from the Head, a unit vector in the world frame.
	var axis := Vector3.ZERO
	## Its width, one of Beam.WIDTHS.
	var width := Beam.NARROW
	## Where the path crosses the Inferred Boundary it is aimed at, in the
	## world frame: NAN with no crossing.
	var crossing := Vector3(NAN, NAN, NAN)
	## Metres along the path to the crossing, NAN with none.
	var along := NAN
	## How far either way along the path the crossing may truly lie, metres
	## (doubt_metres()): 0 with none.
	var doubt := 0.0
	## How sure the scan is of the Boundary at the crossing, 0 to 1.
	var confidence := 0.0
	## The two places on the path, `doubt` either way of the crossing, its
	## cone must take in: empty with no crossing.
	var may_lie: Array[Vector3] = []

	## Whether it is aimed at a crossing (else dead ahead).
	func aimed() -> bool:
		return not is_nan(crossing.x)


## The Inferred Boundary through `crossing` in section: `count` places on it
## (count at least 2), evenly over the ground from `behind` metres before the
## crossing to `beyond` metres past it along `onward` (level, unit length),
## each with how far up or down it may truly lie (doubt_metres() at its
## distance from `origin`, the Head, and the confidence of the patch it is
## on). It walks out from the crossing both ways along the one surface: at
## each place the patch over that ground nearest in height to the place
## before; where no patch covers the ground, the last one's plane carried on,
## as sure as nothing (0), as crossing_on() carries a Boundary on. Empty with
## no patches or no crossing (NAN).
## Real basis: an interpreter's section along a planned well, the horizon
## drawn where it was picked and dashed where it is carried on.
static func section_of(patches: Array[BoundaryPatch], crossing: Vector3, onward: Vector3, origin: Vector3,
		behind: float, beyond: float, count: int) -> Section:
	var section := Section.new()
	if patches.is_empty() or is_nan(crossing.x) or count < 2:
		return section
	section.places.resize(count)
	section.doubts.resize(count)
	var step := (behind + beyond) / float(count - 1)
	var first := clampi(roundi(behind / step) if step > 0.0 else 0, 0, count - 1)
	var start := _covering(patches, crossing, crossing.y)
	if start == null:
		start = _nearest_patch(patches, crossing)
	for way: int in [-1, 1]:
		var patch := start
		var height := crossing.y
		var i := first
		while i >= 0 and i < count:
			var ground := crossing + onward * (float(i) * step - behind)
			var over := _covering(patches, ground, height)
			var sure := 0.0
			if over != null:
				patch = over
				sure = over.confidence
			height = patch.height_at(ground.x, ground.z)
			var place := Vector3(ground.x, height, ground.z)
			section.places[i] = place
			section.doubts[i] = doubt_metres(origin.distance_to(place), sure)
			i += way
	return section


## The Inferred Boundary in section (section_of()): places on it in the world
## frame, and how far up or down each may truly lie, metres.
class Section:
	extends RefCounted
	var places := PackedVector3Array()
	var doubts := PackedFloat32Array()


## The patch over this ground (`place`'s x and z, within its size) whose
## surface there is nearest `height`; null for none.
static func _covering(patches: Array[BoundaryPatch], place: Vector3, height: float) -> BoundaryPatch:
	var best: BoundaryPatch = null
	var best_gap := INF
	for patch in patches:
		if absf(place.x - patch.centre.x) > patch.size.x * 0.5 \
				or absf(place.z - patch.centre.z) > patch.size.y * 0.5:
			continue
		var gap := absf(patch.height_at(place.x, place.z) - height)
		if gap < best_gap:
			best_gap = gap
			best = patch
	return best


## The patch whose centre is nearest `place`; null with none.
static func _nearest_patch(patches: Array[BoundaryPatch], place: Vector3) -> BoundaryPatch:
	var nearest: BoundaryPatch = null
	for patch in patches:
		if nearest == null or patch.centre.distance_squared_to(place) < nearest.centre.distance_squared_to(place):
			nearest = patch
	return nearest


## A crossing was felt with the Head `distance` metres along its path: the
## guess holds as it was until settle(), and what the scan put just ahead is
## that Boundary, not another.
func felt_crossing(distance: float) -> void:
	_holding = true
	_spent_until = distance + _SCAN_OUT_M
	_sighting = Sighting.new()
	_sighting_at = INF


## The vessel has come to rest in rock it reached without a Wobble on the
## plasma (a Glide): `guess` is the scan's guess of that rock, and it is held,
## as after a crossing felt, until settle(), so STANDBY reads against the rock
## round the vessel while the crew tune it.
func hold(guess: WobbleGuess) -> void:
	_holding = true
	_guess = guess
	_sighting = Sighting.new()
	_sighting_at = INF


## A pulse heard this clearly (0 to 1: Echoes.clarity() of its echoes over
## the vessel's own noise) while the guess is held: its echoes are of the rock
## round the vessel, whose Wobble they carry as `truth`, so the guess is made
## surer, each pulse taking away a share of the doubt left, the cleaner the
## more. `guess_seed` fixes which way the firmed guess errs, so pulse after
## pulse it only sharpens. Does nothing while not holding(), when the patches
## the pulse returns firm the guess instead (look()).
## Real basis: stacking repeated shots reinforces the coherent echo.
func firm(truth: Vector2, clarity: float, guess_seed: int) -> void:
	if not _holding:
		return
	var doubt := (1.0 - _guess.confidence) * (1.0 - _FIRMING * clampf(clarity, 0.0, 1.0))
	_guess = WobbleGuess.of(truth, 1.0 - doubt, guess_seed)


## True from a crossing felt until settle().
func holding() -> bool:
	return _holding


## The crossing is behind: the next look() looks to the next Boundary.
func settle() -> void:
	_holding = false


## The scan's guess of the Wobble beyond the Inferred Boundary ahead, as sure
## as that Boundary is; held as it was while holding().
func guess() -> WobbleGuess:
	return _guess


## The scan's estimate of the rock beyond the Inferred Boundary ahead against
## the rock the Head is in, as sure as that Boundary (sighting_confidence()):
## positive harder and denser, negative softer and more porous. NAN with none
## ahead, or when the scan says nothing of the rock beyond it.
func rock_ahead() -> float:
	return _sighting.contrast if _sighting.seen() else NAN


## Metres to the Boundary ahead along the Head's direction, as the scan and
## listening have found it: INF while neither has, 0 once the Head has come
## to where it was put.
func sighting_metres() -> float:
	return _sighting.metres


## How far either way of sighting_metres() it may truly lie, metres, its
## overdue included: INF while nothing is sighted.
func sighting_doubt() -> float:
	return _sighting.doubt + _sighting.overdue if _sighting.seen() else INF


## How sure the scan is of the Inferred Boundary ahead, 0 with none.
func sighting_confidence() -> float:
	return _sighting.confidence if _sighting.seen() else 0.0


## Seconds until the Head reaches the Inferred Boundary ahead at this speed
## (metres a second): 0 once it is overdue, INF with none ahead, when
## stopped, or beyond the cap.
func countdown(speed: float) -> float:
	if not _sighting.seen() or speed <= 0.0:
		return INF
	var seconds := _sighting.metres / speed
	return INF if seconds > _COUNTDOWN_CAP_S else seconds


## The countdown's plus-or-minus, in seconds: smaller the better resolved the
## Inferred Boundary ahead is, and growing by every metre it is overdue. INF
## while countdown() is.
func countdown_doubt(speed: float) -> float:
	if is_inf(countdown(speed)):
		return INF
	return (_sighting.doubt + _sighting.overdue) / speed


## The seconds beyond which the countdown says no more than "beyond this".
func countdown_cap() -> float:
	return _COUNTDOWN_CAP_S
