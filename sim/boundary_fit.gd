## Infers Boundaries from Navigation's point cloud alone, as a multibeam
## survey builds a seabed from its soundings: the ground is gridded into
## square cells; in each, the points are split into layers by height (a gap
## means another surface), and a plane is fitted to each layer with enough
## points, covering the ground they span. A patch's confidence follows how many points support it and how
## confident they are. It is given points and nothing else, so it can only
## ever show what the scan returned (design record: "Topology is honest").
class_name BoundaryFit
extends RefCounted

## Side in metres of a cell of ground, and so the most a patch spans. ADR
## 0001: tuned for play, small enough that a surface follows the points, large enough that a
## pulse puts several points in each.
const _CELL_M := 16.0
## A vertical gap in metres between neighbouring points in a cell that starts
## another surface. ADR 0001: tuned; wider than a confident point's scatter,
## narrower than the Media's layers.
const _LAYER_GAP_M := 6.0
## The fewest points that make a surface: one or two points are an echo, not a
## surface. ADR 0001: tuned.
const _MIN_SUPPORT := 3
## How much supporting confidence (the sum of the points' confidences) makes a
## patch half sure. ADR 0001: tuned.
const _HALF_SURE := 4.0
## How strongly a fit leans toward level when its points barely say which way
## the surface slopes, in square metres: it weighs against the points' spread
## across the ground (about 21 m2 for points filling a cell), so a few points
## bunched together barely tilt it and a cell full of them sets its own slope.
## Layered ground lies near level unless the points show otherwise. ADR 0001:
## tuned.
const _LEVEL_PULL_M2 := 2.0
## The narrowest a patch is drawn across the ground, metres, so a patch of
## points in a line still shows. ADR 0001: tuned.
const _MIN_SIDE_M := 2.0
## How far past a patch's edge, across the ground, a line still counts as
## meeting it, metres (ahead()): patches cover only the ground their points
## span, so neighbours leave gaps. ADR 0001: tuned, half a cell.
const _AHEAD_REACH_M := 8.0
## The share of the surest patch's confidence that a nearer patch on the line
## needs to be taken for the Boundary ahead (ahead()): a few stray echoes
## short of a well-supported surface are not it. ADR 0001: tuned.
const _AHEAD_SHARE := 0.5
## Patches the line meets within this many metres beyond the nearest are
## taken for the same surface (ahead()). ADR 0001: tuned; wider than a
## tilted patch's error at its edge, narrower than the Media's layers.
const _AHEAD_SAME_M := 10.0


## The Inferred Boundary ahead of `origin` along `direction` (a unit vector),
## from these patches alone: Vector3(metres to it along the line, its
## confidence, the estimate of the rock beyond it against the rock before).
## Of the patches the line meets ahead, it is the nearest that is at least
## _AHEAD_SHARE as sure as the surest, with the like patches just beyond it:
## their mean distance, the confidence of the surest of them, and their
## estimates seen from the origin's side (BoundaryPatch.beyond()), weighted
## by confidence (NAN when none carries one). Vector3(INF, 0, NAN) when the
## line meets none. Patches nearer than `from` metres along the line are left
## out, as those behind the origin are.
static func ahead(patches: Array[BoundaryPatch], origin: Vector3, direction: Vector3,
		from := 0.0) -> Vector3:
	var hits: Array[Vector3] = []
	var surest := 0.0
	for patch in patches:
		var closing := patch.normal.dot(direction)
		if is_zero_approx(closing):
			continue
		var metres := patch.normal.dot(patch.centre - origin) / closing
		if metres < from:
			continue
		var off := origin + direction * metres - patch.centre
		if absf(off.x) > patch.size.x * 0.5 + _AHEAD_REACH_M \
				or absf(off.z) > patch.size.y * 0.5 + _AHEAD_REACH_M:
			continue
		hits.append(Vector3(metres, patch.confidence, -signf(closing) * patch.contrast))
		surest = maxf(surest, patch.confidence)
	var nearest := INF
	for hit in hits:
		if hit.y >= surest * _AHEAD_SHARE:
			nearest = minf(nearest, hit.x)
	if is_inf(nearest):
		return Vector3(INF, 0.0, NAN)
	# Neighbouring patches of the one surface each put it a little
	# differently: their mean, weighted by confidence, is the better figure.
	var weight := 0.0
	var metres := 0.0
	var confidence := 0.0
	var told := 0.0
	var beyond := 0.0
	for hit in hits:
		if hit.y >= surest * _AHEAD_SHARE and hit.x - nearest <= _AHEAD_SAME_M:
			weight += hit.y
			metres += hit.x * hit.y
			confidence = maxf(confidence, hit.y)
			if not is_nan(hit.z):
				told += hit.y
				beyond += hit.z * hit.y
	return Vector3(metres / weight, confidence, beyond / told if told > 0.0 else NAN)


