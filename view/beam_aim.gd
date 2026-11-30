## The Beam's aim on Navigation's BEAM close-up (#197), looking ahead along
## the vessel's axis: rings at 30, 60 and 90 degrees off it, its cross the
## vessel's right and top, and the Beam's cone as its footprint, a cyan
## circle as wide as the cone about where it is aimed (beam_aim(), across to
## the right, up toward the vessel's top). It reads only the simulation and
## keeps no state; its colours are StationTheme's.
class_name BeamAim
extends Control

var sim: DiveSimulation


## Where an aim (degrees across to the right, up toward the top) lies on a
## disc of radius `r` about `middle`: 90 degrees off at its rim.
static func place(aim: Vector2, middle: Vector2, r: float) -> Vector2:
	return middle + Vector2(aim.x, -aim.y) / 90.0 * r


func _draw() -> void:
	if sim == null:
		return
	var middle := size / 2.0
	var r := minf(size.x, size.y) / 2.0 - 8.0
	draw_rect(Rect2(Vector2.ZERO, size), StationTheme.GLASS_COLOUR)
	for ring in 3:
		draw_arc(middle, r * (ring + 1) / 3.0, 0.0, TAU, 48, StationTheme.GRID_COLOUR, 1.0, true)
	draw_line(middle - Vector2(r, 0.0), middle + Vector2(r, 0.0), StationTheme.GRID_COLOUR, 1.0)
	draw_line(middle - Vector2(0.0, r), middle + Vector2(0.0, r), StationTheme.GRID_COLOUR, 1.0)
	var at := place(sim.beam_aim(), middle, r)
	var cone := sim.beam_half_angle() / 90.0 * r
	draw_circle(at, cone, StationTheme.faded(StationTheme.SELECTED_COLOUR, 0.18))
	draw_arc(at, cone, 0.0, TAU, 48, StationTheme.SELECTED_COLOUR, 1.5, true)
	draw_circle(middle, 2.0, StationTheme.NOW_COLOUR)
	var font := StationTheme.font()
	draw_string(font, Vector2(6.0, size.y - 4.0), "AIM FROM DEAD AHEAD", HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			StationTheme.PANEL_FONT_TAG, StationTheme.LEGEND_COLOUR)
	draw_string(font, Vector2(middle.x + 4.0, middle.y - r + 10.0), "TOP", HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			StationTheme.PANEL_FONT_TAG, StationTheme.LEGEND_COLOUR)
	draw_string(font, Vector2(middle.x + r - 10.0, middle.y - 4.0), "R", HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			StationTheme.PANEL_FONT_TAG, StationTheme.LEGEND_COLOUR)
