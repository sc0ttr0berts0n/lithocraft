## Comms' right panel (#198, the ribbon the developer picked, design file
## 32): the selected strip (CommsStation.selected_strip) close up, with its
## controls, on the pair's StationPanel beside the strips (CommsStrips), whose
## pace it keeps (CommsStrips.refresh()).
##
##   TRANSMISSION  the record going up as a ribbon of pieces, lit as each
##                 goes, the last (outlined green) the one that pays; how
##                 much has gone as a share, the rate and the time to go,
##                 speed-test style; for a few seconds after a record is
##                 paid, "PAID · its name" in green. LINK STOP / START and
##                 the autopilot.
##   QUEUE         every record waiting, in the order the link sends them,
##                 the first marked; click one to select it for MOVE, and
##                 drag it to where it should go (CommsStation.follow_drag());
##                 ORDER cycles the priorities, which re-sort it.
##   LINK          the porosity the Tail is heading into and the tunnel left
##                 behind (TunnelPanel, without its lines); its mode, never
##                 chosen, its rate and why, the metres until the tunnel
##                 seals, and the warning while it is about to.
##   MESSAGES      the message selected (the newest until one is) whole, as
##                 long as it runs, and the others under it, one line each,
##                 newest first, to click; READ marks the oldest unread read.
##   RESCUE        while stranded: the rescue's time against the stranding
##                 clock, red when the clock runs out first.
##   STORE         while stranded: the emergency store, and that stopping the
##                 link keeps it.
##
## It reads the simulation and what Comms' crew has picked, and keeps no
## state. Its writing is Labels under the pair's Theme; its colours are
## StationTheme's.
class_name CommsDetail
extends Control

## The most queue rows and other messages it lists.
const QUEUE_ROWS_MOST := 12
const MESSAGE_ROWS_MOST := 8
## The layout, in the panel's pixels (the prototype's CSS pixels): the
## title's row, the gaps, a picture's height (the ribbon, the tunnel), a
## figure's row with its caption, a line's, and a queue row's.
const _TITLE_PX := 15.0
const _GAP_PX := 8.0
const _PICTURE_PX := 150.0
const _FIGURE_ROW_PX := 66.0
const _LINE_PX := 16.0
const _ROW_PX := 24.0
## The ribbon's pieces across, and its rows' most height.
const _RIBBON_COLUMNS := 40
const _RIBBON_ROW_PX := 16.0
## The sizes a whole message is written at, largest first: the first at
## which it fits its room.
const _MESSAGE_SIZES: Array[int] = [13, 12, 11, 10, 9]

var sim: DiveSimulation
var comms: CommsStation

var _title := Label.new()
var _subtitle := Label.new()
var _tunnel := TunnelPanel.new()
## The figures under a picture, each {figure, unit, caption}.
var _figures: Array[Dictionary] = []
var _note := Label.new()
var _caption := Label.new()
var _ribbon_words := Label.new()
## QUEUE's rows, each {pick, name, amount}.
var _rows: Array[Dictionary] = []
## MESSAGES': the one shown whole, its heading, and the others' rows, each
## {pick, text}.
var _message_head := Label.new()
var _message := Label.new()
var _others: Array[Dictionary] = []
var _link := PanelButton.for_key("LINK STOP / START", &"link")
var _autopilot := PanelButton.for_key("AUTOPILOT", &"autopilot_comms")
var _move_name := PanelButton.group_name("MOVE")
var _move_up := PanelButton.for_key("↑", &"queue_move", 0)
var _move_down := PanelButton.for_key("↓", &"queue_move", 1)
var _order := PanelButton.for_key("ORDER", &"upload_priority")
var _read := PanelButton.for_key("READ", &"read_message")
## The MOVE group's box, as last placed.
var _group := Rect2()


# --- What it shows ------------------------------------------------------------

## The close-up's title and what it says under it, for the selected strip.
func heading() -> Array[String]:
	match comms.selected_strip:
		CommsStation.QUEUE:
			return ["Queue", "drag to reorder · the top goes first"]
		CommsStation.LINK:
			return ["The link", "its mode follows the tunnel · never chosen"]
		CommsStation.MESSAGES:
			return ["Surface control", "the Checklist stays on Tab"]
		CommsStation.RESCUE:
			return ["Rescue", "down the open tunnel, through the sealed length"]
		CommsStation.STORE:
			return ["Emergency store", "what the link runs on while stranded"]
	return ["Transmission", "a record pays only once all of it has gone"]


