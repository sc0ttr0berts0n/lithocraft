## The Habitat: an annular room around the Bore, seen only from inside.
## Owns the dive's simulation, advances it, and lets "down" follow the
## felt acceleration it reports. This node's axes are the simulation's
## Habitat frame (DiveSimulation.TOWARD_HEAD is -Z, the Head end cap).
## Dimensions are the prototype's starting values, not commitments.
## The room's root and conductor: it holds the crew's place (the crew member,
## the Arm, the Cockpit, _at()), runs the step, and hands each body of view
## logic that stands on its own to a class it owns: each Station's to its
## StationView (STATIONS), locking on and riding to ArmRiding, the centre dot
## and clicks to CentreDot, a right click's framed panel to PanelFraming,
## the room, Bore and windows to HabitatRoom, the notice to DiveNotices, the
## debug keys to DebugPanel, Esc's settings menu to SettingsMenu
## (docs/conventions/view.md).
extends Node3D

const BORE_RADIUS := 0.8
const OUTER_RADIUS := 3.3
## The Habitat's length along the Bore: its height when the Lithocraft dives
## or climbs. A can of beans, about 1.45 times as tall as it is wide. Its Tail
## end cap is the simulation's Tail, so it is the vessel's length less the Head
## section in front of it (HABITAT_BEHIND_HEAD_M).
const LENGTH := DiveSimulation.VESSEL_LENGTH_M - HABITAT_BEHIND_HEAD_M
## How far along the Bore from the Head end floor the ring of Stations and the
## Arm's rail are: working height for a crew member standing on that floor in
## a dive, and far enough that no Station's screen or key panel reaches the
## floor at any pitch. The rest of the height is empty for now. Since the
## seventh place (#191) a Station hangs just below level on the -X side, and
## its key panel's corner tips toward this floor in a climb before the ring
## slides, so a little more than the 1.3 m of six places.
const RING_ABOVE_HEAD_FLOOR := 1.4
## The same for the Tail end floor, where the ring slides to when a climb
## makes that end the floor. A little more than by the Head end: a Station is
## not its own mirror image (its key panel hangs to one side), and with the
## ring by the Tail end in a shallow dive a key panel's corner would reach
## that floor from any nearer.
const RING_ABOVE_TAIL_FLOOR := 1.45
## Stations pivot this far in from the outer wall: close to it, so the crew
## stand between the Bore and the screen, and far enough in that no corner of
## a screen or key panel reaches the wall at any pitch.
const STATION_HANG := 0.85
## Seven Station positions in order round the ring (see place_angle()); this
## dive uses six. "" is the empty mount where the Fabricator will go: with
## seven places one is straight above the Bore in level running, where no
## screen could face it, so the mount takes it. The Drive sits beside
## Navigation, since steering and the Course go together; Comms beside the
## Bore Station, whose survey it sends up (#191).
## Each: name, hue (its call light's and its name's on the checklist; never
## its screen's, whose colours are StationTheme's), the simulation's name for
## it, its call: tone in hertz and pips per beat, so no two sound alike, and
## the StationView that holds its view logic (null for the empty mount).
const STATIONS := [
	["Reactor", Color("ff7a45"), DiveSimulation.STATION_REACTOR, 220.0, 1, preload("res://view/reactor_station.gd")],
	["Drive", Color("ffd24a"), DiveSimulation.STATION_DRIVE, 294.0, 2, preload("res://view/drive_station.gd")],
	["Navigation", Color("4ad2ff"), DiveSimulation.STATION_NAVIGATION, 494.0, 1, preload("res://view/navigation_station.gd")],
	["Thermal", Color("ff4a6a"), DiveSimulation.STATION_THERMAL, 370.0, 3, preload("res://view/thermal_station.gd")],
	["", Color.GRAY, &"", 0.0, 0, null],
	["Bore Station", Color("b9ff6a"), DiveSimulation.STATION_BORE, 587.0, 2, preload("res://view/bore_station.gd")],
	["Comms", Color("b48cff"), DiveSimulation.STATION_COMMS, 440.0, 3, preload("res://view/comms_station.gd")],
]
## Each press of the faster key multiplies the time rate by this.
const TIME_RATE_STEP := 4.0
## The Arm's rail runs round the Bore this far out from its glass.
const RAIL_GAP := 0.15
## Running along the Bore to the crew member, the rail stops this short of an
## end cap.
const RAIL_END_GAP := 0.2
## The Cockpit, the Drive's seat, right in front of the front window (the
## developer's ruling of 29 November 2026): the seated crew's eyes this far out
## from the Bore's axis, over the middle of the window's ring, and this far
## along it from the Head end cap, nearer it than the ring of Stations so no
## Station's screen is in the view ahead; round the Bore at COCKPIT_ANGLE,
## between the Reactor and the Drive, straight below the Bore when level, so
## the window's ring and the funnel beyond it rise ahead of the seat
## (cockpit_eye()). Nothing of the seat reaches a wall at any roll.
const COCKPIT_RADIUS := 1.6
const COCKPIT_FROM_HEAD_CAP := 0.9
const COCKPIT_ANGLE := -PI / 2.0
## Each end cap's ring of window round the Bore (EndWindow): from this far out
## from the Bore's axis to this far, wide enough that diving or climbing the
## crew stand on it; the end cap's lettering is on the metal rim outside it,
## at HabitatRoom.LETTERING_RADIUS.
const WINDOW_INNER := BORE_RADIUS + 0.15
const WINDOW_OUTER := 2.75
## How quickly the look settles onto a Station's screen while carried, per second.
const LOOK_SETTLE_RATE := 4.0
## The Column inside the Bore glass.
const COLUMN_RADIUS := BORE_RADIUS - 0.08
## How far the Habitat's Head-side wall is behind the Head, in metres: the
## length of the Head section the Column passes through first. A guess for
## play, not a commitment.
const HABITAT_BEHIND_HEAD_M := 3.0
## How close the crew must be to a Station's pivot to work it, in metres.
const STATION_REACH := 2.0
## The actions a held key repeats, at the keyboard's own repeat rate (#173,
## the play test's finding 7): stepping a setting toward a value. Every other
## key acts once a press, so a held Shift or switch never flips back and forth.
## Their controls on a pair of panels repeat while a click holds them (#194,
## CentreDot.repeat_held()).
const REPEATING: Array[StringName] = [&"tune_frequency", &"tune_amplitude"]
## The parts of the room besides the Stations that handle keys of their own
## (`_key_<action>`), with the Habitat itself: what run_key() asks.
const ROOM_KEY_HANDLERS: Array[Script] = [
	preload("res://view/arm_riding.gd"),
	preload("res://view/centre_dot.gd"),
	preload("res://view/debug_panel.gd"),
]
## How far the Head's shudder shakes the crew's view, metres per m/s^2.
const SHUDDER_SHAKE_M := 0.004
## How far slipping grip waves shake the crew's view at full slip, metres.
const SLIP_SHAKE_M := 0.006
## How far a Glide's jet shakes the crew's view at full thrust, metres: the
## hull carrying the jet's thrust, a steadier, harder shake than the slip's.
const GLIDE_SHAKE_M := 0.009

