## Comms' view logic (StationView, #191): its tunnel panel, its status lines
## (the link and surface control's messages) and its keys.
class_name CommsStation
extends StationView

## Upload priorities in the order the U key cycles them.
const UPLOAD_PRIORITIES: Array[StringName] = [
	DiveSimulation.UPLOAD_OLDEST_FIRST,
	DiveSimulation.UPLOAD_MOST_VALUABLE_FIRST,
	DiveSimulation.UPLOAD_NEWEST_FIRST,
]
## The most of surface control's messages the status lines show, the newest.
const COMMS_MESSAGES_SHOWN := 3
## The most lines the newest message wraps onto, cut past them; each older
## one keeps to one (#201), so one long message never shrinks the other lines
## to the least size.
const COMMS_NEWEST_LINES := 3


## Comms' instrument until its panels (#198): the tunnel and the porosity
## trend the Tail is heading into (story 26), the link's mode and rate, the
## transmission and the upload priority (TunnelPanel), moved off the Bore
## Station with the link (#191).
func build(_room: Node3D) -> void:
	var tunnel := TunnelPanel.new()
	tunnel.sim = sim
	tunnel.zoom = PANEL_ZOOM
	tunnel.watched_at = DiveSimulation.STATION_COMMS
	station.screen().set_instrument(tunnel)


func show(_at: bool) -> void:
	station.show_lines(status_lines(sim))


## Comms' status lines (#191): the link's mode (the tunnel's physics, never
## chosen) and the warning before it changes; stranded, the rescue's
## progress; and surface control's newest messages, with any still coming
## down the link. Plain reading of the simulation, so a test can read it.
static func status_lines(sim: DiveSimulation) -> Array:
	var lines := []
	if sim.link_mode() == DiveSimulation.LINK_LIGHT:
		lines.append(["Link LIGHT up the open tunnel", StationTheme.ENGAGED])
	else:
		lines.append(["Link SOUND through the rock: a trickle", StationTheme.CAUTION])
	lines.append_array(TunnelPanel.seal_warning(sim))
	if sim.stranded():
		lines.append(["Rescue cutting down: here in %s" % DiveNotices.duration(sim.rescue_time()), StationTheme.NOW])
	var messages := sim.surface_messages()
	var shown := messages.slice(maxi(0, messages.size() - COMMS_MESSAGES_SHOWN))
	for i in shown.size():
		lines.append(message_line(shown[i], i == shown.size() - 1))
	if sim.messages_on_the_way() > 0:
		lines.append(["Surface control: a message coming down the link", StationTheme.LEGEND])
	elif messages.is_empty():
		lines.append(["Surface control: nothing yet", StationTheme.LEGEND])
	return lines


## One of surface control's messages as a status line: the newest wraps onto
## up to COMMS_NEWEST_LINES lines, an older one keeps to one, each cut with an
## ellipsis past them (StationScreen.show_lines()).
static func message_line(text: String, newest: bool) -> Array:
	return ["Surface: " + text, StationTheme.NOW, COMMS_NEWEST_LINES if newest else 1]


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
