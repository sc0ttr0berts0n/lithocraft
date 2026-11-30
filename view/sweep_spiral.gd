## The Sweep on Navigation's PROSPECT (#197, #242): its spiral seen looking
## along the axis it winds about, rings at 30, 60 and 90 degrees off it, the
## Beam's edge it starts from, and each ray sent so far a cyan point where it
## went, the latest green while it runs (sweep_progress() of Sweep.rays(),
## placed by Sweep.spiral_at()). The disc is drawn equal-area (share_out()),
## so the Sweep's even spread over the sphere reads as even on the panel, and
## its golden-angle points as the sunflower's spirals. Before a Sweep it shows
## where the next starts. Small on its strip, large on the close-up. It reads
## only the simulation and keeps no state; its colours are StationTheme's.
class_name SweepSpiral
extends Control

var sim: DiveSimulation


## How far out from the middle to the rim a way `off_deg` off the axis is
## drawn, 0 to 1 at square across: an equal-area (Lambert) projection, so
## equal solid angles cover equal areas of the disc.
static func share_out(off_deg: float) -> float:
	return sin(deg_to_rad(off_deg) / 2.0) / sin(PI / 4.0)


## Where ray `index` of a Sweep begun `from_deg` off its axis is drawn, on a
## disc of radius `r` about `middle`: its angle off the axis out from the
## middle, its turn round it.
static func place(index: int, from_deg: float, middle: Vector2, r: float) -> Vector2:
	var at := Sweep.spiral_at(index, from_deg)
	return middle + Vector2(cos(at.y), sin(at.y)) * r * share_out(at.x)


func _draw() -> void:
	if sim == null:
		return
	var middle := size / 2.0
	var r := minf(size.x, size.y) / 2.0 - 4.0
	for off: float in [30.0, 60.0, 90.0]:
		draw_arc(middle, r * share_out(off), 0.0, TAU, 48, StationTheme.GRID_COLOUR, 1.0, true)
	var running := sim.sweep_running()
	var from := sim.sweep_from_angle() if running else sim.beam_half_angle()
	draw_arc(middle, r * share_out(from), 0.0, TAU, 32, StationTheme.LEGEND_COLOUR, 1.0, true)
	if not running:
		return
	var sent := mini(floori(Sweep.rays() * sim.sweep_progress()), Sweep.rays())
	if sent == 0:
		return
	var dot := clampf(r / 120.0, 0.5, 1.5)
	var colour := StationTheme.faded(StationTheme.SELECTED_COLOUR, 0.7)
	for index in sent - 1:
		var at := place(index, from, middle, r)
		draw_rect(Rect2(at - Vector2(dot, dot), Vector2(dot, dot) * 2.0), colour)
	draw_circle(place(sent - 1, from, middle, r), 3.0, StationTheme.ENGAGED_COLOUR)
