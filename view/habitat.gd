## The Habitat: an annular room around the Bore, seen only from inside.
## Owns the dive's simulation, advances it, and lets "down" follow the
## felt acceleration it reports. This node's axes are the simulation's
## Habitat frame (DiveSimulation.TOWARD_HEAD is -Z, the Head end cap).
## Dimensions are the prototype's starting values, not commitments.
extends Node3D

const BORE_RADIUS := 0.8
const OUTER_RADIUS := 3.3
## The Habitat's length along the Bore: its height when the Lithocraft dives
## or climbs. A can of beans, about 1.45 times as tall as it is wide.
const LENGTH := 9.6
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
## The room's ribs round the outer wall are this far apart along the Bore, and
## its lamps on the Bore's axis this far apart.
const RIB_SPACING := 0.8
const LAMP_SPACING := 2.4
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
## it, and its call: tone in hertz and pips per beat, so no two sound alike.
const STATIONS := [
	["Reactor", Color("ff7a45"), DiveSimulation.STATION_REACTOR, 220.0, 1],
	["Drive", Color("ffd24a"), DiveSimulation.STATION_DRIVE, 294.0, 2],
	["Navigation", Color("4ad2ff"), DiveSimulation.STATION_NAVIGATION, 494.0, 1],
	["Thermal", Color("ff4a6a"), DiveSimulation.STATION_THERMAL, 370.0, 3],
	["", Color.GRAY, &"", 0.0, 0],
	["Bore Station", Color("b9ff6a"), DiveSimulation.STATION_BORE, 587.0, 2],
	["Comms", Color("b48cff"), DiveSimulation.STATION_COMMS, 440.0, 3],
]
## Each press of the faster key multiplies the time rate by this.
const TIME_RATE_STEP := 4.0
## How much one press moves the Course at Navigation, or the Drive's
## override, and the Drive's power and steering effort.
const PITCH_STEP := 15.0
const HEADING_STEP := 15.0
## Navigation: one press swings the Beam's aim this far off the vessel's axis,
## degrees, as a Course step swings the Course.
const AIM_STEP := 15.0
## The Course's pitch for dive, level and climb (the keys 1, 2, 3).
const PITCHES: Array[float] = [90.0, 0.0, -90.0]
const POWER_STEP := 0.1
const EFFORT_STEP := 0.1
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
## at LETTERING_RADIUS.
const WINDOW_INNER := BORE_RADIUS + 0.15
const WINDOW_OUTER := 2.75
const LETTERING_RADIUS := 3.05
## A roll key pressed where the vessel cannot roll: how long its notice shows.
const ROLL_NOTICE_S := 4.0
## How quickly the look settles onto a Station's screen while carried, per second.
const LOOK_SETTLE_RATE := 4.0
## The centre dot's size in pixels, and how bright it is off a reading and on one.
const DOT_PX := 6.0
const DOT_OFF_READING := Color(1, 1, 1, 0.45)
const DOT_ON_READING := Color(1, 1, 1, 0.95)
## The Column inside the Bore glass.
const COLUMN_RADIUS := BORE_RADIUS - 0.08
## How far the Habitat's Head-side wall is behind the Head, in metres: the
## length of the Head section the Column passes through first. A guess for
## play, not a commitment.
const HABITAT_BEHIND_HEAD_M := 3.0
## Resolution of the Column's surface texture. LENGTH times this should be a
## whole number of pixels so the texture spans the Bore exactly.
const COLUMN_PIXELS_PER_METRE := 125.0
## How much one press moves the heat split at the Thermal Station.
const HEAT_SPLIT_STEP := 0.1
## How close the crew must be to a Station's pivot to work it, in metres.
const STATION_REACH := 2.0
## How much one press tunes the selected channel's Counter-wave: its
## frequency as a share of itself, its amplitude outright.
const FREQUENCY_STEP := 0.02
const AMPLITUDE_STEP := 0.02
## The actions a held key repeats, at the keyboard's own repeat rate (#173,
## the play test's finding 7): stepping a setting toward a value. Every other
## key acts once a press, so a held Shift or switch never flips back and forth.
const REPEATING: Array[StringName] = [&"tune_frequency", &"tune_amplitude"]
## How far the Head's shudder shakes the crew's view, metres per m/s^2.
const SHUDDER_SHAKE_M := 0.004
## How far slipping grip waves shake the crew's view at full slip, metres.
const SLIP_SHAKE_M := 0.006
## How far a Glide's jet shakes the crew's view at full thrust, metres: the
## hull carrying the jet's thrust, a steadier, harder shake than the slip's.
const GLIDE_SHAKE_M := 0.009
## How long a passing notice stays on screen, in seconds.
const NOTICE_S := 8.0
## Hull creep as the Thermal screen shows it, percent of the hull a minute,
## per unit of hull_creep_rate() (a share of the hull a second).
const PERCENT_PER_MIN := 100.0 * 60.0
## Upload priorities in the order Comms' U key cycles them.
const UPLOAD_PRIORITIES: Array[StringName] = [
	DiveSimulation.UPLOAD_OLDEST_FIRST,
	DiveSimulation.UPLOAD_MOST_VALUABLE_FIRST,
	DiveSimulation.UPLOAD_NEWEST_FIRST,
]
## How much larger than in the debug overlay the Bore Station's survey panel
## and Comms' tunnel panel are drawn on their screens, to be read from the
## Arm's hold.
const BORE_PANEL_ZOOM := 1.7
## The most of surface control's messages Comms' status lines show, the newest.
const COMMS_MESSAGES_SHOWN := 3
## The most lines the newest message wraps onto on Comms' screen, cut past
## them; each older one keeps to one (#201), so one long message never shrinks
## the other lines to the least size.
const COMMS_NEWEST_LINES := 3
## The status lines each Station's screen usually shows under its instrument:
## what its pictures' viewports are sized for (StationScreen.body_size()).
const NAVIGATION_LINES := 7
## Metres a press of Navigation's Glide keys lengthens or shortens the plot.
const GLIDE_STEP_M := 50.0
## The debug menu's steps: wear per press (hull or Head), and time skipped.
const DEBUG_WEAR_STEP := 0.1
const DEBUG_SKIP_S := 300.0

## The start menu, which a dive's end returns to.
const START_MENU := "res://view/start_menu.tscn"

## The Scenario to play, set by the start menu before the Habitat enters the
## tree; the First dive when the Habitat is run on its own.
var scenario: Scenario = null
var _sim: DiveSimulation
## Drive Station settings: they hold when the crew walks away. The Course
## (Navigation's) and any override are read from the simulation.
var _power_setting := 0.0
var _effort_setting := 1.0
var _stations: Array[GimballedStation] = []
## Each Station place's strut from the outer wall, which slides with it.
var _struts: Array[MeshInstance3D] = []
var _reactor: GimballedStation
var _drive: GimballedStation
var _bore_station: GimballedStation
var _comms: GimballedStation
## A ring on the Bore glass that rides along with the feature being observed.
var _feature_ring: MeshInstance3D
## The Bore Station's analysis head on the Arm's rail, and its laser spot on
## the Column: the Assay of the feature locked on to (#193).
var _analysis_head := AnalysisHead.new()
## Where along the Bore (z) the feature locked on to is this frame, or NAN
## (_locked_on_z(), worked out once a frame in _ride_the_arm()).
var _locked_z := NAN
## The strip that draws the Column in the Bore.
var _column_strip: ColumnStrip
## The Column tube's material, and the melt a Glide leaves in its place.
var _column_look: ShaderMaterial
var _bore_melt := BoreMelt.new()
## The view through the Head end cap's window (#181), and each end cap's ring
## of glass, the Head's first.
var _front_window := FrontWindow.new()
## The view through the Tail end cap's window (#182): the Column's end melting
## and the spiral bead it is laid as, or a Glide's jet.
var _aft_window := AftWindow.new()
var _end_windows: Array[EndWindow] = []
var _thermal: GimballedStation
## Thermal Station setting: share of heat sent into the Column.
var _heat_split := 0.0
## True while the crew holds K at Thermal to arm self-destruct.
var _holding_self_destruct := false
var _navigation: GimballedStation
var _cockpit := Cockpit.new()
var _crew := CrewMember.new()
var _arm := new_arm()
## The Stations in use, in order round the ring; the Arm carries to these.
var _in_use: Array[GimballedStation] = []
## The simulation's name for each Station in use (GimballedStation -> StringName).
var _sim_names := {}
## The centre notice: where the dive stands (a stranding, a death, the
## breakdown of what a dive was paid) or a passing word.
var _notice: Label
## Seconds left showing a passing notice; 0 while the notice stays until
## replaced, or none shows.
var _notice_left := 0.0
## Sparks, shake and groans while heat wears the hull.
var _hull_feel := HullFeel.new()
## The end of a dive: the lurch that settles to still, then the outcome
## sentence over the breakdown, held in _outcome_lines until the view is still.
var _outcome_screen := OutcomeScreen.new()
var _outcome_lines: Array = []
## The crew's shake last frame, metres: what the end-of-dive lurch starts from.
var _shake_m := 0.0
## The centre dot: marks what the crew is looking at while the mouse looks.
var _dot: Panel
## Navigation's point cloud, which the centre dot hovers (#175).
var _scan_view: ScanDisplay

@onready var _dive_view: DiveView = %DiveView
## The F1 controls, built from the key map.
var _controls := ControlsPanel.new()
## The numpad debug menu (numpad minus); its keys work only while it shows.
var _debug_menu := DebugPanel.new()
## The checklist (Tab): the Orders and the next step.
var _checklist := ChecklistPanel.new()
## The room's lamps and ambient light, dimming to blue as Quiet Ship sheds
## them, and the sound of each step of the shed and restore.
var _room_lights := HabitatLights.new()
var _power_steps := PowerStepSound.new()


