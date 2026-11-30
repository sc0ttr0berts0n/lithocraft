## Navigation's scan: the point cloud the Beam's pulses and the Sweep's rays
## return, surface control's survey held beside it, the Inferred Boundaries
## fitted to it, and the regions it narrows the Orders' targets to.
##
## An echo is heard against the vessel's own noise: weak echoes are often
## missed (sparse at range) and stray from where they came from (uncertain at
## range). The vessel's own points are at most point_capacity(), the oldest
## giving way first, and a return within point_resolution() of a point an
## earlier sounding returned replaces it. The survey's soundings are held apart
## from that capacity and give way only to the vessel's own echoes near them,
## once those outweigh them.
##
## It is handed echoes (Echoes' shape: [range m, strength, contrast, seed,
## side]) and where each came from, never the rock itself: what the crew is
## shown of the rock ahead is only ever what the scan heard (the scan side:
## docs/conventions/scan.md).
##
## Owned by the simulation, which answers for it (a subsystem: see
## docs/conventions/simulation-interface.md).
class_name Scan
extends RefCounted

## How far an uncertain point strays from its echo, per metre of range at zero
## confidence. Tuned for play (ADR 0001).
const _SCAN_SCATTER := 0.08
## The point cloud holds at most this many points; past it the oldest give way.
## Tuned for play (ADR 0001); tests read point_capacity().
const _SCAN_POINT_CAPACITY := 2000
## A newer return within this many metres of an older point replaces it: the
## scan cannot tell two echoes this close apart. Tuned for play (ADR 0001);
## tests read point_resolution().
const _SCAN_RESOLUTION_M := 1.0
## Surface control's survey (survey()): soundings of every Boundary on a
## square grid this many metres apart, half the Boundary fit's cell so every
## cell of ground holds four and is fitted, out to this far either side of
## where the dive begins; and over a patch about where a turn for home on the
## Drive's autopilot climbs (#161: one such turn across, along the Head's
## heading at the start), this far either way along that heading and across
## it, so a Course a heading step or so off it still climbs inside. Tuned for
## play (ADR 0001): the ground the First dive cuts straight down and back up
## through, for a tenth more points, not the four times a square over both
## would draw on Navigation's screen (the cost budget: Navigation's drawing
## grows with the survey's points).
const _SURVEY_SPACING_M := 8.0
const _SURVEY_HALF_SIDE_M := 128.0
const _SURVEY_HOME_ALONG_M := 24.0
const _SURVEY_HOME_ACROSS_M := 72.0
## How sure the survey is of each sounding: less than the vessel's poorest
## ordinary echo, so its Inferred Boundaries are fainter than any pulse's.
## Tuned for play (ADR 0001).
const _SURVEY_CONFIDENCE := 0.05
## The survey is wrong. It places each Boundary flat at its mean depth (from
## the surface the gentle folds blur away) and off by a share of that depth,
## one way or the other, the same all across, at least half this share and
## at most all of it; and each sounding scatters about that by this many
## metres. Tuned for play (ADR 0001): a visible margin, within the look-ahead's
## allowance for a scan that is out.
const _SURVEY_DEPTH_ERROR := 0.02
const _SURVEY_SCATTER_M := 1.0
## A survey sounding gives way to the vessel's own echoes near it (within
## _SURVEY_SPACING_M across the ground and this many metres up or down) once
## their confidence summed comes to _SURVEY_GIVES_WAY_AT: where the vessel
## has heard the rock itself, a faint echo or two is not enough to wipe the
## survey out, a clear scan is. Tuned for play (ADR 0001).
const _SURVEY_GIVES_WAY_DEPTH_M := 25.0
const _SURVEY_GIVES_WAY_AT := 0.5
## Fixed seed, so a layout's survey is the same every dive.
const _SURVEY_SEED := 47
## How far an echo's speed (ScanPoint.rms_speed) may be out with next to no
## confidence, as a share of it (one standard deviation), falling to nothing
## for a certain echo. Real basis: a moveout's speed is read from the echo's
## arrival across the array, which noise smears. Tuned for play (ADR 0001).
const _RMS_SPEED_ERROR := 0.12
## Fixed seed for the errors in echoes' speeds, drawn apart from _random.
const _SPEED_SEED := 29
## How far out the survey's place of a target may be, as a share of the
## target's depth: half-extents of the Orders' fuzzy place across the ground
## and in depth, the true middle somewhere within half of each. Real basis: a
## gravity or magnetic anomaly places a buried body across the ground better
## than in depth, both to a share of how deep it lies (the half-width rule).
## Tuned for play (ADR 0001): far wider than the body, so it must be prospected.
const _TARGET_ACROSS_ERROR := 0.04
const _TARGET_DEPTH_ERROR := 0.06
## The least either half-extent is, however shallow the target: a survey
## from the surface never places a body closer than this. Tuned for play
## (ADR 0001).
const _TARGET_LEAST_ERROR_M := 15.0