## The start menu, which a dive's end returns to.
const START_MENU := "res://view/start_menu.tscn"

## The Scenario to play, set by the start menu before the Habitat enters the
## tree; the First dive when the Habitat is run on its own.
var scenario: Scenario = null
var _sim: DiveSimulation
var _stations: Array[GimballedStation] = []
## Each Station place's strut from the outer wall, which slides with it.
var _struts: Array[MeshInstance3D] = []
var _drive: DriveStation
var _bore_station: BoreStation
## The Bore Station's analysis head on the Arm's rail, and its laser spot on
## the Column: the Assay of the feature locked on to (#193).
var _analysis_head := AnalysisHead.new()
## Locking on to a feature from the Arm and riding along the Column (#179).
var _riding := ArmRiding.new()
## The room's walls, the Bore and its Column, the end caps' windows and the
## lamps (HabitatRoom).
var _room := HabitatRoom.new()
var _thermal: ThermalStation
var _navigation: NavigationStation
var _cockpit := Cockpit.new()
var _crew := CrewMember.new()
var _arm := new_arm()
## The Stations in use, in order round the ring; the Arm carries to these.
var _in_use: Array[GimballedStation] = []
## The simulation's name for each Station in use (GimballedStation -> StringName).
var _sim_names := {}
## Each Station's view logic (StationView), in order round the ring: its
## screen, its status lines, its keys and clicks.
var _views: Array[StationView] = []
## What runs a key's `_key_<action>(index)`: the first of these that has it.
var _key_handlers: Array[Object] = []
## The centre notice, and what it says as the dive's events come and as it
## ends.
var _notices := DiveNotices.new()
## Sparks, shake and groans while heat wears the hull.
var _hull_feel := HullFeel.new()
## The crew's shake last frame, metres: what the end-of-dive lurch starts from.
var _shake_m := 0.0
## The centre dot: marks what the crew is looking at while the mouse looks,
## and what a click does (CentreDot).
var _dot := CentreDot.new()
## The panel a right click frames (#239), the eye square-on to it.
var _framing := PanelFraming.new()

