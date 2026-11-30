## The one Theme every Station screen shares, and its colour language, an
## airliner's: a colour says what kind of thing a reading is, the same on
## every screen, so an unfamiliar screen can be read by colour. Real basis:
## Airbus's flight-deck colour philosophy.
##
##   white  NOW       what is happening now: a measured value, the vessel
##   cyan   SELECTED  what the crew has selected or aims for: the Course, a
##                    setting, a target
##   green  ENGAGED   engaged and working: an autopilot on, a system doing
##                    its job
##   amber  CAUTION   a caution: something is pulling a system down and wants
##                    attention (a lit Caution lamp)
##   red    WARNING   a warning: what is about to kill the crew
##   blue   PLANNED   a planned low power: a system down because the crew
##                    chose it (Quiet Ship, the idle after a Glide), safe and
##                    expected; a cooling blue, deeper than SELECTED's cyan.
##                    Real basis: an airliner's overhead panel lights blue for
##                    a system in normal, temporary use (#177)
##
## Beside the six there are only the screen's own neutrals, which say
## nothing: its background, the grey of a legend (a title, a unit, a scale)
## and the darker grey of a rule or an unlit lamp; a pair of panels' ground,
## the glass of its plots, their grid and the faces and edges of its controls
## (#218); two backdrops for a picture of the world (toward the surface,
## toward the rock); and the density palette's chips, a picture of the rock
## (DENSITY_COLOURS).
##
## A pair of panels (#184) has its own look, the panel prototypes' (#183,
## #189; #218): pair_theme(), this Theme in a small, light monospace (font())
## with wide tracking on its titles, the legends dim so the instruments
## dominate, hairline traces over a faint grid, and controls quieter than the
## instruments. Every Station's pair takes it from StationScreen.set_pair(),
## StationPanel and PanelButton, so a new pair looks like the Reactor's.
##
## This is the only script that writes a Station screen's colours
## (station_theme_test.gd fails any other that does). A screen built of
## Controls takes them from theme() by type variation; one that draws itself
## reads the constants.
class_name StationTheme
extends RefCounted

## The six meanings, as show_lines() and variation() take them.
const NOW := &"now"
const SELECTED := &"selected"
const ENGAGED := &"engaged"
const CAUTION := &"caution"
const WARNING := &"warning"
const PLANNED := &"planned"
const MEANINGS: Array[StringName] = [NOW, SELECTED, ENGAGED, CAUTION, WARNING, PLANNED]
## A legend: a title, a unit, a scale. Not a meaning: it says nothing changes.
const LEGEND := &"legend"

const NOW_COLOUR := Color("f2f5f7")
const SELECTED_COLOUR := Color("35d4ff")
const ENGAGED_COLOUR := Color("3fe36c")
const CAUTION_COLOUR := Color("ffb000")
const WARNING_COLOUR := Color("ff3b30")
const PLANNED_COLOUR := Color("4f7cff")

## The screen's neutrals.
const SCREEN_COLOUR := Color("05080a")
## The panel prototypes' dim: a legend reads, but under every reading.
const LEGEND_COLOUR := Color("6f7f88")
const RULE_COLOUR := Color("3c4852")
## A pair of panels' neutrals (#218), the panel prototypes': the panel's
## ground and edge, the glass a plot is drawn on, its grid and its stronger
## lines (the plot's frame, its middle, a lane's edge), and a control's face,
## lit edge (its top) and edge.
const PANEL_COLOUR := Color("0b1013")
const PANEL_EDGE_COLOUR := Color("24313a")
const GLASS_COLOUR := Color("081014")
const GRID_COLOUR := Color("16242b")
const GRID_STRONG_COLOUR := Color("22363f")
const BUTTON_COLOUR := Color("141c21")
const BUTTON_TOP_COLOUR := Color("1c2a31")
const BUTTON_EDGE_COLOUR := Color("35454f")
## The projected path, on Navigation's scan display and its moving map: cyan,
## as what the crew has selected is.
const PROJECTED_PATH_COLOUR := SELECTED_COLOUR
## Backdrops of a picture of the world: toward the surface, toward the rock.
const SURFACEWARD_COLOUR := Color("1d3a55")
const ROCKWARD_COLOUR := Color("4a3220")
## The density palette (#175, DensityPalette): a picture of the rock, as
## ColumnLook's colours are, not a meaning; one chip for each band of density
## from the loosest to the densest, a pool test strip's run from dull earth
## through rose and mauve to pale lilac, lighter as denser. Every chip is
## muted, so none reads as a caution, a warning or anything the crew selected.
## Evenly spaced in Oklab lightness and turned a like step of hue each (#214),
## so neighbours tell apart at a glance, the middle included.
const DENSITY_COLOURS: Array[Color] = [Color("413b1b"), Color("69491b"), Color("8b5536"),
		Color("a9645f"), Color("bb7892"), Color("bf93c4"), Color("bcb2e7"), Color("c2d2fb")]