## The vessel's own points, oldest first.
var _points: Array[ScanPoint] = []
## The same points filed by place, in cubes twice the resolution on a side
## (_scan_cell()), so a new return finds the points near it without a scan of
## the whole cloud: Vector3i -> Array[ScanPoint].
var _point_cells := {}
## Surface control's survey: its points still held, never more than it began
## with and apart from point_capacity(); the same filed by ground, in squares
## _SURVEY_SPACING_M on a side (_sounding_cell()), Vector2i -> Array[ScanPoint];
## and the confidence of the vessel's own echoes heard near each so far,
## ScanPoint -> float.
var _soundings: Array[ScanPoint] = []
var _sounding_cells := {}
var _sounding_heard := {}
## Surface control's names for the rock it expects below each Boundary it
## surveyed, and where ({name, depth}), shallowest first.
var _expected: Array[Dictionary] = []
## How many times the cloud has changed this dive (revision()).
var _revision := 0
## The Boundaries inferred from the cloud (BoundaryFit), and the revision they
## were fitted at: refitted only when the cloud has changed and someone asks.
var _inferred: Array[BoundaryPatch] = []
var _inferred_at_revision := -1
## The cloud's points by their cell of ground and each cell's patches as last
## fitted (BoundaryFit.Cells), told of every point that joins or leaves, so a
## refit works out only the cells a sounding changed (#211).
var _fit := BoundaryFit.Cells.new()
## The Orders' fuzzy place of each target surface control's survey saw, and
## the regions the scan has narrowed them to, narrowed only when the cloud
## has changed and someone asks.
var _target_reports: Array[TargetRegion] = []
var _target_regions: Array[TargetRegion] = []
var _regions_at_revision := -1
## Fixed seed, so a dive's scan is the same every run. The Beam's rays draw on
## it too (random()).
var _random := RandomNumberGenerator.new()
var _speed_random := RandomNumberGenerator.new()
## Whether a pulse is waiting to be sent on the next step, and whether it was
## the Beam's own (its switch), not the crew's; how many pulses were sent.
var _pulse_pending := false
var _pulse_by_itself := false
var _pulses_sent := 0
## How many Sweeps have begun this dive, and the points the running one's rays
## have returned since its last batch, waiting to be handed into the cloud.
var _sweeps_begun := 0
var _sweep_heard: Array[ScanPoint] = []


func _init() -> void:
	_random.seed = 13
	_speed_random.seed = _SPEED_SEED


## The scan's random numbers, which the Beam's rays draw on.
func random() -> RandomNumberGenerator:
	return _random


# --- Pulses and the Sweep ------------------------------------------------------

## A pulse is to be sent on the next step, by the Beam's own switch or not.
func ask_pulse(by_itself: bool) -> void:
	_pulse_pending = true
	_pulse_by_itself = by_itself


func pulse_pending() -> bool:
	return _pulse_pending


## True, once, when a pulse is waiting to be sent: it is sent now.
func take_pending_pulse() -> bool:
	var pending := _pulse_pending
	_pulse_pending = false
	return pending


## Whether the pulse sent last was the Beam's own.
func pulse_by_itself() -> bool:
	return _pulse_by_itself