@onready var _dive_view: DiveView = %DiveView
## The F1 controls, built from the key map.
var _controls := ControlsPanel.new()
## The numpad debug menu (numpad minus); its keys work only while it shows.
var _debug_menu := DebugPanel.new()
## The checklist (Tab): the Orders and the next step.
var _checklist := ChecklistPanel.new()
## The settings menu (Esc, #230): the dive pauses while it is open.
var _settings := SettingsMenu.new()
## The sound of each step of Quiet Ship's shed and restore of the room's
## lamps (HabitatRoom.lights).
var _power_steps := PowerStepSound.new()


func _ready() -> void:
	if scenario == null:
		scenario = Scenario.first_dive()
	_sim = scenario.start()
	_dive_view.attach(_sim)
	# Nothing is drawn over the crew's view (story 52): the overlay is a
	# developer's debug view, the controls a menu.
	_dive_view.visible = false
	_build_controls()
	_build_checklist()
	var slip_sound := SlipSound.new()
	slip_sound.sim = _sim
	add_child(slip_sound)
	var jet_roar := JetRoar.new()
	jet_roar.sim = _sim
	add_child(jet_roar)
	_room.lights.sim = _sim
	add_child(_room.lights)
	add_child(_power_steps)
	_hull_feel.sim = _sim
	_hull_feel.ring_radius = OUTER_RADIUS
	_hull_feel.length = LENGTH
	add_child(_hull_feel)
	_build_room()
	_build_stations()
	_build_riding()
	_key_handlers.append(self)
	_key_handlers.append(_riding)
	_key_handlers.append(_dot)
	_key_handlers.append(_debug_menu)
	_key_handlers.append_array(_views)
	_place_ring()
	# Under the notice, so a notice reads clear of it.
	_build_dot()
	_notices.sim = _sim
	_notices.build($Overlay, STATIONS[0][1])
	# Over the notice: the developer opened it to use it.
	_build_debug_menu()
	# Over everything: the dive is paused under it.
	_build_settings_menu()
	_notices.show([
		"%s: %s" % [scenario.title, scenario.summary],
		"%s the checklist: your orders and what to do next   %s controls" % [
				KeyMap.label(&"toggle_checklist"), KeyMap.label(&"toggle_controls")],
	], DiveNotices.NOTICE_S)
	_crew.bore_radius = BORE_RADIUS
	_crew.outer_radius = OUTER_RADIUS
	_crew.length = LENGTH
	# The player's own, kept between runs and set on the start menu.
	_crew.sensitivity = PlayerSettings.mouse_sensitivity()
	# Start standing on the Head end cap, which is the floor when diving.
	_crew.position = Vector3(0, -(OUTER_RADIUS + BORE_RADIUS) / 2.0, -LENGTH / 2.0 + CrewMember.BODY)
	_crew.basis = Basis.looking_at(Vector3.RIGHT, Vector3.BACK)
	add_child(_crew)
	_framing.build(self)
	var arm_view := ArmView.new()
	arm_view.arm = _arm
	arm_view.rail_radius = BORE_RADIUS + RAIL_GAP
	add_child(arm_view)
	_analysis_head.rail_radius = BORE_RADIUS + RAIL_GAP
	_analysis_head.column_radius = COLUMN_RADIUS
	add_child(_analysis_head)


## The dive's simulation, for a tool that drives the dive as the view does,
## by commands (tools/screenshot).
func simulation() -> DiveSimulation:
	return _sim


## The settings menu over the dive (#230), for a test that opens it.
func settings_menu() -> SettingsMenu:
	return _settings


## The Bore Station's analysis head and its laser spot (#193).
func analysis_head() -> AnalysisHead:
	return _analysis_head


## The strip that draws the Column in the Bore, wrapped round its tube.
func column_strip() -> ColumnStrip:
	return _room.column_strip


## The Glide's melt in the Bore, where it has no Column, and its light.
func bore_melt() -> BoreMelt:
	return _room.bore_melt


## What the front window shows: the Head's chamber, its plasma and the funnel.
func front_window() -> FrontWindow:
	return _room.front_window


## What the aft window shows: the Tail's chamber, the bead and the jet.
func aft_window() -> AftWindow:
	return _room.aft_window


## The ring of window in each end cap, the Head's first, then the Tail's.
func end_windows() -> Array[EndWindow]:
	return _room.end_windows


## The room's lights (HabitatLights), dimming to blue as Quiet Ship sheds them.
func room_lights() -> HabitatLights:
	return _room.lights