## Text sizes on a Station screen, in its own pixels (StationScreen.SIZE).
const FONT_SIZE := 26
const FONT_SIZE_HEADER := 30
const FONT_SIZE_SMALL := 20

## Text sizes on a pair's panels, in their pixels (GimballedStation.PAIR_LEFT_PX),
## which are the panel prototypes' CSS pixels near enough one for one: a
## reading and a control's words; a title, a name or a legend; a key or a
## plot's caption; a tag (TUNING) or a lamp; a big figure and its unit.
const PANEL_FONT_SIZE := 13
const PANEL_FONT_SMALL := 11
const PANEL_FONT_TINY := 10
const PANEL_FONT_TAG := 9
const PANEL_FONT_FIGURE := 44
const PANEL_FONT_UNIT := 14
## Letter spacing on a pair's panels, in its pixels: a title's or a name's
## wide tracking (the prototypes' 0.14 em at 11 px) and a control's.
const TRACKING_WIDE := 2
const TRACKING := 1
## The panels' type (assets/fonts/README.md): JetBrains Mono, its Medium for
## the prototypes' weight 600.
const FONT_REGULAR := "res://assets/fonts/JetBrainsMono-Regular.ttf"
const FONT_MEDIUM := "res://assets/fonts/JetBrainsMono-Medium.ttf"

## Type variations beyond the meanings': the header strip's panel, a Caution
## lamp lit and unlit (a PanelContainer and the Label in it), and a rule.
const HEADER := &"StationHeader"
const LAMP_LIT := &"CautionLampLit"
## A Caution lamp lit for a planned low power: blue, not amber.
const LAMP_PLANNED := &"CautionLampPlanned"
const LAMP_UNLIT := &"CautionLampUnlit"
const LAMP_LIT_TEXT := &"CautionLampLitText"
const LAMP_UNLIT_TEXT := &"CautionLampUnlitText"
const HEADER_TEXT := &"StationHeaderText"
## A pair's panel: its ground, edge and margin (StationScreen.set_pair(),
## StationPanel).
const PAIR_FRAME := &"PairFrame"
## A pair's autopilot word in the header strip, boxed like a lamp, and the
## same lit (engaged, or letting go).
const AUTOPILOT_BOX := &"AutopilotBox"
## A pair's panel's margin, in its pixels: the prototypes' padding.
const PAIR_MARGIN := 12

static var _theme: Theme
static var _pair_theme: Theme
## The panels' fonts as made, by weight and tracking.
static var _fonts := {}


## The colour of a meaning (or of LEGEND).
static func colour(meaning: StringName) -> Color:
	match meaning:
		SELECTED: return SELECTED_COLOUR
		ENGAGED: return ENGAGED_COLOUR
		CAUTION: return CAUTION_COLOUR
		WARNING: return WARNING_COLOUR
		PLANNED: return PLANNED_COLOUR
		LEGEND: return LEGEND_COLOUR
	return NOW_COLOUR


## The Label type variation that writes in a meaning's colour (or LEGEND's).
static func variation(meaning: StringName) -> StringName:
	return StringName("Station" + String(meaning).capitalize())


## A Theme colour made fainter: the same colour, so the same meaning.
static func faded(of: Color, alpha: float) -> Color:
	return Color(of.r, of.g, of.b, of.a * alpha)


## Whether a colour is one of the Theme's, at any alpha.
static func has(candidate: Color) -> bool:
	for own: Color in [NOW_COLOUR, SELECTED_COLOUR, ENGAGED_COLOUR, CAUTION_COLOUR, WARNING_COLOUR,
			PLANNED_COLOUR, SCREEN_COLOUR, LEGEND_COLOUR, RULE_COLOUR, SURFACEWARD_COLOUR, ROCKWARD_COLOUR,
			PANEL_COLOUR, PANEL_EDGE_COLOUR, GLASS_COLOUR, GRID_COLOUR, GRID_STRONG_COLOUR, BUTTON_COLOUR,
			BUTTON_TOP_COLOUR, BUTTON_EDGE_COLOUR] \
			+ DENSITY_COLOURS:
		if is_equal_approx(own.r, candidate.r) and is_equal_approx(own.g, candidate.g) \
				and is_equal_approx(own.b, candidate.b):
			return true
	return false


