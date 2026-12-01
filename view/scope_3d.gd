## Navigation's 3D view (#246, the prototype picked in design 41): in the
## section's place on the one scope, for looking rather than plotting. The
## eye is above the vessel's right side and a little behind it, deeper always
## lower; idle it sways a few degrees back and forth for parallax
## (sway_degrees()), and the crew drag it round (ScanDisplay.orbit), springing
## back. Drawn from far off (no perspective), so a place on the screen is one
## plain function of where it lies from the Head (place()), as every view of
## ScanDisplay's is; nearer the eye is drawn brighter (fade()).
##
## What it draws, through ScanDisplay's three layers: a level disc at the
## vessel's depth with the plan's range rings, north and a tick every 30
## degrees; the next Inferred Boundary as a translucent surface in the colour
## of the rock beyond it, with depth contours (next_surface(),
## contour_segments()); listening as a glow on the Boundary where it is heard,
## with rings rippling out across it; the Beam as a translucent cone; stalks
## from the disc to each Target and to points along the path (a stalk's foot
## gives the bearing and range, its length how far below or above); the path
## ahead as a rod, thicker and brighter nearer; the expected crossing as a
## ring on the Boundary; the vessel as a small dart pointing the way it heads; and the
## surface overhead, a dashed line up to it and a faint plane once near.
##
## Plain functions of what they are handed: it reads nothing itself.
## Real basis: a submarine's or a survey vessel's 3D bathymetry display, the
## seabed contoured, with drop lines from a reference plane to each contact.
class_name Scope3D
extends RefCounted

## The eye: this far round from the vessel's right side toward its Tail, and
## this far above level, degrees; its idle sway, degrees either way, and the
## seconds of one whole swing.
const ROUND_DEG := 25.0
const ABOVE_DEG := 18.0
const SWAY_DEG := 5.0
const SWAY_PERIOD_S := 14.0
## Where the view is centred, a share of the span ahead along the heading,
## and how much of the span fits across the pane.
const CENTRE_AHEAD_SHARE := 0.28
const ACROSS_SHARE := 1.15
## Nearer brighter, farther dimmer: the brightness at the centre, lost per
## span farther from the eye, and the least.
const FADE_AT_CENTRE := 0.95
const FADE_PER_SPAN := 0.75
const FADE_LEAST := 0.22


## The way from the view's centre to the eye, unit length, at the vessel's
## compass heading `bearing_degrees`, turned `turned` degrees from rest (round
## toward the Tail, and up).
static func eye(bearing_degrees: float, turned := Vector2.ZERO) -> Vector3:
	var around := deg_to_rad(ROUND_DEG + turned.x)
	var above := deg_to_rad(clampf(ABOVE_DEG + turned.y, ScanDisplay.ORBIT_ABOVE_LEAST_DEG,
			ScanDisplay.ORBIT_ABOVE_MOST_DEG))
	var bearing := deg_to_rad(bearing_degrees)
	var right := Vector3(cos(bearing), 0.0, sin(bearing))
	var onward := Vector3(sin(bearing), 0.0, -cos(bearing))
	return (right * cos(around) - onward * sin(around)) * cos(above) + Vector3.UP * sin(above)


## Where a place `offset` from the Head (metres) lies on the view, metres
## across and down from the Head's own place, seen from eye().
static func place(offset: Vector3, bearing_degrees: float, turned := Vector2.ZERO) -> Vector2:
	var both := axes(bearing_degrees, turned)
	return Vector2(offset.dot(both[0]), -offset.dot(both[1]))


## The ways across the view to the right and up it, unit length, as place()
## draws them: [rightward, upward].
static func axes(bearing_degrees: float, turned := Vector2.ZERO) -> Array[Vector3]:
	var to_eye := eye(bearing_degrees, turned)
	var rightward := Vector3.UP.cross(to_eye).normalized()
	return [rightward, to_eye.cross(rightward)]