## The centre notice and what it says (DiveNotices).
func notices() -> DiveNotices:
	return _notices


## Where the Bore Station hangs now (Habitat frame): the side of the Column
## its features are turned to, so the crew turn from its screen and find them.
func bore_station_place() -> Vector3:
	return _bore_station.station.position


## Where along the Bore (Habitat frame, z) the ring of Stations and the Arm's
## rail are once they have slid this share of the way from the Head end to the
## Tail end (the simulation's station_ring(): 0 is working height above the
## Head end floor, 1 working height above the Tail end floor). The one piece
## of layout data for it: every Station's pivot(), its strut, the Arm from
## new_arm() and the rail drawn for it read this and nothing else places them
## along the axis.
static func ring_z(slid := 0.0) -> float:
	return lerpf(-LENGTH / 2.0 + RING_ABOVE_HEAD_FLOOR, LENGTH / 2.0 - RING_ABOVE_TAIL_FLOOR, slid)


## An Arm on the Habitat's rail: round the Bore, RAIL_GAP out from its glass,
## at ring_z(slid) along it to begin with, free to run along the Bore from
## RAIL_END_GAP short of one end cap to as far short of the other.
static func new_arm(slid := 0.0) -> Arm:
	var run_end := LENGTH / 2.0 - RAIL_END_GAP
	return Arm.new(BORE_RADIUS + RAIL_GAP, ring_z(slid), -run_end, run_end)


## Where along the Bore (Habitat frame, z) the Column that far behind the
## Head is: the one account of where the Habitat sits along the vessel, read
## by everything placed from the simulation's distances along the path.
static func column_z(behind_head: float) -> float:
	return -LENGTH / 2.0 + behind_head - HABITAT_BEHIND_HEAD_M


## How far behind the Head a place along the Bore is: column_z() turned round.
static func behind_head_at(z: float) -> float:
	return z + LENGTH / 2.0 + HABITAT_BEHIND_HEAD_M


## Where the seated crew's eyes are in the Cockpit (Habitat frame): round the
## Bore at COCKPIT_ANGLE, COCKPIT_RADIUS out, COCKPIT_FROM_HEAD_CAP from the
## Head end cap, right in front of its window. It stays there however the
## ring of Stations slides.
static func cockpit_eye() -> Vector3:
	var a := COCKPIT_ANGLE
	return Vector3(cos(a), sin(a), 0) * COCKPIT_RADIUS + Vector3(0, 0, -LENGTH / 2.0 + COCKPIT_FROM_HEAD_CAP)


## Seats the crew member in the Cockpit at once, as the Arm holds them once it
## has carried them there from the Drive. For a tool (tools/screenshot), as
## seat_at().
func seat_in_cockpit() -> void:
	_arm.seat(_drive.stop, _cockpit.pose(), true)
	_crew.hold(_cockpit.pose(), Cockpit.LOOK, 1.0)


## Whether the crew member is in the Cockpit, seated by the Arm.
func in_cockpit() -> bool:
	return _arm.in_seat()


## Seats the crew member at a Station (the simulation's name for it) at once,
## as the Arm holds them once it has carried them there, looking at its
## screen. For a tool that starts at a Station (tools/screenshot); the crew's
## own way there is the Arm.
func seat_at(station: StringName) -> void:
	for index in _in_use.size():
		if _sim_names[_in_use[index]] == station:
			var pose := _in_use[index].pose()
			_arm.seat(index, pose)
			_crew.hold(pose, GimballedStation.pose_look(), 1.0)


## Turns the crew member's look onto a point (Habitat frame), as the mouse
## would; framed (#239), puts the centre dot on it, held on the panel framed;
## would, so the centre dot lies on it. For a tool or a test that points at a
## reading; the crew's own way is the mouse.
func look_onto(point: Vector3) -> void:
	if _framing.is_framed():
		_framing.dot_onto(point)
	else:
		_crew.look_onto(point)


## The mouse's travel, in pixels, once it looks: framed (#239), it moves the
## centre dot across the panel, held on it; otherwise it turns the head
## (CrewMember.look()).
func look(relative: Vector2) -> void:
	if _framing.is_framed():
		_framing.move_dot(relative)
	else:
		_crew.look(relative)


## A right click (#239, CentreDot.toggle_framing()): frames the panel under the
## centre dot at the Station the crew is at, or, framed, lets go; says
## whether a panel is framed after it. What a right click does once the mouse
## looks; for a tool or a test, as look_onto() points.
func frame_under_dot() -> bool:
	return _dot.toggle_framing()


