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

## The sorts in the order the U key goes round them, each sorting the queue
## once (#229): the next after the one last asked for, so the first press
## sorts most valuable first.
const SORTS: Array[StringName] = [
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
## How long, in dive seconds, TRANSMISSION's close-up says a record was paid
## (the prototype's "PAID · name").
const PAID_SAID_S := 4.0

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
## The transmission and what had been paid at the last step, to see a record
## paid (follow_paid()); the record last paid by the link and when.
var _was_sending: SurveyStretch = null
var _was_paid := 0.0
var _paid_record: SurveyStretch = null
var _paid_at := -INF


func paired() -> bool:
	return true


## Comms' pair of panels (#198): the strips on the left, in the body of its
## screen (CommsStrips), and the selected strip's close-up on the right
## (CommsDetail), which the strips keep up to date. Comms has no autopilot
## (#229), so its header strip has no autopilot word.
func build(room: Node3D) -> void:
	_room = room
	station.screen().show_autopilot(sim.has_autopilot(sim_name))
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
## gives way to TRANSMISSION once relit; a carried record follows the dot; a
## record the link has just paid for is noted (follow_paid()).
func show(at: bool) -> void:
	follow_paid()
	station.set_open(at)
	if not selected_strip in shown_strips(sim):
		selected_strip = TRANSMISSION
	if held_record != null:
		follow_drag(Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT), _place_under_dot())


## Notes a record paid since the last step: the pay went up while the
## record that was going up is going no longer. Read from what the
## simulation already answers (transmission(), paid()), each O(1), so no
## event is needed; pay that comes at the surface has no transmission going.
func follow_paid() -> void:
	var sending := sim.transmission()
	var paid := sim.paid()
	if paid > _was_paid and _was_sending != null and sending != _was_sending:
		_paid_record = _was_sending
		_paid_at = sim.dive_time()
	_was_sending = sending
	_was_paid = paid


## The record the link has paid for within the last PAID_SAID_S, or null.
func just_paid() -> SurveyStretch:
	var since := sim.dive_time() - _paid_at
	return _paid_record if since >= 0.0 and since < PAID_SAID_S else null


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


## The sort U does next: the one after the sort last asked for, round SORTS.
static func next_sort(sim: DiveSimulation) -> StringName:
	return SORTS[(SORTS.find(sim.last_upload_sort()) + 1) % SORTS.size()]


## Sorts the queue once, by next_sort(); the crew's order holds after it.
func _key_sort_queue(_index: int) -> void:
	sim.sort_upload_queue(next_sort(sim))


## Stop or start the link. While stranded it runs on the emergency store, so
## stopping it keeps the store for a relight.
func _key_link(_index: int) -> void:
	sim.set_uploading(not sim.uploading())

