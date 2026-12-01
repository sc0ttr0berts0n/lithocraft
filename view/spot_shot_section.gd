## The Reactor's spot shot in section (#221), on the right panel under
## STANDBY's fan (ReactorDetail), as the prototype draws it: side-on, the Head,
## the projected path dashed, the Inferred Boundary the path crosses next with
## its plus-or-minus as a faint band, the shot's cone at the width it would go
## out at aimed at the crossing (ringed), and Navigation's Beam, its own,
## dashed and left alone.
##
## The section is upright: across, the level way toward the crossing
## (DiveSimulation.spot_shot_onward()); up, up. It is fitted round the Head and
## the stretch of path where the crossing may lie, at one scale both ways, so
## angles are drawn true. Every place, the aim and the width are the
## simulation's (spot_shot_axis(), spot_shot_half_angle(),
## spot_shot_crossing(), spot_shot_section()); it keeps only what it fetched,
## the Boundary's section fetched afresh only when stale (_stale()).
class_name SpotShotSection
extends Control

## Grid divisions across and down (the prototype's).
const _GRID := Vector2i(10, 4)
## Metres of room round what is fitted, as a share of its span, and the least
## span fitted, metres, so a crossing close by is not drawn huge.
const _ROOM := 0.18
const _LEAST_SPAN_M := 40.0
## Places the Boundary is drawn through across the section.
const SECTION_PLACES := 48
## The section is fetched again (it walks every patch, a few milliseconds)
## only when it would look otherwise (wave 8's cost budget): the scan changed,
## the crossing moved this many metres, the stretch shown ran past what was
## fetched (fetched this share of its span wider each side), or this many
## dive-seconds passed, so the doubt's band keeps up with the Head.
const _REFETCH_M := 0.5
const _REFETCH_ROOM := 0.15
const _REFETCH_S := 1.0
## The shot's cone is drawn this much past the crossing (the prototype's).
const _CONE_PAST := 1.08
## Pixels: the Head's dot, the crossing's ring, dashes and gaps.
const _HEAD_PX := 4.0
const _RING_PX := 6.0
const _DASH := Vector2(5.0, 4.0)
const _BEAM_DASH := Vector2(3.0, 4.0)

var sim: DiveSimulation

## What the last refresh fetched: the section's frame (the Head's place, the
## level way across), its scale (pixels a metre) and the place on the panel
## the Head is drawn at; and the Boundary in section.
var _origin := Vector3.ZERO
var _onward := Vector3.RIGHT
var _scale := 1.0
var _head_px := Vector2.ZERO
var _section := LookAhead.Section.new()
## What _section was fetched for: {revision, crossing, behind, beyond, time},
## behind and beyond metres along _onward from the crossing; empty for none.
var _fetched := {}


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## A place in the world frame where it is drawn, in this Control's pixels.
func place_px(world: Vector3) -> Vector2:
	var offset := world - _origin
	return _head_px + Vector2(offset.dot(_onward), -offset.y) * _scale


## A way in the world frame (a unit vector) as it is drawn: the unit vector
## on the panel, ZERO for a way nearly square to the section.
func way_px(world: Vector3) -> Vector2:
	var flat := Vector2(world.dot(_onward), -world.y)
	return flat.normalized() if flat.length() > 0.2 else Vector2.ZERO


## The shot's cone as drawn: [the Head, one edge's end, the other's], in
## pixels; empty when its axis lies square to the section.
func shot_cone() -> PackedVector2Array:
	var axis := way_px(sim.spot_shot_axis())
	if axis == Vector2.ZERO:
		return PackedVector2Array()
	var half := deg_to_rad(sim.spot_shot_half_angle())
	var reach := _cone_length()
	return PackedVector2Array([_head_px, _head_px + axis.rotated(-half) * reach,
			_head_px + axis.rotated(half) * reach])


## Where the crossing is drawn, or Vector2(NAN, NAN) with none.
func crossing_px() -> Vector2:
	var crossing := sim.spot_shot_crossing()
	return Vector2(NAN, NAN) if is_nan(crossing.x) else place_px(crossing)


## The Inferred Boundary as drawn, left to right; empty with no crossing.
func boundary_px() -> PackedVector2Array:
	var drawn := PackedVector2Array()
	for place in _section.places:
		drawn.append(place_px(place))
	return drawn


## Fetches what it draws from the simulation and redraws: as the panel
## refreshes. Nothing before its first layout: with no area there is no
## scale to fit, and a section fetched then would be of nowhere (NAN).
func refresh() -> void:
	if sim == null or size.x <= 0.0 or size.y <= 0.0:
		return
	_fit()
	var crossing := sim.spot_shot_crossing()
	if is_nan(crossing.x):
		_section = LookAhead.Section.new()
		_fetched = {}
	else:
		var across := (crossing - _origin).dot(_onward)
		var behind := across + _head_px.x / _scale
		var beyond := (size.x - _head_px.x) / _scale - across
		if _stale(crossing, behind, beyond):
			var room := (behind + beyond) * _REFETCH_ROOM
			_section = sim.spot_shot_section(behind + room, beyond + room, SECTION_PLACES)
			_fetched = {revision = sim.scan_revision(), crossing = crossing, behind = behind + room,
					beyond = beyond + room, time = sim.dive_time()}
	queue_redraw()