## Whether a panel is framed (#239).
func framed() -> bool:
	return _framing.is_framed()


## Framed, the mouse moves the centre dot, not the head: its travel is taken
## here before the crew member would turn by it.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _framing.is_framed() \
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_framing.move_dot((event as InputEventMouseMotion).relative)
		get_viewport().set_input_as_handled()


## A click from the Arm on the Column (#179, ArmRiding): on a feature in it, locks on to
## it, and the Arm rides along the Bore with it; on the one locked on to, lets
## go of it; anywhere else, nothing. Only while the Arm holds the crew, out of
## the Cockpit. What a click does once the mouse looks; for a tool or a test
## that clicks, as look_onto() points.
func lock_on_under_dot() -> void:
	_riding.lock_on_under_dot()


## Every key goes through the key map: a press runs `_key_<action>(index)` of
## the first binding that applies where the crew stands, so what each screen
## shows is what the key does. A key held down repeats, as the keyboard
## repeats it, only where it runs one of REPEATING (#173).
func _unhandled_input(event: InputEvent) -> void:
	var code := KeyMap.code_of(event)
	var repeat := false
	if code == KEY_NONE:
		code = _repeat_code(event)
		repeat = code != KEY_NONE
	var found := KeyMap.find(code, _wheres())
	if not found.is_empty() and (not repeat or REPEATING.has(found.action)):
		run_key(found.action, found.index)
		_debug_menu.flash(code)


## Runs a key's action, as its key or a click on its control does: the
## `_key_<action>(index)` of the Habitat, or of the Station's view logic
## (StationView) or other part of the room that handles it.
func run_key(action: StringName, index: int) -> void:
	var method := "_key_%s" % action
	for handler in _key_handlers:
		if handler.has_method(method):
			handler.call(method, index)
			return


## The key a keyboard's repeat of a held key is (an echo), or KEY_NONE.
static func _repeat_code(event: InputEvent) -> int:
	var key := event as InputEventKey
	if key == null or not key.pressed or not key.echo:
		return KEY_NONE
	return key.physical_keycode


## Where the crew can work now: anywhere, each Station they are at, and the
## debug menu's keys while it shows.
func _wheres() -> Array:
	var wheres: Array = [KeyMap.ANYWHERE]
	if _arm.in_seat():
		wheres.append(KeyMap.COCKPIT)
	for station in _in_use:
		if _at(station):
			wheres.append(_sim_names[station])
	if _debug_menu.visible:
		wheres.append(KeyMap.DEBUG)
	return wheres


func _key_time_faster(_index: int) -> void:
	_sim.set_time_rate(_sim.time_rate() * TIME_RATE_STEP)


func _key_time_normal(_index: int) -> void:
	_sim.set_time_rate(1.0)


## The master acknowledge: every call now sounding falls silent; the lights
## stay lit.
func _key_acknowledge_calls(_index: int) -> void:
	_sim.acknowledge_calls()


## Back to the start menu once the dive is over and its end has settled into
## its outcome.
func _key_new_dive(_index: int) -> void:
	if not (_sim.surfaced() or _sim.dead()) or _notices.settling():
		return
	_to_start_menu()


## Esc, wherever the crew are (#230): the settings menu, pausing the dive.
## While it is open the paused Habitat hears no keys; the menu hears Esc and
## closes itself (SettingsMenu).
func _key_settings_menu(_index: int) -> void:
	_settings.open()


func _to_start_menu() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(START_MENU)


func _key_toggle_controls(_index: int) -> void:
	_controls.visible = not _controls.visible
	if _controls.visible:
		_debug_menu.visible = false


## The checklist in the upper left; opening it is reading the orders.
func _key_toggle_checklist(_index: int) -> void:
	_checklist.visible = not _checklist.visible
	if _checklist.visible:
		_sim.read_orders()


func _key_toggle_debug(_index: int) -> void:
	_dive_view.visible = not _dive_view.visible


## The numpad debug menu; it and the F1 controls share the lower left, so
## opening one closes the other.
func _key_debug_menu(_index: int) -> void:
	_debug_menu.visible = not _debug_menu.visible
	if _debug_menu.visible:
		_controls.visible = false


## A Station's autopilot let go: its disconnect warning and flashing caption.
func _on_autopilot_off(event: Dictionary) -> void:
	for station in _in_use:
		if _sim_names[station] == event.station:
			station.autopilot_off()


