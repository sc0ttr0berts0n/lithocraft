## The Drive Station's left panel (#195, the developer's pick, variant B,
## laid out as Elite's cockpit instruments are): the glance from the Arm, the
## instruments themselves the strips.
##
##   SPEED     a vertical bar on the left: the speed against the Crawl's
##             scale (a Glide's in one), the throttle set a cyan mark.
##   COURSE    Elite's nav compass in the middle: a small circle with a dot
##             where the Course lies from where the Head points, filled
##             while it is ahead and hollow while it is behind; no words.
##             Placed on the vessel's own face, its right and its top
##             (DiveSimulation.vessel_right(), vessel_top()), so it turns
##             with the vessel's roll as the Cockpit's ball does.
##   DEPTH     a vertical bar on the right.
##   STEERING  the steering effort set, a bar under them.
##   GLIDE     the Glide's range left while one runs, else its plot against
##             the reach the Head's heat allows.
##
## Clicking a strip selects it (cyan edged and tagged); the right panel
## (DriveDetail) is its close-up with its controls. Under the strips the
## controls every close-up shares: the autopilot, EXEC (lit amber while
## anything waits for it), back to the Course and into the Cockpit. No Nudge
## is worked here: the Cockpit is for flying.
##
## It keeps which strip is selected and its pace (ScreenPace); everything
## else it reads from the simulation. Its writing is Labels under the pair's
## Theme; its colours are StationTheme's.
class_name DriveGlance
extends Control

## The strips, in the order they are named as readings.
const COURSE := &"course"
const SPEED := &"speed"
const DEPTH := &"depth"
const STEERING := &"steering"
const GLIDE := &"glide"
const STRIPS: Array[StringName] = [COURSE, SPEED, DEPTH, STEERING, GLIDE]

## The bars' scales, as a tape's span is a legend (FlightTape): the Crawl's
## speed at the top of the speed bar, a Glide's, the depth at the foot of the
## depth bar, and the Glide plot at the end of its bar (the reach, if that
## is further).
const SPEED_SCALE_MPS := 1.0
const GLIDE_SPEED_SCALE_MPS := 20.0
const DEPTH_SCALE_M := 1000.0
const GLIDE_SCALE_M := 500.0

## The layout, in the panel's pixels (the prototype's CSS pixels): the side
## columns' width, the gaps, the lower bars' row, a bar's width inside its
## column, the compass's inset and its dot.
const _SIDE_PX := 70.0
const _GAP_PX := 8.0
const _LOW_ROW_PX := 46.0
const _BAR_PX := 28.0
const _BAR_PAD_PX := 10.0
const _COMPASS_INSET_PX := 10.0
const DOT_PX := 6.0
const _CAPTION_PX := 20.0

var sim: DiveSimulation
## The right panel, the selected strip's close-up, refreshed with this one.
var detail: DriveDetail
## The strip selected: its close-up is on the right panel.
var selected := COURSE

var _picks := {}
var _speed_figure := Label.new()
var _depth_figure := Label.new()
## Under the controls, one line on the autopilot's pending set
## (DriveStation.pending_line()).
var _caption := Label.new()
var _autopilot := PanelButton.for_key("AUTOPILOT", &"autopilot_drive")
var _exec := PanelButton.for_key("EXEC", &"exec_drive")
var _back := PanelButton.for_key("BACK TO THE COURSE", &"end_override")
var _cockpit := PanelButton.for_key("INTO THE COCKPIT", &"enter_cockpit")
## How often it brings itself up to the simulation: every frame while the
## crew is at the Drive, a few times a second while they are not.
var _pace := ScreenPace.new()


## Where the Course lies from where the Head points, as the nav compass
## shows it: x toward the vessel's right, y toward its top, each -1 to 1 (the
## Course's direction laid on the vessel's face), and z how far ahead (1
## dead ahead, -1 dead astern). All unit vectors in the world frame.
static func compass_place(course: Vector3, forward: Vector3, right: Vector3, top: Vector3) -> Vector3:
	return Vector3(course.dot(right), course.dot(top), course.dot(forward))


## The compass's dot in a circle of `radius` round `centre`: where on the
## panel, and whether it is filled (the Course ahead) or hollow (behind).
static func compass_dot(place: Vector3, centre: Vector2, radius: float) -> Dictionary:
	return {at = centre + Vector2(place.x, -place.y) * radius, ahead = place.z >= 0.0}