## How bright a mark at `offset` is drawn, 0 to 1: brighter the nearer the
## eye (`to_eye`, from eye()) than the view's `centre`, at a view `span`
## metres across.
static func fade(offset: Vector3, centre: Vector3, to_eye: Vector3, span: float) -> float:
	var farther := -(offset - centre).dot(to_eye)
	return clampf(FADE_AT_CENTRE - farther / span * FADE_PER_SPAN, FADE_LEAST, 1.0)


## The idle sway's turn round, degrees, `seconds` of the screen's own time in.
static func sway_degrees(seconds: float) -> float:
	return SWAY_DEG * sin(TAU * seconds / SWAY_PERIOD_S)


# --- The next Boundary's surface ------------------------------------------------

## Two patches of neighbouring cells whose heights differ by no more than
## this, metres, where they meet, are one surface. Wider than a tilted
## patch's error at its edge, narrower than the Media's layers (as
## BoundaryFit's _AHEAD_SAME_M).
const SAME_SURFACE_M := 10.0
## The depth contours' spacing at each zoom step (ScanDisplay.ZOOM_STEPS_M),
## metres, and every how many a contour is drawn bolder.
const CONTOURS_M: Array[float] = [2.0, 5.0, 10.0, 25.0, 100.0]
const BOLD_EVERY := 5
## The squares a side the surface is drawn in (surface_sheet()), and how
## far past a patch's edge across the ground it still covers, metres: patches
## span only the ground their points do, so neighbours leave gaps; half a
## cell, as BoundaryFit's _AHEAD_REACH_M.
const SHEET_PIECES := 26
const PAST_EDGE_M := 8.0


## The Inferred Boundary the path crosses at `at` (the world frame), as the
## patches of it the scan has: the patch over `at`'s ground that lies nearest
## its height, within SAME_SURFACE_M, and every patch joined to it cell by
## neighbouring cell, its height at their meeting within SAME_SURFACE_M,
## whose middle lies within `reach` metres of `at` across the ground. Empty
## while no patch lies there.
static func next_surface(patches: Array[BoundaryPatch], at: Vector3, reach: float) -> Array[BoundaryPatch]:
	var found: Array[BoundaryPatch] = []
	var by_cell := {}
	for patch in patches:
		var cell := BoundaryFit.cell_of(patch.centre)
		if not by_cell.has(cell):
			by_cell[cell] = []
		(by_cell[cell] as Array).append(patch)
	var seed: BoundaryPatch = null
	var nearest := SAME_SURFACE_M
	for patch: BoundaryPatch in by_cell.get(BoundaryFit.cell_of(at), []):
		var off := absf(patch.height_at(at.x, at.z) - at.y)
		if off <= nearest:
			nearest = off
			seed = patch
	if seed == null:
		return found
	var taken := {seed: true}
	var open: Array[BoundaryPatch] = [seed]
	var ground := Vector2(at.x, at.z)
	while not open.is_empty():
		var patch: BoundaryPatch = open.pop_back()
		found.append(patch)
		var cell := BoundaryFit.cell_of(patch.centre)
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for other: BoundaryPatch in by_cell.get(cell + Vector2i(dx, dz), []):
					if taken.has(other):
						continue
					if Vector2(other.centre.x, other.centre.z).distance_to(ground) > reach:
						continue
					var meet := (patch.centre + other.centre) * 0.5
					if absf(patch.height_at(meet.x, meet.z) - other.height_at(meet.x, meet.z)) > SAME_SURFACE_M:
						continue
					taken[other] = true
					open.append(other)
	return found


## The depth contours' spacing, metres, at a view `span` metres across: the
## zoom step's at or under it (CONTOURS_M).
static func contour_interval(span: float) -> float:
	var at := 0
	for i in ScanDisplay.ZOOM_STEPS_M.size():
		if span >= ScanDisplay.ZOOM_STEPS_M[i] - 0.001:
			at = i
	return CONTOURS_M[mini(at, CONTOURS_M.size() - 1)]