## The figures under the picture for the selected strip, each [figure, unit,
## caption, meaning].
func figures() -> Array:
	match comms.selected_strip:
		CommsStation.TRANSMISSION:
			var record := sim.transmission()
			if record == null:
				return []
			var sent := sim.transmission_sent()
			var rate := sim.link_rate()
			var to_go := TunnelPanel.time_to_go((record.length - sent) / rate) + " to go" if rate > 0.0 else "no rate"
			return [["%d%%" % floori(sent / record.length * 100.0), "",
					"%.1f of %.1f m · pays at 100%%" % [sent, record.length], StationTheme.NOW],
				["%.2f" % rate, "m/s", "%s · %s" % [_how_it_goes(), to_go],
					StationTheme.NOW if rate > 0.0 else StationTheme.CAUTION]]
		CommsStation.LINK:
			var light := sim.link_mode() == DiveSimulation.LINK_LIGHT
			var seal := sim.metres_to_seal()
			return [["LIGHT" if light else "SOUND", "", "up the open tunnel" if light else "through the sealed rock",
					StationTheme.NOW if light else StationTheme.CAUTION],
				["%.2f" % sim.link_rate(), "m/s", _rate_why(), StationTheme.NOW],
				["—" if is_nan(seal) else "%d" % roundi(seal), "" if is_nan(seal) else "m",
					("sealed" if sim.tunnel_sealed() else "no dense rock in the Column") if is_nan(seal)
					else "until the Tail seals it", StationTheme.LEGEND if is_nan(seal) else StationTheme.CAUTION]]
		CommsStation.RESCUE:
			var rescue := sim.rescue_time()
			var clock := sim.stranding_clock()
			return [[DiveNotices.duration(rescue), "", "until the rescuers break through", StationTheme.NOW],
				[DiveNotices.duration(clock), "", "the stranding clock (Thermal's)",
					StationTheme.WARNING if clock < rescue else StationTheme.NOW]]
		CommsStation.STORE:
			var share := sim.emergency_store() / sim.emergency_store_capacity()
			return [["%d%%" % roundi(share * 100.0), "", "of the emergency store left", StationTheme.CAUTION],
				[CommsStrips.rate_words(sim), "", "the link draws on it while it sends", StationTheme.NOW]]
	return []


## The line under the figures, as [words, meaning]: the seal's warning, the
## rescue's verdict, or none.
func note() -> Array:
	match comms.selected_strip:
		CommsStation.TRANSMISSION, CommsStation.LINK:
			if not TunnelPanel.seal_warning(sim).is_empty():
				return ["THE TUNNEL SEALS SOON · THE LINK DROPS TO SOUND · SEND WHAT MATTERS FIRST",
						StationTheme.CAUTION]
		CommsStation.RESCUE:
			if sim.stranding_clock() < sim.rescue_time():
				return ["THE CLOCK RUNS OUT FIRST", StationTheme.WARNING]
			return ["the rescue wins at this cooling · the last transmission still goes up on the store",
					StationTheme.ENGAGED]
		CommsStation.STORE:
			return ["stop the link to keep the store for a relight", StationTheme.LEGEND]
	return ["", StationTheme.NOW]


## TRANSMISSION's flash for PAID_SAID_S after a record is paid, the
## prototype's: "PAID · COLUMN 90–100 m · SAND"; "" when none was just paid.
func paid_words() -> String:
	var record := comms.just_paid()
	return "PAID · %s" % CommsStation.record_name(record) if record else ""


## QUEUE's caption: the order in force and what has been paid.
func queue_caption() -> String:
	var order: String = "the crew's order" if sim.upload_priority() == DiveSimulation.UPLOAD_CREW_ORDER \
			else TunnelPanel.PRIORITY_NAMES.get(sim.upload_priority(), "?")
	return "%s · click a record to select it · paid %.0f" % [order, sim.paid()]


## The whole message shown, as its words; "" with none arrived.
func message_text() -> String:
	var place := comms.shown_message()
	return sim.surface_messages()[place] if place >= 0 else ""


## The Label the shown message is written in, whole.
func message_label() -> Label:
	return _message


