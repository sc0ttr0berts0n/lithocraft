## Where the Head's heat goes, drawn as a flow (#196, the developer's riff on
## the prototype's variant B, Heat flow): the Head across the top, all the
## heat; the Column's branch straight down the centre, as wide as the share
## of the heat going into it; the hull's share branching out either side to
## the hull's wall and the rock beyond; and the survey value the heat cooks
## out of the Column dripping off the Column's branch, more drips the more is
## lost (DiveSimulation.column_record_lost()).
##
## The widths are the heat's own division (heat_to_column() and
## heat_outward() over heat_produced()), not the crew's setting, so starved
## pumps show as a narrower Column than the setting; a Glide's jet carries
## the rest away aft, a gap between the branches. Drawn twice: small in
## Thermal's SPLIT strip (`big` false), and large with its words on the
## SPLIT close-up. The drips move on the dive's clock, so a still is the dive
## at that moment.
##
## It reads only the simulation and keeps no state; its parent redraws it.
## Its colours are StationTheme's.
class_name HeatFlow
extends Control

## The most drips falling at once, large and small, when all the survey's
## value is lost.
const DRIPS_BIG := 16
const DRIPS_SMALL := 7

var sim: DiveSimulation
## Drawn large, with its words (the close-up), or small (the strip).
var big := false


# --- What it shows, read from the simulation --------------------------------

## The share of the heat now going into the Column, 0 to 1. With the Head
## dark nothing is made, and all the pumps carry goes into the Column.
static func column_share(of: DiveSimulation) -> float:
	var made := of.heat_produced()
	if made <= 0.0:
		return 1.0 if of.heat_to_column() > 0.0 else 0.0
	return clampf(of.heat_to_column() / made, 0.0, 1.0)


## The share of the heat now going out through the hull to the rock, 0 to
## 1, both sides together.
static func hull_share(of: DiveSimulation) -> float:
	var made := of.heat_produced()
	if made <= 0.0:
		return 0.0
	return clampf(of.heat_outward() / made, 0.0, 1.0)


## How many drips fall off the Column's branch: none while no heat goes in,
## more the more of the survey's value the heat is losing. Under way only:
## stranded, nothing is being recorded to lose.
func drips() -> int:
	if column_share(sim) <= 0.0 or sim.stranded() or sim.heat_to_column() <= 0.0:
		return 0
	return roundi(clampf(sim.column_record_lost(), 0.0, 1.0) * (DRIPS_BIG if big else DRIPS_SMALL))


## Its parts in its own pixels: {head, column, left, right}, the Head's bar,
## the Column's branch, and the hull's two branches each as the rectangle of
## its foot where it meets the hull's wall (its height the branch's width).
func parts() -> Dictionary:
	var g := _geometry()
	return {
		head = Rect2(g.from, g.top, g.wide, g.head_px),
		column = Rect2(g.middle - g.column / 2.0, g.top + g.head_px, g.column, g.bottom - g.top - g.head_px),
		left = Rect2(g.margin, g.bend, 0.0, g.hull),
		right = Rect2(size.x - g.margin, g.bend, 0.0, g.hull),
	}


## What the crew can point at: the whole flow, large; small, the strip it
## lies in names itself.
func readings() -> Dictionary:
	return {&"heat_flow": Rect2(Vector2.ZERO, size)} if big else {}


# --- Inside -----------------------------------------------------------------

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Small, the hull's branches run on past its foot, as the prototype's do.
	clip_contents = true


## Where its parts go, as the prototype lays them out: the Head as wide as
## half the flow (a little more, small), its branches tiling it, each hull
## branch bending out to the wall at a depth that gives it room.
func _geometry() -> Dictionary:
	var g := {
		margin = 8.0 if big else 3.0,
		head_px = 26.0 if big else 8.0,
		top = 18.0 if big else 2.0,
		bottom = size.y - (22.0 if big else 2.0),
	}
	g.wide = size.x * (0.5 if big else 0.56)
	g.from = (size.x - g.wide) / 2.0
	g.middle = size.x / 2.0
	g.column = g.wide * column_share(sim)
	g.hull = g.wide * hull_share(sim) / 2.0
	var under: float = g.top + g.head_px
	g.bend = under + maxf(g.hull * 1.1, (g.bottom - under) * (0.32 if big else 0.25))
	return g


func _draw() -> void:
	draw_style_box(StationTheme.panel_box(StationTheme.GLASS_COLOUR, StationTheme.GRID_STRONG_COLOUR, 1, 3),
			Rect2(Vector2.ZERO, size))
	if sim == null:
		return
	var g := _geometry()
	var under: float = g.top + g.head_px
	if g.hull > 0.5:
		_draw_branch(g.from, g.margin, -1.0, g, under)
		_draw_branch(g.from + g.wide, size.x - g.margin, 1.0, g, under)
	if g.column > 0.5:
		draw_rect(Rect2(g.middle - g.column / 2.0, under, g.column, g.bottom - under),
				StationTheme.faded(StationTheme.SELECTED_COLOUR, 0.4))
	draw_rect(Rect2(g.from, g.top, g.wide, g.head_px), StationTheme.faded(StationTheme.CAUTION_COLOUR, 0.75))
	_draw_drips(g, under)
	if big:
		_draw_words(g)