## The level contours across a patch, its four `corners` going round (the
## world frame), every `interval` metres of height: each [from, to, height],
## where the contour enters and leaves the patch.
static func contour_segments(corners: PackedVector3Array, interval: float) -> Array:
	var segments := []
	var low := INF
	var high := -INF
	for corner in corners:
		low = minf(low, corner.y)
		high = maxf(high, corner.y)
	var level := ceilf(low / interval) * interval
	while level <= high:
		var ends: Array[Vector3] = []
		for k in corners.size():
			var a := corners[k]
			var b := corners[(k + 1) % corners.size()]
			if (a.y - level) * (b.y - level) < 0.0:
				ends.append(a.lerp(b, (level - a.y) / (b.y - a.y)))
		if ends.size() >= 2:
			segments.append([ends[0], ends[1], level])
		level += interval
	return segments


## The surface drawn as one sheet, as the prototype drew its Boundary: the
## ground within `reach` metres of `middle` (the world frame) cut into
## `pieces` squares a side. A square whose middle a patch covers, out to
## PAST_EDGE_M past its edge (or that holds a patch's middle, where squares are
## wider than patches), takes those
## patches' mean height there and their mean estimate of the rock beyond
## them from `from` (the Head); each corner of it the mean of the squares
## round it that have one, so neighbours meet. Gives each such square:
## {corners, going round, the world frame; density, g/cm3, NAN for none}.
## Squares no patch covers are holes: nothing was heard there.
static func surface_sheet(surface: Array[BoundaryPatch], middle: Vector3, reach: float, pieces: int,
		from: Vector3) -> Array:
	var side := 2.0 * reach / pieces
	var origin := Vector2(middle.x - reach, middle.z - reach)
	var heights := {}
	var counts := {}
	var densities := {}
	for patch in surface:
		var half := patch.size * 0.5 + Vector2.ONE * PAST_EDGE_M
		var low := Vector2i(ceili((patch.centre.x - half.x - origin.x) / side - 0.5),
				ceili((patch.centre.z - half.y - origin.y) / side - 0.5))
		var high := Vector2i(floori((patch.centre.x + half.x - origin.x) / side - 0.5),
				floori((patch.centre.z + half.y - origin.y) / side - 0.5))
		var squares: Array[Vector2i] = [Vector2i(floori((patch.centre.x - origin.x) / side),
				floori((patch.centre.z - origin.y) / side))]
		for i in range(maxi(low.x, 0), mini(high.x, pieces - 1) + 1):
			for j in range(maxi(low.y, 0), mini(high.y, pieces - 1) + 1):
				squares.append(Vector2i(i, j))
		var beyond := patch.density_on(patch.normal.dot(from - patch.centre) < 0.0).x
		for square in squares:
			if square.x < 0 or square.y < 0 or square.x >= pieces or square.y >= pieces:
				continue
			var at := origin + (Vector2(square) + Vector2.ONE * 0.5) * side
			heights[square] = heights.get(square, 0.0) + patch.height_at(at.x, at.y)
			counts[square] = counts.get(square, 0) + 1
			if not is_nan(beyond):
				densities[square] = (densities.get(square, []) as Array) + [beyond]
	var nodes := {}
	var sheet := []
	for square: Vector2i in counts:
		var corners := PackedVector3Array()
		for corner: Vector2i in [square, square + Vector2i(1, 0), square + Vector2i(1, 1), square + Vector2i(0, 1)]:
			if not nodes.has(corner):
				var sum := 0.0
				var round_it := 0
				for near: Vector2i in [corner, corner - Vector2i(1, 0), corner - Vector2i(1, 1), corner - Vector2i(0, 1)]:
					if counts.has(near):
						sum += heights[near] / counts[near]
						round_it += 1
				var at := origin + Vector2(corner) * side
				nodes[corner] = Vector3(at.x, sum / round_it, at.y)
			corners.append(nodes[corner])
		var density := NAN
		if densities.has(square):
			var all: Array = densities[square]
			density = all.reduce(func(total: float, each: float) -> float: return total + each, 0.0) / all.size()
		sheet.append({corners = corners, density = density})
	return sheet


## Whether a contour at `height` is drawn bolder: every BOLD_EVERY'th.
static func bold(height: float, interval: float) -> bool:
	return is_zero_approx(fposmod(roundf(height / interval), BOLD_EVERY))