## How far along the line from `origin` along `direction` (a unit vector) the
## scan has shown the rock, from these patches alone: metres to the furthest
## Inferred Boundary the line meets ahead, each surface found in turn by
## ahead() and passed; 0 when it meets none. An echo from that far means the
## rock on the way to it was sounded; beyond it nothing is shown. Its cost is
## ahead()'s once for each surface along the line.
static func furthest(patches: Array[BoundaryPatch], origin: Vector3, direction: Vector3) -> float:
	var reached := 0.0
	var found := ahead(patches, origin, direction)
	while not is_inf(found.x):
		reached = maxf(reached, found.x)
		found = ahead(patches, origin, direction, found.x + _AHEAD_SAME_M)
	return reached


## The patches the points imply, in no order. No points, no patches.
static func fit(points: Array[ScanPoint]) -> Array[BoundaryPatch]:
	var cells := {}
	for point in points:
		var key := cell_of(point.position)
		if not cells.has(key):
			cells[key] = []
		cells[key].append(point)
	var patches: Array[BoundaryPatch] = []
	for key: Vector2i in cells:
		patches.append_array(_fit_cell(cells[key]))
	return patches


## The cell of ground a place falls in.
static func cell_of(place: Vector3) -> Vector2i:
	return Vector2i(floori(place.x / _CELL_M), floori(place.z / _CELL_M))


## fit() of a cloud kept up to date point by point (#207, #211): told each
## point as it joins (add()) and leaves (remove()), it holds every cell's
## points in the cloud's own order and works out again only the cells that
## changed, so patches() is the very list fit() of the cloud gives, in its
## order, at the cost of the changed cells' fits alone: no pass over the
## cloud. The cloud's order is the survey's soundings first, then the
## vessel's own points, each in the order they joined (Scan.points()).
class Cells:
	extends RefCounted

	## Where each point stands in the cloud's order: the survey's from 0, the
	## vessel's own from _OWN_FROM, so the survey's come first.
	const _OWN_FROM := 1 << 40

	## Each cell's points (Vector2i -> Array), in the cloud's order.
	var _cells := {}
	## Each point's place in the cloud's order (ScanPoint -> int).
	var _standing := {}
	var _next_surveyed := 0
	var _next_own := _OWN_FROM
	## The cells in the order fit() meets them, by where their first point
	## stands, and those standings, rising.
	var _order: Array[Vector2i] = []
	var _order_standing := PackedInt64Array()
	## Each cell's patches as last fitted, and the cells changed since.
	var _patches := {}
	var _changed := {}

	## A point joins the cloud, at its end (the survey's: at the end of the
	## survey's).
	func add(point: ScanPoint) -> void:
		var standing := _next_surveyed if point.surveyed else _next_own
		if point.surveyed:
			_next_surveyed += 1
		else:
			_next_own += 1
		_standing[point] = standing
		var key := BoundaryFit.cell_of(point.position)
		_changed[key] = true
		if not _cells.has(key):
			_cells[key] = [point]
			_place(key, standing)
			return
		var cell: Array = _cells[key]
		var at := cell.size()
		while at > 0 and _standing[cell[at - 1]] > standing:
			at -= 1
		if at == 0:
			_unplace(key, _standing[cell[0]])
			_place(key, standing)
		cell.insert(at, point)

	## A point leaves the cloud.
	func remove(point: ScanPoint) -> void:
		var standing: int = _standing[point]
		_standing.erase(point)
		var key := BoundaryFit.cell_of(point.position)
		var cell: Array = _cells[key]
		var at := cell.find(point)
		cell.remove_at(at)
		if at == 0:
			_unplace(key, standing)
		if cell.is_empty():
			_cells.erase(key)
			_patches.erase(key)
			_changed.erase(key)
			return
		if at == 0:
			_place(key, _standing[cell[0]])
		_changed[key] = true

	## The patches of the cloud, as fit() gives them: a new list.
	func patches() -> Array[BoundaryPatch]:
		for key: Vector2i in _changed:
			_patches[key] = BoundaryFit._fit_cell(_cells[key])
		_changed.clear()
		var all: Array[BoundaryPatch] = []
		for key in _order:
			all.append_array(_patches[key])
		return all

	func _place(key: Vector2i, standing: int) -> void:
		var at := _order_standing.bsearch(standing)
		_order_standing.insert(at, standing)
		_order.insert(at, key)

	func _unplace(key: Vector2i, standing: int) -> void:
		var at := _order_standing.bsearch(standing)
		assert(_order[at] == key, "A cell is in the order by its first point")
		_order_standing.remove_at(at)
		_order.remove_at(at)