## The Theme itself, built once: set it on the root Control of a screen and
## everything under it follows.
static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font_size = FONT_SIZE
	t.set_color(&"font_color", &"Label", NOW_COLOUR)
	t.set_constant(&"line_spacing", &"Label", 0)
	for meaning: StringName in MEANINGS + [LEGEND]:
		t.set_type_variation(variation(meaning), &"Label")
		t.set_color(&"font_color", variation(meaning), colour(meaning))

	t.set_stylebox(&"panel", &"PanelContainer", _box(SCREEN_COLOUR, SCREEN_COLOUR, 0, 0))
	t.set_stylebox(&"panel", &"Panel", _box(SCREEN_COLOUR, SCREEN_COLOUR, 0, 0))
	t.set_constant(&"separation", &"VBoxContainer", 0)
	t.set_constant(&"separation", &"HBoxContainer", 10)

	# The header strip: a rule under it.
	t.set_type_variation(HEADER, &"PanelContainer")
	var header := _box(SCREEN_COLOUR, RULE_COLOUR, 0, 12)
	header.border_width_bottom = 2
	header.content_margin_top = 4
	header.content_margin_bottom = 4
	t.set_stylebox(&"panel", HEADER, header)
	t.set_type_variation(HEADER_TEXT, &"Label")
	t.set_font_size(&"font_size", HEADER_TEXT, FONT_SIZE_HEADER)
	t.set_color(&"font_color", HEADER_TEXT, NOW_COLOUR)

	# A Caution lamp: amber with dark lettering while lit, a dark outline with
	# its label still readable while not.
	t.set_type_variation(LAMP_LIT, &"PanelContainer")
	t.set_stylebox(&"panel", LAMP_LIT, _box(CAUTION_COLOUR, CAUTION_COLOUR, 2, 8))
	t.set_type_variation(LAMP_PLANNED, &"PanelContainer")
	t.set_stylebox(&"panel", LAMP_PLANNED, _box(PLANNED_COLOUR, PLANNED_COLOUR, 2, 8))
	t.set_type_variation(LAMP_UNLIT, &"PanelContainer")
	t.set_stylebox(&"panel", LAMP_UNLIT, _box(SCREEN_COLOUR, RULE_COLOUR, 2, 8))
	t.set_type_variation(LAMP_LIT_TEXT, &"Label")
	t.set_color(&"font_color", LAMP_LIT_TEXT, SCREEN_COLOUR)
	t.set_font_size(&"font_size", LAMP_LIT_TEXT, FONT_SIZE_SMALL)
	t.set_type_variation(LAMP_UNLIT_TEXT, &"Label")
	t.set_color(&"font_color", LAMP_UNLIT_TEXT, RULE_COLOUR)
	t.set_font_size(&"font_size", LAMP_UNLIT_TEXT, FONT_SIZE_SMALL)
	_theme = t
	return t