## One of the hull's branches: down out of the Head from its outer edge
## `from`, curving out to the hull's wall at `wall`, `toward` -1 left or +1
## right; the wall drawn as a bar where it meets.
func _draw_branch(from: float, wall: float, toward: float, g: Dictionary, under: float) -> void:
	var inner: float = from - toward * g.hull
	var bend: float = g.bend
	var outline := PackedVector2Array([Vector2(from, under)])
	outline.append_array(_curve(Vector2(from, under), Vector2(from, bend), Vector2(wall, bend)))
	outline.append(Vector2(wall, bend + g.hull))
	outline.append_array(_curve(Vector2(wall, bend + g.hull), Vector2(inner, bend + g.hull), Vector2(inner, under)))
	draw_colored_polygon(outline, StationTheme.faded(StationTheme.NOW_COLOUR, 0.26))
	draw_rect(Rect2(wall - 3.0 if toward < 0.0 else wall, bend - 4.0, 3.0, g.hull + 8.0),
			StationTheme.faded(StationTheme.NOW_COLOUR, 0.5))


## A quadratic curve's points after its first, from `a` toward `b` to `c`.
static func _curve(a: Vector2, b: Vector2, c: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(1, 17):
		var t := i / 16.0
		points.append(a.lerp(b, t).lerp(b.lerp(c, t), t))
	return points


## The survey value lost, dripping off either side of the Column's branch,
## each falling and fading on the dive's clock.
func _draw_drips(g: Dictionary, under: float) -> void:
	var count := drips()
	for i in count:
		var phase := fmod(sim.dive_time() * 0.35 + i * 0.618, 1.0)
		var off: float = (1.0 if i % 2 else -1.0) * (g.column / 2.0 + 3.0 + (i * 5) % 7)
		var y: float = under + 12.0 + phase * (g.bottom - under - 12.0)
		draw_rect(Rect2(g.middle + off - 1.0, y, 2.0, 3.0 if big else 2.0),
				StationTheme.faded(StationTheme.CAUTION_COLOUR, 0.85 * (1.0 - phase * 0.6)))


## The close-up's words: the Head's name on it, each hull branch's share and
## where it goes, the Column's share under its branch (and the crew's
## setting beside it when the pumps fall short of it), and what drips.
func _draw_words(g: Dictionary) -> void:
	var font := StationTheme.font()
	var small := StationTheme.PANEL_FONT_SMALL
	var tiny := StationTheme.PANEL_FONT_TINY
	draw_string(font, Vector2(g.from, g.top + g.head_px / 2.0 + 4.0), "HEAD · all the heat",
			HORIZONTAL_ALIGNMENT_CENTER, g.wide, small, StationTheme.SCREEN_COLOUR)
	var side := "HULL %d%%" % roundi(hull_share(sim) * 50.0)
	var left: float = g.margin + 6.0
	var right: float = size.x - g.margin - 6.0
	var width := size.x - 2.0 * left
	draw_string(font, Vector2(left, g.bend - 8.0), side, HORIZONTAL_ALIGNMENT_LEFT, -1, small, StationTheme.NOW_COLOUR)
	draw_string(font, Vector2(left, g.bend - 8.0), side, HORIZONTAL_ALIGNMENT_RIGHT, width, small,
			StationTheme.NOW_COLOUR)
	draw_string(font, Vector2(left, g.bend - 22.0), "to the rock", HORIZONTAL_ALIGNMENT_LEFT, -1, tiny,
			StationTheme.LEGEND_COLOUR)
	draw_string(font, Vector2(left, g.bend - 22.0), "to the rock", HORIZONTAL_ALIGNMENT_RIGHT, width, tiny,
			StationTheme.LEGEND_COLOUR)
	var share := roundi(column_share(sim) * 100.0)
	var column := "COLUMN %d%%" % share
	if roundi(sim.heat_split() * 100.0) != share:
		column += " · SET %d%%" % roundi(sim.heat_split() * 100.0)
	draw_string(font, Vector2(0.0, g.bottom + 14.0), column, HORIZONTAL_ALIGNMENT_CENTER, size.x, small,
			StationTheme.SELECTED_COLOUR)
	if drips() > 0:
		draw_string(font, Vector2(g.middle + maxf(g.column / 2.0, 4.0) + 14.0, g.bottom - 6.0),
				"survey value lost drips off", HORIZONTAL_ALIGNMENT_LEFT, right - g.middle, tiny,
				StationTheme.CAUTION_COLOUR)