func _physics_process(delta: float) -> void:
	# Paused under the settings menu: the tree takes no steps, nor does a
	# tool or test that steps the Habitat by hand.
	if _settings.is_open():
		return
	# The simulation knows which Stations a crew member is at (for commands
	# that need the crew there); each autopilot's switch alone decides
	# whether its Station steadies itself.
	for station in _in_use:
		_sim.set_attended(_sim_names[station], _at(station))
	# Where along the Column the crew are, for observing what they locked on to.
	_sim.set_crew_behind_head(behind_head_at(_crew.eye().origin.z))
	_thermal.hold(_at(_thermal.station))
	_sim.advance(delta)
	# The Column in the Bore moves smoothly between steps only while the game
	# runs its own; stepped by hand (a tool, a test) it shows the step's own.
	_room.column_strip.interpolate = is_physics_processing()
	_room.column_strip.stepped()
	for event in _sim.take_events():
		match event.type:
			&"stranded": _notices.stranded(event)
			&"hull_failed": _notices.hull_failed(event, _shake_m)
			&"relight_result": _notices.relight_result(event)
			&"paid": _notices.paid(event, _shake_m)
			&"self_destruct_started": _on_self_destruct_started(event)
			&"self_destruct_cancelled": _notices.self_destruct_cancelled(event)
			&"autopilot_off": _on_autopilot_off(event)
			&"power_stepped": _power_steps.play_step(event)
	_notices.fade(delta)
	_show_calls()
	_place_ring()
	var felt := _sim.felt_acceleration()
	var up := -felt.normalized()
	for station in _stations:
		station.follow_up(up, delta)
	_cockpit.follow_up(up, delta)
	_arm.set_seat(_cockpit.pose())
	_riding.ride(up)
	_arm.step(delta, _crew.eye(), _station_poses())
	_analysis_head.step(delta, _sim.assay(), _riding.spot_z,
			_room.column_strip.features_face * TAU, _arm.rail_z())
	if _arm.is_holding():
		# Riding, the look is the crew's own, on the Column.
		var settle := 0.0 if _arm.arrived() or _arm.riding() else 1.0 - exp(-delta * LOOK_SETTLE_RATE)
		var look := Cockpit.LOOK if _arm.seating() else GimballedStation.pose_look()
		_crew.hold(_arm.held_eye(), look, settle)
	else:
		_crew.step(felt, delta)
	_framing.step(delta)
	# The Head's shudder, the grip waves slipping on the wall, and heat
	# wearing the hull are felt. Once the dive is over only its end lurch is,
	# settling to still before the outcome shows. The sparks and groans
	# keep to the wall near the crew, wherever along the Bore they are.
	_hull_feel.step(delta, felt, _crew.position.z)
	_room.step()
	if _sim.surfaced() or _sim.dead():
		_shake_m = _notices.ending_shake(delta)
	else:
		_shake_m = _sim.shudder() * SHUDDER_SHAKE_M + _sim.slip() * SLIP_SHAKE_M \
				+ _hull_feel.shake_metres() + _sim.glide_thrust() * GLIDE_SHAKE_M
	_crew.shake(_shake_m)
	for view in _views:
		view.show(_at(view.station))
	_riding.place_feature_ring()


func _process(delta: float) -> void:
	_navigation.hover(_dot.show(), _dot.pointer())
	_dot.repeat_held(delta, (Input.get_mouse_button_mask() & MOUSE_BUTTON_MASK_LEFT) != 0)


## What lies under the centre dot (CentreDot.under()): {} for no Station
## screen, else {station = the GimballedStation, reading = the index of the
## reading on it in its face().readings, or -1 between readings}.
func under_dot() -> Dictionary:
	return _dot.under()


## A click on a Station's panels (#184, CentreDot.press()): presses the
## control under the centre dot at the Station the crew is at, as its key
## would, and says whether one was pressed. What a click does once the mouse
## looks; for a tool or a test that clicks, as look_onto() points.
func press_under_dot() -> bool:
	return _dot.press()


## Puts the ring of Stations, their struts and the Arm's rail where the
## simulation says the ring has slid to (station_ring()): the one place the
## view moves them along the Bore. A Station stays live as it slides, and
## whether the crew can still reach it is _at()'s to say, each step.
func _place_ring() -> void:
	var z := ring_z(_sim.station_ring())
	for station in _stations:
		station.position.z = z
	for strut in _struts:
		strut.position.z = z
	_arm.slide_to(z)


func _station_poses() -> Array[Transform3D]:
	var poses: Array[Transform3D] = []
	for station in _in_use:
		poses.append(station.pose())
	return poses


