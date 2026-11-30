## The tunnel behind and the link to the surface: whether the tunnel is open or
## sealed, the porosity trend the Tail is heading into, how fast data goes up
## and why (glass, a Glide's rough walls, or sound), the transmission going up
## (data to send, sent and the rate, as a speed test shows it), what is still
## aboard and what has been paid. Drawn on Comms' own screen (habitat.gd
## `_comms_instrument`, #191) and in the debug overlay. The upload priority
## key cycles the priority at Comms. Its colours are
## StationTheme's: the tunnel open is working (green), sealed or about to be
## a caution (amber), the priority the crew's choice (cyan).
##
## The porosity trend is the Column from the Head back past the Tail. The Tail
## leaves the tunnel behind it, so the Column between the Head and the Tail is
## exactly what the Tail will leave next: a dip below the seal line there is
## the point the tunnel will seal, coming toward the Tail at the vessel's speed.
## Behind the Tail, a strip along the graph's foot shows the tunnel as it was
## left: glass, rough or sealed (TunnelLook).
class_name TunnelPanel
extends Control

## How far behind the Tail the trend is drawn, in metres: the porosity the
## tunnel was made in, for the trend's sake.
const BEHIND_TAIL_M := 30.0
## The lines over the trend (header_lines()): each one's baseline and largest
## size at zoom 1. The graph starts under the last one's foot (graph_rect()),
## so no line lies on the graph or its words (#201).
const HEADER_ROWS := [[18.0, 14], [36.0, 12], [52.0, 12], [68.0, 12], [84.0, 12], [100.0, 12]]
## Porosity at the top of the graph.
const GRAPH_TOP_POROSITY := 0.5
## The graph's axes are labelled (#173, the play test's finding 16): porosity
## up the left, in per cent at its top and foot, named along the axis; metres
## behind the Head along the foot, at the Head, the Tail and the graph's end.
## Their size at zoom 1, and the room between a label and the graph.
const AXIS_FONT := 10
const AXIS_GAP_PX := 3.0
## The least height of the trend's graph at zoom 1: a shorter panel is drawn
## at a smaller zoom (drawn_zoom()).
const GRAPH_LEAST_PX := 50.0
## The room over the graph with no header lines (`header` off), at zoom 1.
const _NO_HEADER_PX := 4.0

const PRIORITY_NAMES := {
	DiveSimulation.UPLOAD_OLDEST_FIRST: "oldest first",
	DiveSimulation.UPLOAD_NEWEST_FIRST: "newest first",
	DiveSimulation.UPLOAD_MOST_VALUABLE_FIRST: "most valuable first",
}

var sim: DiveSimulation
## How much larger than its plain size (the debug overlay's) the panel's text
## and spacing are drawn: above 1 on a Station screen, to be read from the
## Arm's hold.
var zoom := 1.0
## The Station whose screen shows it (the simulation's name): drawn every
## frame while the crew is there, every ScreenPace.UNWATCHED_S while not.
## Empty (the debug overlay): every frame.
var watched_at := &""
## Whether its lines over the trend are drawn (header_lines()): off on Comms'
## LINK close-up (#198), whose readout says them, so the trend has the room.
var header := true
var _pace := ScreenPace.new()
var _tunnel := TunnelLook.new()


func _process(delta: float) -> void:
	if _pace.due_at(delta, sim, watched_at):
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_pace.hurry()


## What the crew can point at: the tunnel and the link, the whole panel
## (StationScreen.instrument_readings()).
func readings() -> Dictionary:
	return {&"tunnel": Rect2(Vector2.ZERO, size)}


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), StationTheme.SCREEN_COLOUR)
	if sim == null:
		return
	var font := get_theme_default_font()
	if header:
		for line: Dictionary in header_lines():
			draw_string(font, line.at, line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, line.points, line.colour)
	_draw_trend(graph_rect(), font)
	_draw_axes(font)


## The lines over the trend, top to bottom, each {text, at (its baseline's
## start, the panel's pixels), points, colour, width (the room it has)}: the
## tunnel, the link, the transmission, what is aboard, the priority and where
## the Tail meets dense rock. Each is drawn whole, its size shrunk from its
## own until it fits its width (fitting_points()), never cut off.
func header_lines() -> Array[Dictionary]:
	var z := drawn_zoom()
	var font := get_theme_default_font()
	var width := maxf(size.x - 16.0 * z, 1.0)
	var sealed := sim.tunnel_sealed()
	var transmission := transmission_line()
	var trend := _trend_line()
	var rows := [
		["TUNNEL %s" % ("SEALED" if sealed else "OPEN"),
				StationTheme.CAUTION_COLOUR if sealed else StationTheme.ENGAGED_COLOUR],
		[link_line(), StationTheme.NOW_COLOUR],
		[transmission[0], transmission[1]],
		[_upload_line(), StationTheme.NOW_COLOUR],
		[_priority_line(), StationTheme.SELECTED_COLOUR],
		[trend[0], trend[1]],
	]
	var lines: Array[Dictionary] = []
	for i in rows.size():
		var row: Array = rows[i]
		lines.append({text = row[0], at = Vector2(8.0, HEADER_ROWS[i][0]) * z,
				points = fitting_points(font, row[0], width, roundi(HEADER_ROWS[i][1] * z)),
				colour = row[1], width = width})
	return lines