## The Theme of a pair's panels (#218): theme() in the panels' font and
## sizes, a panel's frame (PAIR_FRAME), and a header strip and Caution lamps
## as small as the panel prototypes', so a pair's left panel (its screen) and
## right panel read as one design. Built once.
static func pair_theme() -> Theme:
	if _pair_theme != null:
		return _pair_theme
	var t := theme().duplicate() as Theme
	t.default_font = font()
	t.default_font_size = PANEL_FONT_SIZE
	var frame := _box(PANEL_COLOUR, PANEL_EDGE_COLOUR, 1, PAIR_MARGIN)
	frame.content_margin_top = PAIR_MARGIN
	frame.content_margin_bottom = PAIR_MARGIN
	frame.set_corner_radius_all(4)
	frame.corner_radius_bottom_left = 10
	frame.corner_radius_bottom_right = 10
	frame.anti_aliasing = true
	t.set_type_variation(PAIR_FRAME, &"PanelContainer")
	t.set_stylebox(&"panel", PAIR_FRAME, frame)

	# The header strip: the name strong and tracked, no rule under it.
	var header := _box(PANEL_COLOUR, PANEL_COLOUR, 0, 0)
	header.content_margin_bottom = 2
	t.set_stylebox(&"panel", HEADER, header)
	t.set_font_size(&"font_size", HEADER_TEXT, PANEL_FONT_SMALL)
	t.set_font(&"font", HEADER_TEXT, font(true, TRACKING_WIDE))

	# Lamps and the autopilot's box: small, a faint outline and faint
	# lettering unlit; lit, filled with dark lettering.
	for lamp: Array in [[LAMP_LIT, CAUTION_COLOUR, CAUTION_COLOUR], [LAMP_PLANNED, PLANNED_COLOUR, PLANNED_COLOUR],
			[LAMP_UNLIT, PANEL_COLOUR, RULE_COLOUR], [AUTOPILOT_BOX, PANEL_COLOUR, RULE_COLOUR]]:
		var box := _box(lamp[1], lamp[2], 1, 4)
		box.content_margin_top = 1
		box.content_margin_bottom = 1
		box.set_corner_radius_all(2)
		t.set_type_variation(lamp[0], &"PanelContainer")
		t.set_stylebox(&"panel", lamp[0], box)
	for text: StringName in [LAMP_LIT_TEXT, LAMP_UNLIT_TEXT]:
		t.set_font_size(&"font_size", text, PANEL_FONT_TAG)
		t.set_font(&"font", text, font(false, TRACKING))
	_pair_theme = t
	return t


## The panels' font (#218): Regular, or Medium where the panel prototypes
## write weight 600 (`strong`), with `tracking` pixels between letters.
## Made once each.
static func font(strong := false, tracking := 0) -> Font:
	var key := "%s %d" % [strong, tracking]
	if not _fonts.has(key):
		var base := load(FONT_MEDIUM if strong else FONT_REGULAR) as Font
		if tracking == 0:
			_fonts[key] = base
		else:
			var spaced := FontVariation.new()
			spaced.base_font = base
			spaced.spacing_glyph = tracking
			_fonts[key] = spaced
	return _fonts[key]


## Dresses a Label on a pair's panels: its meaning's colour (or LEGEND's),
## its size and its font, `strong` and `tracking` as font() takes them.
static func dress(label: Label, meaning: StringName, font_size: int, strong := false, tracking := 0) -> void:
	label.theme_type_variation = variation(meaning)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_font_override(&"font", font(strong, tracking))


## A box on a pair's panels, as a StyleBoxFlat to draw (CanvasItem.draw_style_box):
## filled with `fill` (none if its alpha is 0), edged `edge_px` wide in `edge`,
## its corners rounded `radius`.
static func panel_box(fill: Color, edge: Color, edge_px := 1, radius := 4) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.draw_center = fill.a > 0.0
	box.border_color = edge
	box.set_border_width_all(edge_px)
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	return box


## A slim bar on `canvas`, as the panel prototypes draw one: a box on the
## glass, filled to `share` in `colour`, and an amber tick at `mark` (a share;
## none if negative). Shared by the pairs' panels.
static func draw_bar(canvas: CanvasItem, bar: Rect2, share: float, colour: Color, mark := -1.0) -> void:
	canvas.draw_style_box(panel_box(GLASS_COLOUR, GRID_STRONG_COLOUR, 1, 3), bar.grow(1.0))
	canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(share, 0.0, 1.0), bar.size.y)),
			faded(colour, 0.75))
	if mark >= 0.0:
		var x := roundf(bar.position.x + bar.size.x * clampf(mark, 0.0, 1.0)) + 0.5
		canvas.draw_line(Vector2(x, bar.position.y - 2.0), Vector2(x, bar.end.y + 2.0), CAUTION_COLOUR, 1.0)


## The box round a word on a pair's header strip (the autopilot's): edged in
## its meaning's colour, a faint rule for what is only happening now.
static func word_box(meaning: StringName) -> StyleBoxFlat:
	var box := _box(PANEL_COLOUR, RULE_COLOUR if meaning == NOW else colour(meaning), 1, 4)
	box.content_margin_top = 1
	box.content_margin_bottom = 1
	box.set_corner_radius_all(2)
	return box


static func _box(fill: Color, border: Color, border_px: int, margin_x: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(border_px)
	box.content_margin_left = margin_x
	box.content_margin_right = margin_x
	box.content_margin_top = 0
	box.content_margin_bottom = 0
	return box