func _ready() -> void:
	if scenario == null:
		scenario = Scenario.first_dive()
	_sim = scenario.start()
	# The Scenario set the Stations up (a drill may start under way): the
	# Habitat's copies of their settings follow the simulation's.
	_power_setting = _sim.power()
	_effort_setting = _sim.steering_effort()
	_heat_split = _sim.heat_split()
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
	_room_lights.sim = _sim
	add_child(_room_lights)
	add_child(_power_steps)
	_hull_feel.sim = _sim
	_hull_feel.ring_radius = OUTER_RADIUS
	_hull_feel.length = LENGTH
	add_child(_hull_feel)
	_build_room()
	_build_stations()
	_place_ring()
	# Under the notice, so a notice reads clear of it.
	_build_dot()
	_build_notice()
	# Over the notice: the developer opened it to use it.
	_build_debug_menu()
	_show_notice([
		"%s: %s" % [scenario.title, scenario.summary],
		"%s the checklist: your orders and what to do next   %s controls" % [
				KeyMap.label(&"toggle_checklist"), KeyMap.label(&"toggle_controls")],
	], NOTICE_S)
	_crew.bore_radius = BORE_RADIUS
	_crew.outer_radius = OUTER_RADIUS
	_crew.length = LENGTH
	# The player's own, kept between runs and set on the start menu.
	_crew.sensitivity = PlayerSettings.mouse_sensitivity()
	# Start standing on the Head end cap, which is the floor when diving.
	_crew.position = Vector3(0, -(OUTER_RADIUS + BORE_RADIUS) / 2.0, -LENGTH / 2.0 + CrewMember.BODY)
	_crew.basis = Basis.looking_at(Vector3.RIGHT, Vector3.BACK)
	add_child(_crew)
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


## The Bore Station's analysis head and its laser spot (#193).
func analysis_head() -> AnalysisHead:
	return _analysis_head


## The strip that draws the Column in the Bore, wrapped round its tube.
func column_strip() -> ColumnStrip:
	return _column_strip


## The Glide's melt in the Bore, where it has no Column, and its light.
func bore_melt() -> BoreMelt:
	return _bore_melt


## What the front window shows: the Head's chamber, its plasma and the funnel.
func front_window() -> FrontWindow:
	return _front_window


## What the aft window shows: the Tail's chamber, the bead and the jet.
func aft_window() -> AftWindow:
	return _aft_window


## The ring of window in each end cap, the Head's first, then the Tail's.
func end_windows() -> Array[EndWindow]:
	return _end_windows


## The room's lights (HabitatLights), dimming to blue as Quiet Ship sheds them.
func room_lights() -> HabitatLights:
	return _room_lights


## Where the Bore Station hangs now (Habitat frame): the side of the Column
## its features are turned to, so the crew turn from its screen and find them.
func bore_station_place() -> Vector3:
	return _bore_station.position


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
	_arm.seat(_in_use.find(_drive), _cockpit.pose(), true)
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
## would, so the centre dot lies on it. For a tool or a test that points at a
## reading; the crew's own way is the mouse.
func look_onto(point: Vector3) -> void:
	_crew.look_onto(point)


## A click from the Arm on the Column (#179): on a feature in it, locks on to
## it, and the Arm rides along the Bore with it; on the one locked on to, lets
## go of it; anywhere else, nothing. Only while the Arm holds the crew, out of
## the Cockpit. What a click does once the mouse looks; for a tool or a test
## that clicks, as look_onto() points.
func lock_on_under_dot() -> void:
	if not _arm.is_holding() or _arm.seating():
		return
	var id := _feature_under_dot()
	if id >= 0:
		_sim.set_observed_feature(-1 if id == _sim.observed_feature() else id)


## The feature in the Column under the centre dot, or -1: where the look meets
## the Column, round it and along it, as the Bore's strip draws it.
func _feature_under_dot() -> int:
	var view := _crew.view()
	var direction := -view.basis.z
	var along := Pointing.into_bore(view.origin, direction, COLUMN_RADIUS)
	if is_inf(along):
		return -1
	var hit := view.origin + direction * along
	if absf(hit.z) > LENGTH / 2.0:
		return -1
	return _column_strip.feature_under(fposmod(atan2(hit.y, hit.x) / TAU, 1.0), behind_head_at(hit.z))


## Whether the crew member looks at the Column: the centre dot lies on it.
func _facing_column() -> bool:
	var view := _crew.view()
	return not is_inf(Pointing.into_bore(view.origin, -view.basis.z, COLUMN_RADIUS))


## Held by the Arm (#179): facing the Column, A and D ride it round the Bore
## and W and S along it, up as gravity has it (a ride along lets go of the
## feature locked on to), and it rides along with the feature locked on to.
func _ride_the_arm(up: Vector3) -> void:
	var round_way := 0
	var along := 0
	# In the Cockpit (or on the way to it) W/S/A/D steer the vessel instead.
	if _facing_column() and not _arm.seating():
		var round_keys := KeyMap.held(&"arm_round")
		var along_keys := KeyMap.held(&"arm_along")
		round_way = int(round_keys[1]) - int(round_keys[0])
		along = int(along_keys[0]) - int(along_keys[1])
	if along != 0 and _arm.is_holding():
		_sim.set_observed_feature(-1)
	_arm.ride(round_way, along, up, _crew.view().basis)
	_locked_z = _locked_on_z()
	_arm.follow(_locked_z)


## Where along the Bore (Habitat frame, z) the feature locked on to is, or NAN
## for none in the Column.
func _locked_on_z() -> float:
	var locked := _sim.observed_feature()
	for feature in _sim.features_in_column():
		if feature.id == locked:
			return column_z(_sim.distance() - feature.at)
	return NAN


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
		call("_key_%s" % found.action, found.index)
		_debug_menu.flash(code)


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


## -1 for the first of a "-/+" pair of keys, +1 for the second.
static func _minus_plus(index: int) -> float:
	return -1.0 if index == 0 else 1.0


## Click: the first captures the mouse to look; once it looks, a click on a
## control of the Station the crew is at presses it (press_under_dot()), and
## one from the Arm on a feature in the Column locks on to it
## (lock_on_under_dot()).
func _key_click(_index: int) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if not press_under_dot():
		lock_on_under_dot()


## A click on a Station's panels (#184): presses the control under the centre
## dot (PanelButton) on the Station the crew is at, as its key would, and
## says whether one was pressed. One that would do nothing now (not enabled)
## takes the click and does nothing. What a click does once the mouse looks;
## for a tool or a test that clicks, as look_onto() points.
func press_under_dot() -> bool:
	var under := under_dot()
	if under.is_empty() or not _at(under.station):
		return false
	var station: GimballedStation = under.station
	var view := _crew.view()
	var button := station.button_at(Pointing.on_face(view.origin, -view.basis.z, station.face()))
	if button == null:
		return false
	if button.enabled:
		_press(button.command)
	return true


## What a control's command does: a key's action, as that key would, or a
## lane of the Shift dial picked outright.
func _press(command: Dictionary) -> void:
	if command.has("select_channel"):
		_sim.select_channel(command.select_channel)
		return
	call("_key_%s" % command.action, command.index)


func _key_release_mouse(_index: int) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Space: call the Arm or let go; letting go lets go of a feature locked on
## to, which the crew can no longer ride along with.
func _key_arm(_index: int) -> void:
	if _arm.is_holding():
		_sim.set_observed_feature(-1)
	_arm.press()


## A or D, carried: on to the next Station that side, leaving any feature
## locked on to. Facing the Column, they ride the Arm round it instead
## (_ride_the_arm()).
func _key_next_station(index: int) -> void:
	if _arm.is_holding() and _facing_column() and not _arm.seating():
		return
	if _arm.riding():
		_sim.set_observed_feature(-1)
	_arm.shift(roundi(_minus_plus(index)))


## Drive: the Arm carries the crew into the Cockpit (from the Drive, or
## catching them first if they stand at it).
func _key_enter_cockpit(_index: int) -> void:
	_arm.sit(_in_use.find(_drive))


## Cockpit: the Arm carries the crew out, back to the Drive.
func _key_leave_cockpit(_index: int) -> void:
	_arm.stand()


## Cockpit: W pitches down (toward diving), S up, as a stick pushed and pulled;
## the Drive's own nudge, so a Glide turns finely as at the Drive.
func _key_cockpit_pitch(index: int) -> void:
	_sim.nudge_pitch(-_minus_plus(index))


## Cockpit: A yaws left, D right (the Drive's heading nudge).
func _key_cockpit_yaw(index: int) -> void:
	_sim.nudge_heading(_minus_plus(index))


## Cockpit: Q rolls left, E right. The Lithocraft rolls only where rolling
## steers it: straight up or down, where a roll turns the lean (the way the
## next pitch tilts), as the Drive's heading nudge does there. Anywhere else,
## and in a Glide, the vessel does not roll (DiveSimulation.beam_aim()), and
## the notice says so.
func _key_cockpit_roll(index: int) -> void:
	if _sim.steers_straight_up_or_down() and not _sim.gliding():
		_sim.nudge_heading(_minus_plus(index))
		return
	_show_notice([
		"The Lithocraft rolls only steering straight up or down, where %s turns the lean" % KeyMap.label(&"cockpit_roll"),
	], ROLL_NOTICE_S)


## Cockpit: the Drive's autopilot, its E taken by the roll there.
func _key_autopilot_cockpit(_index: int) -> void:
	_switch_autopilot(DiveSimulation.STATION_DRIVE)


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
	if not (_sim.surfaced() or _sim.dead()) or _outcome_screen.settling():
		return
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


## Debug: Navigation's scan display goes to the next of its candidate views.
## Its own key, outside the debug menu, so the developer can flip between
## them seated at Navigation with the menu shut.
func _key_scan_view(_index: int) -> void:
	_debug_menu.report(_sim.debug_next_scan_view())


# The debug menu's keys: each a simulation debug command (DiveSimulation's
# debug_*), not a crew control; or, for the overlay, a view toggle. What a
# command refuses, and why, goes to the menu's status line.

func _key_debug_overlay(index: int) -> void:
	_key_toggle_debug(index)