## The largest size up to `points` at which `text` is no wider than `width`,
## and never below a third of `points`.
static func fitting_points(font: Font, text: String, width: float, points: int) -> int:
	var fitted := points
	var smallest := maxi(1, points / 3)
	while fitted > smallest \
			and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x > width:
		fitted -= 1
	return fitted


## The zoom the panel is drawn at: `zoom`, less where the panel is too short
## for the lines over the trend, a graph GRAPH_LEAST_PX high and the words
## under it at that size, so a short panel (Comms' under many status lines)
## shrinks them all together rather than lay them over each other (#201).
func drawn_zoom() -> float:
	if size.y <= 0.0:
		return zoom
	var font := get_theme_default_font()
	var last: Array = HEADER_ROWS.back()
	var head: float = last[0] + font.get_descent(last[1]) if header else _NO_HEADER_PX
	var least: float = head + 2.0 * AXIS_GAP_PX + GRAPH_LEAST_PX \
			+ 8.0 + font.get_height(AXIS_FONT) + AXIS_GAP_PX
	return minf(zoom, size.y / least)


## The trend's graph in the panel's pixels: under the header's last line at its
## largest (and its descent), with room at its left for the porosity's scale
## and at its foot for the distance's.
func graph_rect() -> Rect2:
	var z := drawn_zoom()
	var font := get_theme_default_font()
	var points := roundi(AXIS_FONT * z)
	var left := 8.0 * z + font.get_height(points) + AXIS_GAP_PX * z \
			+ font.get_string_size(_top_words(), HORIZONTAL_ALIGNMENT_LEFT, -1, points).x + AXIS_GAP_PX * z
	var last: Array = HEADER_ROWS.back()
	var head: float = last[0] * z + font.get_descent(roundi(last[1] * z)) if header else _NO_HEADER_PX * z
	var top: float = head + 2.0 * AXIS_GAP_PX * z
	var foot := size.y - 8.0 * z - font.get_height(points) - AXIS_GAP_PX * z
	return Rect2(left, top, maxf(size.x - 8.0 * z - left, 1.0), maxf(foot - top, 1.0))


## The words on the graph's axes, each {text, box (the panel's pixels), up
## (written up the screen, along the porosity's axis)}: the porosity at the
## graph's top and foot and the axis's name between; the metres behind the
## Head at the Head and the Tail (each left out where it would crowd the
## others) and the graph's end, which names the axis.
func axis_labels() -> Array:
	var z := drawn_zoom()
	var font := get_theme_default_font()
	var points := roundi(AXIS_FONT * z)
	var high := font.get_height(points)
	var graph := graph_rect()
	var words := func(text: String) -> float:
		return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	var labels := []
	for at in [[_top_words(), graph.position.y], ["0%", graph.end.y - high]]:
		var wide: float = words.call(at[0])
		labels.append({text = at[0], box = Rect2(graph.position.x - AXIS_GAP_PX * z - wide, at[1], wide, high),
				up = false})
	var name := "porosity"
	var along: float = minf(words.call(name), graph.size.y)
	labels.append({text = name, box = Rect2(8.0 * z, graph.get_center().y - along * 0.5, high, along), up = true})
	var foot := graph.end.y + AXIS_GAP_PX * z
	var length := sim.vessel_length() if sim != null else 0.0
	var span := length + BEHIND_TAIL_M
	var head_words := "0 m"
	var end_words := "%d m behind the Head" % roundi(span)
	var head := Rect2(graph.position.x, foot, words.call(head_words), high)
	var end := Rect2(graph.end.x - words.call(end_words), foot, words.call(end_words), high)
	# Where the graph is too narrow for both, the Head's 0 gives way to the
	# axis's name (the graph names the Head at its left).
	if not head.grow(AXIS_GAP_PX * z).intersects(end):
		labels.append({text = head_words, box = head, up = false})
	var tail_words := "%d m" % roundi(length)
	var tail_x := graph.position.x + graph.size.x * length / span
	var tail := Rect2(tail_x - words.call(tail_words) * 0.5, foot, words.call(tail_words), high)
	if not tail.grow(AXIS_GAP_PX * z).intersects(head) and not tail.grow(AXIS_GAP_PX * z).intersects(end):
		labels.append({text = tail_words, box = tail, up = false})
	labels.append({text = end_words, box = end, up = false})
	return labels


