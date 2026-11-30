## A reading's recent past, as a Station's close-up plots it (#223, the
## prototype's history charts): the hull's temperature on Thermal's HULL
## close-up, the speed and the depth on the Drive's.
##
## View state with a short fixed length: one sample every SAMPLE_S of dive
## time, the newest LENGTH kept (two minutes, as the prototype keeps), in a
## ring that never grows. Sampled on dive time, not the frame's, so a
## screenshot staged to a dive time shows what play shows then. A dive that
## starts again (its time going back) starts the history again.
##
## draw() plots it on a Station's panel, oldest at the left, on the pair's
## glass and grid; its colours are StationTheme's.
class_name ReadingHistory
extends RefCounted

## Dive seconds between samples, and how many are kept.
const SAMPLE_S := 0.5
const LENGTH := 240
## The plot's grid: this many columns and rows, as the prototype's.
const GRID_COLUMNS := 10
const GRID_ROWS := 4
## The plot keeps this far in from its top and foot, in its own pixels.
const INSET_PX := 6.0

var _ring := PackedFloat32Array()
## Where the next sample goes in the ring, and how many it holds.
var _next := 0
var _count := 0
## The dive time of the last sample; -INF before the first.
var _sampled_at := -INF


func _init() -> void:
	_ring.resize(LENGTH)


## Takes the reading at this dive time, if SAMPLE_S has passed since the last
## sample (the first is taken at once).
func note(dive_time: float, value: float) -> void:
	if dive_time < _sampled_at:
		clear()
	if dive_time < _sampled_at + SAMPLE_S:
		return
	_ring[_next] = value
	_next = (_next + 1) % LENGTH
	_count = mini(_count + 1, LENGTH)
	_sampled_at = dive_time


func clear() -> void:
	_next = 0
	_count = 0
	_sampled_at = -INF


func size() -> int:
	return _count


## The samples kept, oldest first.
func values() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(_count)
	var first := (_next - _count + LENGTH) % LENGTH
	for i in _count:
		out[i] = _ring[(first + i) % LENGTH]
	return out


## The least and most sample kept, as a Vector2 (x least); zero when empty.
func span() -> Vector2:
	if _count == 0:
		return Vector2.ZERO
	var kept := values()
	var least := kept[0]
	var most := kept[0]
	for value in kept:
		least = minf(least, value)
		most = maxf(most, value)
	return Vector2(least, most)


## Where the i-th sample kept (oldest first) lies in `box`, its value placed
## between `from` (at the foot) and `to` (at the top); `to` below `from`
## turns the plot over (deeper lower).
func place(i: int, value: float, box: Rect2, from: float, to: float) -> Vector2:
	var x := box.position.x + box.size.x * (float(i) / float(maxi(_count - 1, 1)))
	var up := clampf(inverse_lerp(from, to, value), 0.0, 1.0) if not is_equal_approx(from, to) else 0.5
	return Vector2(x, box.end.y - INSET_PX - up * (box.size.y - 2.0 * INSET_PX))


## Plots the history on `canvas` in `box`: the glass, the grid, then the line
## in `colour`, its values from `from` at the foot to `to` at the top.
func draw(canvas: CanvasItem, box: Rect2, from: float, to: float, colour: Color) -> void:
	canvas.draw_style_box(StationTheme.panel_box(StationTheme.GLASS_COLOUR, StationTheme.GRID_STRONG_COLOUR, 1, 3),
			box)
	for i in range(1, GRID_COLUMNS):
		var x := roundf(box.position.x + box.size.x * i / GRID_COLUMNS)
		canvas.draw_line(Vector2(x, box.position.y), Vector2(x, box.end.y), StationTheme.GRID_COLOUR, 1.0)
	for i in range(1, GRID_ROWS):
		var y := roundf(box.position.y + box.size.y * i / GRID_ROWS)
		canvas.draw_line(Vector2(box.position.x, y), Vector2(box.end.x, y), StationTheme.GRID_COLOUR, 1.0)
	if _count < 2:
		return
	var kept := values()
	var points := PackedVector2Array()
	points.resize(_count)
	for i in _count:
		points[i] = place(i, kept[i], box, from, to)
	canvas.draw_polyline(points, colour, 1.5, true)
