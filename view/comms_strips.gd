## Comms' left panel (#198, the ribbon the developer picked, design file 32):
## in the body of its screen's frame, Comms' readings as strips, top to
## bottom, each a box with its name in a narrow column at the left and its
## reading filling the rest, as the prototype has them:
##
##   TRANSMISSION  the record going up and the ribbon of it, lit as it goes,
##                 with how much of it has gone and the rate, speed-test style
##   QUEUE         how many records wait, and the first three in the order
##                 they go up
##   LINK          its mode (LIGHT up the open tunnel, SOUND through the rock,
##                 never chosen) and the metres until the tunnel seals, or
##                 the rate once sealed
##   MESSAGES      how many of surface control's messages are new, and the
##                 newest
##   RESCUE        while stranded: when the rescuers break through, against
##                 the stranding clock
##   STORE         while stranded: the emergency store the link runs on
##
## Clicking a strip selects it (cyan, tagged SEL) and the right panel
## (CommsDetail) shows it close up; this panel keeps that one up to date.
## It reads the simulation and what Comms' crew has picked (CommsStation),
## and keeps no state but its pace. Its writing is Labels under the pair's
## Theme; its colours are StationTheme's.
class_name CommsStrips
extends Control

## The strips' heights at their most, in the panel's pixels (the
## prototype's), by strip; they share less room alike when stranded.
const _HEIGHT_PX := {
	CommsStation.TRANSMISSION: 72.0, CommsStation.QUEUE: 72.0, CommsStation.LINK: 56.0,
	CommsStation.MESSAGES: 64.0, CommsStation.RESCUE: 56.0, CommsStation.STORE: 56.0,
}
## The layout, in the panel's pixels: the gap between strips, a strip's
## padding, its names' column, a body line's height and the figure's size.
const _GAP_PX := 8.0
const _PAD_PX := 8.0
const _NAMES_PX := 118.0
const _LINE_PX := 15.0
const _BIG_FONT := 20
## How much of the transmission one piece of the ribbon stands for, in metres
## of survey, and the most pieces drawn (CommsDetail's ribbon), and the mini
## ribbon's pieces across.
const PIECE_M := 0.05
const PIECES_MOST := 240
const MINI_PIECES := 48

var sim: DiveSimulation
var comms: CommsStation
## The right panel, brought up to date with this one (refresh()).
var detail: CommsDetail

## Each strip's parts, by strip: {pick, name, tag, sub, big, unit, text,
## left, right}.
var _strips := {}
var _pace := ScreenPace.new()


# --- What it reads, as words --------------------------------------------------