## Whether the crew member can work this Station: seated at it by the Arm, or
## standing within reach of it; riding the Arm along the Bore, the Bore
## Station. In the Cockpit, the Drive and only the Drive;
## on the way into it or out, none.
func _at(station: GimballedStation) -> bool:
	# Riding along the Bore facing the Column, the crew work the Bore Station
	# (#179): the Drive halt is to hand wherever they look from.
	if _arm.riding():
		return station == _bore_station.station
	if _arm.seating():
		return _arm.in_seat() and _in_use[_arm.station()] == station
	if _arm.is_holding() and _arm.arrived() and _arm.station() >= 0 \
			and _in_use[_arm.station()] == station:
		return true
	return _crew.position.distance_to(station.position) <= STATION_REACH


## Each Station calls with its own tone and light as urgently as the
## simulation says, and every screen's header strip shows its autopilot and
## its Caution lamps (CautionLamps), its footer the time rate and, while any
## call sounds, the master acknowledge's key.
func _show_calls() -> void:
	var rate := _sim.time_rate()
	var footer := "Time x%d  %s faster %s normal" % [roundi(rate), KeyMap.label(&"time_faster"),
			KeyMap.label(&"time_normal")] if rate > 1.0 \
			else "Time x1  %s faster" % KeyMap.label(&"time_faster")
	for station in _in_use:
		if _sim.call_sounding(_sim_names[station]):
			footer += "  %s acknowledge" % KeyMap.label(&"acknowledge_calls")
			break
	for station in _in_use:
		var named: StringName = _sim_names[station]
		station.set_call(_sim.call_urgency(named), _sim.call_sounding(named), _sim.call_warns(named))
		station.autopilot = _sim.autopilot(_sim_names[station])
		station.footer = footer
		station.show_lamps(CautionLamps.of(_sim, _sim_names[station]))


## Self-destruct has started: the hold that armed it is done, and the notice
## says what it does.
func _on_self_destruct_started(event: Dictionary) -> void:
	_thermal.self_destruct_started()
	_notices.self_destruct_started(event)


## The F1 controls in the lower left, hidden until asked for (story 52),
## each Station's keys headed by its own name.
func _build_controls() -> void:
	_controls.titles[KeyMap.ANYWHERE] = "Anywhere"
	_controls.titles[KeyMap.COCKPIT] = "Cockpit"
	for station in STATIONS:
		_controls.titles[station[2]] = station[0]
	_controls.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_controls.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_controls.offset_left = 16.0
	_controls.offset_bottom = -16.0
	_controls.visible = false
	$Overlay.add_child(_controls)


## The checklist in the upper left, clear of the F1 controls and the debug
## menu, hidden until asked for; each Station named, in the colour language.
func _build_checklist() -> void:
	_checklist.sim = _sim
	for station in STATIONS:
		if station[2] != &"":
			_checklist.stations[station[2]] = station[0]
	_checklist.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_checklist.offset_left = 16.0
	_checklist.offset_top = 16.0
	_checklist.visible = false
	$Overlay.add_child(_checklist)


## The numpad debug menu in the lower left, where the F1 controls go, hidden
## until asked for.
func _build_debug_menu() -> void:
	_debug_menu.sim = _sim
	_debug_menu.overlay = _dive_view
	_debug_menu.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_debug_menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_debug_menu.offset_left = 16.0
	_debug_menu.offset_bottom = -16.0
	_debug_menu.visible = false
	$Overlay.add_child(_debug_menu)


## The settings menu in the middle of the view, hidden until Esc.
func _build_settings_menu() -> void:
	_settings.crew = _crew
	_settings.leave = _to_start_menu
	$Overlay.add_child(_settings)


## The centre dot over the crew's view, and what a click on it does.
func _build_dot() -> void:
	_dot.sim = _sim
	_dot.crew = _crew
	_dot.stations = _in_use
	_dot.column_radius = COLUMN_RADIUS
	_dot.at = _at
	_dot.run_key = run_key
	_dot.riding = _riding
	_dot.framing = _framing
	_framing.crew = _crew
	_framing.arm = _arm
	_framing.at = _at
	_dot.repeating = REPEATING
	_dot.build($Overlay)


## The room's walls, the Bore and its Column, the end caps and their
## windows, and the lamps (HabitatRoom), in the Habitat's shape.
func _build_room() -> void:
	_room.sim = _sim
	_room.outer_radius = OUTER_RADIUS
	_room.bore_radius = BORE_RADIUS
	_room.column_radius = COLUMN_RADIUS
	_room.length = LENGTH
	_room.window_inner = WINDOW_INNER
	_room.window_outer = WINDOW_OUTER
	_room.behind_head_m = HABITAT_BEHIND_HEAD_M
	_room.first_lamp_z = ring_z()
	_room.behind_head_at = behind_head_at
	_room.build(self)