## The Course as this dive's compass shows it (compass_place()).
static func course_place(of: DiveSimulation) -> Vector3:
	return compass_place(of.course_direction(), of.heading(), of.vessel_right(), of.vessel_top())


## How far the Course lies off where the Head points, degrees: 0 dead ahead,
## 180 dead astern.
static func off_degrees(place: Vector3) -> float:
	return rad_to_deg(acos(clampf(place.z, -1.0, 1.0)))


## The share of a bar filled for the speed: of a Glide's scale in a Glide,
## else of the Crawl's.
static func speed_share(speed: float, gliding: bool) -> float:
	return clampf(speed / (GLIDE_SPEED_SCALE_MPS if gliding else SPEED_SCALE_MPS), 0.0, 1.0)


## The share of the depth bar filled: full at the surface, emptying as the
## vessel goes deeper, as the prototype draws it.
static func depth_share(depth: float) -> float:
	return clampf(1.0 - depth / DEPTH_SCALE_M, 0.0, 1.0)


## The Glide's bar: {share filled, reach (its mark, or NAN), gliding}. In a
## Glide, the range left of what was plotted; else the plot against the
## scale (or the reach, if further), the reach marked.
static func glide_bar(of: DiveSimulation) -> Dictionary:
	if of.gliding():
		return {share = of.glide_range_left() / maxf(of.glide_range_left(), maxf(of.glide_plotted(), 1.0)),
				reach = NAN, gliding = true}
	var scale := maxf(GLIDE_SCALE_M, of.glide_reach())
	return {share = clampf(of.glide_plotted() / scale, 0.0, 1.0),
			reach = clampf(of.glide_reach() / scale, 0.0, 1.0), gliding = false}


## Each strip's box on the panel, in its pixels.
func strip_rect(strip: StringName) -> Rect2:
	var low_top := _controls_top() - _GAP_PX - _LOW_ROW_PX
	var high := low_top - _GAP_PX
	var half := (size.x - _GAP_PX) / 2.0
	match strip:
		SPEED:
			return Rect2(0.0, 0.0, _SIDE_PX, high)
		DEPTH:
			return Rect2(size.x - _SIDE_PX, 0.0, _SIDE_PX, high)
		STEERING:
			return Rect2(0.0, low_top, half, _LOW_ROW_PX)
		GLIDE:
			return Rect2(half + _GAP_PX, low_top, half, _LOW_ROW_PX)
	return Rect2(_SIDE_PX + _GAP_PX, 0.0, size.x - 2.0 * (_SIDE_PX + _GAP_PX), high)


## The nav compass: its centre and radius in the Course's strip.
func compass_circle() -> Dictionary:
	var box := strip_rect(COURSE)
	return {centre = box.get_center(), radius = minf(box.size.x, box.size.y) / 2.0 - _COMPASS_INSET_PX}


## The compass's dot as drawn now (compass_dot()).
func dot() -> Dictionary:
	var circle := compass_circle()
	return compass_dot(course_place(sim), circle.centre, circle.radius - DOT_PX - 2.0)


## Every word on the panel that is showing, its controls' among them.
func texts() -> PackedStringArray:
	var words := PackedStringArray()
	for label in labels():
		if label.is_visible_in_tree() and not label.text.is_empty():
			words.append(label.text)
	return words


func labels() -> Array[Label]:
	var all: Array[Label] = [_speed_figure, _depth_figure, _caption]
	for button in buttons():
		all.append_array(button.labels())
	return all


## The controls on the panel that a click presses: each strip's place, then
## the shared controls.
func buttons() -> Array[PanelButton]:
	var all: Array[PanelButton] = []
	for strip in STRIPS:
		all.append(_picks[strip])
	all.append_array([_autopilot, _exec, _back, _cockpit])
	return all


## What the crew can point at: each strip by its name (its pick names itself
## pick_<strip>, over it).
func readings() -> Dictionary:
	var named := {}
	for strip in STRIPS:
		named[strip] = strip_rect(strip)
	return named


## Picks the strip whose close-up the right panel shows.
func select(strip: StringName) -> void:
	if strip in STRIPS:
		selected = strip
		refresh()


## The line under the controls: [text, meaning], as a status line.
func show_caption(line: Array) -> void:
	_caption.text = line[0]
	_caption.theme_type_variation = StationTheme.variation(line[1])


## Brings the panel up to the simulation and redraws, and its close-up.
func refresh() -> void:
	if sim == null:
		return
	_write()
	_place()
	queue_redraw()
	if detail:
		detail.refresh()


# --- Inside -------------------------------------------------------------------

