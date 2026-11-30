## The ground above, as Navigation's plan draws it zoomed out (#233, the
## signed-off prototype's): each dune's crest as a contour, and surface
## control's camp, a square near where the dive began; zoomed in, neither,
## so they keep out of the way of the scan.
##
## Real basis: in a sand sea with one prevailing wind the dunes lie in
## transverse ridges across it, their crests sinuous and the big ones about
## a kilometre apart; here the wind blows from the north, so the crests run
## east and west. The surface is scenery: the simulation has no rule that
## reads it, so its shape is this class's, in the world frame of
## DiveSimulation.head_position() (metres from where the dive began, +Y up,
## north along -Z), at the surface's level (Y 0).
##
## Plain geometry, tested directly; ScanDisplay draws it.
class_name PlanSurface
extends RefCounted

## The plan shows the ground above from this many metres across (one of
## ScanDisplay.ZOOM_STEPS_M); nearer, it would only crowd the scan.
const SHOWN_FROM_M := 2000.0
## Metres from one dune's crest to the next, north to south.
const CREST_GAP_M := 900.0
## How far a crest wanders north and south of its line, metres, and the
## length over which it bends (metres east per radian of its swing).
const CREST_SWAY_M := 160.0
const CREST_BEND_M := 700.0
## Straight pieces in each crest across the plan.
const CREST_PIECES := 120
## Surface control's camp, from where the dive began: 470 m west and 610 m
## south of the entry, on the surface.
const CAMP := Vector3(-470.0, 0.0, 610.0)


## Whether the plan, `span_m` across, shows the ground above.
static func shown(span_m: float) -> bool:
	return span_m >= SHOWN_FROM_M - 0.001


## Each dune's crest the plan `span_m` across about the Head at `head`
## would show (none zoomed in, shown()), as places from the Head, west to
## east, reaching a span beyond the Head every way so the whole pane is
## covered whichever way it lies.
static func crests(head: Vector3, span_m: float) -> Array[PackedVector3Array]:
	var lines: Array[PackedVector3Array] = []
	if not shown(span_m):
		return lines
	var north := -head.z
	var first := floori((north - span_m - CREST_SWAY_M) / CREST_GAP_M)
	var last := ceili((north + span_m + CREST_SWAY_M) / CREST_GAP_M)
	for row in range(first, last + 1):
		var line := PackedVector3Array()
		for i in CREST_PIECES + 1:
			var east := head.x - span_m + 2.0 * span_m * i / CREST_PIECES
			line.append(Vector3(east, 0.0, -crest_north(row, east)) - head)
		lines.append(line)
	return lines


## How far north the crest of row `row` lies `east` metres east of where the
## dive began (row 0 the crest through the entry's line, north positive).
static func crest_north(row: int, east: float) -> float:
	return row * CREST_GAP_M + CREST_SWAY_M * sin(east / CREST_BEND_M + row)


## Where surface control's camp lies from the Head at `head`.
static func camp(head: Vector3) -> Vector3:
	return CAMP - head
