## Navigation's moving map, beside the point cloud: a side-on cross-section
## of the whole dive, depth down the screen against distance across it, at
## one scale both ways so the path's shape is true. It shows the surface, the
## path behind (the remembered path, a perfect record), the projected path
## ahead (where this turn takes the vessel, solid), the Course (dashed), the
## Inferred Boundaries (fitted to the point cloud alone; never the layout)
## with the rock between them coloured by the scan's estimate of its density
## (#175: DensityPalette, the palette the point cloud shares, its key at the
## top right of the map) and the Orders' target depth. Drawn in 2D inside this
## SubViewport so a Station screen can show it as a texture.
##
## Across is distance over the ground along the track, unrolled: the path's
## turns in heading are straightened out, as a road's profile is. A
## patch of an Inferred Boundary is placed across by how far ahead of the
## Head its corners lie along the heading now.
##
## The path behind is drawn as the tunnel it left, glass, rough or sealed
## (TunnelLook, from tunnel_walls()).
##
## Reads only the simulation: remembered_path(), head_position(), heading(),
## heading_degrees(), projected_path(), course_direction(), target_depth(),
## inferred_boundaries() and density_ahead() (the key marks its chip).
class_name MovingMap
extends SubViewport

## Seconds between redraws: the map moves slowly at its scale.
const REDRAW_S := 0.25
## The least depth the map spans, metres, so the dive's start is not drawn
## absurdly large; the spans it steps through as the dive grows, so the scale
## holds while the dive grows a little; and the room it keeps beyond what it
## shows, as a share.
const LEAST_SPAN_M := 150.0
const SPANS_M: Array[float] = [100.0, 200.0, 300.0, 500.0, 750.0, 1000.0, 1500.0, 2000.0,
		3000.0, 5000.0, 7500.0]
const HEADROOM := 1.1
## Depth ticks: the steps they may come in, and the most on the map.
const TICKS_M: Array[float] = [25.0, 50.0, 100.0, 200.0, 250.0, 500.0, 1000.0, 2000.0, 2500.0, 5000.0]
const MOST_TICKS := 5
## The drawing area's margins in pixels: room on the left for the depth
## labels, above for the sky and the surface's label.
const MARGIN_LEFT := 66.0
const MARGIN_TOP := 26.0
const MARGIN_RIGHT := 8.0
const MARGIN_BOTTOM := 6.0
const FONT_SIZE := 19
const DASH_PX := 6.0
## The rock either side of a patch, coloured by its density (#175): drawn
## this far up and down from the patch, metres, or halfway to the next patch
## of its cell, never less than this many pixels deep; this opaque, as sure
## as the patch, a side not sounded (worked out across the surface) the
## fainter by DENSITY_UNSOUNDED. The map keeps what was heard, so it does not
## fade with age.
const DENSITY_REACH_M := 40.0
const DENSITY_LEAST_PX := 3.0
const DENSITY_ALPHA := 0.5
const DENSITY_LEAST_ALPHA := 0.2
const DENSITY_UNSOUNDED := 0.6
## The palette's key at the top right of the map: its share of the map's width,
## its height in pixels and its font size.
const KEY_SHARE := 0.55
const KEY_PX := 34.0
const KEY_FONT_SIZE := 14

# Its colours are StationTheme's, by the Theme's own names: the sky a
# backdrop, the surface and the depth scale legends, the target depth and the
# projected path what the crew aims for (cyan, as the Course is), the path
# behind and the vessel what is happening (white).

var sim: DiveSimulation

var _canvas := Control.new()
var _tunnel := TunnelLook.new()
var _until_redraw := 0.0


func _ready() -> void:
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_canvas.size = Vector2(size)
	_canvas.draw.connect(_draw_map)
	add_child(_canvas)


func _process(delta: float) -> void:
	if sim == null:
		return
	_until_redraw -= delta
	if _until_redraw > 0.0:
		return
	_until_redraw = REDRAW_S
	_canvas.queue_redraw()