func _init() -> void:
	theme = StationTheme.pair_theme()
	clip_contents = true
	for strip in STRIPS:
		var pick := PanelButton.new()
		pick.command = {action = &"drive_strip", index = STRIPS.find(strip)}
		pick.framed = false
		pick.reading_name = StringName("pick_%s" % strip)
		_picks[strip] = pick
		add_child(pick)
	for label: Label in [_speed_figure, _depth_figure]:
		add_child(label)
		StationTheme.dress(label, StationTheme.NOW, StationTheme.PANEL_FONT_TINY)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for button: PanelButton in [_autopilot, _exec, _back, _cockpit]:
		add_child(button)
	add_child(_caption)
	StationTheme.dress(_caption, StationTheme.LEGEND, StationTheme.PANEL_FONT_SMALL)
	_caption.clip_text = true


func _process(delta: float) -> void:
	if _pace.due_at(delta, sim, DiveSimulation.STATION_DRIVE):
		refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_pace.hurry()


func _write() -> void:
	_speed_figure.text = "%.2f\nm/s" % sim.speed()
	_depth_figure.text = "%d\nm" % roundi(sim.depth())
	_autopilot.set_state(true, sim.autopilot(DiveSimulation.STATION_DRIVE), StationTheme.ENGAGED)
	_exec.set_state(sim.has_pending(), sim.has_pending(), StationTheme.CAUTION)
	_back.set_state(sim.overriding(), false)
	_cockpit.set_state(true, true)


## The shared controls' row: its top, over the caption at the foot of the
## panel.
func _controls_top() -> float:
	return size.y - _CAPTION_PX - PanelButton.HEIGHT_PX


func _place() -> void:
	for strip in STRIPS:
		var pick: PanelButton = _picks[strip]
		var box := strip_rect(strip)
		pick.position = box.position
		pick.size = box.size
	for pair: Array in [[_speed_figure, SPEED], [_depth_figure, DEPTH]]:
		var label: Label = pair[0]
		var box := strip_rect(pair[1])
		label.size = Vector2(box.size.x, label.get_minimum_size().y)
		label.position = Vector2(box.position.x, box.end.y - _BAR_PAD_PX / 2.0 - label.size.y)
	_caption.position = Vector2(0.0, size.y - _CAPTION_PX + 4.0)
	_caption.size = Vector2(size.x, _CAPTION_PX - 4.0)
	var x := 0.0
	var gap := (size.x - _controls_width()) / 3.0
	for button: PanelButton in [_autopilot, _exec, _back, _cockpit]:
		button.position = Vector2(x, _controls_top())
		button.size = Vector2(button.get_combined_minimum_size().x, PanelButton.HEIGHT_PX)
		x += button.size.x + maxf(gap, 4.0)


func _controls_width() -> float:
	var wide := 0.0
	for button: PanelButton in [_autopilot, _exec, _back, _cockpit]:
		wide += button.get_combined_minimum_size().x
	return wide


func _draw() -> void:
	if sim == null:
		return
	for strip in STRIPS:
		_draw_strip(strip)
	_draw_vertical(_vertical_bar(SPEED), speed_share(sim.speed(), sim.gliding()),
			StationTheme.ENGAGED_COLOUR if sim.gliding() else StationTheme.NOW_COLOUR,
			NAN if sim.gliding() else sim.power())
	_draw_vertical(_vertical_bar(DEPTH), depth_share(sim.depth()), StationTheme.NOW_COLOUR, NAN)
	draw_compass(self, compass_circle().centre, compass_circle().radius, course_place(sim), DOT_PX)
	_draw_horizontal(_horizontal_bar(STEERING), sim.steering_effort(), StationTheme.SELECTED_COLOUR, NAN)
	var glide := glide_bar(sim)
	_draw_horizontal(_horizontal_bar(GLIDE), glide.share,
			StationTheme.ENGAGED_COLOUR if glide.gliding else StationTheme.SELECTED_COLOUR, glide.reach)


## A strip's box: cyan edged while selected, with a faint inner edge, as the
## Reactor's lanes are.
func _draw_strip(strip: StringName) -> void:
	var box := strip_rect(strip)
	var chosen := strip == selected
	draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.PANEL_COLOUR, 0.0),
			StationTheme.SELECTED_COLOUR if chosen else StationTheme.GRID_STRONG_COLOUR), box)
	if chosen:
		draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.PANEL_COLOUR, 0.0),
				StationTheme.faded(StationTheme.SELECTED_COLOUR, 0.25), 1, 3), box.grow(-1.0))