## Takes in one pulse from `origin`: each of its `rays` (unit directions) is
## listened to along `echoes_along(origin, direction)`, each echo heard as
## hear() says and placed where it came from. Its points share one sounding's
## number. The cloud changes once (revision()).
func take_pulse(origin: Vector3, rays: Array, echoes_along: Callable, supplied: float, noise: float,
		dive_time: float) -> void:
	var replaced := {}
	for direction: Vector3 in rays:
		var before: ScanPoint = null
		for echo: Array in echoes_along.call(origin, direction):
			var point := hear(echo, origin + direction * echo[0], _pulses_sent, supplied, noise, dive_time,
					before)
			if point != null:
				_add_point(point, replaced)
				before = point
	_pulses_sent += 1
	_take_in(replaced)


## A pulse sent in a Glide, whose jet drowns it: nothing returns.
func pulse_drowned() -> void:
	_pulses_sent += 1


func pulses_sent() -> int:
	return _pulses_sent


## A Sweep begins: what an earlier one heard is gone.
func begin_sweep() -> void:
	_sweeps_begun += 1
	_sweep_heard.clear()


## An echo of the running Sweep, placed at `place`, joins its next batch if
## heard. Its points share one sounding's number, -2 for the dive's first
## Sweep and counting down (the survey's is -1), so none replaces another.
## `before` is the point the nearer echo of the same ray made, as hear()
## takes it. The point made, or null when the echo is lost.
func hear_sweep(echo: Array, place: Vector3, supplied: float, noise: float, dive_time: float,
		before: ScanPoint = null) -> ScanPoint:
	var point := hear(echo, place, -1 - _sweeps_begun, supplied, noise, dive_time, before)
	if point != null:
		_sweep_heard.append(point)
	return point


## Hands the Sweep's points heard since its last batch into the cloud. True
## when there were any, so the cloud has changed.
func hand_in_sweep() -> bool:
	if _sweep_heard.is_empty():
		return false
	var replaced := {}
	for point in _sweep_heard:
		_add_point(point, replaced)
	_sweep_heard.clear()
	_take_in(replaced)
	return true


## The point an echo makes, placed at `place` (where the tool takes it to have
## come from), as sounding `id` found it; null when it is lost. Its confidence
## is its strength, weakened by a starved scanner (`supplied`, 0 to 1), over
## the `noise` it must beat (Echoes.heard_noise(): the vessel's own, as the
## pulse module hears it): weak echoes are often missed and stray. It carries
## the contrast across the Boundary as heard at that confidence
## (Echoes.contrast_heard()), turned to the rock below against the rock above
## (ScanPoint.contrast). It carries the echo's time and the speed of its sound
## on the way, the speed off the truth by a share that grows with its doubt
## (_RMS_SPEED_ERROR), and from them and `before` (the point the nearer echo
## heard along the same ray made, null for the first) the speed of the rock
## between (ScanPoint.interval_speed, RockSound.dix()).
func hear(echo: Array, place: Vector3, id: int, supplied: float, noise: float,
		dive_time: float, before: ScanPoint = null) -> ScanPoint:
	var metres: float = echo[0]
	# A starved scanner listens less keenly: its echoes come back weaker.
	var strength: float = echo[1] * supplied
	var confidence := Echoes.clarity(strength, noise)
	if _random.randf() > confidence:
		return null
	var stray := Vector3(_random.randfn(), _random.randfn(),
			_random.randfn()) * (1.0 - confidence) * metres * _SCAN_SCATTER
	var contrast: float = Echoes.contrast_heard(echo[2], confidence, echo[3]) * echo[4]
	var point := ScanPoint.new(place + stray, confidence, metres, id, dive_time, false, contrast)
	if echo.size() > 6:
		_hear_speed(point, echo[5], echo[6], before, echo[4] > 0.0)
	return point