# --- Drawing ----------------------------------------------------------------------
# Each takes `place` (a place from the Head, metres, to the pane's pixels) and
# `shade` (a place from the Head to its brightness, fade() of it).

## The surface's fill at its fullest, how far round the crossing it is drawn
## (a share of the span), and the share of that out to which it is whole
## before fading out at its edge; its contours as strong, the others and the
## bold, and as wide.
const SURFACE_ALPHA := 0.16
const SURFACE_REACH_SHARE := 0.6
const SURFACE_WHOLE_SHARE := 2.0 / 3.0
const CONTOUR_ALPHA := Vector2(0.5, 0.9)
const CONTOUR_PX := Vector2(0.8, 1.2)
## The level disc: its rim and inner ring, shares of the span, how faint its
## fill, rim, ring and ticks, a tick every TICK_DEG from TICK_FROM_SHARE to
## the rim, and N this far out.
const DISC_SHARE := 0.4
const DISC_INNER_SHARE := 0.2
const DISC_FILL_ALPHA := 0.035
const DISC_RIM_ALPHA := 0.3
const DISC_RING_ALPHA := 0.2
const DISC_TICK_ALPHA := 0.4
const TICK_DEG := 30
const TICK_FROM_SHARE := 0.38
const NORTH_SHARE := 0.44
## Stalks: to points this far along the path (shares of the span), to each
## Target within this many spans across the ground, how strong, and the
## foot's ellipse, pixels.
const STALK_SHARES: Array[float] = [0.15, 0.3, 0.45]
const STALK_REACH_SPANS := 1.5
const STALK_ALPHA := 0.55
const STALK_PATH_ALPHA := 0.8
const FOOT_PX := Vector2(4.0, 2.0)
## The path ahead as a rod: this share of the span long, in this many
## pieces, its glow this wide farthest and nearest round a bright line.
const ROD_SHARE := 0.9
const ROD_PIECES := 60
const ROD_PX := Vector2(2.0, 6.0)
const ROD_LINE_PX := 1.2
const ROD_GLOW_ALPHA := 0.22
const ROD_LINE_ALPHA := 0.85
## The Beam's cone: out to its reach, at most this share of the span, in
## this many pieces round; its sides, its mouth, its rim and its outline this
## faint.
const CONE_REACH_SHARE := 0.3
const CONE_PIECES := 40
const CONE_SIDE_ALPHA := 0.07
const CONE_MOUTH_ALPHA := 0.05
const CONE_RIM_ALPHA := 0.45
const CONE_EDGE_ALPHA := 0.3
## Listening's glow: as wide as this many times its doubt (and a few pixels
## more), at its strongest this, in this many steps; its rings, how many,
## how fast they ripple out (each this share of its way a second), from and
## by these shares of the doubt, and how strong at first.
const GLOW_DOUBTS := 2.5
const GLOW_ALPHA := 0.35
const GLOW_STEPS := 6
const RINGS := 3
const RING_PER_S := 0.5
const RING_FROM_SHARE := 0.5
const RING_GROWS_SHARE := 2.5
const RING_ALPHA := 0.45
## The expected crossing's ring: at least this share of the span across, so
## a firm crossing still shows; in this many pieces, its line, and the dot in
## its middle, pixels.
const CROSSING_LEAST_SHARE := 0.015
const CROSSING_PIECES := 48
const CROSSING_PX := 1.6
const CROSSING_DOT_PX := 2.5
## The vessel's dart, this share of the span from its middle to its tip.
const DART_SHARE := 0.03
## The surface overhead: drawn as a faint plane while within this share of
## the span above, a square this share of the span on a side, its edge this
## faint; the dashed line up toward it at most that far.
const SKY_SHARE := 0.45
const SKY_SIDE_SHARE := 1.0
const SKY_EDGE_ALPHA := 0.2
const SKY_FILL_ALPHA := 0.12