## The patches of one cell's points: split into layers at a height gap,
## lowest first, each fitted.
static func _fit_cell(points: Array) -> Array[BoundaryPatch]:
	var cell := points.duplicate()
	cell.sort_custom(func(a: ScanPoint, b: ScanPoint) -> bool: return a.position.y < b.position.y)
	var patches: Array[BoundaryPatch] = []
	var layer: Array = []
	for point: ScanPoint in cell:
		if not layer.is_empty() and point.position.y - layer.back().position.y > _LAYER_GAP_M:
			_add_patch(patches, layer)
			layer = []
		layer.append(point)
	_add_patch(patches, layer)
	# A cell's patches come lowest first: each pair one above the other
	# bounds the one layer of rock between them.
	for i in range(1, patches.size()):
		var gap := patches[i].centre.y - patches[i - 1].centre.y
		patches[i - 1].gap_above = gap
		patches[i].gap_below = gap
	return patches


## The scan's estimate of the rock's density at `place` (the world frame),
## from these patches alone (#175): Vector3(density g/cm3, spread g/cm3, the
## confidence of the patches it comes from), or NAN in the first two and 0
## with none. It is the rock between the nearest patch over the place and
## the nearest under it, of those whose ground (out to _AHEAD_REACH_M past
## their edge) the place lies over: the under side of the one over it and
## the upper side of the one under it, joined weighted by how sure each is
## (one over its spread squared). Its cost is a pass over the patches.
static func density_at(patches: Array[BoundaryPatch], place: Vector3) -> Vector3:
	var over: BoundaryPatch = null
	var under: BoundaryPatch = null
	var over_by := INF
	var under_by := INF
	for patch in patches:
		var off := place - patch.centre
		if absf(off.x) > patch.size.x * 0.5 + _AHEAD_REACH_M \
				or absf(off.z) > patch.size.y * 0.5 + _AHEAD_REACH_M:
			continue
		var height := patch.height_at(place.x, place.z) - place.y
		if height >= 0.0 and height < over_by:
			over_by = height
			over = patch
		elif height < 0.0 and -height < under_by:
			under_by = -height
			under = patch
	var weight := 0.0
	var density := 0.0
	var confidence := 0.0
	for side: Array in [[over, false], [under, true]]:
		var patch: BoundaryPatch = side[0]
		if patch == null:
			continue
		var estimate := patch.density_on(side[1])
		if is_nan(estimate.x):
			continue
		var w := 1.0 / maxf(estimate.y * estimate.y, 1e-6)
		weight += w
		density += estimate.x * w
		confidence = maxf(confidence, patch.confidence)
	if weight <= 0.0:
		return Vector3(NAN, NAN, 0.0)
	return Vector3(density / weight, sqrt(1.0 / weight), confidence)


