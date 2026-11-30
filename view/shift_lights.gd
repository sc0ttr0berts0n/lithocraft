## The Shift's moment on the Reactor's countdown, read like a race car's shift
## lights (#184, the developer's idea): for the last seconds before a
## Boundary (about 5 s on a fresh Head, #241: 10 "just doesn't feel
## dramatic enough"), a row of lights in the countdown's
## track's place (the track, logarithmic toward NOW, reads the rest of the
## approach; the developer, after trying both), that fills in pairs from the
## outside toward the middle as the Head
## nears the Boundary, all of them lit in the shift colour (green) from the
## plasma's confinement time before the crossing to the same after it (the
## Shift is on time there, DiveSimulation.confinement_time()), and flashing
## amber, a miss, once the Head is past it with ACTIVE's Residual outside the
## Band longer than that (DiveSimulation.mismatched_for()).
##
## The lights count confinement times, not seconds: the first pair lights
## LEAD of them before the window opens, so on a worn Head, whose window is
## shorter, they light later, fill faster and stay green for less. A still
## at the same countdown shows a worn Head fewer lights lit.
##
## It reads nothing itself: PlasmaDisplay hands it reading() and the dive's
## clock (show_reading()), so it keeps no state. Its colours are StationTheme's.
class_name ShiftLights
extends Control

## Lights either side of the middle: the row is twice as many.
const PAIRS := 6
## Confinement times before the window opens that the first pair lights,
## and the lights take over from the track: about 5 s on a fresh Head.
const LEAD := 20.0
## A miss flashes on and off this many seconds each, on the dive's clock.
const BLINK_S := 0.15

## What the row shows.
const DARK := &"dark"
const FILLING := &"filling"
const SHIFT := &"shift"
const MISS := &"miss"

## The gap between two lights, a share of a light's width.
const _GAP_SHARE := 0.35

var _reading := {phase = DARK, lit = 0}
var _clock := 0.0


## What the row shows for a Boundary `seconds` off (INF: none the scan can
## say) on a plasma that rides a mismatch out for `held` seconds; once
## `crossed` (the Head past it, ACTIVE's Residual still outside the Band),
## by how long the Residual has stood outside it, `mismatched` seconds.
## {phase: DARK, FILLING, SHIFT or MISS, lit: pairs lit from the outside,
## 0 to PAIRS}.
static func reading(seconds: float, held: float, crossed := false, mismatched := 0.0) -> Dictionary:
	if crossed:
		return {phase = SHIFT if mismatched <= held else MISS, lit = PAIRS}
	if is_inf(seconds) or is_nan(seconds) or held <= 0.0:
		return {phase = DARK, lit = 0}
	if seconds <= held:
		return {phase = SHIFT, lit = PAIRS}
	var lit := lit_pairs(seconds, held)
	return {phase = FILLING if lit > 0 else DARK, lit = lit}


## Whether a reading() is the lights' to show rather than the track's: from
## the first pair lit through the window and a miss.
static func takes_over(shown: Dictionary) -> bool:
	return shown.phase != DARK


## Pairs lit while the Boundary is `seconds` off, outside the window: none
## until LEAD confinement times before it opens, the first from then, one
## more each PAIRS-th of that, never all (all is the window's).
static func lit_pairs(seconds: float, held: float) -> int:
	var filled := 1.0 - (seconds - held) / (held * LEAD)
	return clampi(ceili(filled * PAIRS), 0, PAIRS - 1)


## Each light's colour, left to right, for a reading() at the dive's `clock`
## (a miss flashes on it): unlit a faint rule, filling white, the window
## green, a miss amber in its on half.
static func colours(shown: Dictionary, clock: float) -> Array[Color]:
	var unlit := StationTheme.faded(StationTheme.RULE_COLOUR, 0.9)
	var on: Color = {
		FILLING: StationTheme.NOW_COLOUR,
		SHIFT: StationTheme.ENGAGED_COLOUR,
		MISS: StationTheme.CAUTION_COLOUR,
	}.get(shown.phase, unlit)
	if shown.phase == MISS and fmod(clock, 2.0 * BLINK_S) >= BLINK_S:
		on = unlit
	var all: Array[Color] = []
	for i in 2 * PAIRS:
		var from_outside := mini(i, 2 * PAIRS - 1 - i)
		all.append(on if from_outside < int(shown.lit) else unlit)
	return all


## Shows a reading() at the dive's `clock`, redrawn.
func show_reading(shown: Dictionary, clock: float) -> void:
	_reading = shown
	_clock = clock
	queue_redraw()


## What it shows now, as reading() gave it.
func shown() -> Dictionary:
	return _reading


## Each light's place, left to right, in its own pixels.
func light_rects() -> Array[Rect2]:
	var count := 2 * PAIRS
	var wide := size.x / (count + (count - 1) * _GAP_SHARE)
	var rects: Array[Rect2] = []
	for i in count:
		rects.append(Rect2(i * wide * (1.0 + _GAP_SHARE), 0.0, wide, size.y))
	return rects


func _draw() -> void:
	var lit := colours(_reading, _clock)
	var rects := light_rects()
	for i in rects.size():
		draw_rect(rects[i], lit[i])
		draw_rect(rects[i], StationTheme.RULE_COLOUR, false, 1.0)