func _key_debug_surface(_index: int) -> void:
	_debug_menu.report(_sim.debug_surface())


func _key_debug_skip(_index: int) -> void:
	_debug_menu.report(_sim.debug_skip(DEBUG_SKIP_S))


func _key_debug_hull_wear_up(_index: int) -> void:
	_debug_menu.report(_sim.debug_wear_hull(DEBUG_WEAR_STEP))


func _key_debug_hull_wear_down(_index: int) -> void:
	_debug_menu.report(_sim.debug_wear_hull(-DEBUG_WEAR_STEP))


func _key_debug_hull_brink(_index: int) -> void:
	_debug_menu.report(_sim.debug_hull_to_brink())


func _key_debug_head_wear_up(_index: int) -> void:
	_debug_menu.report(_sim.debug_wear_head(DEBUG_WEAR_STEP))


func _key_debug_head_wear_down(_index: int) -> void:
	_debug_menu.report(_sim.debug_wear_head(-DEBUG_WEAR_STEP))


func _key_debug_detune(_index: int) -> void:
	_debug_menu.report(_sim.debug_detune())


func _key_debug_next_boundary(_index: int) -> void:
	_debug_menu.report(_sim.debug_next_boundary())


func _key_debug_strand(_index: int) -> void:
	_debug_menu.report(_sim.debug_strand())


func _key_debug_lose_plasma(_index: int) -> void:
	_debug_menu.report(_sim.debug_lose_plasma())


func _key_debug_refill_store(_index: int) -> void:
	_debug_menu.report(_sim.debug_refill_store())


func _key_debug_self_destruct(_index: int) -> void:
	_debug_menu.report(_sim.debug_self_destruct())


## Navigation: plot the Course's pitch, dive / level / climb.
func _key_plot_pitch(index: int) -> void:
	_sim.set_course(_sim.course_heading(), PITCHES[index])


func _key_plot_pitch_step(index: int) -> void:
	_sim.set_course(_sim.course_heading(), _sim.course_pitch() + _minus_plus(index) * PITCH_STEP)


func _key_plot_heading_step(index: int) -> void:
	_sim.set_course(_sim.course_heading() + _minus_plus(index) * HEADING_STEP, _sim.course_pitch())


func _key_pulse(_index: int) -> void:
	_sim.pulse()


func _key_quiet_ship(_index: int) -> void:
	_sim.set_quiet_ship(not _sim.quiet_ship())


## Navigation: the Beam one width wider (B) / narrower (N), stopping at the
## widest and the narrowest.
func _key_beam_width(index: int) -> void:
	var widths := DiveSimulation.BEAM_WIDTHS
	var at := clampi(widths.find(_sim.beam_width()) + int(_minus_plus(index)), 0, widths.size() - 1)
	_sim.set_beam_width(widths[at])


## Navigation: the switch that pulses the Beam by itself as the vessel moves.
func _key_beam_pulsing(_index: int) -> void:
	_sim.set_beam_pulsing(not _sim.beam_pulsing())


## Navigation: the Glide's plot shorter (-) / longer (=), the simulation
## holding it to what the scan shows.
func _key_plot_glide_step(index: int) -> void:
	_sim.plot_glide(maxf(_sim.glide_plotted() + _minus_plus(index) * GLIDE_STEP_M, 0.0))


## Navigation: a Glide of all the scan shows along the Course (or all the
## heat allows), or with one plotted, none: a second press undoes the first
## (finding 13).
func _key_plot_glide_all(_index: int) -> void:
	_sim.plot_glide(0.0 if _sim.glide_plotted() > 0.0 else glide_plot_all(_sim))


## The Glide M plots: as far as the scan shows the way along the Course,
## held to the reach the Head's heat allows; with no Boundary on the line to
## show the way to, all the heat allows.
static func glide_plot_all(sim: DiveSimulation) -> float:
	var shows := sim.glide_scan_shows()
	return minf(shows, sim.glide_reach()) if shows > 0.0 else sim.glide_reach()


## What a refused Glide's reason (DiveSimulation.glide_refusal()) says on the
## Stations' screens, in words that name the real reason.
static func glide_refusal_words(refusal: StringName) -> String:
	match refusal:
		&"dive_over":
			return "the dive is over"
		&"stranded":
			return "stranded"
		&"plasma_lost":
			return "the plasma is lost"
		&"gliding":
			return "a Glide runs"
		&"not_plotted":
			return "none plotted"
		&"quiet_ship":
			return "Quiet Ship is on"
		&"off_the_course":
			return "not straight on the Course"
		&"head_too_hot":
			return "the Head is at its heat limit: let it cool"
		&"near_the_surface":
			return "too near the surface to climb"
	return String(refusal).replace("_", " ")


## Drive: start the plotted Glide, or drop out of the running one.
func _key_glide(_index: int) -> void:
	if _sim.glide_state() == DiveSimulation.GLIDE_GLIDING:
		_sim.drop_out_of_glide()
	else:
		_sim.start_glide()
## Navigation: start a Sweep (V), or cut the running one short.
func _key_sweep(_index: int) -> void:
	if _sim.sweep_running():
		_sim.stop_sweep()
	else:
		_sim.start_sweep()


## Navigation: the next Sweep's range one step shorter (G) / longer (T),
## stopping at the shortest and the longest.
func _key_sweep_range(index: int) -> void:
	var ranges := DiveSimulation.SWEEP_RANGES
	var at := clampi(ranges.find(_sim.sweep_range()) + int(_minus_plus(index)), 0, ranges.size() - 1)
	_sim.set_sweep_range(ranges[at])


## Navigation: the Beam's aim one step to the vessel's left (F) / right (H).
func _key_beam_aim_across(index: int) -> void:
	var aim := _sim.beam_aim()
	_sim.set_beam_aim(aim.x + _minus_plus(index) * AIM_STEP, aim.y)


## Navigation: the Beam's aim one step toward the vessel's underside (K) / top
## (I).
func _key_beam_aim_up(index: int) -> void:
	var aim := _sim.beam_aim()
	_sim.set_beam_aim(aim.x, aim.y + _minus_plus(index) * AIM_STEP)


## Navigation: the Beam back to dead ahead (R), whatever its aim.
func _key_beam_aim_ahead(_index: int) -> void:
	_sim.set_beam_aim(0.0, 0.0)


## Drive: power up (T) / down (G).
func _key_power_step(index: int) -> void:
	_set_power(_power_setting - _minus_plus(index) * POWER_STEP)


## Drive: steering effort up (Y) / down (H).
func _key_effort_step(index: int) -> void:
	_set_effort(_effort_setting - _minus_plus(index) * EFFORT_STEP)


## Drive: the Course keys override the Course, starting from what the Drive
## steers toward now.
func _key_nudge_pitch(index: int) -> void:
	_sim.nudge_pitch(_minus_plus(index))


func _key_nudge_heading(index: int) -> void:
	_sim.nudge_heading(_minus_plus(index))


## Drive: give up the override and steer toward the Course again.
func _key_end_override(_index: int) -> void:
	_sim.end_override()


## Bore Station: the Drive halt, to stop and look. The Drive's throttle is
## the simulation's now, so the Habitat's copy follows it.
func _key_drive_halt(_index: int) -> void:
	_sim.halt_drive()
	_power_setting = _sim.power()


## Comms: which survey goes up the link first.
func _key_upload_priority(_index: int) -> void:
	_cycle_upload_priority()


## Comms: stop or start the link. While stranded it runs on the
## emergency store, so stopping it keeps the store for a relight.
func _key_link(_index: int) -> void:
	_sim.set_uploading(not _sim.uploading())


## Thermal: heat outward (C) / into the Column (V).
func _key_heat_split(index: int) -> void:
	_split_heat(_heat_split + _minus_plus(index) * HEAT_SPLIT_STEP)


## Reactor: which channel of the Shift dial the tuning keys tune.
func _key_select_channel(_index: int) -> void:
	_sim.select_channel(DiveSimulation.CHANNEL_ACTIVE
			if _sim.selected_channel() == DiveSimulation.CHANNEL_STANDBY
			else DiveSimulation.CHANNEL_STANDBY)


## Reactor: the selected channel's Counter-wave, its frequency one step down
## / up.
func _key_tune_frequency(index: int) -> void:
	_sim.tune_frequency(_sim.counter_wave_frequency(_sim.selected_channel())
			* (1.0 + FREQUENCY_STEP * _minus_plus(index)))


## Reactor: the selected channel's Counter-wave, its amplitude one step down
## / up.
func _key_tune_amplitude(index: int) -> void:
	_sim.tune_amplitude(_sim.counter_wave_amplitude(_sim.selected_channel())
			+ AMPLITUDE_STEP * _minus_plus(index))


## Reactor: the Shift, swapping STANDBY and ACTIVE.
func _key_shift(_index: int) -> void:
	_sim.shift()


## Reactor: try to relight the Head from the emergency store; the simulation
## ignores it unless stranded.
func _key_relight(_index: int) -> void:
	_sim.relight()


## Reactor: the spot shot, its own pulse aimed by itself at where the
## projected path crosses the next Boundary; Navigation's Beam is untouched.
func _key_spot_shot(_index: int) -> void:
	_sim.spot_shot()


## E at each Station: its autopilot's switch, on / off.
func _key_autopilot_reactor(_index: int) -> void:
	_switch_autopilot(DiveSimulation.STATION_REACTOR)


func _key_autopilot_drive(_index: int) -> void:
	_switch_autopilot(DiveSimulation.STATION_DRIVE)


func _key_autopilot_thermal(_index: int) -> void:
	_switch_autopilot(DiveSimulation.STATION_THERMAL)


func _key_autopilot_navigation(_index: int) -> void:
	_switch_autopilot(DiveSimulation.STATION_NAVIGATION)


func _key_autopilot_bore(_index: int) -> void:
	_switch_autopilot(DiveSimulation.STATION_BORE)


func _key_autopilot_comms(_index: int) -> void:
	_switch_autopilot(DiveSimulation.STATION_COMMS)