## The squares of a surface_sheet() with their contours every `interval`
## metres (contour_segments()) beside them, as `contours`: worked out once
## for a sheet, not on every redraw.
static func contoured(sheet: Array, interval: float) -> Array:
	for square: Dictionary in sheet:
		square.contours = contour_segments(square.corners, interval)
	return sheet


## The next Boundary's surface (a contoured() surface_sheet()) about the
## crossing at `middle` (from the Head): each square's face in the colour of
## the rock beyond it from the vessel, its contours over it, both faded with
## distance from the eye and out at the edge of `reach` metres round the
## crossing.
static func draw_surface(canvas: CanvasItem, place: Callable, shade: Callable, sheet: Array,
		head: Vector3, middle: Vector3, reach: float, interval: float) -> void:
	for square: Dictionary in sheet:
		var corners: PackedVector3Array = square.corners
		var centre := (corners[0] + corners[2]) * 0.5 - head
		var edge := Vector2(centre.x - middle.x, centre.z - middle.z).length() / reach
		var strength: float = shade.call(centre) * clampf((1.0 - edge) / (1.0 - SURFACE_WHOLE_SHARE), 0.0, 1.0)
		if strength <= 0.01:
			continue
		var colour := DensityPalette.colour(square.density) if not is_nan(square.density) else StationTheme.NOW_COLOUR
		var face := PackedVector2Array()
		for corner in corners:
			face.append(place.call(corner - head))
		if absf(_area(face)) > 1.0:
			for piece in fillable(face):
				canvas.draw_colored_polygon(piece, StationTheme.faded(colour, SURFACE_ALPHA * strength))
		for segment: Array in square.contours:
			var strong := bold(segment[2], interval)
			canvas.draw_line(place.call((segment[0] as Vector3) - head), place.call((segment[1] as Vector3) - head),
					StationTheme.faded(colour, (CONTOUR_ALPHA.y if strong else CONTOUR_ALPHA.x) * strength),
					CONTOUR_PX.y if strong else CONTOUR_PX.x)


## Listening (`heard`): a glow where it hears the next Boundary and rings
## rippling out across the surface it hears there, `seconds` of the screen's
## own time in. Nothing while it hears nothing.
static func draw_listening(canvas: CanvasItem, place: Callable, heard: Listening.Heard, head: Vector3,
		seconds: float) -> void:
	if heard == null or not heard.hears():
		return
	var at := heard.place - head
	var middle: Vector2 = place.call(at)
	var aside: Vector2 = place.call(at + Vector3.RIGHT * heard.doubt * GLOW_DOUBTS)
	var wide := middle.distance_to(aside) + 10.0
	for step in GLOW_STEPS:
		var share := 1.0 - float(step) / GLOW_STEPS
		canvas.draw_circle(middle, wide * share, StationTheme.faded(StationTheme.NOW_COLOUR, GLOW_ALPHA / GLOW_STEPS))
	for k in RINGS:
		var phase := fposmod(seconds * RING_PER_S + float(k) / RINGS, 1.0)
		var ring := circle(at, heard.normal, heard.doubt * (RING_FROM_SHARE + phase * RING_GROWS_SHARE), 32)
		canvas.draw_polyline(_on_pane(ring, place), StationTheme.faded(StationTheme.NOW_COLOUR,
				RING_ALPHA * (1.0 - phase)), 1.0)


## The level disc at the vessel's depth, the view `span` metres across: its
## rim and dashed inner ring (the plan's), a tick every TICK_DEG.
static func draw_disc(canvas: CanvasItem, place: Callable, span: float) -> void:
	var rim := _on_pane(circle(Vector3.ZERO, Vector3.UP, span * DISC_SHARE, 64), place)
	if absf(_area(rim)) > 1.0:
		canvas.draw_colored_polygon(rim.slice(0, rim.size() - 1),
				StationTheme.faded(StationTheme.NOW_COLOUR, DISC_FILL_ALPHA))
	canvas.draw_polyline(rim, StationTheme.faded(StationTheme.NOW_COLOUR, DISC_RIM_ALPHA), 1.0)
	var inner := _on_pane(circle(Vector3.ZERO, Vector3.UP, span * DISC_INNER_SHARE, 64), place)
	var dashes := PackedVector2Array()
	for i in range(0, inner.size() - 1, 2):
		dashes.append_array([inner[i], inner[i + 1]])
	canvas.draw_multiline(dashes, StationTheme.faded(StationTheme.NOW_COLOUR, DISC_RING_ALPHA), 1.0)
	for degrees in range(0, 360, TICK_DEG):
		var way := Vector3(sin(deg_to_rad(degrees)), 0.0, -cos(deg_to_rad(degrees)))
		canvas.draw_line(place.call(way * span * TICK_FROM_SHARE), place.call(way * span * DISC_SHARE),
				StationTheme.faded(StationTheme.NOW_COLOUR, DISC_TICK_ALPHA), 1.0)