## The path unrolled into the cross-section: each (metres along the path,
## depth) of the remembered path as (metres across, depth), across growing by
## each piece's run over the ground.
static func profile(path: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(path.size())
	var across := 0.0
	for i in path.size():
		if i > 0:
			var along := path[i].x - path[i - 1].x
			var down := path[i].y - path[i - 1].y
			across += sqrt(maxf(along * along - down * down, 0.0))
		out[i] = Vector2(across, path[i].y)
	return out


## The projected path (world places, the Head's first) as the map draws it:
## each as (metres across, depth), unrolled onward from the Head's place
## across (head_across) by each piece's run over the ground, as profile()
## unrolls the path behind.
static func ahead(projected: PackedVector3Array, head_across: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(projected.size())
	var across := head_across
	for i in projected.size():
		if i > 0:
			var piece := projected[i] - projected[i - 1]
			across += Vector2(piece.x, piece.z).length()
		out[i] = Vector2(across, -projected[i].y)
	return out


## Where a world position lies across the map: the Head's place across
## (head_across) plus how far ahead of the Head it lies along the compass
## heading (degrees, 0 along -Z, 90 along +X).
static func across(position: Vector3, head: Vector3, head_across: float, heading_degrees: float) -> float:
	var bearing := deg_to_rad(heading_degrees)
	var ahead := Vector3(sin(bearing), 0.0, -cos(bearing))
	return head_across + (position - head).dot(ahead)


## A patch of an Inferred Boundary seen side-on: its ends on the map, each
## (metres across, depth), the nearer first. Its corners are placed across
## as across() places them, and the patch runs between the nearest and the
## furthest, so a sloping patch is drawn sloping.
static func side_on(patch: BoundaryPatch, head: Vector3, head_across: float,
		heading_degrees: float) -> PackedVector2Array:
	var near := Vector2(INF, 0.0)
	var far := Vector2(-INF, 0.0)
	for corner in patch.corners():
		var x := across(corner, head, head_across, heading_degrees)
		if x < near.x:
			near = Vector2(x, -corner.y)
		if x > far.x:
			far = Vector2(x, -corner.y)
	return PackedVector2Array([near, far])


## The depth the map spans to show this much (metres, or the depth matching
## the width across it): a step of SPANS_M with room to spare.
static func span_for(needed: float) -> float:
	var wanted := maxf(needed, LEAST_SPAN_M) * HEADROOM
	for span in SPANS_M:
		if span >= wanted:
			return span
	var span: float = SPANS_M.back()
	while span < wanted:
		span *= 2.0
	return span


func _draw_map() -> void:
	var whole := Vector2(size)
	var area := Rect2(MARGIN_LEFT, MARGIN_TOP, whole.x - MARGIN_LEFT - MARGIN_RIGHT,
			whole.y - MARGIN_TOP - MARGIN_BOTTOM)
	_canvas.draw_rect(Rect2(Vector2.ZERO, whole), StationTheme.SCREEN_COLOUR)
	_canvas.draw_rect(Rect2(0.0, 0.0, whole.x, MARGIN_TOP), StationTheme.SURFACEWARD_COLOUR)

	var path := profile(sim.remembered_path())
	var head_across := path[path.size() - 1].x
	var patches := sim.inferred_boundaries()
	var sides: Array[PackedVector2Array] = []
	for patch in patches:
		sides.append(side_on(patch, sim.head_position(), head_across, sim.heading_degrees()))
	var target := sim.target_depth()
	var projected := ahead(sim.projected_path(), head_across)

	# Fit the whole dive: the path, where this turn takes it, the Boundaries
	# heard (some lie behind where it began), the target.
	var deepest := 0.0
	var leftmost := 0.0
	var widest := 0.0
	for p in path:
		deepest = maxf(deepest, p.y)
		widest = maxf(widest, p.x)
	for p in projected:
		deepest = maxf(deepest, p.y)
		widest = maxf(widest, p.x)
	for side in sides:
		deepest = maxf(deepest, maxf(side[0].y, side[1].y))
		leftmost = minf(leftmost, side[0].x)
		widest = maxf(widest, side[1].x)
	if not is_nan(target):
		deepest = maxf(deepest, target)
	var span := span_for(maxf(deepest, (widest - leftmost) * area.size.y / area.size.x))
	var scale := area.size.y / span
	var at := func(across_m: float, depth_m: float) -> Vector2:
		return area.position + Vector2(across_m - leftmost, depth_m) * scale

	_draw_ticks(area, span, scale)
	var font := ThemeDB.fallback_font
	_canvas.draw_line(Vector2(area.position.x, area.position.y), Vector2(area.end.x, area.position.y),
			StationTheme.LEGEND_COLOUR, 2.0)
	_canvas.draw_string(font, Vector2(area.end.x - 100.0, area.position.y - 6.0), "surface",
			HORIZONTAL_ALIGNMENT_RIGHT, 100.0, FONT_SIZE, StationTheme.LEGEND_COLOUR)

	if not is_nan(target):
		var y: float = at.call(0.0, target).y
		_dashes(Vector2(area.position.x, y), Vector2(area.end.x, y), StationTheme.SELECTED_COLOUR)
		_canvas.draw_string(font, Vector2(area.end.x - 200.0, y - 5.0), "target %d m" % roundi(target),
				HORIZONTAL_ALIGNMENT_RIGHT, 200.0, FONT_SIZE, StationTheme.SELECTED_COLOUR)

	_draw_density(patches, sides, at, scale)

	# Over the target: a Boundary heard at the target depth shows. As sure
	# as its patch; the map keeps what was heard, so it does not fade.
	for i in patches.size():
		var sureness := patches[i].confidence
		var colour := StationTheme.LEGEND_COLOUR.lerp(StationTheme.NOW_COLOUR, sureness)
		colour.a = lerpf(0.3, 1.0, sureness)
		var from: Vector2 = at.call(sides[i][0].x, sides[i][0].y)
		var to: Vector2 = at.call(sides[i][1].x, sides[i][1].y)
		_canvas.draw_line(from, Vector2(maxf(to.x, from.x + 2.0), to.y), colour, 2.0)

	var drawn := PackedVector2Array()
	for p in path:
		drawn.append(at.call(p.x, p.y))
	_draw_tunnel(sim.remembered_path(), drawn)

	var vessel: Vector2 = drawn[drawn.size() - 1]
	# Where this turn takes it: solid, beside the Course's dashes.
	var coming := PackedVector2Array()
	for p in projected:
		coming.append(at.call(p.x, p.y))
	if coming.size() > 1:
		_canvas.draw_polyline(coming, StationTheme.PROJECTED_PATH_COLOUR, 2.0)
	_dashes(vessel, _to_edge(vessel, _side_on(sim.course_direction()), area), StationTheme.SELECTED_COLOUR)
	var facing := _side_on(sim.heading())
	var side := Vector2(-facing.y, facing.x)
	_canvas.draw_colored_polygon(PackedVector2Array([vessel + facing * 7.0,
			vessel - facing * 4.0 + side * 4.0, vessel - facing * 4.0 - side * 4.0]), StationTheme.NOW_COLOUR)
	_draw_key(area)


## The rock either side of each patch, in the palette's colour for its
## density (#175): a band up and down from the patch seen side-on (`sides`,
## each its ends in metres across and depth), as deep as the rock reaches
## (DENSITY_REACH_M, or halfway to the next patch of its cell). `at` takes
## metres across and depth to the map's pixels; `scale` is pixels a metre.
func _draw_density(patches: Array[BoundaryPatch], sides: Array[PackedVector2Array], at: Callable,
		scale: float) -> void:
	for i in patches.size():
		var patch := patches[i]
		var from: Vector2 = at.call(sides[i][0].x, sides[i][0].y)
		var to: Vector2 = at.call(sides[i][1].x, sides[i][1].y)
		to.x = maxf(to.x, from.x + 2.0)
		for above: bool in [true, false]:
			var estimate := patch.density_on(above)
			if is_nan(estimate.x):
				continue
			var gap := patch.gap_above if above else patch.gap_below
			var reach := maxf((DENSITY_REACH_M if is_inf(gap) else gap * 0.5) * scale, DENSITY_LEAST_PX)
			var shift := Vector2(0.0, -reach if above else reach)
			var sounded := patch.sounded_above if above else patch.sounded_below
			var alpha := DENSITY_ALPHA * maxf(patch.confidence, DENSITY_LEAST_ALPHA) \
					* (1.0 if sounded else DENSITY_UNSOUNDED)
			_canvas.draw_colored_polygon(PackedVector2Array([from, to, to + shift, from + shift]),
					DensityPalette.colour(estimate.x, alpha, StationTheme.SCREEN_COLOUR))


## The density palette's key (DensityPalette.draw_strip()) at the top right
## of the map, just under the surface, on a backdrop, the chip of the rock
## beyond the Boundary ahead (density_ahead()) outlined: clear of the target
## depth's line and words, which lie deeper.
func _draw_key(area: Rect2) -> void:
	var wide := area.size.x * KEY_SHARE
	var key := Rect2(area.end.x - wide - 4.0, area.position.y + 6.0, wide, KEY_PX)
	_canvas.draw_rect(key.grow(3.0), StationTheme.faded(StationTheme.SCREEN_COLOUR, 0.8))
	DensityPalette.draw_strip(_canvas, key, KEY_FONT_SIZE, sim.density_ahead().x)


## The path behind as the tunnel it left (TunnelLook): glass, rough or
## sealed by path distance; the vessel's own length, ahead of the Tail, as a
## plain line. `raw` is the remembered path, `drawn` its points on the map.
func _draw_tunnel(raw: PackedVector2Array, drawn: PackedVector2Array) -> void:
	var pieces := _tunnel.pieces(sim)
	for i in range(1, raw.size()):
		var start := raw[i - 1].x
		var end := raw[i].x
		if end <= start:
			continue
		var cuts: Array[float] = [start, end]
		for piece in pieces:
			for edge: float in [piece.from, piece.to]:
				if edge > start and edge < end:
					cuts.append(edge)
		cuts.sort()
		for j in range(1, cuts.size()):
			var from := drawn[i - 1].lerp(drawn[i], (cuts[j - 1] - start) / (end - start))
			var to := drawn[i - 1].lerp(drawn[i], (cuts[j] - start) / (end - start))
			var wall := TunnelLook.wall_at(pieces, (cuts[j - 1] + cuts[j]) / 2.0)
			if wall == &"":
				_canvas.draw_line(from, to, StationTheme.NOW_COLOUR, 2.0)
			else:
				TunnelLook.draw(_canvas, from, to, wall, 2.0)


## A world direction as the map draws it, unit length: across by its run
## over the ground (always onward, as the track is unrolled), down by depth.
static func _side_on(direction: Vector3) -> Vector2:
	return Vector2(Vector2(direction.x, direction.z).length(), -direction.y).normalized()


func _draw_ticks(area: Rect2, span: float, scale: float) -> void:
	var step: float = TICKS_M.back()
	for t in TICKS_M:
		if span / t <= MOST_TICKS:
			step = t
			break
	var font := ThemeDB.fallback_font
	var depth := step
	while depth < span:
		var y := area.position.y + depth * scale
		_canvas.draw_line(Vector2(area.position.x - 4.0, y), Vector2(area.position.x, y), StationTheme.LEGEND_COLOUR, 1.0)
		_canvas.draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), StationTheme.faded(StationTheme.LEGEND_COLOUR, 0.2), 1.0)
		_canvas.draw_string(font, Vector2(0.0, y + FONT_SIZE * 0.35), "%d m" % roundi(depth),
				HORIZONTAL_ALIGNMENT_RIGHT, area.position.x - 6.0, FONT_SIZE, StationTheme.LEGEND_COLOUR)
		depth += step


## Where a ray from inside the area leaves it.
static func _to_edge(from: Vector2, way: Vector2, area: Rect2) -> Vector2:
	var reach := INF
	if way.x > 0.0:
		reach = minf(reach, (area.end.x - from.x) / way.x)
	elif way.x < 0.0:
		reach = minf(reach, (area.position.x - from.x) / way.x)
	if way.y > 0.0:
		reach = minf(reach, (area.end.y - from.y) / way.y)
	elif way.y < 0.0:
		reach = minf(reach, (area.position.y - from.y) / way.y)
	return from + way * maxf(reach, 0.0)


func _dashes(from: Vector2, to: Vector2, colour: Color) -> void:
	var length := from.distance_to(to)
	var along := 0.0
	while along < length:
		_canvas.draw_line(from.lerp(to, along / length), from.lerp(to, minf(along + DASH_PX, length) / length),
				colour, 1.5)
		along += 2.0 * DASH_PX