## A strip's reading as words, read from the simulation and the crew's picks:
## {sub (under its name), big (its figure), unit (beside it), text (a line or
## a wrapped message), left and right (under a bar), each [words, meaning];
## ribbon (the mini ribbon drawn), bar (a share 0 to 1, or -1 for none) and
## bar_meaning}.
func content(strip: StringName) -> Dictionary:
	var none := ["", StationTheme.NOW]
	var said := {sub = none, big = none, unit = none, text = none, left = none, right = none,
			ribbon = false, bar = -1.0, bar_meaning = StationTheme.NOW}
	match strip:
		CommsStation.TRANSMISSION:
			var record := sim.transmission()
			said.sub = [CommsStation.record_name(record) if record else "nothing waiting", StationTheme.LEGEND]
			if record == null:
				said.text = [_stopped_or_empty(), StationTheme.LEGEND]
			else:
				said.ribbon = true
				said.bar = sim.transmission_sent() / record.length
				said.left = ["%.1f / %.1f m" % [sim.transmission_sent(), record.length], StationTheme.LEGEND]
				said.right = [rate_words(sim), StationTheme.SELECTED if sim.transmission_paused() else StationTheme.LEGEND]
		CommsStation.QUEUE:
			var queue := sim.upload_queue()
			said.sub = ["%d waiting" % queue.size(), StationTheme.LEGEND]
			var lines := PackedStringArray()
			for i in mini(3, queue.size()):
				lines.append("%d. %s" % [i + 1, CommsStation.record_name(queue[i])])
			said.text = ["\n".join(lines) if not lines.is_empty() else "empty", StationTheme.NOW
					if not lines.is_empty() else StationTheme.LEGEND]
		CommsStation.LINK:
			var light := sim.link_mode() == DiveSimulation.LINK_LIGHT
			said.sub = ["LIGHT" if light else "SOUND", StationTheme.NOW if light else StationTheme.CAUTION]
			var seal := sim.metres_to_seal()
			if not is_nan(seal):
				said.big = ["%d" % roundi(seal), StationTheme.CAUTION]
				said.unit = ["m to the seal", StationTheme.LEGEND]
			else:
				said.big = ["%.2f" % sim.link_rate(), StationTheme.NOW if light else StationTheme.CAUTION]
				said.unit = ["m/s %s" % ("up the open tunnel" if light else "through the rock"), StationTheme.LEGEND]
		CommsStation.MESSAGES:
			var count := comms.unread()
			said.sub = ["%d new" % count if count > 0 else "none new",
					StationTheme.SELECTED if count > 0 else StationTheme.LEGEND]
			var messages := sim.surface_messages()
			if not messages.is_empty():
				said.text = [messages.back(), StationTheme.LEGEND]
			elif sim.messages_on_the_way() > 0:
				said.text = ["one coming down the link", StationTheme.LEGEND]
			else:
				said.text = ["nothing yet", StationTheme.LEGEND]
		CommsStation.RESCUE:
			var rescue := sim.rescue_time()
			var clock := sim.stranding_clock()
			said.sub = ["coming", StationTheme.LEGEND]
			said.big = [DiveNotices.duration(rescue), StationTheme.WARNING if clock < rescue else StationTheme.NOW]
			said.unit = ["hull %s" % DiveNotices.duration(clock), StationTheme.LEGEND]
		CommsStation.STORE:
			var share := sim.emergency_store() / sim.emergency_store_capacity()
			said.sub = ["the link runs on it", StationTheme.LEGEND]
			said.bar = share
			said.bar_meaning = StationTheme.CAUTION
			said.left = ["%d%% left" % roundi(share * 100.0), StationTheme.LEGEND]
			said.right = ["link %s" % ("sending" if sim.link_rate() > 0.0 else "quiet"), StationTheme.LEGEND]
	return said


## The link's rate as its strips say it: held by Quiet Ship, stopped, or
## metres of survey a second.
static func rate_words(sim: DiveSimulation) -> String:
	if not sim.uploading():
		return "LINK STOPPED"
	if sim.transmission_paused():
		return "HELD · Quiet Ship"
	return "%.2f m/s" % sim.link_rate()


## How many pieces a record's ribbon has: one for each PIECE_M of it, at
## least a few, at most PIECES_MOST.
static func pieces(record: SurveyStretch) -> int:
	return clampi(ceili(record.length / PIECE_M), 8, PIECES_MOST)


## A ribbon in `rect` on `canvas`: `count` pieces in `columns` columns, the
## share `sent` of them lit as gone (white), the one going cyan, the rest
## dark; the last outlined green, since it is the one that pays.
static func draw_ribbon(canvas: CanvasItem, rect: Rect2, count: int, columns: int, sent: float,
		row_most: float) -> void:
	var rows := ceili(float(count) / columns)
	var wide := rect.size.x / columns
	var high := minf(row_most, rect.size.y / rows)
	var lit := sent * count
	for i in count:
		var cell := Rect2(rect.position + Vector2((i % columns) * wide, (i / columns) * high),
				Vector2(wide, high)).grow(-1.0)
		var colour := StationTheme.GRID_COLOUR
		if i < floori(lit):
			colour = StationTheme.faded(StationTheme.NOW_COLOUR, 0.8)
		elif i < lit:
			colour = StationTheme.faded(StationTheme.SELECTED_COLOUR, 0.9)
		canvas.draw_rect(cell, colour)
	var last := count - 1
	canvas.draw_rect(Rect2(rect.position + Vector2((last % columns) * wide, (last / columns) * high),
			Vector2(wide, high)), StationTheme.ENGAGED_COLOUR, false, 1.5)


## A strip's box: where it lies, in the panel's pixels.
func strip_rect(strip: StringName) -> Rect2:
	var shown := CommsStation.shown_strips(sim)
	var most := 0.0
	for id in shown:
		most += _HEIGHT_PX[id]
	var room := size.y - _GAP_PX * (shown.size() - 1)
	var scale := minf(1.0, room / most) if most > 0.0 else 1.0
	var y := 0.0
	for id in shown:
		var high: float = _HEIGHT_PX[id] * scale
		if id == strip:
			return Rect2(0.0, y, size.x, high)
		y += high + _GAP_PX
	return Rect2()