## A Station place's angle round the Bore axis, radians from +X toward +Y.
## The places are spaced evenly and turned half a place off straight down,
## so level no Station hangs straight below the Bore, where its screen could
## not face it: the Reactor and the Drive sit either side of the floor. With
## seven places (#191) the one straight above is the empty mount's.
static func place_angle(place: int) -> float:
	return TAU * (place - 0.5) / STATIONS.size() - PI / 2.0


## Where a Station place's gimbal pivots, STATION_HANG in from the outer wall
## and at ring_z(slid) along the Bore: by the Head end unless the ring has
## slid (see ring_z()).
static func pivot(place: int, slid := 0.0) -> Vector3:
	var a := place_angle(place)
	return Vector3(cos(a), sin(a), 0) * (OUTER_RADIUS - STATION_HANG) + Vector3(0, 0, ring_z(slid))


func _build_stations() -> void:
	for i in STATIONS.size():
		var a := place_angle(i)
		var outward := Vector3(cos(a), sin(a), 0)
		# The strut from the outer wall to the gimbal pivot.
		var strut := MeshInstance3D.new()
		var rod := CylinderMesh.new()
		rod.top_radius = 0.03
		rod.bottom_radius = 0.03
		rod.height = STATION_HANG
		strut.mesh = rod
		strut.material_override = HabitatRoom.surface(Color(0.54, 0.6, 0.64))
		strut.position = outward * (OUTER_RADIUS - STATION_HANG / 2.0) + Vector3(0, 0, ring_z())
		strut.basis = Basis(Vector3.BACK, a - PI / 2.0)
		add_child(strut)
		_struts.append(strut)
		# The rail up the wall its strut slides along, from where the ring
		# hangs by the Head end to where it hangs by the Tail end.
		var rail := MeshInstance3D.new()
		var bar := BoxMesh.new()
		bar.size = Vector3(0.1, 0.06, ring_z(1.0) - ring_z(0.0) + 0.3)
		rail.mesh = bar
		rail.material_override = HabitatRoom.surface(Color(0.54, 0.6, 0.64))
		rail.position = outward * (OUTER_RADIUS - 0.03)
		rail.basis = Basis(Vector3.BACK, a + PI / 2.0)
		add_child(rail)

		var station := GimballedStation.new()
		station.station_name = STATIONS[i][0]
		station.hue = STATIONS[i][1]
		station.call_tone_hz = STATIONS[i][3]
		station.call_pips = STATIONS[i][4]
		station.position = pivot(i)
		var view: StationView = null if STATIONS[i][5] == null else STATIONS[i][5].new()
		# A Station's view logic says whether it is a pair of panels (#184).
		station.paired = view != null and view.paired()
		# Or one wide panel in place of a pair (#246, Navigation's).
		station.wide = station.paired and view.has_method(&"wide") and view.call(&"wide")
		add_child(station)
		_stations.append(station)
		if not station.station_name.is_empty():
			_in_use.append(station)
			_sim_names[station] = STATIONS[i][2]
			station.show_keys(KeyMap.bindings_at(STATIONS[i][2]))
			_build_view(view, station, i)


## Locking on and riding from the Arm (ArmRiding) works with the room's Arm,
## crew member, Column and feature ring and the Bore Station.
func _build_riding() -> void:
	_riding.sim = _sim
	_riding.arm = _arm
	_riding.crew = _crew
	_riding.column_strip = _room.column_strip
	_riding.feature_ring = _room.feature_ring
	_riding.bore_station = _bore_station.station
	_riding.column_radius = COLUMN_RADIUS
	_riding.length = LENGTH
	_riding.column_z = column_z
	_riding.behind_head_at = behind_head_at


## Hands a Station's view logic what it works with and has it build its
## screen; the Habitat keeps the ones it steps or asks of by name.
func _build_view(view: StationView, station: GimballedStation, place: int) -> void:
	view.sim = _sim
	view.station = station
	view.sim_name = STATIONS[place][2]
	view.stop = _in_use.size() - 1
	if view is DriveStation:
		_drive = view
		_cockpit.position = cockpit_eye()
		_drive.cockpit = _cockpit
		_drive.arm = _arm
	elif view is ThermalStation:
		_thermal = view
	elif view is NavigationStation:
		_navigation = view
	elif view is BoreStation:
		_bore_station = view
		_bore_station.drive = _drive
		_bore_station.behind_head_at = behind_head_at
		_bore_station.arm = _arm
		_bore_station.riding = _riding
	view.build(self)
	_views.append(view)