func _switch_autopilot(station: StringName) -> void:
	_sim.set_autopilot(station, not _sim.autopilot(station))


## A Station's autopilot let go: its disconnect warning and flashing caption.
func _on_autopilot_off(event: Dictionary) -> void:
	for station in _in_use:
		if _sim_names[station] == event.station:
			station.autopilot_off()


## Thermal: pressed, starts holding to arm self-destruct (released, the hold
## stops: see _physics_process); pressed while it runs, cancels it.
func _key_self_destruct(_index: int) -> void:
	if _sim.self_destructing():
		_sim.cancel_self_destruct()
	else:
		_holding_self_destruct = true


func _physics_process(delta: float) -> void:
	# The simulation knows which Stations a crew member is at (for commands
	# that need the crew there); each autopilot's switch alone decides
	# whether its Station steadies itself.
	for station in _in_use:
		_sim.set_attended(_sim_names[station], _at(station))
	# Where along the Column the crew are, for observing what they locked on to.
	_sim.set_crew_behind_head(behind_head_at(_crew.eye().origin.z))
	_holding_self_destruct = _holding_self_destruct and KeyMap.held(&"self_destruct")[0]
	_sim.hold_self_destruct(_holding_self_destruct and _at(_thermal))
	_sim.advance(delta)
	# The Column in the Bore moves smoothly between steps only while the game
	# runs its own; stepped by hand (a tool, a test) it shows the step's own.
	_column_strip.interpolate = is_physics_processing()
	_column_strip.stepped()
	for event in _sim.take_events():
		match event.type:
			&"stranded": _on_stranded(event)
			&"hull_failed": _on_hull_failed(event)
			&"relight_result": _on_relight_result(event)
			&"paid": _on_paid(event)
			&"self_destruct_started": _on_self_destruct_started(event)
			&"self_destruct_cancelled": _on_self_destruct_cancelled(event)
			&"autopilot_off": _on_autopilot_off(event)
			&"power_stepped": _power_steps.play_step(event)
	_fade_notice(delta)
	_show_calls()
	_place_ring()
	var felt := _sim.felt_acceleration()
	var up := -felt.normalized()
	for station in _stations:
		station.follow_up(up, delta)
	_cockpit.follow_up(up, delta)
	_arm.set_seat(_cockpit.pose())
	_ride_the_arm(up)
	_arm.step(delta, _crew.eye(), _station_poses())
	_analysis_head.step(delta, _sim.assay(), _locked_z,
			_column_strip.features_face * TAU, _arm.rail_z())
	if _arm.is_holding():
		# Riding, the look is the crew's own, on the Column.
		var settle := 0.0 if _arm.arrived() or _arm.riding() else 1.0 - exp(-delta * LOOK_SETTLE_RATE)
		var look := Cockpit.LOOK if _arm.seating() else GimballedStation.pose_look()
		_crew.hold(_arm.held_eye(), look, settle)
	else:
		_crew.step(felt, delta)
	# The Head's shudder, the grip waves slipping on the wall, and heat
	# wearing the hull are felt. Once the dive is over only its end lurch is,
	# settling to still before the outcome shows. The sparks and groans
	# keep to the wall near the crew, wherever along the Bore they are.
	_hull_feel.step(delta, felt, _crew.position.z)
	_bore_melt.step()
	_front_window.step()
	_aft_window.step()
	for window in _end_windows:
		window.step()
	if _sim.surfaced() or _sim.dead():
		_shake_m = _outcome_screen.step(delta)
		if _outcome_screen.still() and not _outcome_lines.is_empty():
			_show_notice(_outcome_lines, 0.0)
			_outcome_lines = []
	else:
		_shake_m = _sim.shudder() * SHUDDER_SHAKE_M + _sim.slip() * SLIP_SHAKE_M \
				+ _hull_feel.shake_metres() + _sim.glide_thrust() * GLIDE_SHAKE_M
	_crew.shake(_shake_m)
	_drive.set_supplied(_sim.drive_supplied())
	_thermal.set_supplied(_sim.thermal_supplied())
	_navigation.set_supplied(_sim.navigation_supplied())
	_show_reactor()
	_show_drive()
	_bore_station.show_lines(_bore_reading())
	_comms.show_lines(comms_reading(_sim))
	_place_feature_ring()
	_show_thermal()
	_show_navigation()


func _process(_delta: float) -> void:
	_dot.visible = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var under := under_dot() if _dot.visible else {}
	if _dot.visible:
		_dot.self_modulate = DOT_ON_READING if under.get("reading", -1) >= 0 else DOT_OFF_READING
	_hover_scan(under)


## The centre dot hovers Navigation's point cloud while it is on it (#175):
## where it lies on the display, in the display's pixels, so the colour of
## the rock under it lists the rocks it could be (ScanDisplay.hover());
## nowhere when the dot is elsewhere or hidden. `under` is under_dot().
func _hover_scan(under: Dictionary) -> void:
	if _scan_view == null:
		return
	var at := Vector2.INF
	if not under.is_empty() and under.station == _navigation and _navigation.display_index(under.reading) == 0:
		var face := _navigation.face()
		var view := _crew.view()
		var hit := Pointing.on_face(view.origin, -view.basis.z, face)
		var rect: Rect2 = face.readings[under.reading]
		if hit.is_finite() and rect.has_area():
			at = Vector2((hit.x - rect.position.x) / rect.size.x, (rect.end.y - hit.y) / rect.size.y) \
					* Vector2(_scan_view.size)
	_scan_view.hover(at)


## What lies under the centre dot: {} for no Station screen, else
## {station = the GimballedStation, reading = the index of the reading on
## it in its face().readings (GimballedStation.reading() says what it
## shows), or -1 for the screen between readings}. The Column in the Bore
## hides the screens across the ring.
func under_dot() -> Dictionary:
	var faces: Array[Pointing.Face] = []
	for station in _in_use:
		faces.append(station.face())
	var view := _crew.view()
	var under := Pointing.under(view.origin, -view.basis.z, faces, COLUMN_RADIUS)
	if under.is_empty():
		return {}
	return {station = _in_use[under.face], reading = under.reading}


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
		return station == _bore_station
	if _arm.seating():
		return _arm.in_seat() and _in_use[_arm.station()] == station
	if _arm.is_holding() and _arm.arrived() and _arm.station() >= 0 \
			and _in_use[_arm.station()] == station:
		return true
	return _crew.position.distance_to(station.position) <= STATION_REACH


## Drive Station: how hard to steer toward the Course.
func _set_effort(effort: float) -> void:
	_effort_setting = clampf(snappedf(effort, EFFORT_STEP), 0.0, 1.0)
	_sim.set_steering_effort(_effort_setting)


## Drive Station: share of power sent to advancing.
func _set_power(power: float) -> void:
	_power_setting = clampf(snappedf(power, POWER_STEP), 0.0, 1.0)
	_sim.set_power(_power_setting)


## Each Station calls with its own tone and light as urgently as the
## simulation says, and every screen's header strip shows its autopilot and
## its Caution lamps (CautionLamps), its footer the time rate and, while any
## call sounds, the master acknowledge's key. Thermal's autopilot may have moved the heat split, and the Drive's its
## power, so the Habitat's copies follow them.
func _show_calls() -> void:
	_heat_split = _sim.heat_split()
	_power_setting = _sim.power()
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


## The Drive Station's status lines, under its primary flight display
## (FlightDisplay, which reads depth, speed, attitude, heading, the Course,
## power, grip and steering itself): the Course as Navigation's screen writes
## it (_course_line()), then whether the Drive follows it or how far its
## nudges have taken it off (CourseDeviation, the words Navigation's screen
## uses too), or how the dive ended.
func _show_drive() -> void:
	var line: Variant = ["Following the Course", StationTheme.ENGAGED]
	if _sim.surfaced():
		line = "SURFACED  %s start menu" % KeyMap.label(&"new_dive")
	elif _sim.dead():
		line = ["%s  %s start menu" % [_death_headline(), KeyMap.label(&"new_dive")], StationTheme.WARNING]
	elif _sim.overriding():
		line = ["off Course: %s  %s back to the Course" % [CourseDeviation.of(_sim),
				KeyMap.label(&"end_override")], StationTheme.SELECTED]
	_drive.show_lines([_course_line(), line, _glide_drive_line(_sim)])


## The Drive's line for the Glide: what it is doing and the range left, or
## the plot waiting for the Drive's key, or why it cannot start.
static func _glide_drive_line(sim: DiveSimulation) -> Array:
	match sim.glide_state():
		DiveSimulation.GLIDE_GLIDING:
			return ["GLIDE  %d m left  %s drop out" % [roundi(sim.glide_range_left()),
					KeyMap.label(&"glide")], StationTheme.ENGAGED]
		DiveSimulation.GLIDE_DROPPING_OUT:
			return ["GLIDE DROPPING OUT  %d m left" % roundi(sim.glide_range_left()),
					StationTheme.CAUTION]
		DiveSimulation.GLIDE_IDLE:
			return ["HEAD AT IDLE after the Glide: Shift at the Reactor", StationTheme.CAUTION]
	if sim.glide_plotted() <= 0.0:
		return ["No Glide plotted", StationTheme.LEGEND]
	var refusal := sim.glide_refusal()
	if refusal.is_empty():
		return ["Glide %d m plotted  %s glide" % [roundi(sim.glide_plotted()), KeyMap.label(&"glide")],
				StationTheme.SELECTED]
	return ["Glide %d m plotted: %s" % [roundi(sim.glide_plotted()), glide_refusal_words(refusal)],
			StationTheme.LEGEND]