## Every word on the panel that is showing, its controls' among them.
func texts() -> PackedStringArray:
	var words := PackedStringArray()
	for label in labels():
		if label.is_visible_in_tree() and not label.text.is_empty():
			words.append(label.text)
	return words


## Every Label of the panel, showing or not, its controls' among them.
func labels() -> Array[Label]:
	var all: Array[Label] = [_title, _subtitle, _note, _caption, _ribbon_words, _message_head, _message, _move_name]
	for figure in _figures:
		all.append_array([figure.figure, figure.unit, figure.caption])
	for row in _rows:
		all.append_array([row.name, row.amount])
	for row in _others:
		all.append(row.text)
	for button in buttons():
		all.append_array(button.labels())
	return all


## Its controls, the rows to click first.
func buttons() -> Array[PanelButton]:
	var all: Array[PanelButton] = []
	for row in _rows:
		all.append(row.pick)
	for row in _others:
		all.append(row.pick)
	all.append_array([_link, _autopilot, _move_up, _move_down, _order, _read])
	return all


## The queue's rows as shown, each {record, rect (the panel's pixels)}.
func queue_rows() -> Array[Dictionary]:
	var shown: Array[Dictionary] = []
	if comms.selected_strip != CommsStation.QUEUE:
		return shown
	var queue := sim.upload_queue()
	for i in _rows.size():
		if _rows[i].pick.visible and i < queue.size():
			shown.append({record = queue[i], rect = _rows[i].pick.get_rect()})
	return shown


## Where the picture lies: the ribbon or the tunnel.
func picture_rect() -> Rect2:
	return Rect2(0.0, _TITLE_PX + _GAP_PX, size.x, _PICTURE_PX)


## What the crew can point at: the picture. Its rows and controls name
## themselves (PanelButton.readings()).
func readings() -> Dictionary:
	return {&"comms_detail": picture_rect()}


## Brings the writing up to the simulation and redraws: as the strips
## refresh.
func refresh() -> void:
	if sim == null or comms == null:
		return
	_write()
	_place()
	queue_redraw()


# --- Inside -------------------------------------------------------------------

func _init() -> void:
	clip_contents = true
	_own(_title, StationTheme.PANEL_FONT_SMALL, true, StationTheme.TRACKING_WIDE)
	_own(_subtitle, StationTheme.PANEL_FONT_TINY, false, StationTheme.TRACKING_WIDE)
	_own(_note, StationTheme.PANEL_FONT_SMALL)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_own(_caption, StationTheme.PANEL_FONT_SMALL)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_own(_ribbon_words, StationTheme.PANEL_FONT_TINY)
	_ribbon_words.text = "the last piece (green) is the one that pays"
	_tunnel.header = false
	_tunnel.visible = false
	_tunnel.watched_at = DiveSimulation.STATION_COMMS
	add_child(_tunnel)
	for i in 3:
		var figure := {figure = Label.new(), unit = Label.new(), caption = Label.new()}
		_own(figure.figure, StationTheme.PANEL_FONT_FIGURE)
		_own(figure.unit, StationTheme.PANEL_FONT_UNIT)
		_own(figure.caption, StationTheme.PANEL_FONT_SMALL)
		_figures.append(figure)
	_own(_message_head, StationTheme.PANEL_FONT_TINY, false, StationTheme.TRACKING)
	_own(_message, _MESSAGE_SIZES[0])
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in QUEUE_ROWS_MOST:
		var pick := PanelButton.new()
		pick.command = {action = &"queue_row", index = i}
		pick.framed = false
		pick.reading_name = StringName("%s%d" % [CommsStation.QUEUE_ROW, i])
		var row := {pick = pick, name = Label.new(), amount = Label.new()}
		_own(row.name, StationTheme.PANEL_FONT_SMALL)
		row.name.clip_text = true
		_own(row.amount, StationTheme.PANEL_FONT_TINY)
		_rows.append(row)
	for i in MESSAGE_ROWS_MOST:
		var pick := PanelButton.new()
		pick.command = {action = &"message_pick", index = 0}
		pick.framed = false
		pick.reading_name = StringName("message_%d" % i)
		var row := {pick = pick, text = Label.new()}
		_own(row.text, StationTheme.PANEL_FONT_SMALL)
		row.text.clip_text = true
		row.text.text_overrun_behavior = StationScreen.OVERRUN_ELLIPSIS
		_others.append(row)
	_own(_move_name, StationTheme.PANEL_FONT_TINY, false, StationTheme.TRACKING)
	_move_name.text = "MOVE"
	_move_up.in_group = true
	_move_down.in_group = true
	# The places to click lie over the writing, later in tree order.
	for button in buttons():
		add_child(button)


