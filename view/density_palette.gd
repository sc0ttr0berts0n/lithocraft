## The one density palette (#175): Navigation's point cloud (ScanDisplay)
## and its ground report (MovingMap) colour the rock between Boundaries by
## the scan's estimate of its density through this alone, so a colour means
## the same rock on both. A strip of chips, as a pool test strip is read
## (the developer's idea): each chip a band of density, g/cm3, its colour
## StationTheme.DENSITY_COLOURS's, a picture of the rock and never a
## meaning of the colour language. The bands are set where the rocks of
## the ground tell apart (sand, sandstone, granite fall in different chips).
## draw_strip() draws the key. Plain: knows nothing of the simulation.
class_name DensityPalette
extends RefCounted

## Where each chip gives way to the next, g/cm3, loosest first: one fewer
## than StationTheme.DENSITY_COLOURS. Not tuned for play: set by the
## densities of real rocks, so loose sand, gravel and clay, sandstone, shale,
## limestone, granite and basalt mostly read in a chip of their own.
const EDGES: Array[float] = [1.7, 1.95, 2.15, 2.35, 2.55, 2.7, 2.85]
## The unit the strip is labelled in.
const UNIT := "g/cm3"
## The least share of its chip's lightness (over the backdrop's) and
## colourfulness a faint fill on a backdrop keeps, at no opacity (#214).
const FAINT_KEEPS := 0.4


## How many chips the strip has.
static func chips() -> int:
	return StationTheme.DENSITY_COLOURS.size()


## Which chip a density (g/cm3) falls in, loosest 0; -1 for none (NAN).
static func chip(density: float) -> int:
	if is_nan(density):
		return -1
	for i in EDGES.size():
		if density < EDGES[i]:
			return i
	return EDGES.size()


## The colour of the rock at this density, at this opacity (0 to 1); clear
## for no density. Given `over`, the backdrop it is drawn on, it comes back
## opaque instead, as faint as that opacity would make it but in its chip's
## own hue (#214): blended into a dark backdrop a faint rose sinks to maroon
## and a tan to olive, and no longer matches the key. The fainter, the dimmer
## and greyer, toward the backdrop's lightness, never wholly to it.
static func colour(density: float, alpha := 1.0,
		over := StationTheme.faded(StationTheme.SCREEN_COLOUR, 0.0)) -> Color:
	var i := chip(density)
	if i < 0:
		return StationTheme.faded(StationTheme.SCREEN_COLOUR, 0.0)
	var own := StationTheme.DENSITY_COLOURS[i]
	if over.a <= 0.0:
		return StationTheme.faded(own, alpha)
	var keeps := lerpf(FAINT_KEEPS, 1.0, clampf(alpha, 0.0, 1.0))
	var faint := own
	faint.ok_hsl_s = own.ok_hsl_s * keeps
	faint.ok_hsl_l = lerpf(over.ok_hsl_l, own.ok_hsl_l, keeps)
	return faint


## The band of density a chip covers, in words: "2.15-2.35", "under 1.70",
## "2.85 and over".
static func band_words(index: int) -> String:
	if index <= 0:
		return "under %.2f" % EDGES[0]
	if index >= EDGES.size():
		return "%.2f and over" % EDGES[-1]
	return "%.2f-%.2f" % [EDGES[index - 1], EDGES[index]]


## Draws the key on `canvas` in `rect`: the chips side by side, loosest at
## the left, each edge's figure under the strip where it fits (every other
## one), and the unit; the chip of `marked` (a density, or NAN) outlined.
static func draw_strip(canvas: CanvasItem, rect: Rect2, font_size: int, marked := NAN) -> void:
	var font := ThemeDB.fallback_font
	var unit_width := font.get_string_size(UNIT, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x + 6.0
	var strip := Rect2(rect.position, Vector2(rect.size.x - unit_width, rect.size.y - font_size - 2.0))
	var wide := strip.size.x / chips()
	for i in chips():
		canvas.draw_rect(Rect2(strip.position + Vector2(i * wide, 0.0), Vector2(wide, strip.size.y)),
				StationTheme.DENSITY_COLOURS[i])
	var at := chip(marked)
	if at >= 0:
		canvas.draw_rect(Rect2(strip.position + Vector2(at * wide, 0.0), Vector2(wide, strip.size.y)).grow(1.0),
				StationTheme.NOW_COLOUR, false, 2.0)
	var base := strip.end.y + font_size
	for i in range(0, EDGES.size(), 2):
		var x := strip.position.x + (i + 1) * wide
		var words := "%.2f" % EDGES[i]
		var width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		canvas.draw_string(font, Vector2(x - width * 0.5, base), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
				font_size, StationTheme.LEGEND_COLOUR)
	canvas.draw_string(font, Vector2(strip.end.x + 6.0, strip.position.y + strip.size.y * 0.5 + font_size * 0.35),
			UNIT, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, StationTheme.LEGEND_COLOUR)