## Navigation's line for the Glide: the one plotted against the reach the
## Head's heat allows and how far the scan shows the way along the Course,
## or the range left while one runs, or why none can be plotted.
static func _glide_plot_line(sim: DiveSimulation) -> Array:
	if sim.gliding():
		return ["GLIDING  %d m left" % roundi(sim.glide_range_left()), StationTheme.ENGAGED]
	if sim.glide_reach() <= 0.0:
		var why := &"head_too_hot" if sim.head_heat() >= 1.0 else &"near_the_surface"
		return ["Glide: %s" % glide_refusal_words(why), StationTheme.LEGEND]
	var reach := "heat %s  scan %s" % [glide_metres(sim.glide_reach()), glide_metres(sim.glide_scan_shows())]
	if sim.glide_plotted() <= 0.0:
		return ["Glide: none plotted  %s  %s %s" % [reach, KeyMap.label(&"plot_glide_step"),
				KeyMap.label(&"plot_glide_all")], StationTheme.LEGEND]
	var past := "  PAST SCAN" if sim.glide_plotted() > sim.glide_scan_shows() else ""
	return ["Glide %d m plotted  %s%s" % [roundi(sim.glide_plotted()), reach, past], StationTheme.SELECTED]


## A Glide's length as Navigation writes it: metres, or kilometres from one.
static func glide_metres(metres: float) -> String:
	return "%d m" % roundi(metres) if metres < 1000.0 else "%.1f km" % (metres / 1000.0)


## The Course as every screen that writes it does: what the crew has
## selected, in cyan.
func _course_line() -> Array:
	return ["Course %03.0f  %+.0f deg" % [_sim.course_heading(), _sim.course_pitch()],
			StationTheme.SELECTED]


## Navigation's status lines, under its point cloud and moving map (which
## show the Course): the Course plotted, whether the Drive follows it or how
## far off it steers (the Drive's own words, CourseDeviation), how quiet the
## vessel is, the points heard and the transducer's heat, the Beam's width,
## reach and switch, the scan's estimate of the rock beyond the Boundary ahead (ScanDisplay's words),
## and its power.
func _show_navigation() -> void:
	_navigation.show_lines([
		_course_line(),
		["Drive is off the Course by %s" % CourseDeviation.of(_sim), StationTheme.SELECTED]
				if _sim.overriding() else ["Drive follows the Course", StationTheme.ENGAGED],
		_listening_line(_sim),
		[_beam_line(_sim), StationTheme.SELECTED],
		ScanDisplay.rock_label(_sim),
		_glide_plot_line(_sim),
		_power_line(_sim.navigation_request(), _sim.navigation_draw()),
	])


## Navigation's line for how well it hears: how quiet the vessel is, the
## points heard, and the transducer's heat (#192), amber past its mark (where
## echoes are heard less clearly) and saying so while it refuses pulses.
static func _listening_line(sim: DiveSimulation) -> Array:
	var heat := "TRANSDUCER HOT: COOLING" if sim.transducer_locked() \
			else "transducer %d%%" % roundi(sim.transducer_heat() * 100.0)
	return ["%s  noise %d%%  %d points  %s" % ["QUIET SHIP" if sim.quiet_ship() else "under way",
			roundi(sim.noise() * 100.0), sim.point_count(), heat],
			StationTheme.CAUTION if sim.transducer_heat() > sim.transducer_mark() else StationTheme.NOW]


## Navigation's line for the Beam: its width and cone, where it is aimed
## once off the vessel's axis, how far it reaches in the rock the Head is in,
## and, while it pulses by itself, the ground to its next pulse (the scan
## strip's countdown, ScanDisplay.beam_label(), #201), else that it pulses by
## hand only.
static func _beam_line(sim: DiveSimulation) -> String:
	var aimed := "" if sim.beam_aim() == Vector2.ZERO else "  aim %s" % ScanDisplay.aim_words(sim.beam_aim())
	var next := sim.beam_next_pulse_in()
	return "Beam %s  %d deg%s  reach %d m  %s" % [String(sim.beam_width()).to_upper(),
			roundi(2.0 * sim.beam_half_angle()), aimed, roundi(sim.beam_reach()),
			"by hand only" if is_inf(next) else "next pulse in %d m" % ceili(next)]


## A Station's power as a status line: set against actual, as shares of the
## Reactor's full output (PowerLine); a caution while starved.
func _power_line(requested: float, drawn: float) -> Array:
	var full := _sim.reactor_full_output()
	return [PowerLine.text(requested, drawn, full),
			StationTheme.CAUTION if PowerLine.starved(requested, drawn, full) else StationTheme.NOW]


## The Reactor Station's status lines, under its instrument (which shows the
## Residual, the Band, the Boundary and the Head's wear): how steady the
## plasma is, the power it supplies against what the Stations draw (shares of
## its full output, as each Station reads its own), one bar per Station on one
## line, its request outlined and what it gets filled, so a starved Station
## shows here too. The emergency store reads beside the supply (a caution
## while the Lithocraft runs on it: it is all there is), and the relight
## under them once the plasma is lost (the instrument says that it is).
func _show_reactor() -> void:
	# Its panels fold out while the crew is at it (#184).
	_reactor.set_open(_at(_reactor))
	var full := _sim.reactor_full_output()
	var steady := _sim.plasma_stability() >= 1.0
	var short := PowerLine.percent(_sim.power_requested(), full) - PowerLine.percent(_sim.power_drawn(), full)
	var lines := []
	# Lost, the instrument says so and these lines give what is left to work.
	if not _sim.plasma_lost():
		lines.append(["Plasma %s %d%%  Head %s" % ["STEADY" if steady else "UNSTEADY",
			roundi(_sim.plasma_stability() * 100.0),
			_head_words(_sim)],
			StationTheme.NOW if steady else StationTheme.CAUTION])
	var on_store := _sim.on_emergency_store()
	lines.append(["Supply %d%%  drawn %d%%  short %d%%  %s %d%%" % [PowerLine.percent(_sim.reactor_output(), full),
			PowerLine.percent(_sim.power_drawn(), full), short, "ON STORE" if on_store else "store",
			roundi(_sim.emergency_store() / _sim.emergency_store_capacity() * 100.0)],
			StationTheme.CAUTION if short > 0 or on_store else StationTheme.NOW])
	var bars := PackedStringArray()
	var starved := PackedStringArray()
	for row in [["Nav", _sim.navigation_request(), _sim.navigation_draw()],
			["Thm", _sim.thermal_request(), _sim.thermal_draw()],
			["Drv", _sim.drive_request(), _sim.drive_draw()]]:
		# A Glide's Drive draws many times the full output: the bar shows it full.
		bars.append("%s %s" % [row[0], _bar(minf(row[1] / full, 1.0), minf(row[2] / full, 1.0))])
		if PowerLine.starved(row[1], row[2], full):
			starved.append(row[0])
	lines.append(["  ".join(bars) + ("" if starved.is_empty() else "  STARVED " + " ".join(starved)),
			StationTheme.NOW if starved.is_empty() else StationTheme.CAUTION])
	if _sim.plasma_lost():
		lines.append(_relight_line())
	_reactor.show_lines(lines)


## How the Head runs, as the Reactor's first line says it: in a Glide no
## Wobble reaches the plasma, and after one the Head idles until a Shift.
static func _head_words(sim: DiveSimulation) -> String:
	if sim.gliding():
		return "GLIDE: no Wobble"
	if sim.glide_state() == DiveSimulation.GLIDE_IDLE:
		return "AT IDLE: tune STANDBY here, %s spins up" % KeyMap.label(&"shift")
	if sim.head_activity() >= 1.0:
		return "running"
	return "idling %d%%" % roundi(sim.head_activity() * 100.0)


## The relight the Reactor can try while stranded: its pulse against the
## store, its chance on this Head, and the key, or why it cannot.
func _relight_line() -> String:
	var odds := "Relight: pulse %d%% of store, chance %d%%" % [
			roundi(_sim.relight_store_share() * 100.0),
			roundi(_sim.relight_chance() * 100.0)]
	if not _sim.stranded():
		return odds
	if _sim.emergency_store() < _sim.relight_cost():
		return odds + "  STORE TOO LOW"
	return odds + "  %s relight" % KeyMap.label(&"relight")


## The plasma is lost and the tunnel sealed: stranded, on the emergency
## store, a rescue on its way. Tell the crew where, the race between the
## rescue and the stranding clock, what is aboard, and what the store can buy:
## a relight at the Reactor, cooling at Thermal, or the link sending the
## survey up as insurance.
func _on_stranded(event: Dictionary) -> void:
	_show_notice([
		"STRANDED  at %.0f m" % event.depth,
		"The plasma is lost and the tunnel behind is sealed: on the emergency store.",
		"Rescue in %s.  Hull lasts %s as the rock's heat soaks in." % [
			_duration(event.rescue_time), _duration(event.clock)],
		"Survey aboard: %d stretches, worth %.0f: home with the rescue, lost if the hull fails" % [
			event.aboard_stretches, event.aboard],
		"",
		"%s at the Reactor: relight the Head (chance %d%%, costs %d%% of the store)" % [
			KeyMap.label(&"relight"), roundi(_sim.relight_chance() * 100.0),
			roundi(_sim.relight_store_share() * 100.0)],
		"%s at Thermal: run the pumps on the store to cool the hull" % KeyMap.label(&"heat_split", 1),
		"%s at Comms: stop or start the link, which runs on the store" % KeyMap.label(&"link"),
		_stranded_self_destruct_line(),
		"%s wait faster" % KeyMap.label(&"time_faster"),
	], 0.0)


## The STRANDED notice's word on self-destruct: one running carries on as
## the store dumped into the hull, else how to give up that way.
func _stranded_self_destruct_line() -> String:
	if _sim.self_destructing():
		return "SELF-DESTRUCT runs on: the store is dumping into the hull.  %s at Thermal to cancel" % (
				KeyMap.label(&"self_destruct"))
	return "Hold %s at Thermal %.0f s: self-destruct, dumping the store into the hull" % [
			KeyMap.label(&"self_destruct"), _sim.self_destruct_hold_length()]