## Whether the section fetched last no longer serves: see _REFETCH_M.
func _stale(crossing: Vector3, behind: float, beyond: float) -> bool:
	return _fetched.is_empty() or _fetched.revision != sim.scan_revision() \
			or crossing.distance_to(_fetched.crossing) > _REFETCH_M \
			or behind > _fetched.behind or beyond > _fetched.beyond \
			or sim.dive_time() - _fetched.time >= _REFETCH_S


# --- Inside -------------------------------------------------------------------

## Fits the Head, the crossing and the stretch of path where it may lie in
## the section at one scale, with room round them.
func _fit() -> void:
	_origin = sim.head_position()
	_onward = sim.spot_shot_onward()
	var fitted: Array[Vector2] = [Vector2.ZERO]
	var crossing := sim.spot_shot_crossing()
	var path := sim.projected_path()
	if is_nan(crossing.x):
		fitted.append(_flat(_origin + sim.heading() * _LEAST_SPAN_M))
	else:
		fitted.append(_flat(crossing))
		var along := _along(path, crossing)
		var doubt := sim.spot_shot_crossing_doubt()
		for metres in [along - doubt, along + doubt]:
			fitted.append(_flat(LookAhead.place_along(path, metres)))
	var low := fitted[0]
	var high := fitted[0]
	for place in fitted:
		low = low.min(place)
		high = high.max(place)
	var span := (high - low).max(Vector2.ONE * _LEAST_SPAN_M * 0.25)
	span = span.max(Vector2(_LEAST_SPAN_M, _LEAST_SPAN_M * size.y / maxf(size.x, 1.0)))
	var room := span * (1.0 + 2.0 * _ROOM)
	_scale = minf(size.x / room.x, size.y / room.y)
	var middle := (low + high) / 2.0
	# Flat places have y up; on the panel y runs down.
	_head_px = size / 2.0 - Vector2(middle.x, -middle.y) * _scale


## A place in the world as (across, up) metres from the Head in the section.
func _flat(world: Vector3) -> Vector2:
	var offset := world - _origin
	return Vector2(offset.dot(_onward), offset.y)


## Metres along the path to its nearest point to `place`.
static func _along(path: PackedVector3Array, place: Vector3) -> float:
	var along := 0.0
	var best := INF
	var best_along := 0.0
	for i in range(1, path.size()):
		var near := Geometry3D.get_closest_point_to_segment(place, path[i - 1], path[i])
		var gap := near.distance_to(place)
		if gap < best:
			best = gap
			best_along = along + path[i - 1].distance_to(near)
		along += path[i - 1].distance_to(path[i])
	return best_along


## How long the shot's cone is drawn, pixels: a little past the crossing, or
## across the section with none.
func _cone_length() -> float:
	var crossing := sim.spot_shot_crossing()
	if is_nan(crossing.x):
		return size.length()
	return _origin.distance_to(crossing) * _scale * _CONE_PAST


func _draw() -> void:
	if sim == null:
		return
	var box := Rect2(Vector2.ZERO, size)
	draw_rect(box, StationTheme.GLASS_COLOUR)
	for i in range(1, _GRID.x):
		var x := roundf(size.x * i / _GRID.x) + 0.5
		draw_line(Vector2(x, 0.0), Vector2(x, size.y), StationTheme.GRID_COLOUR, 1.0)
	for i in range(1, _GRID.y):
		var y := roundf(size.y * i / _GRID.y) + 0.5
		draw_line(Vector2(0.0, y), Vector2(size.x, y), StationTheme.GRID_COLOUR, 1.0)
	_draw_boundary()
	_draw_beam()
	_draw_path()
	_draw_shot()
	draw_circle(_head_px, _HEAD_PX, StationTheme.NOW_COLOUR)
	var legend := StationTheme.LEGEND_COLOUR
	PlasmaDisplay.draw_caption(self, _head_px + (Vector2(-4.0, -9.0) if _head_px.y > 16.0 else Vector2(9.0, 8.0)), "HEAD", legend)
	PlasmaDisplay.draw_caption(self, Vector2(size.x - 6.0, 13.0), "- - NAVIGATION'S BEAM, ITS OWN", legend, true)
	if is_nan(sim.spot_shot_crossing().x):
		PlasmaDisplay.draw_caption(self, Vector2(size.x - 6.0, size.y - 6.0),
				"NO BOUNDARY ON THE PATH · DEAD AHEAD", legend, true)
	draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.GLASS_COLOUR, 0.0),
			StationTheme.GRID_STRONG_COLOUR, 1, 3), box)