func _ready() -> void:
	_tunnel.sim = sim


func _own(label: Label, font_size: int, strong := false, tracking := 0) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	StationTheme.dress(label, StationTheme.NOW, font_size, strong, tracking)


func _mean(label: Label, meaning: StringName) -> void:
	label.theme_type_variation = StationTheme.variation(meaning)


## How the transmission goes up now, in words.
func _how_it_goes() -> String:
	if not sim.uploading():
		return "LINK STOPPED"
	if sim.transmission_paused():
		return "HELD by Quiet Ship, loses nothing"
	return "by light up the open tunnel" if sim.link_mode() == DiveSimulation.LINK_LIGHT \
			else "by sound through the rock"


## Why the link's rate is what it is (TunnelPanel.link_line()'s reasons).
func _rate_why() -> String:
	if not sim.uploading():
		return "STOPPED"
	if sim.transmission_paused():
		return "held by Quiet Ship"
	if sim.tunnel_sealed():
		return "slow, through rock"
	if sim.rough_tunnel_runs() > 0:
		var runs := sim.rough_tunnel_runs()
		return "%d%% of the light, %d rough stretch%s" % [roundi(100.0 * sim.link_light_share()), runs,
				"" if runs == 1 else "es"]
	return "fast, glass tunnel"


func _write() -> void:
	var strip := comms.selected_strip
	var said := heading()
	_title.text = said[0].to_upper()
	_subtitle.text = said[1].to_upper()
	_mean(_subtitle, StationTheme.LEGEND)
	var shown_figures := figures()
	for i in _figures.size():
		var figure: Dictionary = _figures[i]
		var on := i < shown_figures.size()
		for part: Label in figure.values():
			part.visible = on
		if on:
			var row: Array = shown_figures[i]
			figure.figure.text = row[0]
			figure.unit.text = row[1]
			figure.caption.text = row[2]
			_mean(figure.figure, row[3])
			_mean(figure.unit, StationTheme.LEGEND)
			_mean(figure.caption, StationTheme.LEGEND)
	var noted := note()
	_note.text = noted[0]
	_mean(_note, noted[1])
	_tunnel.sim = sim
	_tunnel.visible = strip == CommsStation.LINK
	_ribbon_words.visible = strip == CommsStation.TRANSMISSION and sim.transmission() != null
	_mean(_ribbon_words, StationTheme.LEGEND)
	_caption.text = ""
	if strip == CommsStation.QUEUE:
		_caption.text = queue_caption()
	elif strip == CommsStation.TRANSMISSION and sim.transmission() == null:
		_caption.text = "nothing going up: %s" % ("link stopped" if not sim.uploading() else "nothing aboard")
	_mean(_caption, StationTheme.LEGEND)
	if strip == CommsStation.TRANSMISSION and comms.just_paid() != null:
		_caption.text = paid_words()
		_mean(_caption, StationTheme.ENGAGED)
	_write_queue(strip == CommsStation.QUEUE)
	_write_messages(strip == CommsStation.MESSAGES)
	_link.visible = strip in [CommsStation.TRANSMISSION, CommsStation.LINK, CommsStation.STORE]
	_link.set_state(true, sim.uploading(), StationTheme.ENGAGED)
	_autopilot.visible = strip == CommsStation.TRANSMISSION
	_autopilot.set_state(true, sim.autopilot(DiveSimulation.STATION_COMMS), StationTheme.ENGAGED)
	var queue_on := strip == CommsStation.QUEUE
	_move_name.visible = queue_on
	_mean(_move_name, StationTheme.LEGEND)
	var place := comms.selected_place()
	_move_up.visible = queue_on
	_move_down.visible = queue_on
	_move_up.set_state(place > 0, false)
	_move_down.set_state(place >= 0 and place < sim.upload_queue().size() - 1, false)
	_order.visible = queue_on
	var order: String = "CREW'S" if sim.upload_priority() == DiveSimulation.UPLOAD_CREW_ORDER \
			else TunnelPanel.PRIORITY_NAMES.get(sim.upload_priority(), "?").to_upper()
	_order.set_words("ORDER: %s" % order, KeyMap.label(&"upload_priority"))
	_read.visible = strip == CommsStation.MESSAGES
	_read.set_state(comms.unread() > 0, comms.unread() > 0)