## Gives a point its echo's time and speed as heard (`time`, `rms` the true
## ones), the speed off by a share that grows with the point's doubt, drawn
## apart from the scan's other random numbers so which echoes are heard and
## where is as it was before speeds were heard; and the interval speed from
## the point `before` it on the ray (RockSound.dix()), through the rock above
## it when the sound came down onto it (`from_above`).
func _hear_speed(point: ScanPoint, time: float, rms: float, before: ScanPoint, from_above: bool) -> void:
	var error := _speed_error(point.confidence)
	point.echo_time = time
	point.rms_speed = rms * maxf(1.0 + _speed_random.randfn() * error, 0.1)
	point.from_above = from_above
	var near_rms := 0.0
	var near_time := 0.0
	var near_error := 0.0
	if before != null and not is_nan(before.echo_time):
		near_rms = before.rms_speed
		near_time = before.echo_time
		near_error = _speed_error(before.confidence)
	point.interval_speed = RockSound.dix(near_rms, near_time, point.rms_speed, time)
	point.interval_error = RockSound.dix_error(near_rms, near_time, point.rms_speed, time,
			near_error, error)


## How far an echo of this confidence's speed may be out, as a share of it.
static func _speed_error(confidence: float) -> float:
	return _RMS_SPEED_ERROR * (1.0 - clampf(confidence, 0.0, 1.0))


## The cloud has taken in a sounding's points (_add_point()): sweeps out the
## points they replaced and the oldest past point_capacity(), once, and counts
## the change.
func _take_in(replaced: Dictionary) -> void:
	for point: ScanPoint in replaced:
		_fit.remove(point)
	if not replaced.is_empty():
		_points = _points.filter(func(p: ScanPoint) -> bool: return not replaced.has(p))
		if not _soundings.is_empty():
			_soundings = _soundings.filter(func(p: ScanPoint) -> bool: return not replaced.has(p))
	var over := _points.size() - _SCAN_POINT_CAPACITY
	if over > 0:
		for point in _points.slice(0, over):
			_unfile_point(point)
			_fit.remove(point)
		_points = _points.slice(over)
	_revision += 1


## Adds a point to the cloud, first taking out every point an earlier pulse
## returned within the resolution of it, which it replaces (echoes of one
## pulse are as new as each other, so none replaces another). Those are taken
## out of _point_cells now and marked in `replaced`, to be swept out of
## _points once per sounding (_take_in()). Looks in only the eight cells the
## point's reach can touch.
func _add_point(point: ScanPoint, replaced: Dictionary) -> void:
	var corner := _scan_cell(point.position - Vector3.ONE * _SCAN_RESOLUTION_M)
	for dx in 2:
		for dy in 2:
			for dz in 2:
				var key := corner + Vector3i(dx, dy, dz)
				var cell: Array = _point_cells.get(key, [])
				for i in range(cell.size() - 1, -1, -1):
					var near: ScanPoint = cell[i]
					if near.pulse != point.pulse \
							and near.position.distance_to(point.position) < _SCAN_RESOLUTION_M:
						cell.remove_at(i)
						replaced[near] = true
				if cell.is_empty():
					_point_cells.erase(key)
	if not _sounding_cells.is_empty():
		_outhear_soundings(point, replaced)
	_file_point(point)
	_points.append(point)
	_fit.add(point)


## Counts an echo of the vessel's own against the survey soundings near it
## (_SURVEY_GIVES_WAY_DEPTH_M up or down, _SURVEY_SPACING_M across the ground):
## each that its echoes have now outweighed (_SURVEY_GIVES_WAY_AT) is taken out
## of _sounding_cells and marked in `replaced`, for _take_in() to sweep out of
## _soundings. Looks in only the nine squares round the echo's.
func _outhear_soundings(point: ScanPoint, replaced: Dictionary) -> void:
	var centre := _sounding_cell(point.position)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var key := centre + Vector2i(dx, dz)
			if not _sounding_cells.has(key):
				continue
			var cell: Array = _sounding_cells[key]
			for i in range(cell.size() - 1, -1, -1):
				var sounding: ScanPoint = cell[i]
				var off := sounding.position - point.position
				if absf(off.y) >= _SURVEY_GIVES_WAY_DEPTH_M \
						or Vector2(off.x, off.z).length() >= _SURVEY_SPACING_M:
					continue
				var heard: float = _sounding_heard.get(sounding, 0.0) + point.confidence
				if heard < _SURVEY_GIVES_WAY_AT:
					_sounding_heard[sounding] = heard
					continue
				_sounding_heard.erase(sounding)
				cell.remove_at(i)
				replaced[sounding] = true
			if cell.is_empty():
				_sounding_cells.erase(key)