## A side column's bar: a slim upright box over its figure.
func _vertical_bar(strip: StringName) -> Rect2:
	var box := strip_rect(strip)
	var figure := _speed_figure.get_minimum_size().y + _BAR_PAD_PX
	return Rect2(box.get_center().x - _BAR_PX / 2.0, box.position.y + _BAR_PAD_PX,
			_BAR_PX, box.size.y - 2.0 * _BAR_PAD_PX - figure)


func _horizontal_bar(strip: StringName) -> Rect2:
	return strip_rect(strip).grow(-_BAR_PAD_PX)


## An upright bar filled from its foot to `share`, ruled in tenths, with a
## cyan `mark` across it (a setting) unless NAN.
func _draw_vertical(bar: Rect2, share: float, colour: Color, mark: float) -> void:
	draw_style_box(StationTheme.panel_box(StationTheme.GLASS_COLOUR, StationTheme.GRID_STRONG_COLOUR, 1, 3),
			bar.grow(1.0))
	var high := bar.size.y * clampf(share, 0.0, 1.0)
	draw_rect(Rect2(bar.position.x + 3.0, bar.end.y - high, bar.size.x - 6.0, high), StationTheme.faded(colour, 0.75))
	for i in range(1, 10):
		var y := roundf(bar.position.y + bar.size.y * i / 10.0) + 0.5
		draw_line(Vector2(bar.position.x, y), Vector2(bar.end.x, y), StationTheme.GRID_COLOUR, 1.0)
	if not is_nan(mark):
		var at := bar.end.y - bar.size.y * clampf(mark, 0.0, 1.0)
		draw_rect(Rect2(bar.position.x - 2.0, at - 1.0, bar.size.x + 4.0, 2.0), StationTheme.SELECTED_COLOUR)


## A bar filled from its left to `share`, ruled in tenths, with an amber
## `limit` mark across it (the reach) unless NAN.
func _draw_horizontal(bar: Rect2, share: float, colour: Color, limit: float) -> void:
	draw_style_box(StationTheme.panel_box(StationTheme.GLASS_COLOUR, StationTheme.GRID_STRONG_COLOUR, 1, 3),
			bar.grow(1.0))
	draw_rect(Rect2(bar.position.x, bar.position.y + 3.0, bar.size.x * clampf(share, 0.0, 1.0), bar.size.y - 6.0),
			StationTheme.faded(colour, 0.7))
	for i in range(1, 10):
		var x := roundf(bar.position.x + bar.size.x * i / 10.0) + 0.5
		draw_line(Vector2(x, bar.position.y), Vector2(x, bar.end.y), StationTheme.GRID_COLOUR, 1.0)
	if not is_nan(limit):
		var at := bar.position.x + bar.size.x * clampf(limit, 0.0, 1.0)
		draw_rect(Rect2(at - 1.0, bar.position.y - 2.0, 2.0, bar.size.y + 4.0), StationTheme.CAUTION_COLOUR)


## Elite's nav compass on `canvas`: a glass circle of `radius` round
## `centre` with a ring at half and a cross, and the Course's dot (`place`,
## compass_place()) of `dot_px` radius, filled cyan ahead, a hollow cyan ring
## behind.
static func draw_compass(canvas: CanvasItem, centre: Vector2, radius: float, place: Vector3, dot_px: float) -> void:
	canvas.draw_circle(centre, radius, StationTheme.GLASS_COLOUR)
	canvas.draw_arc(centre, radius, 0.0, TAU, 96, StationTheme.GRID_STRONG_COLOUR, 1.5, true)
	canvas.draw_arc(centre, radius * 0.5, 0.0, TAU, 64, StationTheme.GRID_COLOUR, 1.0, true)
	canvas.draw_line(centre - Vector2(radius, 0.0), centre + Vector2(radius, 0.0), StationTheme.GRID_COLOUR, 1.0)
	canvas.draw_line(centre - Vector2(0.0, radius), centre + Vector2(0.0, radius), StationTheme.GRID_COLOUR, 1.0)
	var dot := compass_dot(place, centre, radius - dot_px - 2.0)
	if dot.ahead:
		canvas.draw_circle(dot.at, dot_px, StationTheme.SELECTED_COLOUR, true, -1.0, true)
	else:
		canvas.draw_arc(dot.at, dot_px - 1.0, 0.0, TAU, 32, StationTheme.SELECTED_COLOUR, dot_px * 0.37, true)