func _write_queue(on: bool) -> void:
	var queue: Array = []
	if on:
		queue = sim.upload_queue()
	var place := comms.selected_place()
	for i in _rows.size():
		var row: Dictionary = _rows[i]
		var shown: bool = on and i < queue.size()
		for part: Control in row.values():
			part.visible = shown
		if not shown:
			continue
		var record: SurveyStretch = queue[i]
		row.name.text = "%d. %s" % [i + 1, CommsStation.record_name(record)]
		var sent := sim.transmission_sent() if record == sim.transmission() else 0.0
		row.amount.text = "%.1f/%.1f m" % [sent, record.length]
		_mean(row.name, StationTheme.SELECTED if i == place else StationTheme.NOW)
		_mean(row.amount, StationTheme.LEGEND)


func _write_messages(on: bool) -> void:
	var messages := sim.surface_messages()
	var shown := comms.shown_message() if on else -1
	_message_head.visible = on
	_message.visible = on
	_message_head.text = ""
	_message.text = ""
	if on:
		if shown >= 0:
			_message_head.text = "SURFACE CONTROL · %d OF %d%s" % [shown + 1, messages.size(),
					"" if comms.is_read(shown) else " · NEW"]
			_message.text = messages[shown]
		elif sim.messages_on_the_way() > 0:
			_message.text = "A message is coming down the link."
		else:
			_message.text = "Nothing from surface control yet."
		_mean(_message_head, StationTheme.LEGEND if shown < 0 or comms.is_read(shown) else StationTheme.SELECTED)
		_mean(_message, StationTheme.NOW)
	# The others, newest first, the shown one left out.
	var others: Array[int] = []
	if on:
		for place in range(messages.size() - 1, -1, -1):
			if place != shown:
				others.append(place)
	for i in _others.size():
		var row: Dictionary = _others[i]
		var row_on := i < others.size()
		row.pick.visible = row_on
		row.text.visible = row_on
		if not row_on:
			continue
		row.pick.command = {action = &"message_pick", index = others[i]}
		row.text.text = messages[others[i]]
		_mean(row.text, StationTheme.LEGEND if comms.is_read(others[i]) else StationTheme.NOW)


func _place() -> void:
	_title.position = Vector2.ZERO
	_subtitle.position = Vector2(size.x - _subtitle.get_minimum_size().x, 2.0)
	var strip := comms.selected_strip
	var y := _TITLE_PX + _GAP_PX
	if strip in [CommsStation.TRANSMISSION, CommsStation.LINK]:
		_tunnel.position = picture_rect().position
		_tunnel.size = picture_rect().size
		_ribbon_words.position = picture_rect().end - _ribbon_words.get_minimum_size() - Vector2(6.0, 4.0)
		y = picture_rect().end.y + _GAP_PX
	y = _place_figures(y)
	if not _note.text.is_empty():
		_note.position = Vector2(0.0, y)
		_note.size = Vector2(size.x, 0.0)
		y += _note.get_line_count() * _LINE_PX + 4.0
	var controls_top := size.y - PanelButton.HEIGHT_PX
	_caption.size = Vector2(size.x, 0.0)
	if strip in [CommsStation.QUEUE, CommsStation.MESSAGES]:
		# A list fills the panel down to its caption and controls at the foot.
		if strip == CommsStation.QUEUE:
			_place_queue(y, controls_top)
		else:
			_place_messages(y, controls_top)
		_caption.position = Vector2(0.0, controls_top - _GAP_PX - maxf(_caption.get_line_count(), 1) * _LINE_PX)
	else:
		# Else the controls follow the readout, as the prototype's do.
		if strip == CommsStation.STORE:
			y += 20.0  # The store's bar (_draw()).
		_caption.position = Vector2(0.0, y)
		if not _caption.text.is_empty():
			y += _caption.get_line_count() * _LINE_PX
		controls_top = minf(controls_top, y + _GAP_PX)
	_place_controls(controls_top)