## The square of _sounding_cells a place falls in: _SURVEY_SPACING_M on a side
## across the ground, so every sounding within that of a place lies in the
## nine round the place's.
func _sounding_cell(place: Vector3) -> Vector2i:
	return Vector2i(floori(place.x / _SURVEY_SPACING_M), floori(place.z / _SURVEY_SPACING_M))


## Files a point in its cell of _point_cells.
func _file_point(point: ScanPoint) -> void:
	var key := _scan_cell(point.position)
	if not _point_cells.has(key):
		_point_cells[key] = []
	_point_cells[key].append(point)


## Takes a point out of its cell of _point_cells, dropping the cell once it is
## empty, so the cells held stay bounded by the cloud.
func _unfile_point(point: ScanPoint) -> void:
	var key := _scan_cell(point.position)
	var cell: Array = _point_cells[key]
	cell.erase(point)
	if cell.is_empty():
		_point_cells.erase(key)


## The cell of _point_cells a position falls in: cubes twice the resolution
## on a side, so every point within the resolution of a position lies in the
## eight cells from the one its reach's lowest corner falls in.
func _scan_cell(position: Vector3) -> Vector3i:
	return Vector3i((position / (2.0 * _SCAN_RESOLUTION_M)).floor())


# --- Surface control's survey ----------------------------------------------------

## Whether surface control's survey is held (survey() has run).
func surveyed() -> bool:
	return not _soundings.is_empty() or not _target_reports.is_empty()


## Surface control's survey, from where the dive begins at `start`: every
## Boundary it sounds, each [mean depth, the name of the rock below, the
## contrast of the rock below against the rock above, the Boundary's seed],
## shallowest first, sounded on its square grid and over the patch where the
## turn for home climbs (`home_at` metres along `along`, the Head's heading
## across the ground at the start); and every target, each [label, true
## middle], placed within its square, wide of the truth. The cloud changes.
func survey(boundaries: Array, targets: Array, start: Vector3, along: Vector2, home_at: float,
		dive_time: float) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = _SURVEY_SEED
	var across := int(_SURVEY_HALF_SIDE_M / _SURVEY_SPACING_M)
	var home := ceili((home_at + _SURVEY_HOME_ALONG_M + _SURVEY_HOME_ACROSS_M) / _SURVEY_SPACING_M)
	# Its scatter drawn apart, so the first square and the targets' places are
	# drawn as they were before it.
	var home_random := RandomNumberGenerator.new()
	home_random.seed = _SURVEY_SEED + 1
	for boundary: Array in boundaries:
		var mean: float = boundary[0]
		var off := random.randf_range(0.5, 1.0) * (1.0 if random.randf() < 0.5 else -1.0)
		var depth := mean * (1.0 + off * _SURVEY_DEPTH_ERROR)
		# Heard from above, as faintly as the survey hears it; and the rock
		# surface control expects there.
		var contrast := Echoes.contrast_heard(boundary[2], _SURVEY_CONFIDENCE, boundary[3])
		_expected.append({name = boundary[1], depth = depth})
		for i in range(-across, across):
			for j in range(-across, across):
				_add_sounding(start, i, j, depth + random.randfn() * _SURVEY_SCATTER_M, contrast, dive_time)
		for i in range(-home, home):
			for j in range(-home, home):
				var cell := Vector2(i + 0.5, j + 0.5) * _SURVEY_SPACING_M
				var ahead := cell.dot(along) - home_at
				var aside := cell.dot(along.orthogonal())
				if not _within_square(cell) and absf(ahead) < _SURVEY_HOME_ALONG_M \
						and absf(aside) < _SURVEY_HOME_ACROSS_M:
					_add_sounding(start, i, j, depth + home_random.randfn() * _SURVEY_SCATTER_M,
							contrast, dive_time)
	for target: Array in targets:
		_report_target(target[0], target[1], start, random)
	_revision += 1  # The cloud has changed with no pulse sent.