## The Boundary: the rock beyond it faintly filled, its plus-or-minus a faint
## band, and its line; named at the right.
func _draw_boundary() -> void:
	var line := boundary_px()
	if line.size() < 2:
		return
	var beyond := StationTheme.faded(StationTheme.NOW_COLOUR, 0.04)
	var doubt := StationTheme.faded(StationTheme.NOW_COLOUR, 0.07)
	var bottom := size.y + 1.0
	for i in range(1, line.size()):
		var a := line[i - 1]
		var b := line[i]
		# Each piece a trapezoid with upright sides, so none can fold.
		_trapezoid(a.x, b.x, Vector2(a.y, bottom), Vector2(b.y, bottom), beyond)
		var da := _section.doubts[i - 1] * _scale
		var db := _section.doubts[i] * _scale
		_trapezoid(a.x, b.x, Vector2(a.y - da, a.y + da), Vector2(b.y - db, b.y + db), doubt)
	draw_polyline(line, StationTheme.faded(StationTheme.NOW_COLOUR, 0.55), 1.2, true)
	var end := line[line.size() - 1]
	PlasmaDisplay.draw_caption(self, Vector2(size.x - 6.0, clampf(end.y + 14.0, 24.0, size.y - 4.0)),
			"NEXT BOUNDARY", StationTheme.LEGEND_COLOUR, true)


## A trapezoid between two uprights at `left` and `right`, each spanning
## (top, bottom) on the panel, held to a little past the panel, a top below
## its bottom held to it; nothing when it has no area.
func _trapezoid(left: float, right: float, at_left: Vector2, at_right: Vector2, colour: Color) -> void:
	var low := -size.y
	var high := size.y * 2.0
	at_left = at_left.clamp(Vector2.ONE * low, Vector2.ONE * high)
	at_right = at_right.clamp(Vector2.ONE * low, Vector2.ONE * high)
	at_left.x = minf(at_left.x, at_left.y)
	at_right.x = minf(at_right.x, at_right.y)
	if right - left < 0.01 or (at_left.y - at_left.x < 0.01 and at_right.y - at_right.x < 0.01):
		return
	# Two triangles, so no triangulation can fail on a sliver.
	draw_primitive(PackedVector2Array([Vector2(left, at_left.x), Vector2(right, at_right.x),
			Vector2(right, at_right.y), Vector2(left, at_left.y)]), PackedColorArray([colour]), PackedVector2Array())


## Navigation's Beam, its own: its cone's two edges, faint and dashed, as far
## as it reaches.
func _draw_beam() -> void:
	var axis := way_px(sim.beam_axis())
	if axis == Vector2.ZERO:
		return
	var half := deg_to_rad(sim.beam_half_angle())
	var reach := minf(sim.beam_reach() * _scale, size.length())
	var faint := StationTheme.faded(StationTheme.LEGEND_COLOUR, 0.8)
	for edge in [-half, half]:
		_dashed(PackedVector2Array([_head_px, _head_px + axis.rotated(edge) * reach]), faint, 1.0, _BEAM_DASH)


## The projected path, dashed, and the stretch of it where the crossing may
## lie, brighter.
func _draw_path() -> void:
	var path := sim.projected_path()
	var drawn := PackedVector2Array()
	for place in path:
		drawn.append(place_px(place))
	if drawn.size() == 1:
		drawn.append(place_px(_origin + sim.heading() * size.length() / _scale))
	_dashed(drawn, StationTheme.NOW_COLOUR, 1.5, _DASH)
	var crossing := sim.spot_shot_crossing()
	if is_nan(crossing.x) or path.size() < 2:
		return
	var along := _along(path, crossing)
	var doubt := sim.spot_shot_crossing_doubt()
	var stretch := PackedVector2Array()
	for i in 13:
		stretch.append(place_px(LookAhead.place_along(path, along - doubt + 2.0 * doubt * i / 12.0)))
	draw_polyline(stretch, StationTheme.faded(StationTheme.SELECTED_COLOUR, 0.45), 4.0, true)


## The shot: its cone faint, its axis to the crossing, the crossing ringed and
## named.
func _draw_shot() -> void:
	var cone := shot_cone()
	if cone.is_empty():
		return
	var cyan := StationTheme.SELECTED_COLOUR
	draw_colored_polygon(cone, StationTheme.faded(cyan, 0.12))
	var at := crossing_px()
	if is_nan(at.x):
		draw_line(_head_px, (cone[1] + cone[2]) / 2.0, cyan, 1.2, true)
		return
	draw_line(_head_px, at, cyan, 1.2, true)
	draw_arc(at, _RING_PX, 0.0, TAU, 24, cyan, 2.0, true)
	PlasmaDisplay.draw_caption(self, at + Vector2(9.0, -6.0), "CROSSING", cyan)


## A polyline drawn dashed, the dashes running on round its corners.
func _dashed(points: PackedVector2Array, colour: Color, width: float, dash: Vector2) -> void:
	var into := 0.0
	for i in range(1, points.size()):
		var from := points[i - 1]
		var piece := points[i] - from
		var length := piece.length()
		var at := 0.0
		while at < length:
			var period := fmod(into, dash.x + dash.y)
			if period < dash.x:
				var run := minf(dash.x - period, length - at)
				draw_line(from + piece * (at / length), from + piece * ((at + run) / length), colour, width, true)
				at += run
				into += run
			else:
				var gap := minf(dash.x + dash.y - period, length - at)
				at += gap
				into += gap