## The figures side by side from `y`, shrunk together until the row fits;
## returns the foot of their row.
func _place_figures(y: float) -> float:
	var shown := _figures.filter(func(f: Dictionary) -> bool: return f.figure.visible)
	if shown.is_empty():
		return y
	var font_size := StationTheme.PANEL_FONT_FIGURE
	while font_size > StationTheme.PANEL_FONT_UNIT:
		for figure: Dictionary in shown:
			figure.figure.add_theme_font_size_override(&"font_size", font_size)
		if _figures_width(shown) <= size.x:
			break
		font_size -= 2
	var x := 0.0
	var gap := (size.x - _figures_width(shown)) / maxf(shown.size() - 1, 1)
	gap = clampf(gap, 16.0, 48.0)
	for figure: Dictionary in shown:
		var big: Vector2 = figure.figure.get_minimum_size()
		figure.figure.position = Vector2(x, y)
		figure.unit.position = Vector2(x + big.x + 4.0, y + big.y - figure.unit.get_minimum_size().y - 4.0)
		figure.caption.position = Vector2(x, y + big.y)
		x += _figure_width(figure) + gap
	var tallest := 0.0
	for figure: Dictionary in shown:
		tallest = maxf(tallest, figure.figure.get_minimum_size().y + _LINE_PX)
	return y + tallest + _GAP_PX


func _figures_width(shown: Array) -> float:
	var wide := 0.0
	for figure: Dictionary in shown:
		wide += _figure_width(figure)
	return wide + 16.0 * (shown.size() - 1)


## A figure's width: its figure and unit, or its caption, the wider.
func _figure_width(figure: Dictionary) -> float:
	var top: float = figure.figure.get_minimum_size().x + (4.0 + figure.unit.get_minimum_size().x
			if not figure.unit.text.is_empty() else 0.0)
	return maxf(top, figure.caption.get_minimum_size().x)


## The queue's rows from `y` down to the caption over `foot`.
func _place_queue(y: float, foot: float) -> float:
	var room := foot - _GAP_PX - 2.0 * _LINE_PX - y
	var fit := floori(room / _ROW_PX)
	for i in _rows.size():
		var row: Dictionary = _rows[i]
		if i >= fit:
			for part: Control in row.values():
				part.visible = false
			continue
		var rect := Rect2(0.0, y + i * _ROW_PX, size.x, _ROW_PX - 3.0)
		row.pick.position = rect.position
		row.pick.size = rect.size
		var amount: Vector2 = row.amount.get_minimum_size()
		row.amount.position = Vector2(rect.end.x - amount.x - 8.0, rect.get_center().y - amount.y / 2.0)
		row.name.position = Vector2(26.0, rect.get_center().y - row.name.get_minimum_size().y / 2.0)
		row.name.size = Vector2(row.amount.position.x - 34.0, row.name.get_minimum_size().y)
	return y + fit * _ROW_PX


## The whole message from `y`, at the largest size at which it fits over the
## others' rows, then the others, down to `foot`.
func _place_messages(y: float, foot: float) -> void:
	_message_head.position = Vector2(0.0, y)
	y += _LINE_PX
	var others := _others.filter(func(r: Dictionary) -> bool: return r.pick.visible).size()
	var room := foot - _GAP_PX - y - mini(others, 3) * _ROW_PX
	_message.position = Vector2(0.0, y)
	_message.size = Vector2(size.x, 0.0)
	for font_size in _MESSAGE_SIZES:
		_message.add_theme_font_size_override(&"font_size", font_size)
		_message.size = Vector2(size.x, 0.0)
		if message_height() <= room:
			break
	_message.size = Vector2(size.x, message_height())
	y += message_height() + _GAP_PX
	for i in _others.size():
		var row: Dictionary = _others[i]
		if not row.pick.visible:
			continue
		if y + _ROW_PX > foot - _GAP_PX:
			row.pick.visible = false
			row.text.visible = false
			continue
		var rect := Rect2(0.0, y, size.x, _ROW_PX - 3.0)
		row.pick.position = rect.position
		row.pick.size = rect.size
		row.text.position = Vector2(8.0, rect.get_center().y - row.text.get_minimum_size().y / 2.0)
		row.text.size = Vector2(size.x - 16.0, row.text.get_minimum_size().y)
		y += _ROW_PX


## The whole message's height as wrapped at its size and the panel's width.
func message_height() -> float:
	return _message.get_line_count() * _message.get_line_height()


