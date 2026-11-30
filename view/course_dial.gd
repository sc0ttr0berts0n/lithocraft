## One of the Course's dials on Navigation's SCOPE close-up (#197), as a flight
## simulator's heading and altitude knobs set the autopilot's bug: HEADING, a
## compass rose; or PITCH, a half circle from straight up (climb, top) to
## straight down (dive, bottom), + diving as the simulation signs it. On it
## the live Course's bug in cyan, a pending one dashed in amber while the
## Drive's autopilot holds it for EXEC (#195), and where the Head points now
## as a white tick, so the goal and the heading close up as the Drive steers
## onto the Course (design 32); in its middle the figure dialled
## (dialled_heading() or dialled_pitch()), amber and marked PEND while it
## waits. Turned by the keys printed under it (NavigationDetail). It reads
## only the simulation and keeps no state; its colours are StationTheme's.
class_name CourseDial
extends Control

const HEADING := 0
const PITCH := 1
## The bug's width, the Head's tick's, and the rim's, pixels.
const _BUG_PX := 2.5
const _HEAD_PX := 2.0
const _RIM_PX := 1.5

var sim: DiveSimulation
## HEADING or PITCH.
var kind := HEADING


## The figure in its middle: the heading dialled "040", or the pitch "+45".
func figure() -> String:
	if kind == HEADING:
		return "%03d" % (roundi(sim.dialled_heading()) % 360)
	var whole := roundi(sim.dialled_pitch())
	return "%s%d" % ["+" if whole > 0 else "", whole]


## Whether the figure waits for EXEC.
func pending() -> bool:
	return sim.has_pending_course()


## Where a value lies on the dial, a unit from its middle: a heading round
## the rose clockwise from north up; a pitch round the half circle, 0 to the
## right, + (diving) downward.
static func direction(of_kind: int, degrees: float) -> Vector2:
	var angle := deg_to_rad(degrees)
	if of_kind == HEADING:
		return Vector2(sin(angle), -cos(angle))
	return Vector2(cos(angle), sin(angle))


func _middle() -> Vector2:
	if kind == HEADING:
		return size / 2.0
	return Vector2(size.x * 0.3, size.y / 2.0)


func _radius() -> float:
	if kind == HEADING:
		return minf(size.x, size.y) / 2.0 - 4.0
	return minf(size.x * 0.62, size.y / 2.0 - 6.0)


func _draw() -> void:
	if sim == null:
		return
	var middle := _middle()
	var r := _radius()
	var font := StationTheme.font()
	if kind == HEADING:
		draw_arc(middle, r, 0.0, TAU, 64, StationTheme.GRID_STRONG_COLOUR, _RIM_PX, true)
		for tick in range(0, 360, 10):
			var long := 10.0 if tick % 90 == 0 else (7.0 if tick % 30 == 0 else 4.0)
			var way := direction(HEADING, tick)
			draw_line(middle + way * (r - long), middle + way * r,
					StationTheme.LEGEND_COLOUR if tick % 30 == 0 else StationTheme.RULE_COLOUR, 1.0)
		for each: Array in [["N", 0.0], ["E", 90.0], ["S", 180.0], ["W", 270.0]]:
			var at := middle + direction(HEADING, each[1]) * (r - 17.0)
			_text(font, each[0], at, StationTheme.LEGEND_COLOUR, StationTheme.PANEL_FONT_TAG)
	else:
		draw_arc(middle, r, -PI / 2.0, PI / 2.0, 48, StationTheme.GRID_STRONG_COLOUR, _RIM_PX, true)
		for tick in range(-90, 91, 10):
			var long := 8.0 if tick % 30 == 0 else 4.0
			var way := direction(PITCH, tick)
			draw_line(middle + way * (r - long), middle + way * r, StationTheme.NOW_COLOUR if tick == 0
					else (StationTheme.LEGEND_COLOUR if tick % 30 == 0 else StationTheme.RULE_COLOUR), 1.0)
		_text(font, "CLIMB", Vector2(middle.x + 22.0, 8.0), StationTheme.LEGEND_COLOUR, StationTheme.PANEL_FONT_TAG)
		_text(font, "DIVE", Vector2(middle.x + 22.0, size.y - 6.0), StationTheme.LEGEND_COLOUR,
				StationTheme.PANEL_FONT_TAG)
	# Where the Head points now: a white tick across the rim.
	var head := direction(kind, sim.heading_degrees() if kind == HEADING else sim.pitch())
	draw_line(middle + head * (r - 12.0), middle + head * (r + 2.0), StationTheme.NOW_COLOUR, _HEAD_PX)
	_bug(middle, r, sim.course_heading() if kind == HEADING else sim.course_pitch(), StationTheme.SELECTED_COLOUR,
			false)
	var waits := pending()
	if waits:
		_bug(middle, r, sim.pending_course_heading() if kind == HEADING else sim.pending_course_pitch(),
				StationTheme.CAUTION_COLOUR, true)
	var colour := StationTheme.CAUTION_COLOUR if waits else StationTheme.SELECTED_COLOUR
	var size_px := StationTheme.PANEL_FONT_SIZE + 1
	var at := middle if kind == HEADING else middle - Vector2(18.0, 0.0)
	var backing := Rect2(at - Vector2(22.0, 9.0), Vector2(44.0, 30.0 if waits else 19.0))
	draw_rect(backing, StationTheme.faded(StationTheme.PANEL_COLOUR, 0.85))
	_text(font, figure(), at + Vector2(0.0, 5.0), colour, size_px)
	if waits:
		_text(font, "PEND", at + Vector2(0.0, 17.0), colour, StationTheme.PANEL_FONT_TAG)


## The bug for a value: a line from near the middle to the rim, an arrowhead
## at the rim (the heading) or a dot (the pitch); dashed while pending.
func _bug(middle: Vector2, r: float, degrees: float, colour: Color, dashed: bool) -> void:
	var way := direction(kind, degrees)
	var from := middle + way * (10.0 if kind == HEADING else 0.0)
	var to := middle + way * (r - 2.0)
	if dashed:
		draw_dashed_line(from, to, colour, _BUG_PX, 4.0)
	else:
		draw_line(from, to, colour, _BUG_PX, true)
	if kind == HEADING:
		var side := Vector2(-way.y, way.x)
		draw_colored_polygon(PackedVector2Array([middle + way * r, middle + way * (r - 9.0) + side * 3.5,
				middle + way * (r - 9.0) - side * 3.5]), colour)
	else:
		draw_circle(to, 3.0, colour)


## Writes `text` centred on `at`'s x with its baseline at `at`'s y.
func _text(font: Font, text: String, at: Vector2, colour: Color, font_size: int) -> void:
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	draw_string(font, at - Vector2(wide / 2.0, 0.0) + Vector2(0.0, font_size * 0.35), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, colour)
