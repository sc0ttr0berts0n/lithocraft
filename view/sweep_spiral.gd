## The Sweep on Navigation's PROSPECT (#197): its spiral seen looking along
## the axis it winds about, rings at 30, 60 and 90 degrees off it, the
## Beam's edge it starts from dashed, and the spiral wound so far in cyan,
## its leading point green while it runs (sweep_progress(), from
## sweep_from_angle() out to square across, Sweep.turns() turns). Before a
## Sweep it shows where the next starts. Small on its strip, large on the
## close-up. It reads only the simulation and keeps no state; its colours are
## StationTheme's.
class_name SweepSpiral
extends Control

## Pieces the spiral is drawn in, a whole Sweep.
const PIECES := 600

var sim: DiveSimulation


## Where the spiral is at share `along` of a Sweep from `from_deg` off its
## axis, on a disc of radius `r` about `middle`: its angle off the axis out
## from the middle, its turn round it.
static func place(along: float, from_deg: float, middle: Vector2, r: float) -> Vector2:
	var off := lerpf(from_deg, 90.0, along)
	var turn := TAU * Sweep.turns() * along
	return middle + Vector2(cos(turn), sin(turn)) * r * off / 90.0


func _draw() -> void:
	if sim == null:
		return
	var middle := size / 2.0
	var r := minf(size.x, size.y) / 2.0 - 4.0
	for off: float in [30.0, 60.0, 90.0]:
		draw_arc(middle, r * off / 90.0, 0.0, TAU, 48, StationTheme.GRID_COLOUR, 1.0, true)
	var running := sim.sweep_running()
	var from := sim.sweep_from_angle() if running else sim.beam_half_angle()
	draw_arc(middle, r * from / 90.0, 0.0, TAU, 32, StationTheme.LEGEND_COLOUR, 1.0, true)
	if not running:
		return
	var reached := sim.sweep_progress()
	var spiral := PackedVector2Array()
	for i in ceili(PIECES * reached) + 1:
		spiral.append(place(minf(float(i) / PIECES, reached), from, middle, r))
	if spiral.size() > 1:
		draw_polyline(spiral, StationTheme.faded(StationTheme.SELECTED_COLOUR, 0.7), 1.2, true)
	draw_circle(place(reached, from, middle, r), 3.0, StationTheme.ENGAGED_COLOUR)