## A relight's outcome: lit, the dive goes on; failed or refused, the crew
## are still stranded, with what is left in the store.
func _on_relight_result(event: Dictionary) -> void:
	var left := roundi(event.store / _sim.emergency_store_capacity() * 100.0)
	match event.outcome:
		&"lit":
			_show_notice(["RELIT  The Head's plasma holds again",
					"Store left %d%%. Power up at the Drive %s." % [left, KeyMap.label(&"power_step", 0)]], NOTICE_S)
		&"failed":
			_show_notice(["RELIGHT FAILED  the pulse is spent", "Store left %d%%" % left,
					"%s try again, or wait for the rescue" % KeyMap.label(&"relight")], 0.0)
		&"refused":
			_show_notice(["RELIGHT REFUSED  the store cannot pay the pulse",
					"Store left %d%%" % left, "Wait for the rescue"], 0.0)


## The hull failed and the crew died: the dive is over. Under the outcome
## sentence, the breakdown: the unsold survey lost, what was paid and kept,
## and the rebuy (shown, not charged while there is no balance to take it
## from).
func _on_hull_failed(event: Dictionary) -> void:
	_end_dive([
		"Unsold survey lost: %d stretches, worth %.0f" % [event.lost_stretches, event.lost],
		"Paid for this dive: %.0f   Paid in all: %.0f" % [event.amount, event.total_paid],
		"Rebuy: %.0f  (charged %.0f: no balance yet)" % [event.rebuy, event.rebuy_charged],
		"",
		"%s back to the start menu" % KeyMap.label(&"new_dive"),
	])


## The dive has ended: the view lurches from its shake now and settles to
## still, then shows the outcome sentence (DiveSimulation.outcome()) above
## the `breakdown`. Whatever notice was up goes as the lurch begins.
func _end_dive(breakdown: Array) -> void:
	_outcome_lines = [OutcomeScreen.sentence(_sim.outcome()), ""] + breakdown
	_outcome_screen.start(_shake_m)
	_notice.visible = false
	_notice_left = 0.0


## Self-destruct has started: under way the Stations are taken off the crew
## and every bit of heat goes outward; stranded, the store goes into the hull.
## Either way a cancel puts the crew's settings back.
func _on_self_destruct_started(event: Dictionary) -> void:
	_holding_self_destruct = false
	_show_notice([
		"SELF-DESTRUCT",
		"The emergency store is dumping into the hull as heat." if event.stranded
			else "Reactor to full, all heat outward. The Stations are off the crew.",
		"%s at Thermal to cancel and put your settings back.  %s wait faster" % [
			KeyMap.label(&"self_destruct"), KeyMap.label(&"time_faster")],
	], NOTICE_S)


## Self-destruct cancelled: the Stations are the crew's again, set as they
## were just before it started; only the wear done (and the store spent) stay.
func _on_self_destruct_cancelled(event: Dictionary) -> void:
	_show_notice([
		"SELF-DESTRUCT CANCELLED",
		"The Stations are yours again, set as before it began. Pumps on store %d%%." % roundi(
				_sim.heat_split() * 100.0) if event.stranded
			else "The Stations are yours again, set as before it began: Drive %d%%, heat %d%% to the Column." % [
				roundi(_sim.power() * 100.0), roundi(_sim.heat_split() * 100.0)],
		"The store it spent stays spent, and the wear it did stays." if event.stranded
			else "The wear it did stays.",
	], NOTICE_S)


## However the Lithocraft reached the surface (surfaced, rescued, or brought
## home through the open tunnel) and the survey sold: under the outcome
## sentence, what this dive was paid and why, the repairs to its hull and Head
## and any rescue taken out, until the crew starts another dive.
func _on_paid(event: Dictionary) -> void:
	var lines := ["The survey is sold."]
	lines.append_array([
		"Paid for this dive: %.0f" % event.amount,
		"  up the link under way %.0f, carried home %.0f" % [event.by_link, event.carried_home],
		"  hull repair -%.0f, Head repair -%.0f" % [event.hull_repair, event.head_repair],
	])
	if event.rescue > 0.0:
		lines.append("  rescue -%.0f" % event.rescue)
	if event.covered > 0.0:
		lines.append("  the rest, %.0f beyond what the dive earned, is on us" % event.covered)
	lines.append("Column recorded %.0f m in %d stretches, quality %d%%" % [
			event.metres, event.stretches, roundi(event.mean_quality * 100.0)])
	if event.lost_to_quality >= 0.5:
		lines.append("  heat and shuttering cost %.0f of pristine records" % event.lost_to_quality)
	if event.features > 0:
		lines.append("Features recorded: %d, worth %.0f" % [event.features, event.feature_worth])
	if not event.targets.is_empty():
		lines.append("Targets identified: %s, worth %.0f" % [", ".join(event.targets.map(
				func(label: StringName) -> String: return String(label))), event.target_worth])
	var by_medium: Dictionary = event.by_medium
	var media := PackedStringArray()
	for medium in by_medium:
		media.append("%s %.0f" % [String(medium).capitalize(), by_medium[medium]])
	lines.append("By rock: " + "  ".join(media))
	lines.append("Paid in all: %.0f" % event.total_paid)
	lines.append("")
	lines.append("%s back to the start menu" % KeyMap.label(&"new_dive"))
	_end_dive(lines)


## Shows the centre notice; for `seconds` if above 0, else until replaced.
func _show_notice(lines: Array, seconds: float) -> void:
	_notice.text = "\n".join(lines)
	_notice.visible = true
	_notice_left = seconds


func _fade_notice(delta: float) -> void:
	if _notice_left <= 0.0:
		return
	_notice_left -= delta
	if _notice_left <= 0.0:
		_notice.visible = false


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
	_debug_menu.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_debug_menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_debug_menu.offset_left = 16.0
	_debug_menu.offset_bottom = -16.0
	_debug_menu.visible = false
	$Overlay.add_child(_debug_menu)


## The centre dot, a small round mark at the middle of the screen, hidden
## until the mouse is captured.
func _build_dot() -> void:
	_dot = Panel.new()
	_dot.set_anchors_preset(Control.PRESET_CENTER)
	_dot.offset_left = -DOT_PX / 2.0
	_dot.offset_top = -DOT_PX / 2.0
	_dot.offset_right = DOT_PX / 2.0
	_dot.offset_bottom = DOT_PX / 2.0
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var round := StyleBoxFlat.new()
	round.bg_color = Color.WHITE
	round.set_corner_radius_all(ceili(DOT_PX / 2.0))
	round.anti_aliasing = true
	_dot.add_theme_stylebox_override(&"panel", round)
	_dot.visible = false
	$Overlay.add_child(_dot)


## A plain notice in the middle of the screen, hidden until needed.
func _build_notice() -> void:
	_notice = Label.new()
	_notice.set_anchors_preset(Control.PRESET_CENTER)
	_notice.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_notice.grow_vertical = Control.GROW_DIRECTION_BOTH
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice.add_theme_font_size_override(&"font_size", 26)
	_notice.add_theme_color_override(&"font_color", Color("ffd0b0"))
	var backing := StyleBoxFlat.new()
	backing.bg_color = Color(0.08, 0.02, 0.0, 0.85)
	backing.border_color = STATIONS[0][1]
	backing.set_border_width_all(2)
	backing.set_content_margin_all(24)
	_notice.add_theme_stylebox_override(&"normal", backing)
	_notice.visible = false
	$Overlay.add_child(_notice)


## A bar of tenths: '#' power drawn, '-' asked for but not given, '.' unused.
static func _bar(requested: float, drawn: float) -> String:
	var got := roundi(drawn * 10.0)
	var asked := maxi(got, roundi(requested * 10.0))
	return "[%s%s%s]" % ["#".repeat(got), "-".repeat(asked - got), ".".repeat(maxi(0, 10 - asked))]


## Comms: which waiting survey data goes up the link first, cycling
## through UPLOAD_PRIORITIES.
func _cycle_upload_priority() -> void:
	var next := (UPLOAD_PRIORITIES.find(_sim.upload_priority()) + 1) % UPLOAD_PRIORITIES.size()
	_sim.set_upload_priority(UPLOAD_PRIORITIES[next])


## The Bore Station's instrument: the survey as it is recorded (quality per
## stretch, story 14), in the body of its screen's frame.
func _bore_instrument() -> Control:
	var survey := SurveyPanel.new()
	survey.sim = _sim
	survey.zoom = BORE_PANEL_ZOOM
	survey.watched_at = DiveSimulation.STATION_BORE
	return survey


## Comms' instrument until its panels (#198): the tunnel and the porosity
## trend the Tail is heading into (story 26), the link's mode and rate, the
## transmission and the upload priority (TunnelPanel), moved off the Bore
## Station with the link (#191).
func _comms_instrument() -> Control:
	var tunnel := TunnelPanel.new()
	tunnel.sim = _sim
	tunnel.zoom = BORE_PANEL_ZOOM
	tunnel.watched_at = DiveSimulation.STATION_COMMS
	return tunnel


## Comms' status lines (#191): the link's mode (the tunnel's physics, never
## chosen) and the warning before it changes; stranded, the rescue's
## progress; and surface control's newest messages, with any still coming
## down the link. Plain reading of the simulation, so a test can read it.
static func comms_reading(sim: DiveSimulation) -> Array:
	var lines := []
	if sim.link_mode() == DiveSimulation.LINK_LIGHT:
		lines.append(["Link LIGHT up the open tunnel", StationTheme.ENGAGED])
	else:
		lines.append(["Link SOUND through the rock: a trickle", StationTheme.CAUTION])
	lines.append_array(TunnelPanel.seal_warning(sim))
	if sim.stranded():
		lines.append(["Rescue cutting down: here in %s" % _duration(sim.rescue_time()), StationTheme.NOW])
	var messages := sim.surface_messages()
	var shown := messages.slice(maxi(0, messages.size() - COMMS_MESSAGES_SHOWN))
	for i in shown.size():
		lines.append(message_line(shown[i], i == shown.size() - 1))
	if sim.messages_on_the_way() > 0:
		lines.append(["Surface control: a message coming down the link", StationTheme.LEGEND])
	elif messages.is_empty():
		lines.append(["Surface control: nothing yet", StationTheme.LEGEND])
	return lines


