## The Beam's cone in section on Navigation's BEAM close-up (#226), beside
## its aim (BeamAim), as the prototype shows it: side-on, the Head, the cone
## at its width about where it is aimed, out to its reach with an arc there,
## the vessel's heading faint, the projected path dashed, and the crossing
## (where the path meets the next Inferred Boundary, the spot shot's aim)
## ringed, with whether the cone covers it.
##
## The section is upright, as the spot shot's and the SCOPE's are: across,
## the level way the Beam points (or, aimed straight up or down, the level
## way toward the crossing, DiveSimulation.spot_shot_onward()); up, up. One
## scale both ways, fitted to the reach, so angles are drawn true. It reads
## only the simulation and keeps no state; its colours are StationTheme's.
class_name BeamCone
extends Control

## Grid divisions across and down (the spot shot's).
const _GRID := Vector2i(8, 6)
## Room round the reach, as a share of it.
const _ROOM := 0.12
## Pixels: the Head's dot, the crossing's ring, the path's dashes.
const _HEAD_PX := 4.0
const _RING_PX := 6.0
const _DASH_PX := 5.0
## The least level share of the Beam's axis that names the section's way.
const _LEVEL_LEAST := 0.2

var sim: DiveSimulation


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The section's level way across, unit length.
func onward() -> Vector3:
	var axis := sim.beam_axis()
	var level := Vector3(axis.x, 0.0, axis.z)
	if level.length() >= _LEVEL_LEAST:
		return level.normalized()
	return sim.spot_shot_onward()


## Pixels a metre: the reach and its room fit the panel's narrower side.
func scale_px() -> float:
	var reach := maxf(sim.beam_reach(), 1.0) * (1.0 + 2.0 * _ROOM)
	return minf(size.x, size.y) / reach


## Where the Head is drawn: back from the middle against the Beam's axis as
## drawn by half the reach, so the cone, which never points behind, sits in
## the middle; the middle itself when the axis lies square to the section.
func head_px() -> Vector2:
	return size / 2.0 - _axis_px() * sim.beam_reach() * scale_px() * 0.5


## The Beam's axis as drawn, unit length; ZERO square to the section.
func _axis_px() -> Vector2:
	var axis := sim.beam_axis()
	var flat := Vector2(axis.dot(onward()), -axis.y)
	return flat.normalized() if flat.length() >= _LEVEL_LEAST else Vector2.ZERO


## A place in the world frame where it is drawn, in this Control's pixels.
func place_px(world: Vector3) -> Vector2:
	var offset := world - sim.head_position()
	return head_px() + Vector2(offset.dot(onward()), -offset.y) * scale_px()


## The cone as drawn: [the Head, one edge's end, the other's], its edges as
## long as the reach; empty when its axis lies square to the section.
func cone() -> PackedVector2Array:
	var way := _axis_px()
	if way == Vector2.ZERO:
		return PackedVector2Array()
	var half := deg_to_rad(sim.beam_half_angle())
	var reach := sim.beam_reach() * scale_px()
	return PackedVector2Array([head_px(), head_px() + way.rotated(-half) * reach,
			head_px() + way.rotated(half) * reach])


## Whether the cone reaches the crossing: within its half-angle of the
## Beam's axis and its reach. False with no crossing.
func covers_crossing() -> bool:
	var crossing := sim.spot_shot_crossing()
	if is_nan(crossing.x):
		return false
	var off := crossing - sim.head_position()
	return off.length() <= sim.beam_reach() \
			and rad_to_deg(off.angle_to(sim.beam_axis())) <= sim.beam_half_angle()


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
	var head := head_px()
	var reach := sim.beam_reach() * scale_px()
	# The vessel's heading, faint, as far as the reach.
	var heading := place_px(sim.head_position() + sim.heading() * sim.beam_reach())
	draw_line(head, heading, StationTheme.RULE_COLOUR, 1.0)
	var path := PackedVector2Array()
	for place in sim.projected_path():
		path.append(place_px(place))
	if path.size() >= 2:
		for i in range(1, path.size()):
			draw_dashed_line(path[i - 1], path[i], StationTheme.faded(StationTheme.NOW_COLOUR, 0.55), 1.2,
					_DASH_PX)
	var drawn := cone()
	var cyan := StationTheme.SELECTED_COLOUR
	if drawn.size() == 3:
		var way := ((drawn[1] + drawn[2]) * 0.5 - head).normalized()
		var half := deg_to_rad(sim.beam_half_angle())
		var fan := PackedVector2Array([head])
		for i in 17:
			fan.append(head + way.rotated(lerpf(-half, half, i / 16.0)) * reach)
		draw_colored_polygon(fan, StationTheme.faded(cyan, 0.16))
		draw_line(head, drawn[1], cyan, 1.5, true)
		draw_line(head, drawn[2], cyan, 1.5, true)
		draw_arc(head, reach, way.angle() - half, way.angle() + half, 24, cyan, 1.5, true)
	else:
		# Aimed square to the section: its footprint, a ring about the Head.
		draw_arc(head, reach * sin(deg_to_rad(sim.beam_half_angle())), 0.0, TAU, 32, cyan, 1.5, true)
	var crossing := sim.spot_shot_crossing()
	var font := StationTheme.font()
	var legend := StationTheme.LEGEND_COLOUR
	var tag := StationTheme.PANEL_FONT_TAG
	if not is_nan(crossing.x):
		var at := place_px(crossing)
		var covered := covers_crossing()
		var colour := StationTheme.ENGAGED_COLOUR if covered else StationTheme.CAUTION_COLOUR
		draw_arc(at, _RING_PX, 0.0, TAU, 24, colour, 2.0, true)
		draw_string(font, Vector2(6.0, size.y - 6.0), "COVERS THE CROSSING" if covered else "MISSES THE CROSSING",
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, tag, colour)
	else:
		draw_string(font, Vector2(6.0, size.y - 6.0), "NO BOUNDARY ON THE PATH", HORIZONTAL_ALIGNMENT_LEFT, -1.0,
				tag, legend)
	draw_circle(head, _HEAD_PX, StationTheme.NOW_COLOUR)
	draw_string(font, Vector2(6.0, 12.0), "CONE IN SECTION", HORIZONTAL_ALIGNMENT_LEFT, -1.0, tag, legend)
	var words := "reach %d m" % roundi(sim.beam_reach())
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tag).x
	draw_string(font, Vector2(size.x - wide - 6.0, 12.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tag, cyan)
	draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.GLASS_COLOUR, 0.0),
			StationTheme.GRID_STRONG_COLOUR, 1, 3), box)