func _place_controls(top: float) -> void:
	var x := 0.0
	for button: PanelButton in [_link, _autopilot, _order, _read]:
		if not button.visible:
			continue
		# Its lit words may be wider than its unlit: placed again to fit.
		button.set_words(button.words(), button.key_text())
		button.size = Vector2(button.get_combined_minimum_size().x, PanelButton.HEIGHT_PX)
		button.position = Vector2(x, top)
		x += button.size.x + 6.0
	_group = Rect2()
	if _move_up.visible:
		var name_wide := _move_name.get_minimum_size().x + 16.0
		_move_name.position = Vector2(x + 8.0, top + (PanelButton.HEIGHT_PX - _move_name.get_minimum_size().y) / 2.0)
		var bx := x + name_wide
		for button in [_move_up, _move_down]:
			button.size = Vector2(button.get_combined_minimum_size().x, PanelButton.HEIGHT_PX)
			button.position = Vector2(bx, top)
			bx += button.size.x
		_group = Rect2(x, top, bx - x, PanelButton.HEIGHT_PX)


func _draw() -> void:
	if sim == null or comms == null:
		return
	var strip := comms.selected_strip
	if strip == CommsStation.TRANSMISSION:
		var plot := picture_rect()
		draw_style_box(StationTheme.panel_box(StationTheme.GLASS_COLOUR, StationTheme.GRID_STRONG_COLOUR, 1, 3), plot)
		var record := sim.transmission()
		if record == null:
			PlasmaDisplay.draw_caption(self, plot.get_center() - Vector2(40.0, 0.0), "QUEUE EMPTY"
					if sim.uploading() else "LINK STOPPED", StationTheme.LEGEND_COLOUR)
		else:
			var inner := Rect2(plot.position + Vector2(2.0, 2.0), plot.size - Vector2(4.0, 24.0))
			CommsStrips.draw_ribbon(self, inner, CommsStrips.pieces(record), _RIBBON_COLUMNS,
					sim.transmission_sent() / record.length, _RIBBON_ROW_PX)
	if strip == CommsStation.QUEUE:
		_draw_queue()
	if strip == CommsStation.MESSAGES:
		for row in _others:
			if row.pick.visible:
				draw_style_box(StationTheme.panel_box(StationTheme.faded(StationTheme.PANEL_COLOUR, 0.0),
						StationTheme.GRID_STRONG_COLOUR), row.pick.get_rect())
	if strip == CommsStation.STORE:
		var share := sim.emergency_store() / sim.emergency_store_capacity()
		var bar := Rect2(0.0, _caption.position.y - 20.0, size.x, 8.0)
		draw_style_box(StationTheme.panel_box(StationTheme.GLASS_COLOUR, StationTheme.GRID_STRONG_COLOUR, 1, 3),
				bar.grow(1.0))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(share, 0.0, 1.0), bar.size.y)),
				StationTheme.faded(StationTheme.CAUTION_COLOUR, 0.75))
	if _group.size.x > 0.0:
		PanelButton.draw_group(self, _group)


## Each queue row's box (the first edged white, the selected cyan), its grip,
## and while a record is carried the line where it would go.
func _draw_queue() -> void:
	var place := comms.selected_place()
	var grip_font := StationTheme.font()
	for i in _rows.size():
		var row: Dictionary = _rows[i]
		if not row.pick.visible:
			continue
		var rect: Rect2 = row.pick.get_rect()
		var edge := StationTheme.GRID_STRONG_COLOUR
		if i == place:
			edge = StationTheme.SELECTED_COLOUR
		elif i == 0:
			edge = StationTheme.faded(StationTheme.NOW_COLOUR, 0.5)
		draw_style_box(StationTheme.panel_box(StationTheme.GLASS_COLOUR, edge), rect)
		draw_string(grip_font, Vector2(8.0, rect.get_center().y + 4.0), "⋮⋮", HORIZONTAL_ALIGNMENT_LEFT, -1,
				StationTheme.PANEL_FONT_SMALL, StationTheme.LEGEND_COLOUR)
	if comms.held_record != null and comms.drop_place >= 0 and comms.drop_place < _rows.size():
		var target: Rect2 = _rows[comms.drop_place].pick.get_rect()
		var from := sim.upload_queue().find(comms.held_record)
		var y := target.position.y - 2.0 if comms.drop_place <= from else target.end.y + 1.0
		draw_line(Vector2(0.0, y), Vector2(size.x, y), StationTheme.SELECTED_COLOUR, 2.0)