## Fits a plane to one layer of a cell's points and adds its patch, if enough
## points support it. The plane is a weighted least-squares fit of height
## against ground position, each point weighted by its confidence, pulled
## toward level by _LEVEL_PULL_M2. The patch covers the ground its points
## span, no further, and carries their contrasts' mean, weighted the same
## way (BoundaryPatch.contrast).
static func _add_patch(patches: Array[BoundaryPatch], layer: Array) -> void:
	if layer.size() < _MIN_SUPPORT:
		return
	var weights: Array[float] = []
	var weight := 0.0
	var mean := Vector3.ZERO
	var returned := 0.0
	var told := 0.0
	var contrast := 0.0
	var low: Vector3 = layer[0].position
	var high: Vector3 = low
	for point: ScanPoint in layer:
		var w := maxf(point.confidence, 0.001)
		weights.append(w)
		weight += w
		mean += point.position * w
		returned += point.returned_at * w
		if not is_nan(point.contrast):
			told += w
			contrast += point.contrast * w
		low = low.min(point.position)
		high = high.max(point.position)
	mean /= weight
	returned /= weight
	var sxx := 0.0
	var sxz := 0.0
	var szz := 0.0
	var sxy := 0.0
	var szy := 0.0
	for i in layer.size():
		var w := weights[i]
		var d: Vector3 = layer[i].position - mean
		sxx += w * d.x * d.x
		sxz += w * d.x * d.z
		szz += w * d.z * d.z
		sxy += w * d.x * d.y
		szy += w * d.z * d.y
	sxx += _LEVEL_PULL_M2 * weight
	szz += _LEVEL_PULL_M2 * weight
	var det := sxx * szz - sxz * sxz
	# Height rises by rise_x a metre along +x and rise_z a metre along +z.
	var rise_x := (sxy * szz - szy * sxz) / det
	var rise_z := (szy * sxx - sxy * sxz) / det
	var middle := (low + high) * 0.5
	middle.y = mean.y + rise_x * (middle.x - mean.x) + rise_z * (middle.z - mean.z)
	var size := Vector2(maxf(high.x - low.x, _MIN_SIDE_M), maxf(high.z - low.z, _MIN_SIDE_M))
	var patch := BoundaryPatch.new(middle, Vector3(-rise_x, 1.0, -rise_z).normalized(), size,
			layer.size(), weight / (weight + _HALF_SURE), returned,
			contrast / told if told > 0.0 else NAN)
	_estimate_densities(patch, layer)
	patches.append(patch)


## Gives a patch its estimates of the density either side (#175): from each
## point that carries the speed of the rock its sound came through
## (ScanPoint.interval_speed), that rock's density by Gardner's rule, on the
## side the sound came from; each side's mean weighted by the points'
## confidence, and its spread that of the weighted mean of independent
## errors (each point's from its speed's, a quarter of it by the rule) and
## the rule's own scatter (RockSound.rule_scatter()), which no pulse
## narrows. A side
## no sound came through is worked out from the other and the patch's
## contrast (RockSound.density_beyond()), its spread the other's grown by the
## step across the surface times the patch's doubt.
static func _estimate_densities(patch: BoundaryPatch, layer: Array) -> void:
	# Per side, above then below: weight, weighted density, sum of the
	# squared weighted errors.
	var sums: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var scatter := RockSound.rule_scatter()
	for point: ScanPoint in layer:
		if is_nan(point.interval_speed):
			continue
		var density := RockSound.density_of(point.interval_speed)
		var w := maxf(point.confidence, 0.001)
		var error := density * 0.25 * (0.0 if is_nan(point.interval_error) else point.interval_error)
		var side := 0 if point.from_above else 1
		sums[side] += Vector3(w, w * density, w * w * error * error)
	var estimates: Array[Vector2] = []
	for sum in sums:
		estimates.append(Vector2(NAN, NAN) if sum.x <= 0.0
				else Vector2(sum.y / sum.x, sqrt(sum.z / (sum.x * sum.x) + scatter * scatter)))
	patch.sounded_above = not is_nan(estimates[0].x)
	patch.sounded_below = not is_nan(estimates[1].x)
	for side in 2:
		var other := estimates[1 - side]
		if not is_nan(estimates[side].x) or is_nan(other.x):
			continue
		# Contrast is the rock below against the rock above.
		var across := patch.contrast if side == 1 else -patch.contrast
		var beyond := RockSound.density_beyond(other.x, across)
		if is_nan(beyond):
			continue
		var scaled := other.y * beyond / other.x
		var step := (beyond - other.x) * (1.0 - patch.confidence)
		estimates[side] = Vector2(beyond, sqrt(scaled * scaled + step * step))
	patch.density_above = estimates[0].x
	patch.density_spread_above = estimates[0].y
	patch.density_below = estimates[1].x
	patch.density_spread_below = estimates[1].y