## The porosity at the graph's top, in per cent.
static func _top_words() -> String:
	return "%d%%" % roundi(GRAPH_TOP_POROSITY * 100.0)


func _draw_axes(font: Font) -> void:
	var points := roundi(AXIS_FONT * drawn_zoom())
	var ascent := font.get_ascent(points)
	for label: Dictionary in axis_labels():
		var box: Rect2 = label.box
		if label.up:
			# Turned a quarter left: the words run up the screen, their tops
			# toward the panel's left edge.
			draw_set_transform(Vector2(box.position.x + ascent, box.end.y), -PI / 2.0)
			draw_string(font, Vector2.ZERO, label.text, HORIZONTAL_ALIGNMENT_LEFT, box.size.y, points,
					StationTheme.LEGEND_COLOUR)
			draw_set_transform(Vector2.ZERO)
			continue
		draw_string(font, box.position + Vector2(0.0, ascent), label.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				points, StationTheme.LEGEND_COLOUR)


## Porosity of the Column against distance behind the Head, in metres (never
## time: DiveSimulation.column_at() reads the Column by distance, and the
## axis's words say metres behind the Head): the Head at the left, the Tail
## marked, older tunnel to the right. The seal line across it.
func _draw_trend(graph: Rect2, font: Font) -> void:
	var z := drawn_zoom()
	draw_rect(graph, StationTheme.faded(StationTheme.RULE_COLOUR, 0.35))
	var length := sim.vessel_length()
	var span := length + BEHIND_TAIL_M
	var to_x := func(behind: float) -> float: return graph.position.x + graph.size.x * behind / span
	var to_y := func(porosity: float) -> float:
		return graph.end.y - graph.size.y * clampf(porosity / GRAPH_TOP_POROSITY, 0.0, 1.0)

	var samples := maxi(1, int(graph.size.x / 2.0))
	var previous := Vector2.ZERO
	for i in samples + 1:
		var behind := span * i / samples
		var porosity := sim.column_at(behind).porosity
		var point := Vector2(to_x.call(behind), to_y.call(porosity))
		var dense := porosity < sim.seal_porosity()
		if i > 0:
			draw_line(previous, point,
					StationTheme.CAUTION_COLOUR if dense else StationTheme.NOW_COLOUR, 2.0)
		previous = point

	var seal_y: float = to_y.call(sim.seal_porosity())
	draw_line(Vector2(graph.position.x, seal_y), Vector2(graph.end.x, seal_y),
			StationTheme.faded(StationTheme.CAUTION_COLOUR, 0.6), 1.0)
	draw_string(font, Vector2(graph.end.x - 70.0 * z, seal_y - 3.0 * z), "seals below",
			HORIZONTAL_ALIGNMENT_RIGHT, 66.0 * z, roundi(10 * z), StationTheme.CAUTION_COLOUR)
	var tail_x: float = to_x.call(length)
	draw_line(Vector2(tail_x, graph.position.y), Vector2(tail_x, graph.end.y),
			StationTheme.LEGEND_COLOUR, 1.0)
	draw_string(font, Vector2(graph.position.x + 2.0 * z, graph.position.y + 12.0 * z), "Head",
			HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(10 * z), StationTheme.LEGEND_COLOUR)
	draw_string(font, Vector2(tail_x + 3.0 * z, graph.position.y + 12.0 * z), "Tail",
			HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(10 * z), StationTheme.LEGEND_COLOUR)
	_draw_walls(graph, length, span, font)


## The tunnel behind the Tail as it was left (TunnelLook): a strip along the
## graph's foot, glass, rough or sealed, each stretch named where it fits.
func _draw_walls(graph: Rect2, length: float, span: float, font: Font) -> void:
	var z := drawn_zoom()
	var pieces := _tunnel.pieces(sim)
	var y := graph.end.y - 5.0 * z
	var x_at := func(behind: float) -> float: return graph.position.x + graph.size.x * behind / span
	for piece in pieces:
		var near := maxf(sim.distance() - piece.to, length)
		var far := minf(sim.distance() - piece.from, span)
		if far <= near:
			continue
		var from := Vector2(x_at.call(near), y)
		var to := Vector2(x_at.call(far), y)
		TunnelLook.draw(self, from, to, piece.wall, 3.0 * z)
		var word: String = TunnelLook.WORDS.get(piece.wall, "")
		if to.x - from.x > 44.0 * z:
			draw_string(font, Vector2(from.x + 2.0 * z, y - 6.0 * z), word, HORIZONTAL_ALIGNMENT_LEFT,
					to.x - from.x, roundi(10 * z), TunnelLook.colour(piece.wall))


