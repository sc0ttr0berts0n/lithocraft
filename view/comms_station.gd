## Comms' view logic (StationView): its pair of panels (#198, the ribbon
## the developer picked, design file 32), what the crew has picked on them,
## and its keys and clicks.
##
## The pair works as the Reactor's: readings as strips on the left
## (CommsStrips), clicking one selects it, the right panel is its close-up
## with its controls (CommsDetail), and the keys act on what is selected.
## What is picked (the strip, a record in the queue, one of surface control's
## messages) and which messages have been read are the crew's, kept here, not
## the simulation's.
##
## A record is dragged in QUEUE as the centre dot drags anything: the click
## on its row picks it up, and wherever the dot is when the mouse button
## comes up is where it goes (follow_drag()).
class_name CommsStation
extends StationView

## Upload priorities in the order the U key cycles them; the crew's own
## order (dragging) is left by U for the first of them.
const UPLOAD_PRIORITIES: Array[StringName] = [
	DiveSimulation.UPLOAD_OLDEST_FIRST,
	DiveSimulation.UPLOAD_MOST_VALUABLE_FIRST,
	DiveSimulation.UPLOAD_NEWEST_FIRST,
]
## The strips, top to bottom: the transmission going up, the queue of
## records waiting, the link, surface control's messages; while stranded,
## the rescue coming and the emergency store the link runs on.
const TRANSMISSION := &"transmission"
const QUEUE := &"queue"
const LINK := &"link"
const MESSAGES := &"messages"
const RESCUE := &"rescue"
const STORE := &"store"
const STRIPS: Array[StringName] = [TRANSMISSION, QUEUE, LINK, MESSAGES, RESCUE, STORE]
## A queue row's reading name is this and its place (CommsDetail).
const QUEUE_ROW := "queue_row_"

## The strip selected: its close-up is the right panel.
var selected_strip := TRANSMISSION
## The record selected in QUEUE (the MOVE keys move it), or null.
var selected_record: SurveyStretch = null
## The record picked up by a click on its row, carried while the mouse
## button is held, or null.
var held_record: SurveyStretch = null
## Where in the queue a carried record would go now, or -1.
var drop_place := -1
## Which of surface control's messages the close-up shows whole, by its
## place in surface_messages(); -1 for the newest.
var selected_message := -1

## The places in surface_messages() of the messages the crew has read.
var _read := {}
## The Habitat, asked what lies under the centre dot while a record is
## carried.
var _room: Node3D


func paired() -> bool:
	return true


## Comms' pair of panels (#198): the strips on the left, in the body of its
## screen (CommsStrips), and the selected strip's close-up on the right
## (CommsDetail), which the strips keep up to date.
func build(room: Node3D) -> void:
	_room = room
	var strips := CommsStrips.new()
	strips.sim = sim
	strips.comms = self
	var detail := CommsDetail.new()
	detail.sim = sim
	detail.comms = self
	strips.detail = detail
	station.screen().set_instrument(strips)
	station.right_panel().set_instrument(detail)


## Its panels fold out while the crew is at it; a stranded strip selected
## gives way to TRANSMISSION once relit; a carried record follows the dot.
func show(at: bool) -> void:
	station.set_open(at)
	if not selected_strip in shown_strips(sim):
		selected_strip = TRANSMISSION
	if held_record != null:
		follow_drag(Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT), _place_under_dot())


## The strips shown now: RESCUE and STORE only while stranded.
static func shown_strips(sim: DiveSimulation) -> Array[StringName]:
	var shown: Array[StringName] = [TRANSMISSION, QUEUE, LINK, MESSAGES]
	if sim.stranded():
		shown.append_array([RESCUE, STORE])
	return shown


## A survey record as the queue names it: a stretch of Column by where it
## runs and its rock, an assay's record by its feature, a target's by its
## label.
static func record_name(record: SurveyStretch) -> String:
	if record.target != &"":
		return "TARGET %s" % String(record.target).to_upper()
	if record.is_feature_record():
		return "ASSAY · %s" % String(record.feature_kind).replace("_", " ").to_upper()
	return "COLUMN %d–%d m · %s" % [floori(record.start), ceili(record.end()),
			String(record.medium_name).replace("_", " ").to_upper()]


## Where the selected record stands in the queue now, or -1.
func selected_place() -> int:
	return sim.upload_queue().find(selected_record) if selected_record != null else -1


## The message the close-up shows whole: the one selected, else the newest;
## -1 with none arrived.
func shown_message() -> int:
	var count := sim.surface_messages().size()
	return selected_message if selected_message >= 0 and selected_message < count else count - 1


func is_read(place: int) -> bool:
	return _read.has(place)


## How many of surface control's messages have arrived and not been read.
func unread() -> int:
	var count := 0
	for place in sim.surface_messages().size():
		if not _read.has(place):
			count += 1
	return count


## A carried record, each step while it is: with the button `held`, the
## place in the queue under the dot (`place`, -1 for none) is where it would
## go; let go over a place, it moves there (DiveSimulation.move_in_queue()),
## and over none it stays.
func follow_drag(held: bool, place: int) -> void:
	if held_record == null:
		return
	if held:
		drop_place = place
		return
	var from := sim.upload_queue().find(held_record)
	if place >= 0 and from >= 0 and place != from:
		sim.move_in_queue(from, place)
	held_record = null
	drop_place = -1


## The queue row under the centre dot on this Station's panels, or -1.
func _place_under_dot() -> int:
	if _room == null or not _room.has_method(&"under_dot"):
		return -1
	var under: Dictionary = _room.call(&"under_dot")
	if under.is_empty() or under.station != station:
		return -1
	var name := String(station.instrument(under.reading))
	return int(name.trim_prefix(QUEUE_ROW)) if name.begins_with(QUEUE_ROW) else -1


## A click on a strip: it is selected, its close-up on the right.
func _key_comms_strip(index: int) -> void:
	if index >= 0 and index < STRIPS.size() and STRIPS[index] in shown_strips(sim):
		selected_strip = STRIPS[index]


## A click on a record's row in QUEUE: it is selected, and picked up to drag.
func _key_queue_row(index: int) -> void:
	var queue := sim.upload_queue()
	if index < 0 or index >= queue.size():
		return
	selected_record = queue[index]
	held_record = queue[index]
	drop_place = index


## The selected record one place up / down the queue.
func _key_queue_move(index: int) -> void:
	var place := selected_place()
	var to := place + (-1 if index == 0 else 1)
	if place >= 0 and to >= 0 and to < sim.upload_queue().size():
		sim.move_in_queue(place, to)


## A click on one of surface control's messages: shown whole, and read.
func _key_message_pick(index: int) -> void:
	if index >= 0 and index < sim.surface_messages().size():
		selected_message = index
		_read[index] = true


## The oldest unread message shown whole and read.
func _key_read_message(_index: int) -> void:
	for place in sim.surface_messages().size():
		if not _read.has(place):
			_key_message_pick(place)
			return


## Which survey goes up the link first, cycling through UPLOAD_PRIORITIES.
func _key_upload_priority(_index: int) -> void:
	var next := (UPLOAD_PRIORITIES.find(sim.upload_priority()) + 1) % UPLOAD_PRIORITIES.size()
	sim.set_upload_priority(UPLOAD_PRIORITIES[next])


## Stop or start the link. While stranded it runs on the emergency store, so
## stopping it keeps the store for a relight.
func _key_link(_index: int) -> void:
	sim.set_uploading(not sim.uploading())


func _key_autopilot_comms(_index: int) -> void:
	_switch_autopilot()
