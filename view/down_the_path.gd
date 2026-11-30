## PROSPECT's zoomed Target (#197): a look down the projected path, as a
## directional driller's plot looks down a well's planned path to keep it
## clear of its neighbours. The bullseye is the path itself; the picked Target is drawn where it
## sits off the path at its nearest point along it (offset_of()), across to
## the path's right and up toward the surface, with rings for distance off at
## a scale that holds it; a Target dead ahead on the path sits in the
## bullseye, one behind the vessel says so. Small on its strip, large on the
## close-up. It reads only the simulation (projected_path(), heading(),
## vessel_right(), vessel_top()) and the Target it is handed; its colours are
## StationTheme's.
class_name DownThePath
extends Control

## The rings' distances off the path, metres, nearest first: the outermost
## shown is the first at least RING_ROOM times the Target's offset and size.
const RINGS_M: Array[float] = [5.0, 10.0, 25.0, 50.0, 100.0, 200.0, 400.0, 800.0, 1600.0, 3200.0]
const RING_ROOM := 1.2
## How far the path is run on past its end, as a share of the Target's
## distance: far enough to pass it.
const RUN_ON := 2.0

var sim: DiveSimulation
## The Target looked for (NavigationStation.target()), or null.
var target: TargetRegion
## Drawn large, with its rings' distances and words (the close-up).
var big := false


## Where `centre` sits off the path `path` (projected_path(): the Head's place
## first, joined by straight pieces), run on straight past its end: at the
## path's nearest point to it, {x (metres to the path's right there), y
## (metres up, toward the surface), off (metres off the path), along (metres
## along the path to that point), behind (true when the nearest point is
## the vessel itself and the Target lies behind it)}. `right` and `top` are
## the vessel's, for a path straight up or down, where the surface's up
## names no side.
static func offset_of(path: PackedVector3Array, centre: Vector3, heading: Vector3, right: Vector3,
		top: Vector3) -> Dictionary:
	var points := path.duplicate()
	if points.size() < 2:
		points = PackedVector3Array([points[0] if not points.is_empty() else Vector3.ZERO,
				(points[0] if not points.is_empty() else Vector3.ZERO) + heading])
	var last := (points[-1] - points[-2]).normalized()
	points.append(points[-1] + last * maxf(points[0].distance_to(centre) * RUN_ON, 1.0))
	var best := INF
	var at := Vector3.ZERO
	var forward := heading
	var along := 0.0
	var walked := 0.0
	for i in points.size() - 1:
		var piece := points[i + 1] - points[i]
		var length := piece.length()
		if length <= 0.0:
			continue
		var share := clampf((centre - points[i]).dot(piece) / (length * length), 0.0, 1.0)
		var near := points[i] + piece * share
		if near.distance_to(centre) < best - 1e-6:
			best = near.distance_to(centre)
			at = near
			forward = piece / length
			along = walked + length * share
		walked += length
	var across := forward.cross(Vector3.UP)
	var up := Vector3.ZERO
	if across.length() < 0.01:
		across = right
		up = top
	else:
		across = across.normalized()
		up = across.cross(forward).normalized()
	var off := centre - at
	var behind := along < 0.001 and (centre - points[0]).dot(forward) < 0.0
	return {x = off.dot(across), y = off.dot(up), off = Vector2(off.dot(across), off.dot(up)).length(),
			along = along, behind = behind}


## Where the Target sits off the path now (offset_of()), or {} with none.
func reading() -> Dictionary:
	if sim == null or target == null:
		return {}
	return offset_of(sim.projected_path(), target.centre, sim.heading(), sim.vessel_right(), sim.vessel_top())


## The outermost ring for a Target this far off and this big, metres.
static func outer_ring(off: float, half_size: float) -> float:
	for ring in RINGS_M:
		if ring >= maxf(off, half_size) * RING_ROOM:
			return ring
	return RINGS_M[-1]


func _draw() -> void:
	if sim == null:
		return
	var middle := size / 2.0
	var r := minf(size.x, size.y) / 2.0 - (16.0 if big else 3.0)
	draw_rect(Rect2(Vector2.ZERO, size), StationTheme.GLASS_COLOUR)
	var font := StationTheme.font()
	var seen := reading()
	var half := maxf(target.half_size.x, maxf(target.half_size.y, target.half_size.z)) if target else 0.0
	var outer := outer_ring(seen.get(&"off", 0.0), half)
	var scale := r / outer
	for ring in RINGS_M:
		if ring > outer or ring < outer / 10.0:
			continue
		draw_arc(middle, ring * scale, 0.0, TAU, 64,
				StationTheme.GRID_STRONG_COLOUR if ring == outer else StationTheme.GRID_COLOUR, 1.0, true)
		if big:
			draw_string(font, middle + Vector2(3.0, -ring * scale - 3.0), "%d m" % roundi(ring),
					HORIZONTAL_ALIGNMENT_LEFT, -1.0, StationTheme.PANEL_FONT_TAG, StationTheme.LEGEND_COLOUR)
	draw_line(middle - Vector2(r, 0.0), middle + Vector2(r, 0.0), StationTheme.GRID_COLOUR, 1.0)
	draw_line(middle - Vector2(0.0, r), middle + Vector2(0.0, r), StationTheme.GRID_COLOUR, 1.0)
	# The bullseye: dead ahead down the path.
	draw_arc(middle, 5.0 if big else 3.0, 0.0, TAU, 16, StationTheme.NOW_COLOUR, 1.5, true)
	if big:
		draw_string(font, Vector2(middle.x - 22.0, 12.0), "UP", HORIZONTAL_ALIGNMENT_LEFT, -1.0,
				StationTheme.PANEL_FONT_TAG, StationTheme.LEGEND_COLOUR)
		draw_string(font, Vector2(size.x - 12.0, middle.y - 4.0), "R", HORIZONTAL_ALIGNMENT_LEFT, -1.0,
				StationTheme.PANEL_FONT_TAG, StationTheme.LEGEND_COLOUR)
	if seen.is_empty():
		return
	if seen.behind:
		var words := "BEHIND: the path runs away from it" if big else "BEHIND"
		var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, StationTheme.PANEL_FONT_TINY).x
		draw_string(font, middle + Vector2(-wide / 2.0, 22.0 if big else 12.0), words, HORIZONTAL_ALIGNMENT_LEFT,
				-1.0, StationTheme.PANEL_FONT_TINY, StationTheme.CAUTION_COLOUR)
		return
	var on_path: bool = seen.off < half
	var colour := StationTheme.ENGAGED_COLOUR if on_path else StationTheme.SELECTED_COLOUR
	var at := middle + Vector2(seen.x, -seen.y) * scale
	draw_circle(at, maxf(half * scale, 3.0), StationTheme.faded(colour, 0.12))
	draw_arc(at, maxf(half * scale, 3.0), 0.0, TAU, 32, colour, 1.5, true)
	draw_circle(at, 4.0 if big else 2.5, colour)
	if big:
		draw_dashed_line(middle, at, StationTheme.faded(StationTheme.SELECTED_COLOUR, 0.4), 1.0, 3.0)