## Adds the survey's sounding of the cell (i, j) of its grid about `start`, at
## this depth and contrast, filed by its cell.
func _add_sounding(start: Vector3, i: int, j: int, depth: float, contrast: float, dive_time: float) -> void:
	var place := Vector3(start.x + (i + 0.5) * _SURVEY_SPACING_M, -depth,
			start.z + (j + 0.5) * _SURVEY_SPACING_M)
	var point := ScanPoint.new(place, _SURVEY_CONFIDENCE, depth, -1, dive_time, true, contrast)
	_soundings.append(point)
	_fit.add(point)
	var key := _sounding_cell(place)
	if not _sounding_cells.has(key):
		_sounding_cells[key] = []
	_sounding_cells[key].append(point)


## True when this place across the ground, offset from where the dive begins,
## lies within a square of the survey's half side about it.
static func _within_square(offset: Vector2) -> bool:
	return absf(offset.x) < _SURVEY_HALF_SIDE_M and absf(offset.y) < _SURVEY_HALF_SIDE_M


## The survey's place of the target of this label whose middle is `centre`,
## if within its square about `start`, for the Orders: a region about it far
## wider than the body (_TARGET_ACROSS_ERROR, _TARGET_DEPTH_ERROR), its middle
## off the true one by up to half of that, drawn from the survey's `random`.
func _report_target(label: StringName, centre: Vector3, start: Vector3,
		random: RandomNumberGenerator) -> void:
	var off := centre - start
	if absf(off.x) > _SURVEY_HALF_SIDE_M or absf(off.z) > _SURVEY_HALF_SIDE_M:
		return
	var depth := -centre.y
	var half := (Vector3(_TARGET_ACROSS_ERROR, _TARGET_DEPTH_ERROR, _TARGET_ACROSS_ERROR) * depth) \
			.max(Vector3.ONE * _TARGET_LEAST_ERROR_M)
	var out := Vector3(random.randf_range(-0.5, 0.5), random.randf_range(-0.5, 0.5),
			random.randf_range(-0.5, 0.5)) * half
	_target_reports.append(TargetRegion.new(label, centre + out, half))


## Surface control's expectations, shallowest first: {name, depth}.
func expected() -> Array[Dictionary]:
	return _expected


# --- What the cloud shows --------------------------------------------------------

## The cloud: the survey's soundings still held, then the vessel's own points,
## oldest first. A copy.
func points() -> Array[ScanPoint]:
	var cloud: Array[ScanPoint] = _soundings.duplicate()
	cloud.append_array(_points)
	return cloud


func point_count() -> int:
	return _points.size()


func survey_point_count() -> int:
	return _soundings.size()


static func point_capacity() -> int:
	return _SCAN_POINT_CAPACITY


static func point_resolution() -> float:
	return _SCAN_RESOLUTION_M


func revision() -> int:
	return _revision


## The Inferred Boundaries, refitted first if the cloud has changed since: the
## fit's own list, which the same fit keeps returning (so a caller can tell a
## new fit by it), for the simulation to read and never change.
func inferred() -> Array[BoundaryPatch]:
	if _inferred_at_revision != _revision:
		_inferred_at_revision = _revision
		_inferred = _fit.patches()
	return _inferred


## Each target the Orders name narrowed by the vessel's own points
## (TargetRegion.narrowed()), narrowed again only once the cloud has changed.
## Copies.
func target_regions() -> Array[TargetRegion]:
	if _regions_at_revision != _revision:
		_regions_at_revision = _revision
		_target_regions = []
		var cloud := points()
		for report in _target_reports:
			_target_regions.append(TargetRegion.narrowed(report, cloud))
	var copies: Array[TargetRegion] = []
	for region in _target_regions:
		copies.append(TargetRegion.new(region.label, region.centre, region.half_size, region.support))
	return copies