## The link's rate and why it is that: light up a glass-lined tunnel, light
## dimmed by the rough walls of glided stretches (the share that still
## arrives, and how many), or sound through the rock once sealed.
func link_line() -> String:
	var kind := "fast, glass tunnel"
	if sim.tunnel_sealed():
		kind = "slow, through rock"
	elif sim.rough_tunnel_runs() > 0:
		var runs := sim.rough_tunnel_runs()
		kind = "%d%%, %d rough stretch%s" % [roundi(100.0 * sim.link_light_share()), runs,
				"" if runs == 1 else "es"]
	if not sim.uploading():
		return "Link STOPPED %s  (%s)" % [KeyMap.label(&"link"), kind]
	if sim.transmission_paused():
		return "Link PAUSED, Quiet Ship  (%s)" % kind
	var store := "  on the store" if sim.on_emergency_store() else ""
	return "Link %s  %.2f m/s%s" % [kind, sim.link_rate(), store]


## The transmission going up, as [words, colour]: how much of the record has
## gone of all there is to send, at what rate, and how long it has to go;
## held while paused, none while the link is stopped or nothing is aboard.
func transmission_line() -> Array:
	var record := sim.transmission()
	if record == null:
		return ["No transmission: %s" % ("link stopped" if not sim.uploading() else "nothing aboard"),
				StationTheme.LEGEND_COLOUR]
	var sent := sim.transmission_sent()
	var amounts := "%.1f of %.1f m" % [sent, record.length]
	if sim.transmission_paused():
		return ["Held %s, loses nothing" % amounts, StationTheme.SELECTED_COLOUR]
	var rate := sim.link_rate()
	if rate <= 0.0:
		return ["Sending %s  no rate" % amounts, StationTheme.CAUTION_COLOUR]
	return ["Sending %s  %.2f m/s  %s" % [amounts, rate, time_to_go((record.length - sent) / rate)],
			StationTheme.NOW_COLOUR]


## Comms' status lines while the Tail is about to seal the tunnel,
## as [words, meaning] pairs (StationScreen.show_lines()), else none: the seal
## coming, and what it means for the link (the play test's finding 21): the
## light up the open tunnel is lost with the seal, and with it any
## transmission part-way up, so this is the last chance for a fast one.
static func seal_warning(sim: DiveSimulation) -> Array:
	if sim.call_reason(DiveSimulation.STATION_COMMS) != &"tunnel_about_to_seal":
		return []
	return [["TUNNEL SEALS when the Tail leaves this rock", StationTheme.CAUTION],
			["Last chance for a fast transmission", StationTheme.CAUTION]]


## Seconds as a speed test counts them down: seconds, then minutes, then hours.
static func time_to_go(seconds: float) -> String:
	if seconds < 120.0:
		return "%d s" % ceili(seconds)
	if seconds < 7200.0:
		return "%d min" % ceili(seconds / 60.0)
	return "%.1f h" % (seconds / 3600.0)


func _upload_line() -> String:
	# Stretches only: records of features go up the link too, but are counted
	# on the survey panel.
	var up := sim.uploaded_survey().filter(
			func(s: SurveyStretch) -> bool: return not s.is_feature_record()).size()
	var aboard := sim.unsold_survey().filter(
			func(s: SurveyStretch) -> bool: return not s.is_feature_record()).size()
	return "Aboard %d  up %d  paid %.0f" % [aboard, up, sim.paid()]


## How the queue was last sorted (#229: each sort is done once), and the
## key that sorts it.
func _priority_line() -> String:
	return "%s sort · last %s" % [KeyMap.label(&"sort_queue"), PRIORITY_NAMES.get(sim.last_upload_sort(), "?")]


## Where the Tail meets dense Medium, as [words, colour]: the nearest point
## between the Head and the Tail whose porosity is below the seal line.
func _trend_line() -> Array:
	if sim.tunnel_sealed():
		return ["Sealed in", StationTheme.CAUTION_COLOUR]
	var length := sim.vessel_length()
	var behind := length
	while behind > 0.0:
		behind -= 0.25
		if sim.column_at(behind).porosity < sim.seal_porosity():
			return ["Tail in dense rock in %.1f m: will seal" % (length - behind), StationTheme.CAUTION_COLOUR]
	return ["Porosity holds to the Head", StationTheme.NOW_COLOUR]