## Every word on the panel that is showing.
func texts() -> PackedStringArray:
	var words := PackedStringArray()
	for label in labels():
		if label.is_visible_in_tree() and not label.text.is_empty():
			words.append(label.text)
	return words


## Every Label of the panel, showing or not.
func labels() -> Array[Label]:
	var all: Array[Label] = []
	for parts: Dictionary in _strips.values():
		for part in [&"name", &"sub", &"big", &"unit", &"text", &"left", &"right"]:
			all.append(parts[part])
	return all


## The strips' places to click.
func buttons() -> Array[PanelButton]:
	var all: Array[PanelButton] = []
	for parts: Dictionary in _strips.values():
		all.append(parts.pick)
	return all


## What the crew can point at: each strip shown. Its places to click name
## themselves (PanelButton.readings()).
func readings() -> Dictionary:
	var named := {}
	for strip in CommsStation.shown_strips(sim):
		named[StringName("strip_%s" % strip)] = strip_rect(strip)
	return named


## Brings the writing up to the simulation and redraws, here and on the
## right panel: every frame while the crew is at Comms, and at least every
## ScreenPace.UNWATCHED_S while they are not.
func refresh() -> void:
	if sim == null or comms == null:
		return
	_write()
	_place()
	queue_redraw()
	if detail:
		detail.refresh()


# --- Inside -------------------------------------------------------------------

func _init() -> void:
	clip_contents = true
	theme = StationTheme.pair_theme()
	for i in CommsStation.STRIPS.size():
		var strip: StringName = CommsStation.STRIPS[i]
		var pick := PanelButton.new()
		pick.command = {action = &"comms_strip", index = i}
		pick.framed = false
		pick.reading_name = StringName("pick_%s" % strip)
		var parts := {pick = pick, name = Label.new(), sub = Label.new(), big = Label.new(), unit = Label.new(),
				text = Label.new(), left = Label.new(), right = Label.new()}
		_own(parts.name, StationTheme.PANEL_FONT_SMALL + 1, false, StationTheme.TRACKING_WIDE)
		parts.name.text = String(strip).to_upper() if strip != CommsStation.STORE else "STORE"
		_own(parts.sub, StationTheme.PANEL_FONT_SMALL)
		_own(parts.big, _BIG_FONT)
		_own(parts.unit, StationTheme.PANEL_FONT_SMALL)
		_own(parts.text, StationTheme.PANEL_FONT_SMALL)
		parts.text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		parts.text.clip_text = true
		parts.text.text_overrun_behavior = StationScreen.OVERRUN_ELLIPSIS
		parts.sub.clip_text = true
		_own(parts.left, StationTheme.PANEL_FONT_TINY)
		_own(parts.right, StationTheme.PANEL_FONT_TINY)
		_strips[strip] = parts
	# The places to click lie over the writing, later in tree order.
	for parts: Dictionary in _strips.values():
		add_child(parts.pick)


func _own(label: Label, font_size: int, strong := false, tracking := 0) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	StationTheme.dress(label, StationTheme.NOW, font_size, strong, tracking)


func _process(delta: float) -> void:
	if sim != null and _pace.due_at(delta, sim, DiveSimulation.STATION_COMMS):
		refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_pace.hurry()


## Why nothing is going up: the link stopped, or nothing aboard.
func _stopped_or_empty() -> String:
	return "link stopped" if not sim.uploading() else "nothing aboard"


func _write() -> void:
	var shown := CommsStation.shown_strips(sim)
	for strip: StringName in _strips:
		var parts: Dictionary = _strips[strip]
		var on := strip in shown
		for part: Control in parts.values():
			part.visible = on
		if not on:
			continue
		var said := content(strip)
		for part in [&"sub", &"big", &"unit", &"text", &"left", &"right"]:
			var label: Label = parts[part]
			label.text = said[part][0]
			label.theme_type_variation = StationTheme.variation(said[part][1])
		parts.name.theme_type_variation = StationTheme.variation(StationTheme.NOW)