## A stalk from the disc (level with the Head) up or down to `at` (from the
## Head): a line, and an ellipse at its foot.
static func draw_stalk(canvas: CanvasItem, place: Callable, at: Vector3, colour: Color, strength: float) -> void:
	var foot: Vector2 = place.call(Vector3(at.x, 0.0, at.z))
	canvas.draw_line(foot, place.call(at), StationTheme.faded(colour, STALK_ALPHA * strength), 1.0)
	var ellipse := PackedVector2Array()
	for i in 17:
		var angle := TAU * i / 16.0
		ellipse.append(foot + Vector2(cos(angle) * FOOT_PX.x, sin(angle) * FOOT_PX.y))
	canvas.draw_polyline(ellipse, StationTheme.faded(colour, strength * 0.7), 1.0)


## The path ahead (`path`, places from the Head along it) as a rod: a glow
## wider and brighter nearer the eye round a bright line.
static func draw_rod(canvas: CanvasItem, place: Callable, shade: Callable, path: PackedVector3Array,
		colour: Color) -> void:
	for i in range(1, path.size()):
		var near: float = shade.call(path[i - 1])
		var from: Vector2 = place.call(path[i - 1])
		var to: Vector2 = place.call(path[i])
		canvas.draw_line(from, to, StationTheme.faded(colour, ROD_GLOW_ALPHA * near),
				lerpf(ROD_PX.x, ROD_PX.y, near))
		canvas.draw_line(from, to, StationTheme.faded(colour, ROD_LINE_ALPHA * near), ROD_LINE_PX)


## The Beam as a translucent cone from the Head about `axis`, `half` radians
## wide, out to `reach` metres.
static func draw_cone(canvas: CanvasItem, place: Callable, axis: Vector3, half: float, reach: float,
		colour: Color) -> void:
	var rim := _on_pane(circle(axis * reach * cos(half), axis, reach * sin(half), CONE_PIECES), place)
	var all := rim.duplicate()
	all.append(place.call(Vector3.ZERO))
	var hull := Geometry2D.convex_hull(all)
	if hull.size() >= 4:
		canvas.draw_colored_polygon(hull.slice(0, hull.size() - 1), StationTheme.faded(colour, CONE_SIDE_ALPHA))
		canvas.draw_polyline(hull, StationTheme.faded(colour, CONE_EDGE_ALPHA), 1.0)
	if absf(_area(rim)) > 1.0:
		canvas.draw_colored_polygon(rim.slice(0, rim.size() - 1), StationTheme.faded(colour, CONE_MOUTH_ALPHA))
	canvas.draw_polyline(rim, StationTheme.faded(colour, CONE_RIM_ALPHA), 1.0)


## The expected crossing's `ring` (places from the Head, closed) and a dot at
## its middle, `at`.
static func draw_crossing(canvas: CanvasItem, place: Callable, ring: PackedVector3Array, at: Vector3,
		colour: Color) -> void:
	if ring.is_empty():
		return
	canvas.draw_polyline(_on_pane(ring, place), StationTheme.faded(colour, 0.9), CROSSING_PX)
	canvas.draw_circle(place.call(at), CROSSING_DOT_PX, colour)