## One of surface control's messages as a status line of Comms: the newest
## wraps onto up to COMMS_NEWEST_LINES lines, an older one keeps to one, each
## cut with an ellipsis past them (StationScreen.show_lines()).
static func message_line(text: String, newest: bool) -> Array:
	return ["Surface: " + text, StationTheme.NOW, COMMS_NEWEST_LINES if newest else 1]


## The Bore Station's status lines: what the survey is worth, and each feature in the Column, the one locked on to marked as the
## crew's choice (out of reach once they are not alongside it) and a recorded
## one as done.
func _bore_reading() -> Array:
	var in_column := _sim.features_in_column()
	var lines := []
	lines.append("Survey value %d" % roundi(_sim.survey_value()))
	if _sim.gliding() or _sim.column_absent(behind_head_at(_bore_station.position.z)):
		lines.append(["No Column in the Bore: melted by the Glide", StationTheme.CAUTION])
	var observed := _sim.observed_feature()
	var found_observed := false
	for feature in in_column:
		var where := _sim.distance() - feature.at
		var state := "RECORDED" if feature.is_recorded() else "%d%%" % roundi(100.0 * feature.recorded)
		var marker := ">" if feature.id == observed else " "
		if feature.id == observed and not feature.is_recorded() and not _sim.observing_alongside():
			state += " OUT OF REACH"
		if feature.id == observed:
			found_observed = true
		# A target names itself as the Orders do, now it is identified by kind.
		var called := String(feature.kind).capitalize()
		if feature.target != &"":
			called = "Target %s: %s" % [feature.target, called]
		lines.append(["%s %s %.1f m  %s" % [marker, called, where, state],
				StationTheme.ENGAGED if feature.is_recorded() else
				StationTheme.SELECTED if feature.id == observed else StationTheme.NOW])
	if in_column.is_empty():
		lines.append(["No features in the Column", StationTheme.LEGEND])
	elif not found_observed:
		lines.append(["%s a feature from the Arm: lock on, ride along" % KeyMap.label(&"click"), StationTheme.LEGEND])
	return lines


## Keeps the ring on the observed feature while it is in the Habitat's
## stretch of the Bore.
func _place_feature_ring() -> void:
	var station := bore_station_place()
	_column_strip.features_face = fposmod(atan2(station.y, station.x) / TAU, 1.0)
	_feature_ring.visible = false
	var observed := _sim.observed_feature()
	if observed < 0:
		return
	for feature in _sim.features_in_column():
		if feature.id != observed:
			continue
		var z := column_z(_sim.distance() - feature.at)
		if absf(z) > LENGTH / 2.0:
			return
		_feature_ring.position.z = z
		(_feature_ring.material_override as StandardMaterial3D).albedo_color = (
				FeatureLook.RECORDED_COLOUR if feature.is_recorded() else FeatureLook.OBSERVING_COLOUR)
		_feature_ring.visible = true


## The heat split, worked at the Thermal Station.
func _split_heat(to_column: float) -> void:
	_heat_split = clampf(snappedf(to_column, HEAT_SPLIT_STEP), 0.0, 1.0)
	_sim.set_heat_split(_heat_split)


## The Thermal Station's instrument: the hull's temperature on a gauge
## against what the hull bears, and the heat split drawn as a split.
func _thermal_instrument() -> Control:
	var gauge := ThermalGauge.new()
	gauge.sim = _sim
	return gauge


## The Thermal Station's status lines, under its gauge (which shows the
## hull's temperature and where the heat is going): its power, and the
## hull's integrity and how fast it is creeping. It calls with its light
## while the simulation warns of heat damage.
func _show_thermal() -> void:
	var warning := _sim.heat_warning()
	var creeping := _sim.hull_creep_rate() > 0.0
	var lines := [
		_power_line(_sim.thermal_request(), _sim.thermal_draw()),
	]
	if _sim.gliding():
		lines.append(["GLIDE: the jet carries the heat away, no Column", StationTheme.LEGEND])
	lines.append_array([
		["Integrity %.1f%%  creep %.2f%%/min" % [
			_sim.hull_integrity() * 100.0, _sim.hull_creep_rate() * PERCENT_PER_MIN],
			StationTheme.WARNING if creeping else StationTheme.NOW],
	])
	if _sim.stranded():
		lines.append(["Pumps on store %d%%" % roundi(_heat_split * 100.0), StationTheme.SELECTED])
	if _sim.stranded() or _sim.tunnel_sealed():
		lines.append(_race_line())
	var self_destruct := _self_destruct_line()
	if not self_destruct.is_empty():
		lines.append(self_destruct)
	if _sim.dead():
		lines.append(["%s" % _death_headline(), StationTheme.WARNING])
	elif creeping:
		lines.append(["HULL CREEPING  over %.0f K" % (
			_sim.vessel_temperature() - _sim.hull_damage_temperature()), StationTheme.WARNING])
	elif warning:
		lines.append(["HEAT WARNING", StationTheme.CAUTION])
	_thermal.show_lines(lines)


## How the crew died, as the notice heads it: by self-destruct or the heat.
func _death_headline() -> String:
	return "SELF-DESTRUCT" if _sim.cause_of_death() == &"self_destruct" else "HULL FAILED"


## Self-destruct at Thermal: the hold filling while K is held, the running
## self-destruct and how to cancel it, how to arm it, or why it cannot be
## (stranded with the store empty: nothing to dump). Empty once the dive is
## over.
func _self_destruct_line() -> Array:
	if _sim.self_destructing():
		return ["SELF-DESTRUCT  %s cancel" % KeyMap.label(&"self_destruct"), StationTheme.WARNING]
	if _sim.surfaced() or _sim.dead():
		return []
	if not _sim.can_self_destruct():
		return ["Self-destruct: store empty, nothing to dump into the hull", StationTheme.LEGEND]
	var held := _sim.self_destruct_hold()
	if held > 0.0:
		return ["ARMING SELF-DESTRUCT %s  keep holding %s" % [_bar(1.0, held),
				KeyMap.label(&"self_destruct")], StationTheme.WARNING]
	return ["Self-destruct: hold %s %.0f s" % [KeyMap.label(&"self_destruct"),
			_sim.self_destruct_hold_length()], StationTheme.LEGEND]


## The stranding clock beside the rescue time, live: while stranded the race
## itself (a warning when the hull would fail first); sealed in but under
## way, what it would be if the plasma went now.
func _race_line() -> Array:
	var clock := _sim.stranding_clock()
	var rescue := _sim.rescue_time()
	var line := "Hull lasts %s | Rescue %s" % [_duration(clock), _duration(rescue)]
	if not _sim.stranded():
		return ["If stranded: " + line, StationTheme.NOW]
	if rescue < clock:
		return [line + "  RESCUE FIRST", StationTheme.NOW]
	return [line + "  CLOCK FIRST", StationTheme.WARNING]


## Seconds as h:mm:ss or m:ss; for ever as "holds".
static func _duration(seconds: float) -> String:
	if is_inf(seconds):
		return "holds"
	var s := roundi(seconds)
	if s >= 3600:
		return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	return "%d:%02d" % [s / 60, s % 60]