func _place() -> void:
	for strip: StringName in _strips:
		var parts: Dictionary = _strips[strip]
		if not parts.pick.visible:
			continue
		var box := strip_rect(strip)
		var inner := box.grow(-_PAD_PX)
		parts.pick.position = box.position
		parts.pick.size = box.size
		parts.name.position = inner.position
		# The SEL tag (drawn) sits beside the name; the sub-line under them.
		var tag := tag_rect(strip)
		var below := maxf(parts.name.get_minimum_size().y, tag.end.y - inner.position.y if strip == comms.selected_strip
				else 0.0)
		parts.sub.position = inner.position + Vector2(0.0, below + 2.0)
		parts.sub.size = Vector2(_NAMES_PX - 4.0, _LINE_PX)
		var body := _body(box)
		var big_size: Vector2 = parts.big.get_minimum_size()
		var big_shown: bool = not parts.big.text.is_empty()
		parts.big.position = Vector2(body.position.x, body.get_center().y - big_size.y / 2.0)
		parts.unit.position = Vector2(body.position.x + (big_size.x + 6.0 if big_shown else 0.0),
				parts.big.position.y + big_size.y - parts.unit.get_minimum_size().y - 2.0)
		var under := _bar_rect(box)
		parts.left.position = Vector2(body.position.x, under.end.y + 1.0)
		parts.right.position = Vector2(body.end.x - parts.right.get_minimum_size().x, under.end.y + 1.0)
		parts.text.position = body.position
		parts.text.size = body.size
		# A message wraps onto as many lines as the strip holds.
		parts.text.max_lines_visible = maxi(1, floori(body.size.y / _LINE_PX))


## Where a strip's SEL tag lies: beside its name where the names' column
## has room, else under it.
func tag_rect(strip: StringName) -> Rect2:
	var parts: Dictionary = _strips[strip]
	var name_box := Rect2(parts.name.position, parts.name.get_minimum_size())
	var tag := Rect2(name_box.end.x + 4.0, name_box.position.y + 3.0, 26.0, 12.0)
	if tag.end.x > strip_rect(strip).position.x + _PAD_PX + _NAMES_PX:
		tag.position = Vector2(name_box.position.x, name_box.end.y + 1.0)
	return tag


## A strip's reading's room: right of its names, inside its padding.
func _body(box: Rect2) -> Rect2:
	var inner := box.grow(-_PAD_PX)
	return Rect2(inner.position.x + _NAMES_PX, inner.position.y, inner.size.x - _NAMES_PX, inner.size.y)


## Where a strip's mini ribbon lies: the top of its body.
func _ribbon_rect(box: Rect2) -> Rect2:
	var body := _body(box)
	return Rect2(body.position, Vector2(body.size.x, minf(18.0, body.size.y * 0.4)))


## Where a strip's bar lies: under the mini ribbon, or at its body's middle.
func _bar_rect(box: Rect2) -> Rect2:
	var body := _body(box)
	var top := _ribbon_rect(box).end.y + 4.0
	return Rect2(body.position.x, minf(top, body.end.y - 20.0), body.size.x, 5.0)


func _draw() -> void:
	if sim == null or comms == null:
		return
	var font := StationTheme.font(true, StationTheme.TRACKING)
	for strip in CommsStation.shown_strips(sim):
		var box := strip_rect(strip)
		var picked := strip == comms.selected_strip
		draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.PANEL_COLOUR, 0.0),
				StationTheme.SELECTED_COLOUR if picked else StationTheme.GRID_STRONG_COLOUR), box)
		if picked:
			var tag := tag_rect(strip)
			draw_rect(tag, StationTheme.SELECTED_COLOUR)
			draw_string(font, tag.position + Vector2(3.0, 10.0), "SEL", HORIZONTAL_ALIGNMENT_LEFT, -1,
					StationTheme.PANEL_FONT_TAG, StationTheme.SCREEN_COLOUR)
		var said := content(strip)
		if said.ribbon:
			var record := sim.transmission()
			var ribbon := _ribbon_rect(box)
			draw_rect(ribbon, StationTheme.GLASS_COLOUR)
			draw_ribbon(self, ribbon, MINI_PIECES, MINI_PIECES, sim.transmission_sent() / record.length,
					ribbon.size.y)
		if said.bar >= 0.0:
			_draw_bar(_bar_rect(box), said.bar, StationTheme.colour(said.bar_meaning))


## A bar filled to `share`, as the prototypes draw one: a slim box on the
## glass.
func _draw_bar(bar: Rect2, share: float, colour: Color) -> void:
	draw_style_box(StationTheme.panel_box(StationTheme.GLASS_COLOUR, StationTheme.GRID_STRONG_COLOUR, 1, 3),
			bar.grow(1.0))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(share, 0.0, 1.0), bar.size.y)),
			StationTheme.faded(colour, 0.75))