## The vessel: a small solid dart from the Head along `heading`, the view
## `span` metres across, its faces drawn far to near from the eye (`to_eye`),
## lit and shaded by turns.
static func draw_dart(canvas: CanvasItem, place: Callable, heading: Vector3, to_eye: Vector3, span: float) -> void:
	var length := span * DART_SHARE
	var tip := heading * length
	var back := circle(-heading * length * 0.7, heading, length * 0.45, 4)
	var faces := []
	for k in 4:
		faces.append([tip, back[k], back[k + 1]])
	faces.sort_custom(func(a: Array, b: Array) -> bool:
		return ((a[1] + a[2]) as Vector3).dot(to_eye) < ((b[1] + b[2]) as Vector3).dot(to_eye))
	for k in faces.size():
		var face := _on_pane(PackedVector3Array(faces[k]), place)
		if absf(_area(face)) < 0.5:
			continue
		var lit := StationTheme.NOW_COLOUR if k % 2 else StationTheme.NOW_COLOUR.darkened(0.35)
		canvas.draw_colored_polygon(face, lit)
		face.append(face[0])
		canvas.draw_polyline(face, StationTheme.SCREEN_COLOUR, 0.6)


## The surface overhead, `above` metres over the Head: a dashed line up
## toward it, at most SKY_SHARE of the span, and a faint plane over the Head
## once it is within that.
static func draw_sky(canvas: CanvasItem, place: Callable, above: float, span: float) -> void:
	var top: Vector2 = place.call(sky_top(above, span))
	if above <= span * SKY_SHARE:
		var half := span * SKY_SIDE_SHARE * 0.5
		var square := PackedVector2Array()
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
			square.append(place.call(Vector3(corner.x * half, above, corner.y * half)))
		if absf(_area(square.slice(0, 4))) > 1.0:
			canvas.draw_colored_polygon(square.slice(0, 4), StationTheme.faded(StationTheme.SURFACEWARD_COLOUR,
					SKY_FILL_ALPHA))
		canvas.draw_polyline(square, StationTheme.faded(StationTheme.LEGEND_COLOUR, SKY_EDGE_ALPHA), 1.0)
	canvas.draw_dashed_line(place.call(Vector3.ZERO), top, StationTheme.faded(StationTheme.LEGEND_COLOUR, 0.8),
			1.0, 4.0)


## Where the dashed line up toward the surface `above` metres over the Head
## ends, from the Head: at the surface, or SKY_SHARE of the span up.
static func sky_top(above: float, span: float) -> Vector3:
	return Vector3.UP * minf(above, span * SKY_SHARE)


## A ring of `pieces` places round `middle`, square to `normal`, `radius`
## metres out, closed (its first place again at its end).
static func circle(middle: Vector3, normal: Vector3, radius: float, pieces: int) -> PackedVector3Array:
	var n := normal.normalized()
	var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := n.cross(u)
	var ring := PackedVector3Array()
	for i in pieces + 1:
		var angle := TAU * i / pieces
		ring.append(middle + (u * cos(angle) + v * sin(angle)) * radius)
	return ring


## A face as pieces Godot can fill: the face itself, or, where its
## corners cross on the screen (a square of the sheet, not flat, seen near
## edge-on), the two triangles either side of a diagonal that fill.
static func fillable(face: PackedVector2Array) -> Array[PackedVector2Array]:
	var pieces: Array[PackedVector2Array] = []
	if not Geometry2D.triangulate_polygon(face).is_empty():
		pieces.append(face)
		return pieces
	for k in face.size() - 2:
		var piece := PackedVector2Array([face[0], face[k + 1], face[k + 2]])
		if absf(_area(piece)) > 0.5 and not Geometry2D.triangulate_polygon(piece).is_empty():
			pieces.append(piece)
	return pieces


static func _on_pane(places: PackedVector3Array, place: Callable) -> PackedVector2Array:
	var drawn := PackedVector2Array()
	for at in places:
		drawn.append(place.call(at))
	return drawn


static func _area(polygon: PackedVector2Array) -> float:
	var twice := 0.0
	for i in polygon.size():
		twice += polygon[i].cross(polygon[(i + 1) % polygon.size()])
	return twice * 0.5