func _build_room() -> void:
	var outer := CylinderMesh.new()
	outer.top_radius = OUTER_RADIUS
	outer.bottom_radius = OUTER_RADIUS
	outer.height = LENGTH
	outer.radial_segments = 64
	outer.cap_top = false
	outer.cap_bottom = false
	outer.flip_faces = true
	_add_along_axis(outer, _surface(Color(0.17, 0.2, 0.22)), 0.0)

	# The Bore: glass round the Column, which stays in view from anywhere. The
	# glass is clear over the Column (BoreGlass), so its colours are as painted.
	var column := MeshInstance3D.new()
	column.mesh = _column_tube()
	_column_look = _column_material()
	column.material_override = _column_look
	add_child(column)
	var glass := CylinderMesh.new()
	glass.top_radius = BORE_RADIUS
	glass.bottom_radius = BORE_RADIUS
	glass.height = LENGTH
	glass.cap_top = false
	glass.cap_bottom = false
	_add_along_axis(glass, BoreGlass.material(COLUMN_RADIUS, BORE_RADIUS), 0.0)
	var ring := TorusMesh.new()
	ring.inner_radius = BORE_RADIUS + 0.005
	ring.outer_radius = BORE_RADIUS + 0.035
	var ring_material := _surface(FeatureLook.OBSERVING_COLOUR)
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_add_along_axis(ring, ring_material, 0.0)
	_feature_ring = get_child(get_child_count() - 1)
	_feature_ring.visible = false

	# Ribs round the outer wall and along it, so walking and turning show.
	for i in roundi(LENGTH / RIB_SPACING):
		var z := -LENGTH / 2.0 + (i + 0.5) * RIB_SPACING
		var rib := TorusMesh.new()
		rib.inner_radius = OUTER_RADIUS - 0.04
		rib.outer_radius = OUTER_RADIUS
		_add_along_axis(rib, _surface(Color(0.36, 0.45, 0.5)), z)
	for i in 12:
		var a := TAU * i / 12.0
		var strip := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.05, 0.02, LENGTH)
		strip.mesh = box
		strip.material_override = _surface(Color(0.36, 0.45, 0.5))
		strip.position = Vector3(cos(a), sin(a), 0) * (OUTER_RADIUS - 0.01)
		strip.basis = Basis(Vector3.BACK, a + PI / 2.0)
		add_child(strip)

	# End caps: the Head is warm, the Tail cool; each a ring of window round
	# the Bore in a metal rim.
	_add_cap(-LENGTH / 2.0, Color(0.36, 0.22, 0.1), "HEAD", Color("e0964a"))
	_add_cap(LENGTH / 2.0, Color(0.09, 0.16, 0.24), "TAIL", Color("5aa2e0"))

	# Lamps along the Bore's axis, the first at the ring of Stations.
	var lamp_z := ring_z()
	while lamp_z < LENGTH / 2.0:
		var light := OmniLight3D.new()
		light.omni_range = 8.0
		light.position = Vector3(0, 0, lamp_z)
		add_child(light)
		_room_lights.add_lamp(light)
		lamp_z += LAMP_SPACING
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color.BLACK
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.5, 0.55, 0.6)
	_room_lights.set_environment(environment)
	# Glow only while a Glide's melt is lit (BoreMelt): it blooms only what is
	# brighter than the screens' white, which only the melt is.
	environment.glow_hdr_threshold = 1.1
	environment.glow_intensity = 0.9
	environment.glow_bloom = 0.05
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	# The melt's lights along the Bore's axis, one in each quarter of it.
	var melt_z: Array[float] = []
	var melt_behind: Array[float] = []
	for i in BoreMelt.LIGHTS:
		var z := -LENGTH / 2.0 + (i + 0.5) * LENGTH / BoreMelt.LIGHTS
		melt_z.append(z)
		melt_behind.append(behind_head_at(z))
	_bore_melt.sim = _sim
	add_child(_bore_melt)
	_bore_melt.attach(_column_look, environment, melt_z, melt_behind)
	# Through the Head end cap's window: the Head's chamber out to the face.
	_front_window.sim = _sim
	add_child(_front_window)
	_front_window.build(-LENGTH / 2.0, HABITAT_BEHIND_HEAD_M, BORE_RADIUS, COLUMN_RADIUS,
			OUTER_RADIUS, behind_head_at)
	# Through the Tail end cap's window: the Tail's chamber and the tunnel behind.
	_aft_window.sim = _sim
	add_child(_aft_window)
	_aft_window.build(LENGTH / 2.0, COLUMN_RADIUS, OUTER_RADIUS)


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
		strut.material_override = _surface(Color(0.54, 0.6, 0.64))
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
		rail.material_override = _surface(Color(0.54, 0.6, 0.64))
		rail.position = outward * (OUTER_RADIUS - 0.03)
		rail.basis = Basis(Vector3.BACK, a + PI / 2.0)
		add_child(rail)

		var station := GimballedStation.new()
		station.station_name = STATIONS[i][0]
		station.hue = STATIONS[i][1]
		station.call_tone_hz = STATIONS[i][3]
		station.call_pips = STATIONS[i][4]
		station.position = pivot(i)
		# The Reactor is a pair of panels (#184); the others' pairs follow.
		station.paired = station.station_name == "Reactor"
		add_child(station)
		_stations.append(station)
		if not station.station_name.is_empty():
			_in_use.append(station)
			_sim_names[station] = STATIONS[i][2]
			station.show_keys(KeyMap.bindings_at(STATIONS[i][2]))
		if station.station_name == "Reactor":
			_reactor = station
			_build_reactor_panels()
		elif station.station_name == "Drive":
			_drive = station
			var flight := _flight_display()
			_drive.show_display(flight, FlightDisplay.instrument_shares())
			_build_cockpit(flight)
		elif station.station_name == "Bore Station":
			_bore_station = station
			_bore_station.screen().set_instrument(_bore_instrument())
		elif station.station_name == "Comms":
			_comms = station
			_comms.screen().set_instrument(_comms_instrument())
		elif station.station_name == "Thermal":
			_thermal = station
			_thermal.screen().set_instrument(_thermal_instrument())
		elif station.station_name == "Navigation":
			_navigation = station
			var navigation_displays: Array[Texture2D] = [_scan_display(), _moving_map()]
			_navigation.show_displays(navigation_displays)


## The Cockpit at the front window, facing the Head, showing the Drive's
## flight display (the same picture as the Drive's screen).
func _build_cockpit(flight: Texture2D) -> void:
	_cockpit.position = cockpit_eye()
	add_child(_cockpit)
	_cockpit.show_display(flight)


## The Reactor Station's pair of panels (#184): on the left, in the body of
## its screen, the Shift dial's two lanes, the Boundary countdown with its
## shift lights and the tuning controls (PlasmaDisplay); on the right, the
## selected lane's Residual close up, the Band, the Head's wear and the rest
## of its controls (ReactorDetail).
func _build_reactor_panels() -> void:
	var display := PlasmaDisplay.new()
	display.sim = _sim
	var detail := ReactorDetail.new()
	detail.sim = _sim
	detail.display = display
	display.detail = detail
	_reactor.screen().set_instrument(display)
	_reactor.right_panel().set_instrument(detail)


## The Drive's primary flight display, shown on the Drive Station's screen.
func _flight_display() -> Texture2D:
	var display := FlightDisplay.new()
	display.sim = _sim
	add_child(display)
	return display.get_texture()


## Navigation's scan display (the point cloud, as one of its candidate
## views), shown on the left of the Navigation Station's screen.
func _scan_display() -> Texture2D:
	var display := ScanDisplay.new()
	display.size = _navigation_display_px()
	display.sim = _sim
	add_child(display)
	_scan_view = display
	return display.get_texture()


## The size in pixels of each of Navigation's two displays side by side.
static func _navigation_display_px() -> Vector2i:
	var body := StationScreen.body_size(NAVIGATION_LINES)
	return Vector2i(int((body.x - StationScreen.GAP_PX) / 2.0), int(body.y))


## Navigation's moving map, a cross-section of the whole dive, shown on the
## right of its screen beside the point cloud.
func _moving_map() -> Texture2D:
	var map := MovingMap.new()
	map.size = _navigation_display_px()
	map.sim = _sim
	add_child(map)
	return map.get_texture()


## The Column as an open tube along the Bore, with the whole texture on its
## side: u runs round it, v from 0 at the Tail end (+Z) to 1 at the Head end
## (-Z), matching ColumnStrip, which draws the Head end at the bottom.
## (Godot's CylinderMesh shares its texture with its caps, so it can't.)
func _column_tube() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments := 48
	var tail := LENGTH / 2.0
	var head := -LENGTH / 2.0
	for i in segments:
		var u0 := float(i) / segments
		var u1 := float(i + 1) / segments
		var r0 := Vector3(cos(u0 * TAU), sin(u0 * TAU), 0)
		var r1 := Vector3(cos(u1 * TAU), sin(u1 * TAU), 0)
		var quad := [
			[r0, tail, Vector2(u0, 0)], [r1, tail, Vector2(u1, 0)], [r1, head, Vector2(u1, 1)],
			[r0, tail, Vector2(u0, 0)], [r1, head, Vector2(u1, 1)], [r0, head, Vector2(u0, 1)],
		]
		for corner in quad:
			tool.set_normal(corner[0])
			tool.set_uv(corner[2])
			tool.add_vertex(corner[0] * COLUMN_RADIUS + Vector3(0, 0, corner[1]))
	return tool.commit()


## The Column's surface: a ColumnStrip drawn in a SubViewport and wrapped
## round the Column tube. The strip's height is the Bore's length at the same
## metres as the room, so the Column slides past at exactly the simulation's
## speed(), and its width is the Column's circumference.
func _column_material() -> ShaderMaterial:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(
			roundi(TAU * COLUMN_RADIUS * COLUMN_PIXELS_PER_METRE),
			roundi(LENGTH * COLUMN_PIXELS_PER_METRE))
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.disable_3d = true
	# Clear where the strip draws no Column: the tube's shader paints the
	# Glide's melt there (BoreMelt).
	viewport.transparent_bg = true
	var strip := ColumnStrip.new()
	_column_strip = strip
	strip.sim = _sim
	strip.pixels_per_metre = COLUMN_PIXELS_PER_METRE
	strip.cell_m = 0.1
	strip.grain_m = Vector2(0.07, 0.05)
	strip.behind_head_m = HABITAT_BEHIND_HEAD_M
	strip.show_readout = false
	strip.snap_to_pixels = true
	strip.size = Vector2(viewport.size)
	viewport.add_child(strip)
	add_child(viewport)
	# The Bore lights its own Column, so its colours read true from anywhere
	# in the room (the room's lamp sits on the axis, inside the Column): the
	# material is unshaded, and paints melt where the strip is clear.
	var material := BoreMelt.material(viewport.get_texture())
	strip.shifted = material
	return material


## An end cap at `z`: metal round the Bore and in a rim at the wall, a ring of
## window (EndWindow) between, and its name on the rim at four places round it.
func _add_cap(z: float, colour: Color, label: String, ink: Color) -> void:
	var material := _surface(colour)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	for edge in [[BORE_RADIUS, WINDOW_INNER - EndWindow.FRAME_M], [WINDOW_OUTER + EndWindow.FRAME_M, OUTER_RADIUS]]:
		var cap := MeshInstance3D.new()
		cap.mesh = EndWindow.ring(edge[0], edge[1], 64)
		cap.material_override = material
		cap.position.z = z
		add_child(cap)
	var window := EndWindow.new()
	window.sim = _sim
	window.position.z = z
	add_child(window)
	window.build(WINDOW_INNER, WINDOW_OUTER)
	_end_windows.append(window)
	# Words on the rim, readable from inside the room, at four places round it,
	# each upright to one standing nearer the Bore looking out at it. None is
	# in the Cockpit's view ahead, which is all window.
	var inward := 1.0 if z < 0.0 else -1.0
	for i in 4:
		var a := TAU * i / 4.0
		var text := Label3D.new()
		text.text = label
		text.modulate = ink
		text.font_size = 96
		text.pixel_size = 0.0035
		text.position = Vector3(cos(a), sin(a), 0) * LETTERING_RADIUS + Vector3(0, 0, z + inward * 0.01)
		text.basis = Basis(Vector3.BACK, a - PI / 2.0)
		if inward < 0.0:
			text.basis = text.basis * Basis(Vector3.UP, PI)
		add_child(text)


func _add_along_axis(mesh: Mesh, material: Material, z: float) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	# Godot's cylinders and tori stand on Y; the Habitat's axis is Z.
	node.basis = Basis(Vector3.RIGHT, PI / 2.0)
	node.position.z = z
	add_child(node)


static func _surface(colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	return m
