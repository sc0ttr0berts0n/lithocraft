## The simulation of one dive. Knows nothing of scenes, rendering or input.
##
## Interface shape, copied by every later ticket:
##   commands in   - one method per Station command, e.g. set_power()
##   time step     - advance(dt), dt in simulated seconds
##   state out     - read-only query methods, e.g. depth()
##   events out    - take_events(): events since the last call, then cleared.
##                   Each a Dictionary with a `type` StringName plus fields.
## Heat (Heat), the plasma and its Counter-wave (Plasma), stranding (Stranding),
## the look-ahead (LookAhead), the turning rule and the projected path
## (ProjectedPath), the ring of Stations' slide (RingSlide), Navigation's
## Beam (Beam), Sweep (Sweep), transducer (Transducer) and scan (Scan), the Glide (Glide), Station
## calls and the time rate (StationCalls), the tunnel and the link's rate
## (Tunnel), the survey (Survey), the survey aboard, its sending and its
## payment (SurveyLink), power between the Stations (PowerBudget), what the
## Drive steers for (DriveSteering), the vessel's roll (VesselRoll) and the debug commands' rules
## (DebugCommands) are its own subsystems, reached only through this
## interface; see docs/conventions/simulation-interface.md, "Subsystems".
## This class is the one interface and the conductor of the step; a body of
## state and rules that stands on its own belongs in a subsystem of its own.
class_name DiveSimulation
extends RefCounted

## Speed in metres per second at full power through a Medium of hardness 1.
## Tuned for play (ADR 0001); tests must not depend on its value.
const _FULL_POWER_SPEED := 2.0
## How much Drive power the grip waves can put into a wall of strength 1
## before the wall gives way and they slip. Tuned for play (ADR 0001).
const _GRIP_PER_STRENGTH := 2.0

## Habitat frame: the fixed axes of the vessel that felt_acceleration() is
## given in. TOWARD_HEAD runs along the Bore toward the Head. TOWARD_UNDERSIDE
## is the outer wall that is underneath when the vessel is level.
const TOWARD_HEAD := Vector3.FORWARD
const TOWARD_UNDERSIDE := Vector3.DOWN

## Steering. The turning rule and its constants are ProjectedPath's
## (sim/projected_path.gd), what the Drive steers for DriveSteering's
## (sim/drive_steering.gd).
## The power the Drive's autopilot sets on being engaged: slow and safe, well
## inside what loose sand can grip. Tuned for play (ADR 0001).
const _AUTOPILOT_DRIVE_POWER := 0.3
## The path the Column was cut along is remembered as points at least this
## far apart (straight runs are merged into one piece). Metres.
const _PATH_SAMPLE_M := 0.5

## The sorts sort_upload_queue() does once: which waiting survey goes up the
## link first until the crew changes the order again.
const UPLOAD_OLDEST_FIRST := SurveyLink.OLDEST_FIRST
const UPLOAD_NEWEST_FIRST := SurveyLink.NEWEST_FIRST
const UPLOAD_MOST_VALUABLE_FIRST := SurveyLink.MOST_VALUABLE_FIRST

## The walls of the tunnel behind (tunnel_walls()): lined with glass by the
## Crawl in porous rock, left lumpy and rough by a Glide in porous rock, or
## filled with melt in dense rock, however it was cut.
const TUNNEL_GLASS := Tunnel.GLASS
const TUNNEL_ROUGH := Tunnel.ROUGH
const TUNNEL_SEALED := Tunnel.SEALED

## The link's mode (link_mode()): light up the open tunnel, or sound through
## the rock once it is sealed. The tunnel's physics, never the crew's choice.
const LINK_LIGHT := Tunnel.LINK_LIGHT
const LINK_SOUND := Tunnel.LINK_SOUND

## Earth's surface gravity, m/s^2.
const _GRAVITY := 9.81

## Length of the Lithocraft from Head to Tail, in metres: how far behind the
## Head the Column ends and the tunnel is made. The one account of it: the
## Habitat's room is built from it (its Head section and its own length end at
## the Tail end cap, #212). Tuned for play (ADR 0001).
const VESSEL_LENGTH_M := 12.6

## How fast the Head spins down to idle under Quiet Ship, and back up after,
## as a share of full running per second. The vessel coasts while it spins
## down. Tuned for play (ADR 0001).
const _HEAD_SPIN_RATE := 0.25

## The scan. A pulse is the Beam's (Beam, sim/beam.gd): its width, rays,
## reach and the ground between the pulses it sends by itself are its own;
## the point cloud and how an echo is heard are the scan's (Scan,
## sim/scan.gd); what the rock returns to a ray is the layout's
## (MediumLayout.echoes_along()).

## Boundaries. A Boundary this many metres of depth ahead along the Head's
## line is announced, so the Reactor Station can prepare for the Shift. Tuned
## for play (ADR 0001).
const _BOUNDARY_APPROACH_M := 30.0
## How far apart, metres, the places a Boundary's lie is worked out from
## (_surface_normal()): finer than its waves. Not tuned.
const _NORMAL_STEP_M := 1.0

## A Checklist step's state, as checklist() gives it: still to do, done, or
## missed (its phase was left behind first).
const STEP_PENDING := Checklist.PENDING
const STEP_DONE := Checklist.DONE
const STEP_MISSED := Checklist.MISSED

## The Stations, as named in set_attended(), set_autopilot(), call_urgency()
## and calls.
const STATION_REACTOR := &"reactor"
const STATION_DRIVE := &"drive"
const STATION_THERMAL := &"thermal"
const STATION_NAVIGATION := &"navigation"
const STATION_BORE := &"bore"
## The link to the surface (#191): the transmission, which record goes first,
## the link stopped or started, its mode and surface control's messages.
const STATION_COMMS := &"comms"
## Not a Station: self-destruct's dump into the hull, as store_draw() names it.
const DRAW_SELF_DESTRUCT := &"self_destruct"
const STATIONS: Array[StringName] = [STATION_REACTOR, STATION_DRIVE, STATION_THERMAL,
		STATION_NAVIGATION, STATION_BORE, STATION_COMMS]
## Share of the heat split Thermal's autopilot moves into the Column per
## second while the hull warns: its steadying rule, slow on purpose so a
## sudden heat outruns it. Tuned for play (ADR 0001).
const _AUTOPILOT_SPLIT_RATE := 0.01
## The Shift dial's two channels (see select_channel()).
const CHANNEL_ACTIVE := Plasma.ACTIVE
const CHANNEL_STANDBY := Plasma.STANDBY
## The causes that pull the plasma's steadiness down (see steadiness_causes()).
const CAUSE_WORN := Plasma.CAUSE_WORN
const CAUSE_HOT := Plasma.CAUSE_HOT
const CAUSE_OUT_OF_BAND := Plasma.CAUSE_OUT_OF_BAND
## Why an autopilot disengaged, as &"autopilot_off" carries it: a crew command
## that changed that Station's setting, or the crew's own switch.
const AUTOPILOT_OFF_BY_COMMAND := &"command"
const AUTOPILOT_OFF_BY_SWITCH := &"switch"
## Self-destruct. Seconds the crew must hold the command at Thermal to arm
## it, in real time (advance()'s dt, whatever the time rate), so it is never
## set off by a slip of the hand. The developer's design value (25 November
## 2026), not a constant tuned for play under ADR 0001.
const _SELF_DESTRUCT_HOLD_S := 3.0
## Stranded, how fast self-destruct dumps the emergency store into the hull as
## heat, in the units of set_power(): all the stored energy goes through a
## resistive load and becomes heat (real basis), so a full store is spent in
## well under a minute. Tuned for play (ADR 0001).
const _SELF_DESTRUCT_DUMP := 5.0
## The candidate views of Navigation's scan, awaiting the developer's pick
## (docs/design/14-after-second-checkpoint-as-built.md): a forward scope
## (ahead up the screen, range rings), a plan and section pair (top-down
## over side-on), and a world-up 3D view (deeper always lower). The first is
## shown when a dive starts.
const SCAN_VIEW_FORWARD_SCOPE := &"forward_scope"
const SCAN_VIEW_PLAN_AND_SECTION := &"plan_and_section"
const SCAN_VIEW_WORLD_UP := &"world_up"
const SCAN_VIEWS: Array[StringName] = [SCAN_VIEW_FORWARD_SCOPE, SCAN_VIEW_PLAN_AND_SECTION,
		SCAN_VIEW_WORLD_UP]
## The Beam's three widths (set_beam_width()), widest first: wide and short,
## middle, narrow and long.
const BEAM_WIDE := Beam.WIDE
const BEAM_MIDDLE := Beam.MIDDLE
const BEAM_NARROW := Beam.NARROW
const BEAM_WIDTHS: Array[StringName] = Beam.WIDTHS
## What the Glide is doing (glide_state()): none (the Crawl), gliding
## (spinning up or at speed), dropping out (the jet dying) and idle (halted
## after a Glide, the Head at idle until a Shift spins it up).
const GLIDE_NONE := Glide.NONE
const GLIDE_GLIDING := Glide.GLIDING
const GLIDE_DROPPING_OUT := Glide.DROPPING_OUT
const GLIDE_IDLE := Glide.IDLE
## Fixed seed of each Glide's push, so a dive flown the same is pushed the
## same; each Glide of a dive is pushed differently. Not tuned for play.
const _GLIDE_PUSH_SEED := 53
## Fixed seed of the way the guess of the rock round the vessel errs as pulses
## at a Glide's idle firm it (_firm_held_guess()), the same pulse after pulse
## at one idle. Not tuned for play.
const _IDLE_GUESS_SEED := 71
## How many times coarser waves() draws the guess's spread than its own waves:
## faint lines, a 5x5 grid of them (WobbleGuess.drawn(), #218) a frame on the
## Reactor's screen (the cost budget).
## Not tuned for play.
const _SPREAD_COARSER := 3
## A Glide's line this far off straight up or down (the horizontal part of
## its unit direction) has a heading of its own that the push may turn; nearer
## vertical the heading stays the line's. Not tuned for play.
const _GLIDE_OWN_HEADING := 0.05
## Metres off its line, across it, the Head may have moved before how far the
## scan shows the way along it is worked out afresh (glide_scan_shows()).
## Not tuned.
const _REACH_OFF_LINE_M := 1.0
## Metres the Head covers between fresh looks for where the projected path
## crosses the Inferred Boundary ahead (_look_ahead()), which a new scan or a
## new setting of the Drive also brings: the path's own spacing
## (ProjectedPath), so the look costs nothing a step. Tuned (ADR 0001).
const _CROSSING_EVERY_M := 5.0
## The ranges a Sweep may be taken to (set_sweep_range()), metres, shortest
## first: a longer range takes longer.
const SWEEP_RANGES: Array[float] = Sweep.RANGES
## The pieces start_below() moves the Head in, metres: short enough that no
## piece crosses two Boundaries. Not tuned for play.
const _START_PIECE_M := 1.0
## The density beyond the Boundary ahead (density_ahead()) is read this many
## metres past it, clear of the scatter about the surface; and worked out
## again once the Head has moved this far or turned this many degrees, else
## kept. Not tuned for play: a metre is well inside what the scan resolves.
const _DENSITY_PAST_M := 3.0
const _DENSITY_AHEAD_STEP_M := 1.0
const _DENSITY_AHEAD_TURN_DEG := 1.0
## What a new dive keeps; every other variable starts over as a fresh dive.
## The world (the layout), what was paid for, and events not yet taken.
const _KEPT_BETWEEN_DIVES: Array[StringName] = [&"_layout", &"_events",
		# What was paid and what reached the surface; a new dive starts its own
		# part of the link afresh (SurveyLink.begin_dive()).
		&"_link",
		# Where the crew is: the view tells the simulation, not the dive.
		&"_attended",
		# The luck of relights runs on from dive to dive.
		&"_relight_random",
		# The Scenario being played; each new dive starts its Checklist afresh.
		&"_scenario",
		# The pulse module fitted, an upgrade.
		&"_pulse_module",
		# The cooling grade fitted, an upgrade.
		&"_cooling_grade"]

var _layout: MediumLayout
var _power := 0.0
## Where the Head is in the world frame (see head_position()) and the way it
## points there, unit length. Starts at the surface, Head straight down.
var _position := Vector3.ZERO
var _direction := Vector3.DOWN
## What the Drive steers for: the Course Navigation plots, the Drive's
## override, the lean and the steering effort (sim/drive_steering.gd).
var _drive := DriveSteering.new()
## What waits for EXEC while the Drive's autopilot holds: a Course
## (sim/pending_set.gd, #195; a Glide plot never pends, #240).
var _pending := PendingSet.new()
## The last compass heading the vessel had while not pointing straight up or
## down, where heading has no meaning. Degrees, 0 along -Z, 90 along +X.
var _bearing := 0.0
## The vessel's roll about its Bore, held upright to gravity by default
## (sim/vessel_roll.gd).
var _roll := VesselRoll.new()
## How hard the Head is steering: 0 even heating, 1 the tightest arc.
var _steering := 0.0
## The path so far as (distance along it, world place) points, for the Column.
var _path_distances := PackedFloat64Array([0.0])
var _path_places := PackedVector3Array([Vector3.ZERO])
var _speed := 0.0
var _slip := 0.0
## Thermal: the share of heat sent into the Column; the rest goes outward.
var _heat_split := 0.0
## The vessel's heat and the hull it passes through (sim/heat.gd).
var _heat: Heat
## How fast the hull's temperature changed over the last step, in kelvin per
## second: above 0 warming.
var _hull_warming := 0.0
## Metres travelled along the path since the dive began.
var _distance := 0.0
## The Bore Station's survey of the Column and the features found in it
## (sim/survey.gd).
var _survey := Survey.new()
## The tunnel behind the Tail and the link's rate up it (sim/tunnel.gd).
var _tunnel := Tunnel.new()
## The survey aboard, its sending up the link and its payment
## (sim/survey_link.gd).
var _link := SurveyLink.new()
## Events raised since the last take_events(), oldest first.
var _events: Array[Dictionary] = []
## Quiet Ship: set by Navigation; the Head spins down and the Bore shutters.
var _quiet_ship := false
## How hard the Head is running, 0 (idle) to 1 (running). Starts running.
var _head_activity := 1.0
## The vessel's own noise during the last step (sim/noise_floor.gd).
var _noise := NoiseFloor.new()
## The grade of the pulse module fitted (Echoes.heard_noise()).
var _pulse_module := Echoes.FIRST_GRADE
## The grade of Thermal's pumps fitted (fit_cooling()): how fast they draw a
## Glide's heat out of the Head, and so how far a Glide reaches.
var _cooling_grade := Heat.FIRST_COOLING_GRADE
## Power between the systems during the last step (sim/power_budget.gd).
var _budget := PowerBudget.new()
## Quiet Ship's ordered shed and restore, and whether the low power is
## planned (sim/power_shed.gd).
var _shed := PowerShed.new()
## The Head's plasma, its Counter-waves and the Head's wear (sim/plasma.gd).
var _plasma: Plasma
## Navigation's scan: the point cloud, surface control's survey, the Inferred
## Boundaries and the targets' regions (sim/scan.gd).
var _scan := Scan.new()
## The density beyond the Boundary ahead as last worked out (density_ahead()),
## and the scan's revision, the Head's place and its direction it was worked
## out for.
var _density_ahead := Vector3(NAN, NAN, 0.0)
var _density_ahead_revision := -1
var _density_ahead_from := Vector3.ZERO
var _density_ahead_facing := Vector3.ZERO
## Seconds simulated this dive, stranded time included: what a point's age is
## counted from.
var _dive_time := 0.0
## Navigation's Beam: its width, its switch and the ground since its last pulse.
var _beam := Beam.new()
## The Glide (sim/glide.gd): the one plotted, the one running, and where
## every Glide of this dive ran.
var _glide := Glide.new()
## True while the last step's Glide slapped its sheath's wall, wearing the
## hull (hull_taking_damage()).
var _glide_slapping := false
## How far the scan shows the way for a Glide, as last worked out along each
## way it is asked (#159): the Course's (glide_scan_shows(), the Checklist)
## and the Head's (start_glide()), so screens polling both never work it out
## afresh by turns. How many times it has been (glide_reach_workings()).
var _reach_on_course := ReachWorked.new()
var _reach_on_head := ReachWorked.new()
var _reach_workings := 0
## Navigation's Sweep: its range, and the spiral it is winding, if any.
var _sweep := Sweep.new()
## The debug commands' settings and rules, and which of SCAN_VIEWS
## Navigation's scan display draws (sim/debug_commands.gd).
var _debug := DebugCommands.new()
## Depth at which the Head's line meets the Boundary last announced as
## approaching, or NAN for none (from its crossing), and which Boundary that is
## (an index of the layout's, -1 for none).
var _announced_boundary := NAN
var _announced_index := -1
## The look-ahead (sim/look_ahead.gd): the Inferred Boundary ahead along the
## Head's direction, the countdown to it, and the scan's guess of the Wobble
## beyond it, which STANDBY previews. It is handed the patches and the Head's
## movement, never the layout.
var _look := LookAhead.new()
## Listening (sim/listening.gd): the Head's own cutting heard back off the
## next Boundary, handed to the look-ahead beside the patches.
var _listening := Listening.new()
## How hard the Head cut in the last step, 0 (not at all) to 1: the gripped
## share of the Drive's power, while the Head spins (_crawl()); 0 in a Glide
## and stranded. Listening's source.
var _cutting := 0.0
## Where the projected path crosses the Inferred Boundary ahead and the
## stretch of it where that crossing may truly lie (LookAhead.shot_at()), and
## what it was found for (_find_crossing()): the guess is as sure as the scan
## is of the Boundary there, and the spot shot is aimed at it.
var _found := LookAhead.Shot.new()
var _crossing_for := []
## Navigation's transducer (sim/transducer.gd): every pulse heats it, the
## Reactor's spot shot too; hot, it hears less clearly, and at the top it
## refuses to pulse until it cools.
var _transducer := Transducer.new()
## The Reactor's spot shot is to go out on the next step (spot_shot()).
var _spot_shot_pending := false
## Where the spot shot would go now (_found aimed from where the Head is),
## and what it was aimed for (_shot()).
var _shot_now: LookAhead.Shot = null
var _shot_for := []
## Stranding, rescue and death: what losing the plasma or the hull comes to
## (sim/stranding.gd).
var _stranding := Stranding.new()
## A relight asked for since the last step.
var _relight_asked := false
## The luck of relights. Fixed seed, so a run is the same every time; kept
## between dives, so each dive does not replay the last one's luck.
var _relight_random := RandomNumberGenerator.new()
## Stations a crew member is at (StringName -> true).
var _attended := {}
## The ring of Stations' slide along the Habitat (sim/ring_slide.gd).
var _ring := RingSlide.new()
## Stations whose autopilot is engaged (StringName -> true). All start off.
var _autopilot := {}
## Station calls, the acknowledge and the time rate (sim/station_calls.gd).
var _calls := StationCalls.new()
## True once the Head has come back up to the surface: the dive is over and
## its survey sold. Nothing moves until new_dive().
var _surfaced := false
## Self-destruct: whether the crew holds the command now, how long they have
## held it (real seconds), whether a hold must be let go before another
## counts (after arming or cancelling), and whether it is running.
var _self_destruct_held := false
var _self_destruct_hold := 0.0
var _self_destruct_needs_release := false
var _self_destructing := false
## The crew's settings from just before self-destruct started, which a cancel
## restores: power, heat_split, quiet_ship.
var _crew_settings := {}
## Why the crew died (&"heat" or &"self_destruct"), or &"" while alive.
var _death_cause := &""
## The Scenario being played (an empty one by default: no Orders, no
## Checklist) and this dive's progress through it; see set_scenario().
var _scenario := Scenario.new()
var _checklist: Checklist
## How many of _events the Checklist has already been shown, and events
## taken (take_events()) before it saw them, which it sees next.
var _events_checked := 0
var _events_unseen: Array[Dictionary] = []
## How the dive ended (see outcome()), set once it ends; empty under way.
var _outcome := {}


func _init(layout: MediumLayout) -> void:
	_layout = layout
	_heat = Heat.new(surroundings_temperature())
	_relight_random.seed = 29
	_plasma = Plasma.new(_wobble())
	_look_ahead()
	_checklist = Checklist.new(_scenario)
	_share_power()


# --- Commands -------------------------------------------------------------

## Drive Station: the share of available power sent to advancing, 0 to 1.
## A lever (#195): it acts at once and leaves the Drive's autopilot engaged.
func set_power(power: float) -> void:
	if _off_the_crew():
		return
	_power = clampf(power, 0.0, 1.0)


## Navigation: plots the Course, the compass heading and pitch the Drive steers
## toward, in degrees. Heading 0 along the world's -Z, 90 along +X; pitch +90
## the Head straight down (diving), 0 level, -90 straight up (climbing). The
## vessel turns toward it along an arc no tighter than minimum_turn_radius(),
## and only while it moves. Heading has no effect while the pitch is straight
## up or down. A Glide plotted along the old Course is given up; a Glide
## running holds its own line, and the vessel turns only once it has ended.
## While the Drive's autopilot holds (#195) the Course does not change: the
## new one pends (has_pending_course()) until exec_pending() makes it live,
## or is dropped if the autopilot lets go; one set back onto the live Course
## leaves none pending. Raises &"course_plotted", or &"course_pending".
func set_course(heading_degrees: float, pitch_degrees: float) -> void:
	if _off_the_crew():
		return
	_disengage_on_command(STATION_NAVIGATION)
	if autopilot(STATION_DRIVE):
		_pend_course(heading_degrees, pitch_degrees)
		return
	_plot_course(heading_degrees, pitch_degrees)


## Navigation's COURSE TO TARGET (#197): the Course aimed straight at the
## middle of the target the Orders name `label`, as the scan has it
## (target_regions()), from where the Head is now; set_course() of that, so
## under the Drive's autopilot it pends until EXEC. A target the scan has no
## place for (none of that label, or no survey) changes nothing.
func course_to_target(label: StringName) -> void:
	for region in target_regions():
		if region.label == label:
			var aim := DriveSteering.aim_at(region.centre - _position)
			set_course(aim.x, aim.y)
			return


func _plot_course(heading_degrees: float, pitch_degrees: float) -> void:
	_drive.plot(heading_degrees, pitch_degrees)
	_glide.plot(0.0, 0.0)  # A Glide plotted along the old Course is given up.
	_events.append({type = &"course_plotted", heading = course_heading(), pitch = course_pitch()})


func _pend_course(heading_degrees: float, pitch_degrees: float) -> void:
	_pending.pend_course(heading_degrees, pitch_degrees)
	if is_zero_approx(wrapf(_pending.heading() - course_heading(), -180.0, 180.0)) \
			and is_equal_approx(_pending.pitch(), course_pitch()):
		_pending.drop_course()
	_events.append({type = &"course_pending", heading = dialled_heading(), pitch = dialled_pitch(),
			pending = has_pending_course()})


## Drive: how hard to steer toward the Course, 0 (not at all) to 1 (the
## tightest arc). Steering harder turns sooner but spends more power, and so
## makes more heat. The Drive's autopilot never steers harder than a gentle
## share of full, whatever this is. A lever (#195): it acts at once and
## leaves the Drive's autopilot engaged.
func set_steering_effort(effort: float) -> void:
	if _off_the_crew():
		return
	_drive.set_effort(effort)


## Drive: nudges the pitch it steers for one step of nudge_degrees(), down
## (toward diving) for a positive `direction`, up for a negative one; only the
## sign counts. The first nudge begins the Drive's override from what it
## steers for now (the Course), and each later one moves on from there: the
## only way the Drive leaves the Course, which is Navigation's alone to plot.
## The override holds until end_override(), until a nudge or a newly plotted
## Course brings the two together again, or until the Drive's autopilot is
## engaged. Ignored while nobody is at the Drive. In a Glide it turns the
## Glide one glide_nudge_degrees() steeper or shallower instead (holding it on
## its line, glide_off_line()), and what the Drive steers for stays as it was.
func nudge_pitch(direction: float) -> void:
	_nudge(0.0, signf(direction) * DriveSteering.nudge_degrees())


## Drive: nudges the compass heading it steers for one step of
## nudge_degrees(), right (clockwise from above) for a positive `direction`,
## left for a negative one; otherwise as nudge_pitch(). While the Drive
## steers straight up or down, where heading means nothing, it turns the lean
## (lean()) instead and nothing else: the Drive steers for what it did, and
## the next pitch nudge tilts toward the lean. In a Glide it turns the Glide
## one glide_nudge_degrees() right or left, vertical or not (nudge_pitch()).
func nudge_heading(direction: float) -> void:
	_nudge(signf(direction) * DriveSteering.nudge_degrees(), 0.0)


func _nudge(heading_degrees: float, pitch_degrees: float) -> void:
	if _off_the_crew():
		return
	if not attended(STATION_DRIVE):
		return
	_disengage_on_command(STATION_DRIVE)
	if _glide.active():
		# In a Glide a nudge turns it, finely, and holds, and what the Drive steers for
		# stays as it was: the Glide runs straight; turns are the Crawl's.
		_glide.nudge(heading_degrees, pitch_degrees)
		return
	_drive.nudge(heading_degrees, pitch_degrees)


## Drive: gives up an override and steers toward the Course again: what
## the Drive's autopilot does, so it leaves the autopilot as it is (#195).
func end_override() -> void:
	if _off_the_crew():
		return
	_drive.end_override()


## Drive: rolls the vessel about its Bore one roll_nudge_degrees(), to the
## right (clockwise seen from behind, looking the way the Head points) for a
## positive `direction`, to the left for a negative one; only the sign
## counts. The first leaves the default, held upright to gravity, as a nudge
## leaves the Course: the vessel then holds its roll off upright, in any
## attitude, until hold_upright() (or engaging the Drive's autopilot) puts the
## default back. While the Drive steers straight up or down outside a Glide,
## where upright is the top facing the Lean (roll()), a roll turns the Lean
## instead, the way the vessel's top turns (straight down a roll to the right
## turns it right; straight up, left), and the vessel rolls with it; what the
## Drive steers for is untouched. It rolls at a limited rate, in the Crawl and
## the Glide alike, never changing the way the Head points. Ignored while
## nobody is at the Drive.
func nudge_roll(direction: float) -> void:
	if _off_the_crew() or not attended(STATION_DRIVE) or is_zero_approx(direction):
		return
	_disengage_on_command(STATION_DRIVE)
	var degrees := signf(direction) * VesselRoll.nudge_degrees()
	if not _glide.active() and _drive.steers_straight_up_or_down():
		_drive.nudge(degrees * signf(_drive.steered_pitch()), 0.0)
		return
	_roll.nudge(degrees)


## Drive: puts the roll's default back: the vessel rolls upright to gravity
## again, at its limited rate. Ignored while nobody is at the Drive.
func hold_upright() -> void:
	if _off_the_crew() or not attended(STATION_DRIVE):
		return
	_disengage_on_command(STATION_DRIVE)
	_roll.hold_upright()


## Drive: starts the Glide Navigation plotted (plot_glide()), on the next
## step: the jet builds over a few seconds and the vessel runs dead straight
## along the way the Head points for the plotted length, or as far as its
## reach from here (glide_reach()) if that is less. Refused (glide_refusal() says why)
## unless a Glide is plotted, the plasma lit, Quiet Ship off and the vessel
## straight on the Course (not turning toward it, nor nudged off it); from
## the idle a Glide ends in it needs no tuning. The one Drive command that
## leaves its autopilot as it is (#161): the autopilot may hold a Glide's line
## loosely, so one crew member can glide while working another Station, and
## starting the Glide does not undo that; a nudge in it still disengages it.
## Raises &"glide_started".
func start_glide() -> void:
	if _off_the_crew() or not glide_refusal().is_empty():
		return
	# The Column is melted from here on: what was being recorded closes as a
	# stretch of its own, and the Bore Station's observing ends.
	_keep(_survey.close_part(_distance))
	_survey.set_observed(-1)
	if _sweep.running():
		_end_sweep(false)  # The jet's roar drowns it: a Glide is deaf.
	_glide.spin_up()
	# The rock it begins in, as the crew know it: the guess held (at the idle
	# of a Glide before, or settling into rock a crossing entered), or else
	# the Wobble felt on the plasma, which ACTIVE was cutting, read before the
	# Glide begins and the plasma feels none (#169). Never the layout's word
	# for rock the plasma has not felt (#159).
	var began_in := _look.guess() if _look.holding() else WobbleGuess.of(_felt_wobble(), 1.0, 0)
	_glide.start(_position, _direction, _glide_reach_along(_direction),
			_scan_shows_along(_direction, _reach_on_head), _distance,
			_bearing, _GLIDE_PUSH_SEED * 1009 + _glide.stretches().size())
	_glide.began_in(began_in)
	_steering = 0.0
	_announced_boundary = NAN  # No Shift is due in a Glide: nothing to announce.
	_announced_index = -1
	_events.append({type = &"glide_started", length = _glide.length(), distance = _distance})


## Drive: drops out of the running Glide: the jet dies over a couple of
## seconds and the vessel halts short of the plotted end, the Head at idle,
## as at the end. Ignored with no Glide running. A command: it disengages the
## Drive's autopilot.
func drop_out_of_glide() -> void:
	if _off_the_crew() or _glide.state() != GLIDE_GLIDING:
		return
	_disengage_on_command(STATION_DRIVE)
	_glide.drop_out()


## Bore Station: the crew lock on to this feature in the Column, by id (see
## features_in_column()), to observe and record it; it is observed only while
## they are alongside it (set_crew_behind_head()), riding along the Bore with
## it on the Arm (#179). -1, or a feature not now in the Column, observes
## nothing. Observing records; nothing is ever cut out of the Column. A
## reading, not a setting: it leaves the Bore Station's autopilot as it is.
func set_observed_feature(id: int) -> void:
	var observable := id >= 0 and id < _survey.feature_count() and _in_column(_survey.features()[id])
	_survey.set_observed(id if observable else -1)


## Where along the Column the crew are, metres behind the Head: told every
## step, as set_attended() is, from where the Arm carries them along the Bore.
## A feature locked on to is observed only while they are alongside it: within
## their body's reach along the Bore, from their feet to over their head
## (CrewBody, #231), as gravity hangs them. Until
## anything says (NAN), they keep alongside whatever they lock on to.
func set_crew_behind_head(metres: float) -> void:
	_survey.set_crew_behind_head(metres)


## Bore Station: the Drive halt, so the crew can stop the vessel to look. The
## Drive's throttle goes to nothing, as set_power(0.0) does, and its autopilot
## lets go; the Drive's own throttle sets it going again. Ignored while a
## Glide runs: there is no Column to look at, and the Drive drops out.
func halt_drive() -> void:
	if _off_the_crew() or gliding():
		return
	_disengage_on_command(STATION_DRIVE)
	_power = 0.0


## Comms: sorts the queue of survey waiting to go up the link once, by one
## of the UPLOAD_* sorts (#229); the queue then holds that order, records
## recorded later joining at its foot. Anything else is ignored. A
## transmission set aside part-way up keeps what it has sent.
func sort_upload_queue(rule: StringName) -> void:
	_link.sort(rule)


## Comms: moves the record at place `from` in upload_queue() to place `to`
## (#198, dragged in Comms' QUEUE). A transmission set aside keeps what it
## has sent, as a sort does. Nothing with nothing aboard, or a record put
## back where it was.
func move_in_queue(from: int, to: int) -> void:
	_link.move(from, to)


## Comms: whether the link sends the survey aboard up to the surface.
## On at the start of a dive. Stopping it cuts the link: the transmission in
## flight is lost, paid nothing, and goes again from its start. While stranded
## the link runs on the emergency store, so stopping it keeps the store for a
## relight.
func set_uploading(on: bool) -> void:
	_link.set_uploading(on)


## Thermal Station: the share of the heat sent into the Column, 0 to 1. The
## rest goes outward into the surrounding Medium through the hull. While
## stranded it is how hard the pumps run on the emergency store, carrying the
## heat soaking into the hull into the Column (see stranding_clock()); they
## stop when the plasma is lost, so stranding sets it to 0.
func set_heat_split(to_column: float) -> void:
	if _off_the_crew():
		return
	_disengage_on_command(STATION_THERMAL)
	_heat_split = clampf(to_column, 0.0, 1.0)


## Navigation: send one sound pulse ahead. Its echoes are added to the point
## cloud on the next step. A reading, not a setting: it leaves Navigation's
## autopilot as it is.
func pulse() -> void:
	if _off_the_crew():
		return
	if _transducer.locked():
		_events.append({type = &"pulse_refused", station = STATION_NAVIGATION})
		return
	_scan.ask_pulse(false)


## Reactor: send the Reactor's own pulse, the spot shot, on the next step. It
## aims itself at where the projected path crosses the Inferred Boundary ahead
## (dead ahead when the path crosses none the scan shows), at the narrowest
## Beam width whose cone takes in the stretch of path where the crossing may
## truly lie (the Boundary's plus-or-minus there), so its echoes are
## concentrated where the vessel will cross, and STANDBY's guess, which is as
## sure as the scan is there, firms the more. It heats the transducer as any
## pulse does, and is refused, as any is, while the transducer is at the top
## (transducer_locked()). It never changes Navigation's Beam: its width, aim
## and switch stay as they were. A reading, not a setting: it leaves every
## autopilot as it is. Raises &"spot_shot_sent", or &"pulse_refused".
func spot_shot() -> void:
	if _off_the_crew():
		return
	if _transducer.locked():
		_events.append({type = &"pulse_refused", station = STATION_REACTOR})
		return
	_spot_shot_pending = true


## The width the Reactor's spot shot would go out at now (spot_shot()), one
## of BEAM_WIDTHS: the narrowest whose cone takes in the stretch of the
## projected path where its crossing of the Inferred Boundary ahead may truly
## lie; BEAM_NARROW with no crossing. What it is sent at and drawn at alike.
## Constant work, as every spot_shot_* query but the section: the crossing
## the last step found (_find_crossing()), aimed from where the Head is.
func spot_shot_width() -> StringName:
	return _shot().width


## The half-angle of the spot shot's cone at spot_shot_width(), degrees.
func spot_shot_half_angle() -> float:
	return Beam.half_angle_of(_shot().width)


## The spot shot's axis now, unit length in the world frame: from the Head
## at spot_shot_crossing(), or heading() with no crossing. Navigation's Beam
## (beam_axis()) is its own and never follows it.
func spot_shot_axis() -> Vector3:
	return _shot().axis


## Where the projected path crosses the Inferred Boundary ahead, the place
## the spot shot is aimed at, in the world frame (as head_position()); NAN in
## every part with no crossing the scan shows. Constant work: as the last
## step found it.
func spot_shot_crossing() -> Vector3:
	return _shot().crossing


## How far either way along the projected path that crossing may truly lie,
## metres (the Boundary's plus-or-minus there); 0 with no crossing.
func spot_shot_crossing_doubt() -> float:
	return _shot().doubt


## How much a spot shot sent now would firm STANDBY's guess, against one
## sent with the transducer cool: its echo off the crossing (from as far as
## the crossing is, at its width's gain, through the Medium the Head is in)
## heard clearly over the noise now, as a share of how clearly a cool
## transducer would hear it over the same noise. 1 cool, less the hotter.
## Real basis: a receiver's sensitivity falls as it heats, and an echo's
## worth to a stack goes as its signal over noise.
func spot_shot_firming() -> float:
	var shot := _shot()
	var metres := 0.0 if not shot.aimed() else _position.distance_to(shot.crossing)
	var gain := Echoes.gain_of(Beam.half_angle_of(shot.width))
	var strength := gain * exp(-Echoes.fading(metres, _medium_here().sound_carrying)) * navigation_supplied()
	var cool := Echoes.clarity(strength, Echoes.heard_noise(_noise.total(), _pulse_module))
	if cool <= 0.0:
		return 0.0
	return Echoes.clarity(strength, _heard_noise()) / cool


## The level way the spot shot's section looks (spot_shot_section()), unit
## length: toward the crossing across the ground, or along the compass
## heading (heading_degrees()) when the crossing lies straight below or
## above, or there is none.
func spot_shot_onward() -> Vector3:
	var shot := _shot()
	var level := Vector3.ZERO
	if shot.aimed():
		level = shot.crossing - _position
		level.y = 0.0
	if level.length() < 1.0:
		level = Vector3(_direction.x, 0.0, _direction.z)
	if level.length() < 0.01:
		var bearing := deg_to_rad(_bearing)
		return Vector3(sin(bearing), 0.0, -cos(bearing))
	return level.normalized()


## The Inferred Boundary the spot shot is aimed at, in section along
## spot_shot_onward() (LookAhead.section_of()): `count` places from `behind`
## metres before the crossing to `beyond` past it across the ground, each
## with how far up or down it may truly lie. Empty with no crossing. A walk
## over the patches each call: a view asks it at its pace, not every frame.
func spot_shot_section(behind: float, beyond: float, count: int) -> LookAhead.Section:
	return LookAhead.section_of(_scan.inferred(), _shot().crossing, spot_shot_onward(), _position,
			behind, beyond, count)


## Navigation: the Beam's width, one of BEAM_WIDTHS (an unknown one is
## ignored). All three spend the same energy, so the narrower reaches further
## over a smaller angle. A setting, not a reading (it holds, and changes what
## every later pulse sounds): it disengages Navigation's autopilot.
func set_beam_width(width: StringName) -> void:
	if _off_the_crew() or not width in BEAM_WIDTHS:
		return
	_disengage_on_command(STATION_NAVIGATION)
	_beam.set_width(width)


## Navigation: the switch that pulses the Beam by itself as the vessel covers
## ground, about once per stretch of new ground; a halted vessel sends none.
## Its pulses are as noisy as a hand pulse sent under way. A setting, not a
## reading: it disengages Navigation's autopilot.
func set_beam_pulsing(on: bool) -> void:
	if _off_the_crew():
		return
	_disengage_on_command(STATION_NAVIGATION)
	_beam.set_pulsing(on)


## Navigation: aims the Beam off the vessel's axis, degrees: `across` toward
## the vessel's right (negative, its left), then `up` toward its top
## (negative, its underside); see beam_aim(). Each is held to square across
## the vessel, so the Beam never points behind it, and rays of a wide cone
## that would leave behind are not sent. The aim is relative to the vessel
## and turns with the Head; 0, 0 is dead ahead. A setting, not a reading (it
## holds, and changes where every later pulse sounds, by hand or by itself):
## it disengages Navigation's autopilot.
func set_beam_aim(across: float, up: float) -> void:
	if _off_the_crew():
		return
	_disengage_on_command(STATION_NAVIGATION)
	_beam.set_aim(Vector2(across, up))


## Navigation: aims the Beam along `direction` (world frame, any length),
## as near as set_beam_aim() allows: the cone dragged on the scope (#246).
## A way behind the vessel goes no further than square across.
func aim_beam_toward(direction: Vector3) -> void:
	var way := direction.normalized()
	if way.is_zero_approx():
		return
	var up := asin(clampf(way.dot(vessel_top()), -1.0, 1.0))
	var across := atan2(way.dot(vessel_right()), way.dot(_direction))
	set_beam_aim(rad_to_deg(across), rad_to_deg(up))


## Navigation: start a Sweep, the prospecting scan, at the range set
## (set_sweep_range()). One narrow beam winds in a spiral about the way the
## Head points now, from the edge of the Beam's cone out to square across,
## each turn taking the same time, so its points lie thickest ahead and thin
## toward the sides, and none comes from behind. It takes sweep_duration()
## and its points join the cloud as it goes, a batch at a time. Each ray
## leaves from where the Head then is and is placed as if from where the Sweep
## began, so under way the picture smears; halted at Quiet Ship it is clean.
## A reading, not a setting: it leaves Navigation's autopilot as it is.
## Ignored while one runs, stranded, and in a Glide, which is deaf (starting
## a Glide ends a running Sweep). Raises &"sweep_started".
func start_sweep() -> void:
	if _off_the_crew() or _sweep.running() or stranded() or _glide.active():
		return
	_scan.begin_sweep()
	_sweep.start(heading(), head_position(), _beam.half_angle())
	_events.append({type = &"sweep_started", range = _sweep.running_range(),
			quiet_ship = _quiet_ship})


## Navigation: cut the running Sweep short. What it has heard joins the
## cloud; the outer turns it never reached are not taken. A reading, as
## start_sweep() is. Raises &"sweep_ended" (not finished).
func stop_sweep() -> void:
	if _off_the_crew() or not _sweep.running():
		return
	_end_sweep(false)


## Navigation: the range of the next Sweep, one of SWEEP_RANGES (another is
## ignored, and so is any while a Sweep runs). Longer reaches further and
## takes longer. A setting: it disengages Navigation's autopilot.
func set_sweep_range(metres: float) -> void:
	if _off_the_crew() or _sweep.running() or not metres in SWEEP_RANGES:
		return
	_disengage_on_command(STATION_NAVIGATION)
	_sweep.set_range(metres)


## Navigation: Quiet Ship on or off. On, the Head spins down to idle and the
## vessel halts whatever the Drive asks, so a pulse is not drowned by the
## vessel's own noise, and the systems below priority 1 are switched off one
## priority at a time over about two seconds (PowerShed: by default the
## Fabricator, the Habitat lights, the Bore Station's shutters, Comms), each
## raising &"power_stepped". Off, they come back in reverse, the Head spins
## back up and the Drive's power setting applies again. A Station short of
## power meanwhile only reports (planned_low_power()). In a
## Glide, Quiet Ship drops out of it (drop_out_of_glide()), and the idle the
## Glide ends in is held by Quiet Ship once a Shift ends it.
func set_quiet_ship(on: bool) -> void:
	if _off_the_crew():
		return
	_disengage_on_command(STATION_NAVIGATION)
	_quiet_ship = on
	if on:
		_glide.drop_out()


## Navigation: plots a Glide of `metres` along the Course from where the Head
## is, held to glide_reach(), the most the Head's heat allows along it (0
## clears the plot). The Drive starts it (start_glide()); plotting a new Course gives
## it up. Ignored while a Glide runs. A setting: it disengages Navigation's
## autopilot. It acts at once, the Drive's autopilot on or off (#240): a Glide
## does not happen when EXEC is pressed, so it never pends. It lies along the
## live Course, so a pending Course made live (exec_pending()) gives it up.
## Raises &"glide_plotted".
func plot_glide(metres: float) -> void:
	if _off_the_crew() or _glide.active():
		return
	_disengage_on_command(STATION_NAVIGATION)
	_glide.plot(metres, glide_reach())
	_events.append({type = &"glide_plotted", length = _glide.plotted()})


## EXEC (#195): makes the pending Course live, as set_course() would
## hand-flying, giving up a Glide plotted along the old one. The Drive's or
## Navigation's command, which leaves every autopilot as it is. Nothing
## pending, it does nothing. Raises &"course_plotted", then
## &"pending_executed".
func exec_pending() -> void:
	if _off_the_crew() or not has_pending():
		return
	var made_live := _pending
	_pending = PendingSet.new()
	if made_live.has_course():
		_plot_course(made_live.heading(), made_live.pitch())
	_events.append({type = &"pending_executed"})


## Whether a crew member is at this Station (one of STATIONS) to work it.
## Being there matters only for commands that need the crew present (the
## Drive's nudges, self-destruct's hold); whether a Station steadies itself
## is its autopilot's switch alone (set_autopilot()). All start unattended.
func set_attended(station: StringName, attended: bool) -> void:
	if station in STATIONS:
		_attended[station] = attended


## Engages or disengages this Station's autopilot (one of STATIONS): the
## crew's switch. Engaged, the Station applies its steadying rule: the
## Reactor tunes ACTIVE's Counter-wave toward the Wobble, slowly; Thermal
## slowly sends heat into the Column while the hull warns; the Drive follows
## the Course (ending any override) at slow, safe power, steering gently, and
## backs its power off to the grip limit while it slips; while it holds, the
## Course pends until EXEC (exec_pending(), #195), the Glide plot never (#240).
## Navigation's and the Bore Station's have no rule yet. Comms has no
## autopilot (#229, has_autopilot()): the switch is refused there, and the
## link sends whoever is at it. Off, a Station holds its setting and does
## nothing more; its calls still come. Any crew command at a Station that
## changes its setting or acts (a Shift, a relight) disengages its autopilot;
## taking a reading (a pulse, observing a feature) does not, nor do the
## Drive's levers (throttle, steering effort) and its way back to the Course.
## Every autopilot starts off each dive.
## Disengaging raises &"autopilot_off"; the Drive's drops its pending set
## (&"pending_dropped").
func set_autopilot(station: StringName, engaged: bool) -> void:
	if not has_autopilot(station) or (station != STATION_BORE and _off_the_crew()):
		return
	if not engaged:
		_disengage(station, AUTOPILOT_OFF_BY_SWITCH)
		return
	if autopilot(station):
		return
	_autopilot[station] = true
	if station == STATION_DRIVE:
		_drive.end_override()
		_roll.hold_upright()
		_power = _AUTOPILOT_DRIVE_POWER


## The crew has taken this Station's controls (any command but a reading):
## its autopilot lets go.
func _disengage_on_command(station: StringName) -> void:
	_disengage(station, AUTOPILOT_OFF_BY_COMMAND)


func _disengage(station: StringName, cause: StringName) -> void:
	if not autopilot(station):
		return
	_autopilot.erase(station)
	_events.append({type = &"autopilot_off", station = station, cause = cause})
	if station == STATION_DRIVE and has_pending():
		_pending = PendingSet.new()
		_events.append({type = &"pending_dropped", cause = cause})


## How many times normal to run the simulation: advance(dt) then runs
## dt x rate simulated seconds. Clamped to 1..max_time_rate(). A warning (any
## call but a feature in the Column, see call_warns()) that begins, changes
## reason or grows more urgent returns it to 1, and while a warning sounds
## (call_sounding()) it cannot be raised above 1; once the crew acknowledge it
## (acknowledge_calls()) they may raise it again while the warning still
## shows. A feature of interest never touches it. Stranded, it can be raised
## whatever calls: the crew wait on the link and the store, and nothing else
## moves. So it can while self-destruct runs, with the Stations off the crew:
## calls neither hold it down nor return it to 1.
func set_time_rate(rate: float) -> void:
	_calls.set_time_rate(rate, stranded() or _self_destructing)


## The master acknowledge, from anywhere and at any time: every call now
## sounding falls silent. Each call still shows (call_urgency(), call_reason()
## as before); an acknowledged call sounds again only if its reason changes or
## it grows more urgent, and a call that ends and comes back is a new call.
## It is no Station's command, so it disengages no autopilot.
func acknowledge_calls() -> void:
	_calls.acknowledge()


## Start another dive after surfacing (under its own power, brought home
## through the open tunnel, or rescued), or after death in a rebought
## Lithocraft: it is at the surface ready to dive with a whole hull, every
## Station setting back at its start. What was paid is kept. Ignored unless surfaced() or dead(). Raises &"new_dive".
func new_dive() -> void:
	if not (_surfaced or dead()):
		return
	_start_fresh()
	_begin_scenario()
	_events.append({type = &"new_dive", paid = paid()})


## Resets every script variable to a fresh simulation's except those kept
## between dives (_KEPT_BETWEEN_DIVES), and starts counting a new dive's pay.
func _start_fresh() -> void:
	var fresh := DiveSimulation.new(_layout)
	for property in get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE \
				and not StringName(property.name) in _KEPT_BETWEEN_DIVES:
			set(property.name, fresh.get(property.name))
	_link.begin_dive()


## Reactor Station: try to relight the Head on the next step. Only while
## stranded: the pulse that strikes the plasma (relight_cost()) comes from the
## emergency store, and a relight the store cannot pay for is refused. It
## lights with relight_chance(); lit, the stranding ends and the dive goes on;
## failed, the energy is spent. Raises &"relight_result".
func relight() -> void:
	if _off_the_crew():
		return
	if stranded():  # Only stranded does a relight do anything.
		_disengage_on_command(STATION_REACTOR)
	_relight_asked = true


## Plays this Scenario from here: its Orders and Checklist start afresh and
## its start state (Scenario.prepare) is applied. Kept for every later dive,
## each starting its Checklist afresh. Scenario.start() builds a dive and
## calls this.
func set_scenario(scenario: Scenario) -> void:
	_scenario = scenario
	_begin_scenario()


func _begin_scenario() -> void:
	_checklist = Checklist.new(_scenario)
	_events_checked = _events.size()  # Events from before are not this dive's.
	_events_unseen = []
	_scenario.prepare.call(self)


# --- Scenario start ---------------------------------------------------------
# The commands a Scenario's start state (Scenario.prepare) calls to begin its
# dive where the crew's commands cannot take it from the surface. Not crew
# controls and not debug commands: each acts only as a dive begins, before
# any time has run (ignored after), and goes through the simulation's own
# paths. See docs/conventions/scenarios-and-checklist.md.

## Scenario start: the dive begins with the Head `metres` down, the
## Lithocraft having cut straight down from the surface with its Residual
## inside the Band all the way. The Column it passed is recorded and aboard (none of it yet
## up the link), its features found, the tunnel behind lined or sealed as the
## rock it crossed makes it; the Head is fresh, both its Counter-waves
## cancelling the Wobble of the Medium it is in, the hull at that rock's temperature. That descent is history: its
## events are not raised. Ignored unless the dive has not begun and the Head is
## at the surface.
func start_below(metres: float) -> void:
	if not _at_dive_start() or _distance > 0.0 or metres <= 0.0:
		return
	var raised := _events.size()
	_direction = Vector3.DOWN
	_travel(metres, _START_PIECE_M)
	_events.resize(raised)
	_announced_boundary = NAN  # A Boundary just ahead is announced on the first step.
	_announced_index = -1
	_plasma = Plasma.new(_wobble())
	_look = LookAhead.new()
	_look_ahead()
	_heat = Heat.new(surroundings_temperature())
	_share_power()


## Scenario start: the dive begins with the Head's plasma just lost, the Head
## worn `head_wear` (0 fresh, 1 worn through) as the Residual that lost it
## left it, and what that comes to follows at once: stranded where it stands
## when sealed in (the rescue called, the stranding clock running), brought
## home through the tunnel when it is open. Raises &"plasma_lost" (its cause
## &"scenario"), then what follows. Ignored unless the dive has not begun.
func start_dark(head_wear: float) -> void:
	if not _at_dive_start() or plasma_lost():
		return
	_plasma.start_dark(head_wear, _events, depth(), _distance)
	_share_power()
	_check_stranded()
	if stranded():
		_update_calls()


## Scenario start: the dive begins with surface control's survey in the scan:
## every Boundary of the layout sounded from the surface over the ground about
## where the Head is, as points of low confidence marked as the survey's
## (ScanPoint.surveyed) carrying the contrast as faintly heard, so the
## Inferred Boundaries, the Boundary countdown, STANDBY's guess and the
## estimate of the rock beyond have something to work from before any pulse;
## and the rock surface control expects below each Boundary, by name, as a
## guess (expected_rocks()). The
## survey is coarse and wrong (Scan.survey()); the vessel's own echoes
## replace it where they outweigh it, and it is held apart from
## point_capacity(), so it neither crowds out the vessel's points nor is
## crowded out by them. The survey also places each target of the layout
## within its square, wide of the truth: the Orders' fuzzy place of it, where
## target_regions() begins. Ignored unless the dive has not begun, and once a
## survey is held.
func start_surveyed() -> void:
	if not _at_dive_start() or _scan.surveyed():
		return
	# And where the turn for home climbs (#161): a patch about the place one
	# turn on the Drive's autopilot across, along the Head's heading.
	var heading := DriveSteering.direction_of(_bearing, 0.0)
	var home_at := 2.0 * minimum_turn_radius() / DriveSteering.autopilot_effort()
	# Each Boundary heard from above: the rock below against the rock above,
	# and the rock surface control expects there.
	var boundaries := []
	for index in _layout.boundary_depths().size():
		var mean := _layout.boundary_depths()[index]
		var below := _layout.medium_at(mean + 1.0)
		boundaries.append([mean, below.name,
				MediumLayout.contrast_between(_layout.medium_at(mean - 1.0), below), _layout.boundary_seed(index)])
	var targets := []
	for body in _layout.targets():
		targets.append([body.label, body.centre])
	_scan.survey(boundaries, targets, _position, Vector2(heading.x, heading.z), home_at, _dive_time)
	_look_ahead()


## True while a dive has not begun: no time has run and it has not ended.
func _at_dive_start() -> bool:
	return _dive_time == 0.0 and not (_surfaced or dead() or stranded())


## The crew has read the Orders (the view sends it when the Checklist is first
## opened). Raises &"orders_read".
func read_orders() -> void:
	_events.append({type = &"orders_read"})


## Reactor Station: selects which channel of the Shift dial the Reactor's
## controls tune (tune_frequency(), tune_amplitude()): CHANNEL_ACTIVE or
## CHANNEL_STANDBY. The dial has two channels, like an airliner radio's
## active and standby frequencies, each holding a Counter-wave: ACTIVE's
## cancels the Wobble now, STANDBY's is prepared for the Medium ahead and
## changes nothing until a Shift swaps the two. Each dive starts on STANDBY,
## and a Shift leaves the selection where it was. A selector: it leaves the
## Reactor's autopilot engaged.
func select_channel(channel: StringName) -> void:
	if _off_the_crew():
		return
	_plasma.select(channel)


## Reactor Station: sets the frequency, in hertz, of the selected channel's
## Counter-wave (see select_channel()). On STANDBY it changes nothing until
## the Shift; on ACTIVE it moves the live plasma's Residual at once. Tuning is
## a selector, not a setting the Reactor acts on: like tuning an A320's
## radio, it leaves the Reactor's autopilot engaged (which goes on tuning
## ACTIVE itself).
func tune_frequency(frequency: float) -> void:
	if _off_the_crew():
		return
	_plasma.tune_frequency(frequency)


## Reactor Station: sets the amplitude of the selected channel's Counter-wave,
## from 0 up to the most the Reactor can drive. As tune_frequency().
func tune_amplitude(amplitude: float) -> void:
	if _off_the_crew():
		return
	_plasma.tune_amplitude(amplitude)


## Reactor Station: perform a Shift, on the next step: the swap, STANDBY's
## Counter-wave becoming ACTIVE's and the old ACTIVE's dropping to STANDBY,
## so a second Shift swaps back. The swap itself costs nothing: what tells is
## the Residual the new ACTIVE leaves of the Wobble from then on, so a swap
## made early, still in the old Medium, puts the Residual outside the Band
## until the Boundary; within the confinement time of the crossing, either
## side, the plasma rides that out (confinement_time()). Raises
## &"shift_result", once the Shift is judged. In a Glide no Shift is due (no
## Wobble reaches the plasma) and it is ignored. At the idle a Glide ends in
## it also spins the Head up: the Wobble of the rock round the vessel reaches
## the plasma again, read against the new ACTIVE, and the Crawl can begin
## (Quiet Ship, if set, still holds the Head at idle).
func shift() -> void:
	if _off_the_crew() or _glide.active():
		return
	_disengage_on_command(STATION_REACTOR)
	_glide.spin_up()
	_plasma.ask_shift()


## Thermal Station: whether the crew is holding the self-destruct command now.
## Held at an attended Thermal for self_destruct_hold_length() seconds of
## advance() (real time, whatever the time rate), it starts self-destruct;
## let go sooner, the hold starts again from nothing. After it starts, or is
## cancelled, the command must be let go before a new hold counts. Under way,
## self-destruct is the vessel mismanaging itself on purpose: the Drive at
## full power, Quiet Ship off and every bit of heat sent outward through the
## hull, the Stations taken off the crew (their commands are ignored, the
## Reactor's Counter-wave left to its autopilot) so the hull fails. Stranded, with
## the Head dark, it dumps the emergency store into the hull as heat, the
## pumps stopped; with the store empty it would do nothing, so the hold does
## not count (can_self_destruct()). Raises &"self_destruct_started".
func hold_self_destruct(held: bool) -> void:
	_self_destruct_held = held
	if not held:
		_self_destruct_hold = 0.0
		_self_destruct_needs_release = false


## Thermal Station: cancels a running self-destruct. It is not a one-way
## door: the Stations return to the crew with the settings they had just
## before it started (the Drive's power, the heat split or the pumps, Quiet
## Ship), except that pumps stopped by losing the plasma meanwhile stay
## stopped. Only the wear done, and the store spent, stay. Raises
## &"self_destruct_cancelled".
func cancel_self_destruct() -> void:
	if not _self_destructing:
		return
	_self_destructing = false
	_self_destruct_hold = 0.0
	_self_destruct_needs_release = true
	_power = _crew_settings.power
	_heat_split = _crew_settings.heat_split
	_quiet_ship = _crew_settings.quiet_ship
	_events.append({type = &"self_destruct_cancelled", stranded = stranded()})


## Counts the self-destruct hold over dt real seconds, and starts it once held
## long enough at an attended Thermal. A hold that could do nothing (see
## can_self_destruct()) does not count.
func _tend_self_destruct_hold(dt: float) -> void:
	if _self_destructing or _self_destruct_needs_release or not _self_destruct_held \
			or not attended(STATION_THERMAL) or not can_self_destruct():
		_self_destruct_hold = 0.0
		return
	_self_destruct_hold += dt
	if _self_destruct_hold >= _SELF_DESTRUCT_HOLD_S:
		_start_self_destruct()


## Self-destruct starts: the Stations are off the crew until it is cancelled
## or the hull fails, and their settings are kept for a cancel to restore.
## The command must be let go before another hold counts.
func _start_self_destruct() -> void:
	_self_destructing = true
	_self_destruct_hold = 0.0
	_self_destruct_needs_release = true
	_crew_settings = {power = _power, heat_split = _heat_split, quiet_ship = _quiet_ship}
	_calls.back_to_normal()
	_events.append({type = &"self_destruct_started", stranded = stranded()})


## True while self-destruct has the Stations: a Station's command returns
## early on it (the Bore Station's and Comms' stay the crew's, so the link
## can still send). The one guard for that rule.
func _off_the_crew() -> bool:
	return _self_destructing


# --- Debug commands -------------------------------------------------------
# The developer's shortcuts for testing a dive by hand, each named debug_*
# and returning why it could not act, or &"" when it did; what they are and
# their rules are DebugCommands' (sim/debug_commands.gd). See
# docs/conventions/debug-commands.md.

## Debug: wears the hull by `amount` (negative mends it), clamped to whole and
## worn through. Worn through, it fails on the next step.
func debug_wear_hull(amount: float) -> StringName:
	if _debug_dive_over():
		return &"dive_over"
	_heat.debug_set_wear(_heat.vessel_wear() + amount)
	return &""


## Debug: brings the hull to the brink of failure: all but worn through, so it
## still holds while it bears its heat, and the first heat it cannot bear (or
## a stranding's soak) fails it within moments.
func debug_hull_to_brink() -> StringName:
	if _debug_dive_over():
		return &"dive_over"
	_heat.debug_set_wear(DebugCommands.brink(_heat.vessel_wear()))
	return &""


## Debug: wears the Head by `amount` (negative mends it), clamped to fresh
## and worn through. It narrows the Band and lowers the relight chance as
## any wear does, but does not itself lose the plasma.
func debug_wear_head(amount: float) -> StringName:
	if _debug_dive_over():
		return &"dive_over"
	_plasma.debug_set_wear(_plasma.head_wear() + amount)
	return &""


## Debug: the plasma goes out here and now, by the plasma's own loss path,
## and what that comes to follows at once: brought home with the tunnel open
## behind, stranded sealed in. Raises &"plasma_lost", then what follows as a
## lost plasma's events. Refused once it is lost.
func debug_lose_plasma() -> StringName:
	if _debug_dive_over():
		return &"dive_over"
	if plasma_lost():
		return &"plasma_lost"
	_plasma.debug_lose(_events, depth(), _distance)
	_share_power()
	_check_stranded()
	if stranded():
		_update_calls()
	return &""


## Debug: strands the Lithocraft here: the whole tunnel behind is sealed (if
## it was not already), then the plasma is lost (debug_lose_plasma()), so the
## rescue must cut down through all of it. Refused while stranded, or until
## the Tail has left the surface, when there is no tunnel behind to seal.
func debug_strand() -> StringName:
	if _debug_dive_over():
		return &"dive_over"
	if stranded():
		return &"stranded"
	if _tunnel.tail_at() <= 0.0:
		return &"tail_at_surface"
	_seal_all()
	return debug_lose_plasma()


## Debug: fills the emergency store, whether or not it is being drawn on.
func debug_refill_store() -> StringName:
	if _debug_dive_over():
		return &"dive_over"
	_stranding.debug_refill()
	return &""


## Debug: the dive ends at the surface now. Under way the Head comes up as
## any surfacing does: the survey aboard sold and the repairs billed; raises
## &"surfaced", then &"paid". Stranded, the rescue arrives now, by the real
## rescue (_rescue()), its line billed as for a rescue that ran its course;
## raises &"rescued", then &"paid".
func debug_surface() -> StringName:
	if _debug_dive_over():
		return &"dive_over"
	if stranded():
		_rescue()
	else:
		_surface()
	return &""


## Debug: runs the dive on `seconds` of simulated time at once, in the steps a
## raised time rate takes. Unlike a raised rate, a Station call does not cut
## it short; it stops only if the dive ends. The Stations are as they were:
## those whose autopilot is engaged steady themselves (the Reactor's
## autopilot tunes ACTIVE).
func debug_skip(seconds: float) -> StringName:
	if _debug_dive_over():
		return &"dive_over"
	var steps := ceili(seconds / StationCalls.fast_step())
	for i in steps:
		if _surfaced or dead():
			break
		_step(seconds / steps)
	return &""


## Debug: starts self-destruct now, as a full hold at Thermal would, whoever
## is at Thermal. The crew cancel it as ever. Refused while it runs, or when
## it could do nothing (see can_self_destruct()). Raises
## &"self_destruct_started".
func debug_self_destruct() -> StringName:
	if _debug_dive_over():
		return &"dive_over"
	if _self_destructing:
		return &"self_destructing"
	if not can_self_destruct():
		return &"store_empty"
	_start_self_destruct()
	return &""


## Debug: ACTIVE's Counter-wave is set well wide of the Wobble in frequency,
## so the Residual beats outside the Band from the next step, as after
## crossing a Boundary. Refused while the plasma is lost.
func debug_detune() -> StringName:
	if _debug_dive_over():
		return &"dive_over"
	if plasma_lost():
		return &"plasma_lost"
	_plasma.debug_detune(_wobble())
	return &""


## Debug: the stranded Lithocraft's plasma is relit now, by the relight's own
## path, whatever its chance: the store pays the pulse and the plasma lights,
## as a lucky relight's does (it cannot light a Head worn through, whose chance
## is none). Refused unless stranded, or when the store cannot pay the pulse.
## Raises &"relight_result".
func debug_relight() -> StringName:
	if _debug_dive_over():
		return &"dive_over"
	if not stranded():
		return &"not_stranded"
	if emergency_store() < relight_cost():
		return &"store_empty"
	_try_relight(DebugCommands.SURE_ROLL)
	if not stranded():
		_update_calls()
	return &""


## Debug: the Head jumps along the way it points to just past where its line
## meets the next Boundary ahead, as if it had cut there
## in no time: the Column it passed is recorded, its features found, the
## tunnel behind made (and sealed in dense rock), the Boundary crossed (the
## Wobble changes), but no heat is made and no survey goes up the link.
## Refused while stranded, gliding, travelling level, or with no Boundary
## ahead.
func debug_next_boundary() -> StringName:
	if _debug_dive_over():
		return &"dive_over"
	if stranded():
		return &"stranded"
	if _glide.active():
		return &"gliding"
	var down := -_direction.y
	if DebugCommands.level(down):
		return &"level"
	var met := _boundary_ahead()
	if met.is_empty():
		return &"no_boundary_ahead"
	# Past where the Head's line meets the surface, by a little depth.
	_travel(DebugCommands.past_boundary(met[0], down), DebugCommands.travel_piece())
	return &""


## Moves the Head `metres` along the way it points, in pieces no longer than
## `piece_m`, each moved as a step moves the Head but taking no time, so every
## Boundary and feature on the way is passed in turn.
func _travel(metres: float, piece_m: float) -> void:
	var left := metres
	while left > 0.0:
		var piece := minf(left, piece_m)
		left -= piece
		var place_before := _position
		_position += _direction * piece
		_follow_the_head(place_before, piece, 0.0)


## Debug: Navigation's scan display goes to the next of its candidate views
## (scan_view(), in the order of scan_views(), round again after the last).
## The dive itself is untouched: only which picture of the scan is drawn.
func debug_next_scan_view() -> StringName:
	if _debug_dive_over():
		return &"dive_over"
	_debug.next_scan_view(SCAN_VIEWS.size())
	return &""


## The one guard every debug command starts with: the dive is over (surfaced
## or dead), so none of them acts.
func _debug_dive_over() -> bool:
	return _surfaced or dead()


# --- Time step ------------------------------------------------------------

## Runs dt x time_rate() simulated seconds. At normal rate that is one step of
## dt; faster, it is split into steps no longer than dt or
## StationCalls.fast_step(), whichever is longer. A warning that sounds anew
## returns the rate to normal and the rest of the time is not run.
func advance(dt: float) -> void:
	if dead():
		return
	if _surfaced:
		_tend_checklist(dt)  # Nothing moves, but messages still arrive.
		return
	_tend_self_destruct_hold(dt)
	if _calls.time_rate() <= 1.0:
		_step(dt)
		_tend_checklist(dt)
	else:
		var total := dt * _calls.time_rate()
		var steps := ceili(total / maxf(dt, StationCalls.fast_step()))
		for i in steps:
			_step(total / steps)
			_tend_checklist(total / steps)
			if _calls.time_rate() <= 1.0:
				break
	# Stopped, nothing else looks ahead: a command since the last step (the
	# Drive's setting, which way the Head points) is taken in here.
	if not (_surfaced or dead()):
		_find_crossing()


## Shows the Checklist what happened since it last looked; its own events
## join the rest.
func _tend_checklist(dt: float) -> void:
	var fresh := _events_unseen + _events.slice(_events_checked)
	_events_unseen = []
	_checklist.tend(self, fresh, dt, _events)
	_events_checked = _events.size()


func _step(dt: float) -> void:
	if _surfaced or dead():
		return  # The dive is over; nothing moves until new_dive().
	_dive_time += dt
	_transducer.cool(dt)  # It bleeds its heat stranded too.
	_glide_slapping = false  # Until a Glide's piece slaps its sheath's wall.
	# The ring of Stations follows the floor. It is told pitch(), not
	# felt_acceleration(), so the Head's shudder cannot start a slide; and it
	# runs stranded too: the carriages need no plasma.
	_ring.step(sin(deg_to_rad(pitch())), dt)
	if stranded():
		if _sweep.running():
			_end_sweep(false)  # Nothing to power the scanner but the store.
		_step_stranded(dt)
		return
	_relight_asked = false  # Only a lost plasma can be relit.
	if _self_destructing:
		_mismanage()
	var idle_held := (_quiet_ship or _glide.idle()) and not _glide.active()
	_head_activity = move_toward(_head_activity, 0.0 if idle_held else 1.0, _HEAD_SPIN_RATE * dt)
	_shed.step(dt, _quiet_ship, idle_held, _head_activity, _budget.occupied_priorities(), _events)
	if _wobble_on_plasma():
		_plasma.tend(dt, _wobble(), autopilot(STATION_REACTOR) or _self_destructing,
				_heat.hull_heat_share(surroundings_temperature()), _events, depth(), _distance)
	else:
		_plasma.tend_off_rock(dt, _heat.hull_heat_share(surroundings_temperature()))
	_share_power()
	var depth_before := depth()
	var way_before := _direction
	if _glide.active():
		_glide_on(dt)
	else:
		_crawl(dt)
	# The vessel's top turns with the Head, then rolls toward where it is held.
	_roll.step(dt, way_before, _direction, _bearing,
			VesselRoll.upright_roll(_direction, _bearing, _drive.lean()))
	_link.set_paused(transmission_paused())
	_link.send(link_rate() * dt)
	# A hull that fails on the step the Head surfaces is death all the same
	# (_check_stranded() below), not a surfacing.
	if depth_before > 0.0 and depth() <= 0.0 and not _heat.failed():
		_surface()
		return
	# The Beam pulses by itself over new ground, but not in a Glide: its jet
	# drowns every echo.
	# A transducer at the top sends none until it cools; the ground goes on
	# being counted, so the pulse due goes out then.
	if not _glide.active() and _beam.covered(_speed * dt) and not _scan.pulse_pending() \
			and not _transducer.locked():
		_scan.ask_pulse(true)
	if _scan.take_pending_pulse():
		if _transducer.locked():
			_events.append({type = &"pulse_refused", station = STATION_NAVIGATION})
		else:
			_send_pulse()
			_firm_held_guess()
			_look_ahead()
	if _spot_shot_pending:
		_spot_shot_pending = false
		if _transducer.locked():
			_events.append({type = &"pulse_refused", station = STATION_REACTOR})
		else:
			_send_spot_shot()
			_firm_held_guess()
			_look_ahead()
	_listen_to_sweep(dt)
	_steady_autopilots(dt)
	_check_stranded()
	if _surfaced or dead():
		return  # Brought home through the open tunnel, or the hull failed.
	_update_calls()


## One step of the Crawl: the Drive's power pushes through the grip waves,
## heat and noise follow, and the Head moves along its arc.
func _crawl(dt: float) -> void:
	# Steering heats one side of the Head harder; that share of the Drive's
	# draw goes into heat, not into pushing.
	var power := PowerBudget.pushing(_budget.drive_draw(), _steering)
	var medium := _medium_here()
	# The grip waves can only push as hard as the wall holds; the rest slips.
	var gripped_power := _gripped(power, medium)
	_slip = 0.0 if power <= 0.0 else (power - gripped_power) / power
	_cutting = clampf(gripped_power * _head_activity, 0.0, 1.0)
	_speed = _speed_on(gripped_power, medium)
	# Every system that draws power makes heat: the Drive (power lost to slip
	# included; less while the Head idles; more while it steers), Thermal and
	# Navigation. The Head's grinding, its Residual outside the Band, adds more.
	# Heat reaches the Column only as far as Thermal's pumps are powered; the
	# rest goes out through the hull.
	var hull_before := _heat.vessel_temperature()
	_heat.step(power_drawn(), _plasma.grind_heat(), _heat_split, thermal_supplied(),
			surroundings_temperature(), depth(), dt)
	_hull_warming = (_heat.vessel_temperature() - hull_before) / dt
	_heat.step_head(0.0, _head_cooling(), dt)  # Out of a Glide the Head cools.
	_noise.crawl(_head_activity, power, _slip, _budget)
	var place_before := _position
	# The Head moves along its arc, turning toward the Drive's settings.
	_steer(_speed, dt)
	_follow_the_head(place_before, _speed * dt, dt)


## One step of a Glide: the jet builds or dies, the whole of the Reactor's
## output melts the face, the vessel runs along the Glide's line no further
## than its end, in pieces short enough to meet every Boundary on the way, and
## halts with the Head at idle once it is over. Each piece it is pushed off
## the line (by the rock either side of it, read from the layout, and by its
## sheath) and held by the Drive's nudges or autopilot (Glide.fly()); off by
## more than the sheath's slack it slaps the wall and wears the Head and the
## hull. Nothing grips, so nothing slips and nothing steers in the Crawl's
## way; the jet carries most of the heat away aft and roars.
func _glide_on(dt: float) -> void:
	_cutting = 0.0  # The jet melts the face; nothing cuts it.
	var power := _budget.drive_draw()
	_speed = Glide.speed(power, _medium_here().hardness)
	_glide.spin(dt, _glide.left(_position), _speed)
	_slip = 0.0
	_steering = 0.0
	var hull_before := _heat.vessel_temperature()
	_heat.step(power_drawn(), 0.0, 0.0, 0.0, surroundings_temperature(), depth(), dt,
			1.0 - Glide.hull_share())
	_hull_warming = (_heat.vessel_temperature() - hull_before) / dt
	# The jet's melt soaks into the Head faster than Thermal draws it out; at
	# its limit the jet is cut, a halt that wears nothing more.
	_heat.step_head(power, _head_cooling(), dt)
	if _heat.head_at_limit():
		_glide.cut_by_heat()
	_noise.glide(Glide.jet_noise() * _glide.thrust(), _budget)
	var travel := minf(_speed * dt, _glide.left(_position))
	while travel > 0.0 and not _plasma.lost():
		var piece := minf(Glide.piece(), travel)
		travel -= piece
		var before := _position
		_position = _position + _glide.fly(piece, _rock_push(), autopilot(STATION_DRIVE))
		_glided(before, before.distance_to(_position))
		var slapped := _glide.slapped()
		if slapped > 0.0:
			_glide_slapping = true
			_plasma.slap(Glide.head_wear(slapped), _events, depth(), _distance)
			_heat.slap(Glide.hull_wear(slapped))
	_direction = _glide.running_way()
	# On a line near straight up or down the heading is the line's, so the
	# push does not swing the ball round its pole.
	if Vector2(_glide.direction().x, _glide.direction().z).length() > _GLIDE_OWN_HEADING:
		_bearing = fposmod(rad_to_deg(atan2(_direction.x, -_direction.z)), 360.0)
	_look_ahead()
	if _glide.finished(_glide.left(_position)):
		_end_glide()


## The slope with which the true rock either side of the Head pushes a
## Glide toward the softer side (Glide.rock_push()).
func _rock_push() -> Vector2:
	var sides := _glide.sides(_position)
	var hardness := PackedFloat64Array()
	for place in sides:
		hardness.append(_layout.medium_at_point(place).hardness)
	return Glide.rock_push(hardness[0], hardness[1], hardness[2], hardness[3])


## What follows the vessel having glided `travelled` metres from
## `place_before`: the Column melted, so nothing is recorded and the features
## in it are gone unseen; the path remembered; Boundaries crossed (felt by no
## Wobble, and with nothing announced); and the tunnel behind, rough in porous
## rock and sealed in dense rock (_update_tunnel()).
func _glided(place_before: Vector3, travelled: float) -> void:
	for entry in _layout.features_between(-place_before.y, depth()):
		_survey.pass_unseen(entry[1])  # Melted with the Column, never seen.
	_distance += travelled
	_end_assays_at_tail(_distance)  # The Column already in the Bore still slides out.
	_survey.begin_at(_distance)  # The survey begins again where the Glide ends.
	_glide.moved(_distance)
	_remember_path()
	_watch_boundaries(place_before)
	_update_tunnel()


## The Glide is over: halted, the Head at idle and the plasma lit. The scan's
## guess of the rock it entered last (or, having crossed none, what was known
## of the rock it began in: Glide.began_in()) is held for STANDBY, so the
## crew tune STANDBY against the rock round the vessel and Shift to spin up.
## Raises &"glide_ended".
func _end_glide() -> void:
	var by := _glide.finish(_glide.left(_position))
	_speed = 0.0
	_slip = 0.0
	_head_activity = 0.0
	_share_power()  # The idle's share, so nothing reads as starved by the jet.
	_glide_slapping = false
	# Halted in its sheath, the vessel settles along its line again: the
	# push only tipped the way it ran.
	_direction = _glide.direction()
	if Vector2(_direction.x, _direction.z).length() > _GLIDE_OWN_HEADING:
		_bearing = fposmod(rad_to_deg(atan2(_direction.x, -_direction.z)), 360.0)
	# Past what the scan showed, the guess is unsure: a Boundary may have been
	# crossed there with nothing to feel it by.
	_look.hold(_glide.rock_stopped_in())
	_announced_boundary = NAN
	_announced_index = -1
	_events.append({type = &"glide_ended", by = by, distance = _distance,
			glided = _glide.glided()})


## The share of this much pushing power the grip waves can put into this
## Medium's wall: no more than the wall holds.
static func _gripped(power: float, medium: Medium) -> float:
	return minf(power, medium.strength * _GRIP_PER_STRENGTH)


## Metres per second through this Medium on this much gripped power.
static func _speed_on(gripped_power: float, medium: Medium) -> float:
	return _FULL_POWER_SPEED * gripped_power / medium.hardness


## The speed the vessel would make in the Medium it is in, steering this hard,
## with the Drive's power setting and the Reactor's supply as they were in the
## last step: steering harder takes a larger share of a short supply for
## heat, leaving less to push with. What the projected path is run at.
func _speed_while_steering(steering: float) -> float:
	var asked := _power * _head_activity
	var power := minf(asked, PowerBudget.pushing(_budget.drive_supply(), steering))
	var medium := _medium_here()
	return _speed_on(_gripped(power, medium), medium)


## What follows the Head having moved `travelled` metres along the path from
## `place_before`, over `dt` seconds: the Column it passed recorded (and the
## observed feature, for the time it spent), the features it cut past found,
## the path remembered, Boundaries crossed or coming, and the tunnel behind.
## The one movement sequence, for a step (_step()) and a debug jump
## (debug_next_boundary(), taking no time).
func _follow_the_head(place_before: Vector3, travelled: float, dt: float) -> void:
	_record_survey(_distance, _distance + travelled)
	_record_observed_feature(dt, travelled)
	_find_features(-place_before.y, depth(), travelled)
	_find_targets(place_before)
	_distance += travelled
	_remember_path()
	_watch_boundaries(place_before)
	_look_ahead()
	_update_tunnel()


# --- State ----------------------------------------------------------------

## Whether a crew member is at this Station; see set_attended().
func attended(station: StringName) -> bool:
	return _attended.get(station, false)


## Whether this Station's autopilot is engaged; see set_autopilot().
func autopilot(station: StringName) -> bool:
	return _autopilot.get(station, false)


## Whether this Station (one of STATIONS) has an autopilot to switch: every
## one but Comms (#229: its queue is always the crew's order).
func has_autopilot(station: StringName) -> bool:
	return station in STATIONS and station != STATION_COMMS


## How many times normal the simulation runs now.
func time_rate() -> float:
	return _calls.time_rate()


## The fastest the simulation may be run, as a multiple of normal.
func max_time_rate() -> float:
	return StationCalls.max_time_rate()


## How urgently this Station calls for attention, 0 (not calling) to 1.
func call_urgency(station: StringName) -> float:
	return _calls.urgency(station)


## Why this Station calls: &"boundary_approaching", &"out_of_band",
## &"plasma_lost", &"stranded", &"head_at_idle" (Reactor); &"heat_warning",
## &"starved" (Thermal); &"starved" (Navigation); &"off_glide_line" (a Glide
## off its line, wearing the Head and hull), &"glide_ending" (Drive);
## &"feature_in_column" (Bore); &"tunnel_about_to_seal" (Comms: the link's
## mode is about to change from light to sound). &"" when not calling.
func call_reason(station: StringName) -> StringName:
	return _calls.reason(station)


## True while this Station calls and the crew have not acknowledged the call
## (acknowledge_calls()), or it has sounded again since: its tone sounds. An
## acknowledged call still shows; its light stays lit.
func call_sounding(station: StringName) -> bool:
	return _calls.sounding(station)


## True while this Station's call is a warning, the vessel at risk: every call
## but those that only report (a feature in the Column, a Glide ending, the
## Head at idle, a Glide off its line while the Drive's autopilot holds it,
## #161, and a Station starved through a planned low power,
## planned_low_power(), #177). A sounding warning holds the time rate at 1 (set_time_rate()); a
## report that becomes a warning sounds again. False when not calling.
func call_warns(station: StringName) -> bool:
	return _calls.warns(station)


## The Thermal Station's heat split now: share of heat sent into the Column.
func heat_split() -> float:
	return _heat_split


## Metres below the surface. Increases as the Lithocraft dives.
func depth() -> float:
	return -_position.y


## Degrees. +90 is the Head straight down (diving), 0 level, -90 straight up.
## The pitch of the path itself: the way the Head is cutting.
func pitch() -> float:
	return rad_to_deg(asin(clampf(-_direction.y, -1.0, 1.0)))


## Compass heading in degrees, 0 to 360: 0 along the world's -Z, 90 along +X.
## While the Head points straight up or down, the last heading it had.
func heading_degrees() -> float:
	return _bearing


## The Course's compass heading, degrees 0 to 360; see set_course().
func course_heading() -> float:
	return _drive.course_heading()


## The Course's pitch, degrees -90 (climbing) to +90 (diving); see set_course().
func course_pitch() -> float:
	return _drive.course_pitch()


## The Course as a unit direction in the world frame (as heading()), for
## drawing it among the points.
func course_direction() -> Vector3:
	return _drive.course_direction()


## Whether anything waits for EXEC (exec_pending(), #195): a Course set
## while the Drive's autopilot holds. The EXEC lamp.
func has_pending() -> bool:
	return not _pending.is_empty()


func has_pending_course() -> bool:
	return _pending.has_course()


## The pending Course's heading and pitch, degrees, as course_heading() and
## course_pitch(); meaningful only while has_pending_course().
func pending_course_heading() -> float:
	return _pending.heading()


func pending_course_pitch() -> float:
	return _pending.pitch()


## What the Course's dials show: the pending Course while there is one, else
## the live Course. A dial's step is from here (set_course(dialled_heading()
## + step, dialled_pitch())), so steps add up while they pend.
func dialled_heading() -> float:
	return _pending.heading() if _pending.has_course() else course_heading()


func dialled_pitch() -> float:
	return _pending.pitch() if _pending.has_course() else course_pitch()


## True while the Drive steers toward its own override, not the Course.
func overriding() -> bool:
	return _drive.overriding()


## The compass heading the Drive steers toward now: the override's while there
## is one, else the Course's. Degrees 0 to 360.
func steered_heading() -> float:
	return _drive.steered_heading()


## The pitch the Drive steers toward now: the override's while there is one,
## else the Course's. Degrees.
func steered_pitch() -> float:
	return _drive.steered_pitch()


## The deviation in pitch: how far what the Drive steers for is off the
## Course, in degrees, positive steeper down (toward diving) and negative up.
## Zero while the Drive follows the Course.
func deviation_pitch() -> float:
	return _drive.deviation_pitch()


## The deviation in heading: how far what the Drive steers for is off the
## Course round the compass, the short way, in degrees: positive to the right
## (clockwise from above), negative to the left. Zero while the Drive follows
## the Course, and while either it or the Course points straight up or down,
## where heading means nothing: tilted off a Course straight down, the whole
## deviation is the pitch.
func deviation_heading() -> float:
	return _drive.deviation_heading()


## The lean: the compass heading, degrees 0 to 360, the Drive tilts toward
## when a pitch nudge takes it off straight up or down. While it steers
## straight up or down (steers_straight_up_or_down()) heading nudges turn it
## and nothing else; otherwise it is the heading the Drive steers for
## (steered_heading()), so steered back to vertical it keeps the way it came.
## A Course plotted off vertical so sets it to the Course's heading. Constant
## work.
func lean() -> float:
	return _drive.lean()


## True while what the Drive steers for (steered_pitch()) is straight up or
## down, where heading nudges turn the lean (lean()). Constant work.
func steers_straight_up_or_down() -> bool:
	return _drive.steers_straight_up_or_down()


## How far one nudge at the Drive moves what it steers for, in degrees; see
## nudge_pitch().
func nudge_degrees() -> float:
	return DriveSteering.nudge_degrees()


## Drive power setting, 0 to 1.
func power() -> float:
	return _power


## Radius in metres of the tightest arc the Lithocraft can cut. No command
## turns it tighter, however slow or fast it goes.
func minimum_turn_radius() -> float:
	return ProjectedPath.minimum_turn_radius()


## The Drive's steering effort setting, 0 to 1; see set_steering_effort().
func steering_effort() -> float:
	return _drive.effort()


## How hard the Head is steering now, 0 (heated evenly, going straight) to 1
## (the tightest arc). Builds up and dies away slowly.
func steering() -> float:
	return _steering


## The acceleration the crew feel in the Habitat, in m/s^2 in the Habitat
## frame, pointing the way things fall: the crew's "down". Gravity seen from
## inside the vessel (turns are too wide for their own pull to be felt), plus
## the shudder of the Head's grinding along the Bore.
func felt_acceleration() -> Vector3:
	# Gravity in the vessel's own axes: its right, its top and the way the Head
	# points, so a roll swings the felt down round the Bore.
	var gravity := Vector3.DOWN * _GRAVITY
	var felt := Vector3(gravity.dot(vessel_right()), gravity.dot(vessel_top()), 0.0) \
			+ TOWARD_HEAD * gravity.dot(_direction)
	return felt + TOWARD_HEAD * shudder() * _plasma.shudder_phase()


## Where the ring of Stations and the Arm's rail are along the Habitat: 0 at
## working height above the Head end floor, 1 at working height above the
## Tail end floor, between while they slide (eased, so they set off and
## arrive gently). They slide only when "down" flips from one end to the
## other, a dive to a climb or back; level, they stay where they last were.
## Every Station stays live through the slide.
func station_ring() -> float:
	return _ring.place()


## Whether the ring of Stations is sliding from one end to the other now.
func ring_sliding() -> bool:
	return _ring.sliding()


## How hard the Head's grinding is shuddering the vessel now, in m/s^2: there
## while the Residual is outside the Band, harder the further out, and gone
## once it is back inside.
func shudder() -> float:
	return _plasma.shudder()


## Wear on the Head, 0 (none) to 1. It builds only while the Residual is
## outside the Band, faster the further out, and only accumulates. A worn
## Head holds the plasma less steadily and has a narrower Band; a Residual
## far outside the Band can lose the plasma on a badly worn Head, and wearing
## the Head through does.
func head_wear() -> float:
	return _plasma.head_wear()


## True once the plasma has been lost: the Reactor supplies nothing, so the
## vessel halts. It stays lost.
func plasma_lost() -> bool:
	return _plasma.lost()


## Metres per second along the path during the last step.
func speed() -> float:
	return _speed


## Share of Drive power lost to the grip waves slipping on the tunnel wall in
## the last step, 0 (all gripped) to 1 (all slipping).
func slip() -> float:
	return _slip


## The Medium the Lithocraft is in now.
func medium() -> Medium:
	return _medium_here()


## The Medium at the Head's place: where a wavy Boundary lies depends on
## where the Head is, not on its depth alone.
func _medium_here() -> Medium:
	return _layout.medium_at_point(_position)


## Metres travelled along the path since the dive began.
func distance() -> float:
	return _distance


## The Medium of the Column at the given distance behind the Head, in metres
## (0 = at the Head, increasing toward the Tail). The Column is the uncut
## Medium the Head passed through there, so a Boundary the Head has crossed
## slides back through the Bore at the vessel's speed. Behind the start of the
## dive it is the Medium at the surface.
func column_at(behind_head: float) -> Medium:
	return _medium_at_distance(_distance - behind_head)


## Whether Quiet Ship is set.
func quiet_ship() -> bool:
	return _quiet_ship


## Whether the Bore instruments are shuttered now: the Bore Station switched
## off, as Quiet Ship's shed reaches its priority, until its restore does.
func shuttered() -> bool:
	return not _budget.switched_on(PowerBudget.BORE)


## The moving Head's noise in the last step, the loudest part of
## noise_floor(): 0 once it idles (Quiet Ship), more with power and slip.
func noise() -> float:
	return _noise.head()


## The vessel's own noise Navigation hears in the last step, the sum of what
## runs (NoiseFloor): never 0 while the Reactor gives power.
func noise_floor() -> float:
	return _noise.total()


## How clearly an echo this strong would be heard now, 0 to 1 (Echoes.clarity()):
## less clearly the louder the vessel and the hotter the transducer.
func echo_clarity(strength: float) -> float:
	return Echoes.clarity(strength, _heard_noise())


## The noise an echo must beat now (Echoes.heard_noise()): the vessel's own,
## as the pulse module fitted hears it through the transducer at its heat.
func _heard_noise() -> float:
	return Echoes.heard_noise(_noise.total(), _pulse_module, _transducer.weakening())


## How hot Navigation's transducer is, 0 cool to 1 the top: each pulse heats
## it, the Reactor's spot shot too, and the heat bleeds off by itself.
func transducer_heat() -> float:
	return _transducer.heat()


## The transducer heat past which pulses are heard less clearly (0 to 1), for
## the heat bars' mark.
func transducer_mark() -> float:
	return Transducer.mark()


## True from the transducer reaching the top until it has cooled back to its
## mark (transducer_mark()): every pulse, by hand, by itself or the Reactor's,
## is refused.
func transducer_locked() -> bool:
	return _transducer.locked()


## Fits a pulse module of this grade (1 to Echoes.BEST_GRADE): an upgrade, kept.
func fit_pulse_module(grade: int) -> void:
	_pulse_module = clampi(grade, Echoes.FIRST_GRADE, Echoes.BEST_GRADE)


## The Reactor's output during the last step: the power the Stations share,
## in the units of set_power(). Lower while the Head idles under Quiet Ship,
## and with an unsteady plasma.
func reactor_output() -> float:
	return _budget.reactor_output()


## The Reactor's output with its plasma steady and the Head running: the most
## it supplies, and the whole that each Station's power is read as a share of.
func reactor_full_output() -> float:
	return PowerBudget.full_output()


## How steady the Head's plasma is, 0 (lost) to 1 (steady).
func plasma_stability() -> float:
	return _plasma.stability()


## The Wobble the Medium being cut puts on the Head's plasma now, as
## Vector2(frequency in hertz, amplitude).
func _wobble() -> Vector2:
	return Plasma.wobble_in(_medium_here())


## The Wobble the plasma feels now: the rock's (_wobble()), or nothing in a
## Glide and at the idle it ends in (wobble_on_plasma()).
func _felt_wobble() -> Vector2:
	return _wobble() if _wobble_on_plasma() else Vector2.ZERO


## False in a Glide, where the plasma touches only the melt, and at the idle a
## Glide ends in, until the crew spin the Head up: no Wobble reaches it, so
## nothing wears, nothing is out of the Band and ACTIVE has nothing to cancel.
func wobble_on_plasma() -> bool:
	return _wobble_on_plasma()


func _wobble_on_plasma() -> bool:
	return not (_glide.active() or _glide.idle())


## The frequency, in hertz, of the Wobble the Medium puts on the Head's plasma
## now. Harder rock loads the Head more and wobbles it faster, so crossing a
## Boundary changes it.
func wobble_frequency() -> float:
	return _felt_wobble().x


## The amplitude of the Wobble now (no unit; about 1 at its biggest). Stronger
## rock pushes back on the Head harder and wobbles it bigger, so crossing a
## Boundary changes it too.
func wobble_amplitude() -> float:
	return _felt_wobble().y


## The channel of the Shift dial the Reactor's controls tune: CHANNEL_STANDBY
## as a dive begins; see select_channel().
func selected_channel() -> StringName:
	return _plasma.selected()


## The frequency, in hertz, of a channel's Counter-wave (CHANNEL_ACTIVE or
## CHANNEL_STANDBY).
func counter_wave_frequency(channel: StringName) -> float:
	return _plasma.counter_wave(channel).x


## The amplitude of a channel's Counter-wave.
func counter_wave_amplitude(channel: StringName) -> float:
	return _plasma.counter_wave(channel).y


## The Wobble a channel's Counter-wave is read against, as Vector2(frequency,
## amplitude): ACTIVE's is the Wobble now; STANDBY's the true component of
## the scan's guess of the Wobble ahead (NAN in both parts with no scan of the
## Boundary ahead).
func _wobble_for(channel: StringName) -> Vector2:
	if channel == CHANNEL_ACTIVE:
		return _wobble() if _wobble_on_plasma() else Vector2(NAN, NAN)
	return _look.guess().wobble


## The steady part of a channel's Residual: what the difference between the
## Counter-wave's amplitude and the Wobble's leaves, a small wave the same
## size at every moment. ACTIVE's is read against the Wobble now; STANDBY's is
## predicted against the scan's guess of the Wobble ahead
## (wobble_ahead_frequency()), so it is only as true as the guess, and NAN
## with no scan of the Boundary ahead. So with the three below.
func residual_steady(channel: StringName) -> float:
	return _residual_part(channel, Plasma.residual_steady)


## The beating part of a channel's Residual: how much further it swells at
## its fullest because the Counter-wave's frequency is off the Wobble's. It
## swells and fades residual_beat_frequency() times a second. 0 on frequency.
func residual_beat(channel: StringName) -> float:
	return _residual_part(channel, Plasma.residual_beat)


## How often a channel's Residual beats, in hertz: the difference between the
## Counter-wave's frequency and the Wobble's, so the beats slow as the
## frequency nears. 0 on frequency.
func residual_beat_frequency(channel: StringName) -> float:
	return _residual_part(channel, Plasma.beat_frequency)


## A channel's Residual at its fullest: its steady part and its beating part.
## It is this, for ACTIVE, that the Band is held against (out_of_band()).
func residual(channel: StringName) -> float:
	return _residual_part(channel, Plasma.residual_reach)


## One reading of a channel's Residual: `part(counter_wave, wobble)`, one of
## Plasma's rules, of the channel's Counter-wave against the Wobble it is read
## against (_wobble_for()); NAN when STANDBY has no guess to be read against.
func _residual_part(channel: StringName, part: Callable) -> float:
	var wobble := _wobble_for(channel)
	return NAN if is_nan(wobble.x) else part.call(_plasma.counter_wave(channel), wobble)


## The Band: how much Residual the Head bears without wearing, in the units
## of the Wobble's amplitude, as of the last step. It narrows as the Head
## wears and as the hull runs hot, and eases as the hull cools.
func band() -> float:
	return _plasma.band()


## The Band at its widest: on a fresh Head with the hull cool. What the Band
## now (band()) has narrowed from.
func band_widest() -> float:
	return Plasma.band_widest()


## The plasma's energy confinement time, in seconds of the dive (dive_time(),
## whatever the time rate): how long its stored heat rides out a Residual
## outside the Band before the Head wears, grinds or unsteadies. So a Shift
## within it of the Head's crossing, either side, is on time (&"shift_result"
## `on_time`). Shorter as the Head wears, as the Band narrows.
func confinement_time() -> float:
	return _plasma.confinement_time()


## Seconds ACTIVE's Residual at its fullest has stood outside the Band
## without a break, as of the last step; 0 while it is inside. Past
## confinement_time() a Shift is late: the Reactor's shift lights flash a
## miss (#184).
func mismatched_for() -> float:
	return _plasma.mismatched_for()


## True from the step the Head crosses a Boundary until ACTIVE's Residual is
## inside the Band in the Medium entered (a Shift, tuning ACTIVE, or the
## Reactor's autopilot): the Reactor screen's "crossed, swap now". False for
## a Residual outside the Band with no Boundary just crossed.
func settling_in() -> bool:
	return _look.holding() and out_of_band()


## True while ACTIVE's Residual, at its fullest, is outside the Band: once
## the plasma's stored heat has ridden it out (confinement_time()), the Head
## wears, grinds and shudders, and the plasma is less steady, for as long as
## it lasts. After crossing a Boundary it is so until ACTIVE's
## Counter-wave cancels the new Wobble (a Shift, or tuning ACTIVE).
func out_of_band() -> bool:
	return _wobble_on_plasma() and _plasma.out_of_band(_wobble())


## The causes pulling the plasma's steadiness (plasma_stability()) down now,
## one name each: CAUSE_WORN (the Head's wear), CAUSE_HOT (the hot hull's
## narrowing of the Band), CAUSE_OUT_OF_BAND (the Residual outside the Band).
## Each is judged with the Residual at its fullest, on the state as it is
## now. Empty while it is steady or lost. Each is a Caution lamp on the
## Reactor.
func steadiness_causes() -> Array[StringName]:
	# Off the rock ACTIVE cancels nothing: read against itself, never out of the Band.
	var wobble := _wobble() if _wobble_on_plasma() else _plasma.counter_wave(CHANNEL_ACTIVE)
	return _plasma.causes(wobble, _heat.hull_heat_share(surroundings_temperature()))


## The Wobble as a wave, `seconds` from now (negative: ago), for a channel's
## lane on the Reactor screen: ACTIVE's is the Wobble now, clean; STANDBY's is
## the scan's guess of the Wobble ahead, its true component summed with its
## spurious sines (those alone with no scan of the Boundary ahead).
func wobble_wave(channel: StringName, seconds: float) -> float:
	return _wobble_wave_at(channel, _felt_wobble(), _look.guess(), seconds)


## A channel's Counter-wave as a wave, `seconds` from now, against its Wobble
## (see wobble_wave()): the Wobble's inverse, its phase locked to the Wobble's
## and swinging about it the further its frequency is off. STANDBY's locks to
## the guess's true component; with no scan of the Boundary ahead it has
## nothing to lock to and is a plain wave at its own frequency.
func counter_wave(channel: StringName, seconds: float) -> float:
	return _counter_wave_at(channel, _wobble_for(channel), seconds)


## A channel's Residual as a wave, `seconds` from now: its Wobble summed with
## its Counter-wave. A flat line when the cancelling is perfect. STANDBY's is
## predicted against the guess, so the guess's spurious sines stay in it, a
## ripple no tuning removes and only a better scan does; NAN with no scan of
## the Boundary ahead.
func residual_wave(channel: StringName, seconds: float) -> float:
	if is_nan(_wobble_for(channel).x):
		return NAN
	return wobble_wave(channel, seconds) + counter_wave(channel, seconds)


## A channel's three waves at once, as the Reactor screen draws them: at
## `steps` + 1 moments evenly from `span_s` seconds ago to now, oldest first,
## {wobble, counter, residual}, each a PackedFloat64Array of what
## wobble_wave(), counter_wave() and residual_wave() give at that moment
## (residual all NAN with no scan of the Boundary ahead). STANDBY's also
## gives the guess's spread (#174), each an Array of PackedFloat64Array, one
## for each of a few of the Wobbles the guess allows (WobbleGuess.drawn()):
## `guesses`, each that Wobble with the spurious sines, in step with the
## guess's true component now, so together they draw a trace as wide as the
## spread; `residuals`, the Residual STANDBY's Counter-wave would leave of
## each, locked to it as it would be once swapped in; and `inside`, whether
## each stays inside the Band. Faint lines, so coarser: `steps` / 3 + 1
## moments over the same span. Empty on ACTIVE, and with no scan. The Wobble
## and the scan's guess are looked up once, so a call costs `steps` moments of
## a few sines each (and the guess's sines on STANDBY), however long the
## dive.
func waves(channel: StringName, span_s: float, steps: int) -> Dictionary:
	var wobble := _felt_wobble()
	var guess := _look.guess()
	var against := _wobble_for(channel)
	var wobbles := PackedFloat64Array()
	var counters := PackedFloat64Array()
	var residuals := PackedFloat64Array()
	var count := maxi(steps, 1) + 1
	wobbles.resize(count)
	counters.resize(count)
	residuals.resize(count)
	for i in count:
		var seconds := -span_s * (1.0 - float(i) / (count - 1))
		var wave := _wobble_wave_at(channel, wobble, guess, seconds)
		var counter := _counter_wave_at(channel, against, seconds)
		wobbles[i] = wave
		counters[i] = counter
		residuals[i] = NAN if is_nan(against.x) else wave + counter
	var spread := _spread_waves(guess, span_s, maxi(steps / _SPREAD_COARSER, 1) + 1) if channel == CHANNEL_STANDBY \
			else {guesses = [], residuals = [], inside = []}
	return {wobble = wobbles, counter = counters, residual = residuals,
			guesses = spread.guesses, residuals = spread.residuals, inside = spread.inside}


## waves()'s spread of STANDBY's guess, at `count` moments from `span_s`
## seconds ago to now: {guesses, residuals, inside}.
func _spread_waves(guess: WobbleGuess, span_s: float, count: int) -> Dictionary:
	var guesses := []
	var residuals := []
	var inside := []
	var allowed := guess.drawn()
	if allowed.is_empty():
		return {guesses = guesses, residuals = residuals, inside = inside}
	var moments := PackedFloat64Array()
	var spurious := PackedFloat64Array()
	moments.resize(count)
	spurious.resize(count)
	for i in count:
		moments[i] = -span_s * (1.0 - float(i) / (count - 1))
		spurious[i] = guess.spurious_wave(_plasma.clock(moments[i]))
	# In step with the true component now: each allowed Wobble's phase is the
	# guess's at this moment, drifting off it into the past.
	var now := _plasma.clock(0.0) * guess.wobble.x
	var counter := _plasma.counter_wave(CHANNEL_STANDBY)
	for wobble in allowed:
		var traced := PackedFloat64Array()
		var left := PackedFloat64Array()
		traced.resize(count)
		left.resize(count)
		for i in count:
			var seconds := moments[i]
			traced[i] = wobble.y * sin(TAU * (now + wobble.x * seconds)) + spurious[i]
			left[i] = _plasma.wobble_wave(wobble, seconds) \
					+ _plasma.counter_wave_against(CHANNEL_STANDBY, wobble, seconds)
		guesses.append(traced)
		residuals.append(left)
		inside.append(Plasma.residual_reach(counter, wobble) <= band())
	return {guesses = guesses, residuals = residuals, inside = inside}


## wobble_wave(), given the Wobble now and the scan's guess.
func _wobble_wave_at(channel: StringName, wobble: Vector2, guess: WobbleGuess, seconds: float) -> float:
	if channel == CHANNEL_ACTIVE:
		return _plasma.wobble_wave(wobble, seconds)
	var spurious := guess.spurious_wave(_plasma.clock(seconds))
	return spurious + (_plasma.wobble_wave(guess.wobble, seconds) if guess.has_wobble() else 0.0)


## counter_wave(), given the Wobble the channel is read against.
func _counter_wave_at(channel: StringName, against: Vector2, seconds: float) -> float:
	if is_nan(against.x):
		return _plasma.counter_wave_alone(channel, seconds)
	return _plasma.counter_wave_against(channel, against, seconds)


## How hard the Head is running, 0 (idle, Quiet Ship) to 1 (running).
func head_activity() -> float:
	return _head_activity


## A system's power priority (PowerBudget: 1 kept longest, 5 shed first).
func power_priority(system: StringName) -> int:
	return _budget.priority(system)


## Gives a system a power priority (1 to 5) for this dive: a model, no key yet.
func set_power_priority(system: StringName, priority: int) -> void:
	_budget.set_priority(system, priority)


## The share of what a system asks it was given in the last step, 0 when shed.
func power_supplied_to(system: StringName) -> float:
	return _budget.supplied(system)


## Whether a system was switched on in the last step: false once Quiet Ship's
## shed has reached its priority, until the restore does.
func power_switched_on(system: StringName) -> bool:
	return _budget.switched_on(system)


## The lowest power priority kept switched on now: 5 with nothing shed, 1 once
## Quiet Ship's shed is done.
func powered_to() -> int:
	return _shed.powered_to()


## What the systems switched on must have to keep the crew and the vessel
## going, in the units of set_power(): their asks, Thermal's base draw alone.
func habitat_power_need() -> float:
	return _budget.habitat_need()


## Whether the low power now is planned and safe: Quiet Ship, its restore, the
## Head held at idle (Quiet Ship, the idle after a Glide) or spinning back up
## from it, with the Reactor still giving at least habitat_power_need(). A
## Station starved meanwhile only reports, and its Caution lamp shows the
## planned state.
func planned_low_power() -> bool:
	return _shed.planned() and not stranded() and _budget.reactor_output() >= _budget.habitat_need()


## Power every system asked for in the last step. May exceed reactor_output().
func power_requested() -> float:
	return _budget.requested()


## Power every system was given in the last step. Never exceeds
## reactor_output().
func power_drawn() -> float:
	return _budget.drawn()


## Power each Station asked for in the last step. The Drive asks for its power
## setting (less while the Head idles, more while it steers); Thermal for its
## pumps, more the more heat it sends into the Column; Navigation for the
## scanner.
func drive_request() -> float:
	return _budget.drive_request()


func thermal_request() -> float:
	return _budget.thermal_request()


func navigation_request() -> float:
	return _budget.navigation_request()


## Power each Station was given in the last step: its request, unless the
## Reactor ran short (see PowerBudget for the rule).
func drive_draw() -> float:
	return _budget.drive_draw()


func thermal_draw() -> float:
	return _budget.thermal_draw()


func navigation_draw() -> float:
	return _budget.navigation_draw()


## Share of its request each Station was given in the last step, 0 to 1. Below
## 1 the Station is starved.
func drive_supplied() -> float:
	return _budget.drive_supplied()


func thermal_supplied() -> float:
	return _budget.thermal_supplied()


func navigation_supplied() -> float:
	return _budget.navigation_supplied()


## Navigation's point cloud: surface control's survey still held, if the
## dive began with one (start_surveyed(), ScanPoint.surveyed), then the points
## pulses have returned this dive, oldest first. The vessel's own are at most
## point_capacity(), the oldest giving way first, and a return within
## point_resolution() of a point an earlier pulse returned replaces it; the
## survey is held beside them, giving way only to the vessel's own echoes
## near it. A copy; changing it does not change the cloud. Its cost is the
## copy: at most point_capacity() points and the survey's, fixed as the dive
## begins.
func points() -> Array[ScanPoint]:
	return _scan.points()


## How many of the vessel's own points the cloud holds, at most
## point_capacity(): the points heard, the survey's left out.
func point_count() -> int:
	return _scan.point_count()


## How many of surface control's survey points the cloud still holds: never
## more than start_surveyed() made, fewer as the vessel's own echoes replace
## them. points() holds this many and point_count() more.
func survey_point_count() -> int:
	return _scan.survey_point_count()


## Surface control's expectations from its survey (start_surveyed()): for
## each Boundary it surveyed, shallowest first, {name: the rock it expects
## below (StringName), depth: where it expects it, metres, as wrong as the
## survey, confirmed: true once the Column has shown that rock (the Bore
## Station's record, survey())}. A guess until confirmed: the scan itself
## never names a rock, only how it compares (rock_ahead()). Empty for a dive
## not surveyed. Costs a few lines per Boundary of the layout.
func expected_rocks() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for expected in _scan.expected():
		found.append({name = expected.name, depth = expected.depth,
				confirmed = _survey.confirmed(expected.name)})
	return found


## The scan's estimate of the rock beyond the Inferred Boundary ahead along
## the Head's direction, against the rock the Head is in: the contrast in
## acoustic impedance its points carry (BoundaryPatch.contrast), -1 to 1,
## positive harder and denser, negative softer and more porous. From the
## points alone, never the layout, so as sure as that Boundary
## (rock_ahead_confidence()) and wrong by an error that shrinks as it is
## surer, the same way as STANDBY's guess errs. NAN with no Inferred
## Boundary ahead, or none that says. Held in the look-ahead: no work.
func rock_ahead() -> float:
	return _look.rock_ahead()


## How sure the estimate of the rock ahead (rock_ahead()) is, 0 to 1: the
## confidence of the Inferred Boundary ahead, 0 with none.
func rock_ahead_confidence() -> float:
	return _look.sighting_confidence()


## The scan's estimate of the rock's density at `place` (the world frame, as
## head_position()), #175: Vector3(density g/cm3, spread g/cm3, how sure the
## Inferred Boundaries it comes from are), from the points alone, never the
## layout (BoundaryFit.density_at()). Each layer's sound speed is worked out
## from its echoes' times (the Dix interval velocity), its density from that
## speed (Gardner's rule); the rock beyond the furthest Boundary heard from
## the echo's contrast. Denser rock reads denser, and the estimate sharpens
## (its spread narrows, its error falls) as the pulses are cleaner. NAN in the
## first two and 0 where the scan shows nothing. Its cost is a pass over the
## Inferred Boundaries.
func density_at(place: Vector3) -> Vector3:
	return BoundaryFit.density_at(_scan.inferred(), place)


## The scan's estimate of the density of the rock beyond the Inferred
## Boundary ahead along the Head's direction, as density_at() gives it a few
## metres past that Boundary; NAN in the first two and 0 with no Boundary ahead
## or nothing said of the rock beyond. Worked out again only when the scan
## changes or the Head has moved a metre or turned, so a screen may ask it
## every frame.
func density_ahead() -> Vector3:
	var head := head_position()
	if _density_ahead_revision == _scan.revision() \
			and head.distance_to(_density_ahead_from) < _DENSITY_AHEAD_STEP_M \
			and _direction.dot(_density_ahead_facing) > cos(deg_to_rad(_DENSITY_AHEAD_TURN_DEG)):
		return _density_ahead
	_density_ahead_revision = _scan.revision()
	_density_ahead_from = head
	_density_ahead_facing = _direction
	var patches := _scan.inferred()
	var ahead := BoundaryFit.ahead(patches, head, _direction)
	_density_ahead = Vector3(NAN, NAN, 0.0) if is_inf(ahead.x) \
			else BoundaryFit.density_at(patches, head + _direction * (ahead.x + _DENSITY_PAST_M))
	return _density_ahead


## The rocks a density could be, likeliest first, as surface knowledge of an
## Earth desert's ground has them (RockCatalogue.likeliest()): for `density`
## g/cm3, as sure as `spread` g/cm3, at `depth` metres, each {name, share},
## the share the chance it is that rock. The scan never names a rock; this
## orders the names a density allows, so the crew can prospect by colour.
## Empty for no density. A handful of sums: no state.
func candidate_rocks(density: float, spread: float, depth: float) -> Array[Dictionary]:
	return RockCatalogue.likeliest(density, spread, depth)


## The Beam's width, one of BEAM_WIDTHS (BEAM_MIDDLE when a dive starts).
func beam_width() -> StringName:
	return _beam.width()


## The half-angle of the Beam's cone at its width, degrees: what a view draws
## its edges at.
func beam_half_angle() -> float:
	return _beam.half_angle()


## The furthest the Beam's echo comes back from at its width, metres, were the
## rock ahead all like the Medium the Head is in now. Narrower is further.
func beam_reach() -> float:
	return _beam.reach(_medium_here().sound_carrying)


## Where the Beam is aimed off the vessel's axis, degrees (set_beam_aim()):
## x toward the vessel's right, y toward its top (vessel_right(),
## vessel_top()), each within square across, so the aim rolls with the
## vessel. Zero, dead ahead, when a dive starts.
func beam_aim() -> Vector2:
	return _beam.aim()


## The Beam's axis in the world frame, unit length: heading() swung by
## beam_aim(), so it turns with the Head. Never behind the vessel
## (beam_axis().dot(heading()) >= 0). The look-ahead never reads it: the
## Boundary countdown and STANDBY's guess look along heading().
func beam_axis() -> Vector3:
	return _beam.axis(_direction, vessel_right(), vessel_top())


## The vessel's roll about its Bore, degrees -180..180, + to the right
## (clockwise seen from behind, looking the way the Head points), from the
## reference: its right level and square to its compass heading
## (heading_degrees(), the last one straight up or down), its top that right
## turned square to the way the Head points. Held upright to gravity by
## default, which off vertical is 0; straight up or down, where gravity names
## no top, upright is the top facing the Lean (straight up, the underside
## does), so a pitch nudge toward the Lean pulls the Head the way the top
## faces. It rolls toward where it is held at a limited rate. Constant work.
func roll() -> float:
	return _roll.roll(_direction, _bearing)


## Whether the vessel's roll is held upright to gravity, the default
## (nudge_roll() leaves it, hold_upright() puts it back).
func held_upright() -> bool:
	return _roll.held_upright()


## How far one roll nudge rolls the vessel, degrees; see nudge_roll().
func roll_nudge_degrees() -> float:
	return VesselRoll.nudge_degrees()


## The vessel's top in the world frame, unit length, square to heading():
## the reference top (roll()) rolled by roll(). Up travelling level and
## upright; onward along the compass heading diving straight down upright on
## that heading.
func vessel_top() -> Vector3:
	return _roll.top(_direction, _bearing)


## The vessel's right in the world frame, unit length: square to its top and
## heading(). Level while upright off vertical.
func vessel_right() -> Vector3:
	return _roll.right(_direction, _bearing)


## Whether the Beam's switch is on: it pulses by itself as the vessel covers
## ground (set_beam_pulsing()). Off when a dive starts.
func beam_pulsing() -> bool:
	return _beam.pulsing()


## Ground the Beam covers between the pulses it sends by itself, metres
## (#246: Navigation names its switch by it). Constant work: a tuned figure.
func beam_pulse_every() -> float:
	return Beam.pulse_every()


## Metres of ground still to cover before the Beam pulses by itself; INF
## while its switch is off (Beam.to_next_pulse()).
func beam_next_pulse_in() -> float:
	return _beam.to_next_pulse()


## How many pulses of the Beam have been sent this dive.
func pulses_sent() -> int:
	return _scan.pulses_sent()


## How many times the cloud has changed this dive: once a pulse, and once
## each batch of a Sweep's points. The cloud and the Inferred Boundaries
## change only when this does, so a view can rebuild on it without copying
## points() every frame.
func scan_revision() -> int:
	return _scan.revision()


## The range the next Sweep is taken to, metres (one of SWEEP_RANGES); while
## one runs, its own.
func sweep_range() -> float:
	return _sweep.running_range() if _sweep.running() else _sweep.range_m()


## Seconds a Sweep takes at sweep_range(): every ray listens as long as sound
## takes to go out to the range and back.
func sweep_duration() -> float:
	return Sweep.duration(sweep_range())


## Whether a Sweep is running.
func sweep_running() -> bool:
	return _sweep.running()


## The share of the running Sweep taken, 0 as it starts to 1 as it ends; 0
## with none running.
func sweep_progress() -> float:
	return _sweep.progress() if _sweep.running() else 0.0


## Seconds left of the running Sweep; 0 with none running.
func sweep_time_left() -> float:
	return _sweep.time_left() if _sweep.running() else 0.0


## How far out the running Sweep's spiral has reached, degrees off its axis:
## sweep_from_angle() as it starts, 90 (square across) as it ends. Its points
## so far come from within it. NAN with none running.
func sweep_reached_angle() -> float:
	return _sweep.reached_angle() if _sweep.running() else NAN


## Degrees off its axis the running Sweep began at, the edge of the Beam's
## cone when it started; NAN with none running.
func sweep_from_angle() -> float:
	return _sweep.from_angle() if _sweep.running() else NAN


## The axis the running Sweep winds about (the way the Head pointed as it
## began, unit length) and where the Head was then, in the world frame of
## points(): its points are placed as if heard from there. Both only mean
## anything while sweep_running().
func sweep_axis() -> Vector3:
	return _sweep.axis()


func sweep_origin() -> Vector3:
	return _sweep.origin()


## The most of the vessel's own points the cloud holds; the survey's are held
## beside them.
func point_capacity() -> int:
	return Scan.point_capacity()


## Metres within which a return replaces a point an earlier pulse returned:
## no two points held from different pulses lie closer than this.
func point_resolution() -> float:
	return Scan.point_resolution()


## Seconds since this point's echo returned. An old point describes rock the
## vessel has since moved relative to.
func point_age(point: ScanPoint) -> float:
	return _dive_time - point.returned_at


## The candidate view of the scan that Navigation's display draws now: one of
## scan_views(), the first when a dive starts. Changed only by the debug
## command debug_next_scan_view(); the dive does not depend on it.
func scan_view() -> StringName:
	return SCAN_VIEWS[_debug.scan_view()]


## The candidate views of the scan, in the order the debug command cycles
## them.
func scan_views() -> Array[StringName]:
	return SCAN_VIEWS.duplicate()


## The Inferred Boundaries: surfaces fitted to the point cloud alone
## (BoundaryFit), never read from the layout, so they show only what the scan
## returned. Each patch's confidence follows how many points support it; it
## lies in the world frame with the points, and is as old as they are
## (patch_age()). Refitted only once the cloud has changed, so a view
## may read this every frame. A copy of the list, but the patches in it are
## the fit's own: read them, never change them.
func inferred_boundaries() -> Array[BoundaryPatch]:
	return _scan.inferred().duplicate()


## Where each target the Orders name lies, as far as the scan knows: the
## survey's fuzzy place of it (start_surveyed()), narrowed by the vessel's own
## points inside it (TargetRegion.narrowed()), in the order the layout placed
## them; empty with no survey. Copies. Narrowed again only once
## scan_revision() has changed, so a view may call it every frame: a call
## that narrows costs a pass over points() for each target, at most
## point_capacity() points and the survey's, and none otherwise.
func target_regions() -> Array[TargetRegion]:
	return _scan.target_regions()


## The labels of the targets whose region the vessel's own points have
## narrowed (TargetRegion.support above 0), in the order the layout placed
## them: what the scan has learned of each beyond the Orders' place. Costs
## what target_regions() does.
func narrowed_targets() -> Array[StringName]:
	var labels: Array[StringName] = []
	for region in target_regions():
		if region.support > 0.0:
			labels.append(region.label)
	return labels


## The labels of the targets identified so far this dive: each cut into, so a
## feature in the Column (ColumnFeature.target), and recorded there in full by
## the Bore Station. In the order recorded; a target passed by, or passed
## through unobserved, is not here. A copy, as long as the layout's targets.
func identified_targets() -> Array[StringName]:
	return _survey.identified_targets()


## Seconds since the points this patch was fitted to returned, on average. It
## fades as they do.
func patch_age(patch: BoundaryPatch) -> float:
	return _dive_time - patch.returned_at


## Seconds simulated this dive, stranded time included.
func dive_time() -> float:
	return _dive_time


## Where the Head is in the world frame the point cloud is given in: metres
## from where the dive began, +Y up (so y = -depth), compass heading 0 along -Z.
func head_position() -> Vector3:
	return _position


## The path behind, as the simulation remembers it: (metres along the path
## since the dive began, depth) pairs, oldest first, from (0, 0) to the
## Head's place now. A perfect record, not a scan: what lies behind is never
## revised. Straight or short pieces are merged, so it stays small. A copy.
func remembered_path() -> PackedVector2Array:
	var path := PackedVector2Array()
	path.resize(_path_distances.size())
	for i in _path_distances.size():
		path[i] = Vector2(_path_distances[i], -_path_places[i].y)
	return path


## The path behind as places in the world frame (as head_position()), oldest
## first, from where the dive began to the Head's place now: remembered_path()
## with where each piece lies, for drawing the dive's track from above
## (Navigation's plan, #197). A copy.
func remembered_track() -> PackedVector3Array:
	return _path_places.duplicate()


## The way the Head points in the world frame, unit length: straight down (-Y)
## diving, along -Z travelling level at heading 0.
func heading() -> Vector3:
	return _direction


## Navigation: the path the Lithocraft will follow from here if nothing
## changes, as points in the world frame (as head_position(): metres from
## where the dive began, +Y up), joined by straight pieces. The first is the
## Head's place now; the rest run through the turn toward what the Drive
## steers for (the Course, or its override), each no more than a few metres
## of path from the last, and end with one straight stretch beyond the turn.
## It is the turning rule itself run forward at the vessel's present speed
## (in the Medium it is in, on the power the Drive has now), with the Drive's
## steering effort and what it steers for held as they are: it knows nothing
## of the rock ahead, so a change of Medium, power or setting bends the real
## path away from it. A climb is projected no further than the surface, and a
## turn too wide to finish is cut short without its straight stretch. With no
## steering at all the vessel never comes round, so the path is one straight
## stretch the way the Head points. Only the Head's place while the vessel is
## not moving, or the dive is over.
func projected_path() -> PackedVector3Array:
	if _speed <= 0.0 or stranded() or _surfaced or dead():
		return PackedVector3Array([_position])
	if _glide.active():
		return PackedVector3Array([_position, _glide.end()])  # Dead straight to its end.
	return ProjectedPath.ahead(_turning(), _drive.wanted_direction(), _effective_steering_effort(),
			_speed_while_steering)


# --- The Glide ------------------------------------------------------------

## True while a Glide runs, from its start until it halts (spinning up, at
## speed, or dropping out).
func gliding() -> bool:
	return _glide.active()


## What the Glide is doing: GLIDE_NONE (the Crawl, or halted by other means),
## GLIDE_GLIDING, GLIDE_DROPPING_OUT, or GLIDE_IDLE (halted after a Glide, the
## Head at idle until a Shift spins it up).
func glide_state() -> StringName:
	return _glide.state()


## The Glide Navigation has plotted and the Drive has not yet started, in
## metres along the Course; 0 for none.
func glide_plotted() -> float:
	return _glide.plotted()


## The longest Glide the Head's heat allows along the Course from here,
## metres: how far it runs in the rock round the Head at full thrust before
## the melt's heat soaking into it reaches its limit (Heat), Thermal's pumps
## drawing heat out meanwhile at the cooling grade fitted (fit_cooling()) and
## as far as they are powered; held below the surface on a climb. Never
## further than a Glide flown along it reaches: a Glide at less than full
## thrust takes the same heat a metre and is cooled for longer. Shorter just
## after a Glide, until the Head cools. Not gated by the scan
## (glide_scan_shows()). Constant work, so a view may read it every frame.
func glide_reach() -> float:
	return _glide_reach_along(course_direction())


## How far along the Course from here the scan shows the way, metres: short
## of the furthest Inferred Boundary the Course's line meets
## (BoundaryFit.furthest()), 0 with none on it. A Glide may run past it, but
## one that stops past it leaves the guess of the rock it stops in unsure. A
## better scan of the rock ahead (a narrower Beam's further reach, a pulse at
## Quiet Ship) shows further. From the scan alone. Worked out afresh only
## when the fit, the Course or the Head's line change, so a view may read it
## every frame.
func glide_scan_shows() -> float:
	return _scan_shows_along(course_direction(), _reach_on_course)


## The Head's heat from Glides, as a share of the most it can take: 0 cool,
## 1 at the limit at which a Glide is cut. It climbs in a Glide and falls
## after, as Thermal's pumps draw it out. O(1).
func head_heat() -> float:
	return _heat.head_heat()


## The grade of Thermal's pumps fitted, Heat.FIRST_COOLING_GRADE to
## Heat.BEST_COOLING_GRADE.
func cooling_grade() -> int:
	return _cooling_grade


## Fits Thermal's pumps of this cooling grade (Heat.FIRST_COOLING_GRADE to
## Heat.BEST_COOLING_GRADE): an upgrade, kept. A better grade draws a Glide's
## heat out of the Head faster, so a Glide reaches further.
func fit_cooling(grade: int) -> void:
	_cooling_grade = clampi(grade, Heat.FIRST_COOLING_GRADE, Heat.BEST_COOLING_GRADE)


## How many times how far the scan shows the way has been worked out from
## the scan's patches this dive (BoundaryFit.furthest()), along either way it
## is asked: what keeps glide_scan_shows() cheap to poll. Constant work.
func glide_reach_workings() -> int:
	return _reach_workings


## Heat per second Thermal's pumps draw out of the Head now.
func _head_cooling() -> float:
	return Heat.head_cooling(_cooling_grade, thermal_supplied())


## glide_reach() along `direction` (unit length) from the Head: the metres a
## Glide at full thrust in the rock here runs before the Head's heat limit,
## held short of the surface on a climb.
func _glide_reach_along(direction: Vector3) -> float:
	var full := Glide.full_output()
	var seconds := _heat.head_seconds_left(full, _head_cooling())
	var metres := seconds * Glide.speed(full, _medium_here().hardness) if seconds > 0.0 else 0.0
	return Glide.reach(metres, depth(), direction)


## glide_scan_shows() along `direction` (unit length) from the Head, kept in
## `worked` (one for each way it is asked, so neither undoes the other).
func _scan_shows_along(direction: Vector3, worked: ReachWorked) -> float:
	var inferred := _scan.inferred()
	var offset := _position - worked.from
	var along := offset.dot(direction)
	var off_line := (offset - direction * along).length()
	if worked.metres < 0.0 or not is_same(worked.patches, inferred) \
			or not direction.is_equal_approx(worked.along) or along < 0.0 \
			or off_line > _REACH_OFF_LINE_M:
		worked.patches = inferred
		worked.along = direction
		worked.from = _position
		worked.metres = BoundaryFit.furthest(inferred, _position, direction)
		_reach_workings += 1
		along = 0.0
	var furthest := worked.metres - along if worked.metres > 0.0 else 0.0
	return Glide.shown(furthest)


## Why start_glide() would be refused now, or &"" if it would start, the
## first that holds of: &"dive_over", &"stranded", &"plasma_lost", &"gliding"
## (one runs), &"head_too_hot" (the Head has taken all the heat a Glide may
## give it and must cool first, so nothing can be plotted), &"near_the_surface"
## (a climb too near the surface to glide up), &"not_plotted", &"quiet_ship",
## &"off_the_course" (the Drive overriding, or the Head more than
## Glide.straight_degrees() off the Course: turns are the Crawl's). Never the
## scan: a Glide needs no Boundary ahead. Constant work, so a view may read it
## every frame.
func glide_refusal() -> StringName:
	var off_course := not straight_on_course()
	var refusals := [
		[_surfaced or dead(), &"dive_over"], [stranded(), &"stranded"], [plasma_lost(), &"plasma_lost"],
		[_glide.active(), &"gliding"], [_heat.head_at_limit(), &"head_too_hot"],
		[Glide.near_the_surface(depth(), _direction), &"near_the_surface"],
		[_glide.plotted() <= 0.0, &"not_plotted"],
		[_quiet_ship, &"quiet_ship"], [off_course, &"off_the_course"],
	]
	for refusal: Array in refusals:
		if refusal[0]:
			return refusal[1]
	return &""


## True while the Head points straight along the Course, as near as a Glide
## needs to start (within Glide.straight_degrees()), and the Drive follows
## the Course with no override: the turn toward it is done. Something the
## Lithocraft does, not a setting: a Course plotted is not followed until the
## vessel has come round to it. Constant work.
func straight_on_course() -> bool:
	return not _drive.overriding() \
			and rad_to_deg(_direction.angle_to(course_direction())) <= Glide.straight_degrees()


## Metres of the running Glide left to its end; 0 with none running.
func glide_range_left() -> float:
	return _glide.left(_position) if _glide.active() else 0.0


## Where the running Glide ends, in the world frame (as head_position()); the
## Head's place with none running.
func glide_end() -> Vector3:
	return _glide.end() if _glide.active() else _position


## How far off its line the running Glide is, metres, Vector2(to the right,
## steeper): the right the way a heading nudge nudges it, steeper the way a
## pitch nudge does. ZERO with none running. Constant work.
func glide_off_line() -> Vector2:
	return _glide.off_line() if _glide.active() else Vector2.ZERO


## How far off its line, metres, a Glide may run and wear nothing: the slack
## of the sheath round the hull. Constant work.
func glide_slack() -> float:
	return Glide.slack()


## How hard the running Glide is against its sheath's wall: 0 within the slack
## (and with none running), 1 hard against it, where it wears its fastest.
## Constant work.
func glide_contact() -> float:
	return _glide.contact_share()


## The line to hold in a Glide, Vector2(compass heading, pitch) in degrees as
## course_heading() and course_pitch(): the way from the Head to where the
## line is a little ahead, so steering the Head onto it rejoins the line. The
## Head's own with none running. Constant work.
func glide_aim() -> Vector2:
	if not _glide.active():
		return Vector2(_bearing, pitch())
	var aim := _glide.aim(_position)
	var heading := _bearing
	if Vector2(aim.x, aim.z).length() > 1e-4:
		heading = fposmod(rad_to_deg(atan2(aim.x, -aim.z)), 360.0)
	return Vector2(heading, rad_to_deg(asin(clampf(-aim.y, -1.0, 1.0))))


## How far one Drive nudge turns a Glide, degrees: far finer than in the Crawl (see
## nudge_pitch()).
func glide_nudge_degrees() -> float:
	return Glide.nudge_degrees()


## Each Glide this dive, Vector2(path distance it began at, path distance it
## reached), oldest first: where the Column was melted and the tunnel was cut
## by a Glide, rough where the rock was porous (tunnel_walls()). A copy.
func glided_stretches() -> PackedVector2Array:
	return _glide.stretches()


## True when there is no Column at `behind_head` metres behind the Head: a
## Glide melted it, from the Column already in the Bore as it began to where
## it reached. Every place while a Glide runs.
func column_absent(behind_head: float) -> bool:
	return _glide.column_gone(_distance - behind_head, VESSEL_LENGTH_M)


## Heat a Glide's jet carried away aft in the last step, per second: it never
## touched the hull. 0 in the Crawl.
func heat_carried_aft() -> float:
	return _heat.carried_aft()


## The Glide's jet now, 0 to 1: building through the spin-up, 1 at full
## thrust, dying while it drops out; 0 in the Crawl and at the idle after a
## Glide. What the view shows, sounds and shakes the Glide by. O(1).
func glide_thrust() -> float:
	return _glide.thrust()


## The Bore Station's survey so far: one SurveyStretch per completed stretch of
## the path, oldest first. A copy; changing it does not change the record.
func survey() -> Array[SurveyStretch]:
	return _survey.stretches()


## Every feature of interest the Head has found so far, in the order found,
## including those that have left through the Tail. Copies.
func found_features() -> Array[ColumnFeature]:
	var result: Array[ColumnFeature] = []
	for feature in _survey.features():
		result.append(feature.copy())
	return result


## The features now between the Head and the Tail, nearest the Tail first.
## Copies.
func features_in_column() -> Array[ColumnFeature]:
	var result: Array[ColumnFeature] = []
	for feature in _survey.features():
		if _in_column(feature):
			result.append(feature.copy())
	return result


## The id of the feature the Bore Station is observing, or -1 for none.
func observed_feature() -> int:
	return _survey.observed()


## Whether the crew are near enough along the Bore to the feature they locked
## on to for it to be observed now (set_crew_behind_head()); false with none.
func observing_alongside() -> bool:
	return _survey.alongside(_distance, _up_along_bore())


## How much of gravity's up lies along the Bore toward the Tail, -1 to 1 (as
## CrewBody has it): 1 diving straight down, -1 climbing straight up.
func _up_along_bore() -> float:
	return Vector3.DOWN.dot(_direction.normalized())


## The Bore Station's assay of the feature locked on to (#193): how sure its
## reading is, its element lines so far, whether the spot is firing (the crew
## alongside) and how long until the feature reaches the Tail. Null with none
## locked on to. A snapshot. O(1).
func assay() -> Assay:
	var id := _survey.observed()
	if id < 0:
		return null
	var feature: ColumnFeature = _survey.features()[id]
	var to_tail := VESSEL_LENGTH_M - (_distance - feature.at)
	var seconds := to_tail / _speed if _speed > 0.0 else INF
	return Assay.new(feature, _survey.alongside(_distance, _up_along_bore()), maxf(seconds, 0.0))


## What the survey recorded so far is worth, aboard or already up: every
## completed stretch's SurveyStretch.value(), plus the record of every feature
## whose assay has ended, by how sure it was. An assay still going adds
## nothing until it ends. What is
## actually paid is paid(), for data that has reached the surface.
func survey_value() -> float:
	return _survey.value()


## Events raised since the last call, oldest first, then forgotten. Each is a
## Dictionary with a `type` StringName and its own fields:
##   &"assay_ended" {id, kind, sureness, complete, worth}: the Bore Station's
##       assay of a feature ended (#193), read in full (`complete`) or with
##       what was read once it was out through the Tail (or sold at the
##       surface); its record, worth `worth`, joins the data aboard.
##   &"tunnel_sealed" {distance}: the melt has filled the tunnel behind the
##       Tail; the link to the surface is now the slow one.
##   &"boundary_approaching", &"boundary_crossed",
##       &"plasma_lost" {cause, depth, distance}: see ticket #11
##       (shift_test.gd); `cause` as outcome()'s plasma_lost_by.
##   &"shift_result" {clean, on_time, residual, band}: the crew made a
##       Shift (the swap), judged at the swap when the new ACTIVE's Residual
##       is inside the Band then or the old Counter-wave no longer fits the
##       rock; otherwise (perhaps early) once the Head crosses within the
##       confinement time after it, or once that has passed with no crossing.
##       `residual` is the new ACTIVE's Residual at its fullest against the
##       Wobble when judged, `band` the Band, `clean` whether the Residual is
##       inside it; `on_time` when clean and made within the confinement time
##       of the crossing, either side, so no mismatch took hold.
##   &"station_call" {station, reason, urgency}: a Station has begun calling,
##       or calls for a new reason (see call_reason()), and sounds. A
##       warning returns the time rate to normal (see call_warns()).
##   &"stranded" {depth, distance, aboard, aboard_stretches, paid,
##       rescue_time, clock}: the plasma was lost while sealed in; the
##       Lithocraft is on the emergency store and a rescue is called.
##       `aboard` is the value of the unsold survey still aboard
##       (`aboard_stretches` stretches of it): the rescue brings it home, the
##       hull failing first loses what the link has not sent. `paid` is kept.
##       `rescue_time` is how long the rescue will take, `clock` the stranding
##       clock (stranding_clock()) as it stands.
##   &"rescued" {depth, distance, rescue_time}: the rescue reached the
##       Lithocraft at `depth` after `rescue_time` seconds and brought the
##       crew and everything aboard to the surface. Followed by &"paid", whose
##       `rescue` line is the rescue's cost. The dive is over as after
##       surfacing (surfaced() is true); new_dive() starts another.
##   &"relight_result" {outcome, chance, spent, store}: a relight asked for
##       while stranded. `outcome` &"lit" (the stranding is over), &"failed"
##       (the pulse spent, still stranded) or &"refused" (the store held less
##       than the pulse; nothing spent). `chance` it had, `spent` from the
##       store, `store` left.
##   &"surfaced" {distance}: the Head has come back up to the surface; the
##       dive is over.
##   &"brought_home" {depth, distance}: the plasma was lost with the tunnel
##       still open, so the crew and the Lithocraft were brought home up it
##       from `depth`. Followed by &"paid". The dive is over as after
##       surfacing (surfaced() is true); new_dive() starts another.
##   &"paid" {arrival, amount, by_link, carried_home, hull_repair,
##       head_repair, rescue, covered, stretches, metres, mean_quality, features,
##       feature_worth, targets, target_worth, lost_to_quality, by_medium,
##       total_paid}: right after
##       the Lithocraft reaches the surface (`arrival`, the &"surfaced",
##       &"rescued" or &"brought_home" event just raised), what this dive was
##       paid (`amount` = `by_link`, paid while under way, + `carried_home`,
##       the survey sold at the surface, - `hull_repair` and `head_repair`,
##       the dive's wear repaired in proportion to it, - `rescue`, a rescue in
##       proportion to how long it took, 0 when there was none, +
##       `covered`, what those bills came to beyond what the dive earned,
##       which is not charged: `amount` is never below 0) and why:
##       Column recorded and its length-weighted quality, features recorded
##       and their worth, the targets identified (their labels) and their
##       worth as a line of its own (not among the features), the value heat and shuttering took off pristine
##       records, and pay per Medium name. `total_paid` is paid() across
##       every dive.
##   &"hull_failed" {cause, depth, distance, lost, lost_stretches, rebuy,
##       rebuy_charged, amount, total_paid}: heat wore the hull through and
##       the crew died at `depth`. `cause` is &"self_destruct" when it ran
##       to the end, else &"heat". The unsold survey is lost (`lost`, of
##       `lost_stretches` stretches); what reached the surface stays paid
##       (`amount` this dive, `total_paid` across every dive). `rebuy` is
##       what replacing the Lithocraft costs; `rebuy_charged` what was taken
##       for it, nothing while there is no balance to take it from. The dive
##       is over (dead() is true); new_dive() starts another.
##   &"new_dive" {paid}: new_dive() has the Lithocraft ready at the surface.
##   &"autopilot_off" {station, cause}: that Station's autopilot disengaged;
##       `cause` AUTOPILOT_OFF_BY_COMMAND (a crew command changed its
##       setting) or AUTOPILOT_OFF_BY_SWITCH (the crew switched it off).
##   &"course_plotted" {heading, pitch}: Navigation plotted the Course (or
##       EXEC made a pending one live).
##   &"course_pending" {heading, pitch, pending}: a Course was set while the
##       Drive's autopilot holds: the dialled Course, and whether one pends
##       (none when set back onto the live Course).
##   &"pending_executed": EXEC made the pending set live (exec_pending()).
##   &"pending_dropped" {cause}: the Drive's autopilot let go with something
##       pending, which is gone; `cause` as &"autopilot_off"'s.
##   &"pulse_sent" {quiet_ship, width, by_itself, drowned}: Navigation's Beam
##       pulsed, under Quiet Ship or not, at its width (one of BEAM_WIDTHS),
##       sent by hand (pulse()) or by itself (set_beam_pulsing()); `drowned`
##       when sent in a Glide, whose jet drowns it, so nothing returns.
##   &"spot_shot_sent" {width, aimed, drowned}: the Reactor's spot shot went
##       out (spot_shot()) at `width` (one of BEAM_WIDTHS), `aimed` at where
##       the projected path crosses the Inferred Boundary ahead (false: dead
##       ahead, the path crossing none the scan shows), `drowned` in a Glide.
##   &"pulse_refused" {station}: a pulse was refused, the transducer at the
##       top (transducer_locked()): Navigation's (by hand or by itself) or
##       the Reactor's spot shot, as `station` says.
##   &"glide_plotted" {length}: Navigation plotted a Glide (plot_glide()),
##       `length` metres as held to glide_reach(); 0 cleared it.
##   &"glide_started" {length, distance}: the Drive started a Glide of
##       `length` metres at path distance `distance`.
##   &"glide_ended" {by, distance, glided}: the Glide halted, the Head at
##       idle, `by` &"plotted_length", &"crew" or &"heat_limit" (the
##       Head's heat cut the jet), at path distance
##       `distance` after `glided` metres.
##   &"pulse_sent" {quiet_ship, width, by_itself}: Navigation's Beam pulsed,
##       under Quiet Ship or not, at its width (one of BEAM_WIDTHS), sent by
##       hand (pulse()) or by itself (set_beam_pulsing()).
##   &"sweep_started" {range, quiet_ship}: Navigation began a Sweep
##       (start_sweep()) to `range` metres, under Quiet Ship or not.
##   &"sweep_ended" {finished}: the Sweep ended, `finished` all the way out
##       to square across, or cut short (stop_sweep(), or stranded).
##   &"orders_read": see read_orders().
##   &"checklist_step", &"checklist_phase", &"goal_achieved",
##       &"surface_message": the Scenario's progress; see Checklist.tend().
##   &"power_stepped" {powered_to, shedding, priority}: a step of Quiet
##       Ship's shed (`shedding`) or its restore switched the systems of
##       `priority` off or on; `powered_to` is the lowest priority now kept
##       switched on (powered_to()).
##   &"self_destruct_started" {stranded}, &"self_destruct_cancelled"
##       {stranded}: the crew held the command long enough at Thermal, or
##       cancelled it (see hold_self_destruct()); `stranded` whether with the
##       Head dark.
func take_events() -> Array[Dictionary]:
	var taken := _events
	_events_unseen.append_array(_events.slice(_events_checked))
	_events = []
	_events_checked = 0
	return taken


## The survey data aboard that has not reached the surface, stretches and
## records of features alike, in the order recorded. Unpaid for. A copy.
func unsold_survey() -> Array[SurveyStretch]:
	return _link.aboard()


## What the survey data aboard would be paid once up: the sum of
## unsold_survey()'s values.
func unsold_value() -> float:
	return _link.aboard_value()


## True once the plasma has been lost while sealed in: the Lithocraft cannot
## move and no tunnel leads up. Time runs on the emergency store until the
## Head is relit, the rescue arrives (rescue_time()) or heat soaking in fails
## the hull (stranding_clock()).
func stranded() -> bool:
	return _stranding.stranded()


## True once heat has worn the hull through (hull_integrity() 0): the crew is
## dead, the unsold survey lost, and the dive over; time no longer advances
## it. new_dive() starts another in a rebought Lithocraft.
func dead() -> bool:
	return _stranding.dead()


## True while self-destruct runs (see hold_self_destruct()), until it is
## cancelled or the hull fails.
func self_destructing() -> bool:
	return _self_destructing


## Whether self-destruct would do anything if started now, so whether a hold
## counts: not once the dive is over, nor stranded with the emergency store
## empty, when there is nothing left to dump into the hull.
func can_self_destruct() -> bool:
	if _surfaced or dead():
		return false
	return not (stranded() and emergency_store() <= 0.0)


## Why the crew died: &"heat" or &"self_destruct" (as the &"hull_failed"
## event's `cause`), or &"" while they live.
func cause_of_death() -> StringName:
	return _death_cause


## How the dive ended and why, in one Dictionary, for the outcome screen:
##   ending: &"under_way" (not over yet), &"surfaced" (under its own power),
##       &"brought_home" (the plasma lost with the tunnel open), &"rescued" or
##       &"dead".
##   cause: why it ended so. Dead: &"heat" or &"self_destruct" (as
##       cause_of_death()). Brought home or rescued: why the plasma was lost
##       (as plasma_lost_by). Surfaced or under way: &"".
##   plasma_lost_by: why the plasma is lost, &"disrupted" (a Residual far
##       outside the Band on a badly worn Head), &"worn_through" (the Residual
##       outside the Band wore the Head through)
##       or &"debug"; &"" while it holds (or was relit).
##   stranded_for: seconds the crew was stranded: rescued, what the rescue
##       took; dead, how long they waited before the hull failed; stranded
##       under way, so far; otherwise 0.
##   depth: where the dive ended, in metres (0 surfaced; the depth now under
##       way).
## It holds until new_dive().
func outcome() -> Dictionary:
	if not _outcome.is_empty():
		return _outcome.duplicate()
	return _ended(&"under_way", &"", _stranding.stranded_for() if stranded() else 0.0, depth())


## An outcome() for this `ending`, its `cause`, the seconds stranded and the
## depth it ended at; the plasma's state is read now.
func _ended(ending: StringName, cause: StringName, stranded_for: float,
		at_depth: float) -> Dictionary:
	return {ending = ending, cause = cause, plasma_lost_by = _plasma.lost_by(),
			stranded_for = stranded_for, depth = at_depth}


## How far the crew has held the self-destruct command toward starting it, 0
## (not held) to 1 (started). For the Thermal screen and the groans.
func self_destruct_hold() -> float:
	return clampf(_self_destruct_hold / _SELF_DESTRUCT_HOLD_S, 0.0, 1.0)


## Seconds the self-destruct command must be held to start it.
func self_destruct_hold_length() -> float:
	return _SELF_DESTRUCT_HOLD_S


## True once the Head has come back up to the surface, under its own power or
## brought back through the open tunnel after losing the plasma, and the
## survey has been sold: the dive is over and time no longer advances it.
## new_dive() starts another.
func surfaced() -> bool:
	return _surfaced


## True once the plasma is lost and the Lithocraft has fallen back on the
## emergency store for power: the link, a relight (and anything else that runs
## with the Head dark) draw on it. False again once the Head is relit. The
## same as plasma_lost(), named for what the store's gauges ask.
func on_emergency_store() -> bool:
	return plasma_lost()


## Energy left in the emergency store, in the units of set_power() x seconds.
## Full at the start of a dive; spent only once the plasma is lost.
func emergency_store() -> float:
	return _stranding.store()


## Energy the emergency store holds when full.
func emergency_store_capacity() -> float:
	return _stranding.store_capacity()


## What a Station draws from the emergency store per second now, in the units
## of set_power(), as the store is drawn each stranded step: Thermal its pumps
## cooling the hull at the heat split, and self-destruct's dump, which it
## holds; Comms the link while it sends; every other Station nothing (the
## Reactor's relight is one pulse, relight_cost()). DRAW_SELF_DESTRUCT names
## the dump alone, so Thermal's pumps are its draw less that. 0 unless
## stranded with energy in the store. The draws of Thermal and Comms together
## over emergency_store() are how long the store lasts.
func store_draw(station: StringName) -> float:
	if not stranded() or _stranding.store() <= 0.0:
		return 0.0
	match station:
		STATION_THERMAL:
			return _cooling_draw() + _dump_draw()
		STATION_COMMS:
			return _link_draw()
		DRAW_SELF_DESTRUCT:
			return _dump_draw()
	return 0.0


## Energy a relight's pulse takes from the emergency store.
func relight_cost() -> float:
	return _plasma.relight_cost()


## The share of a full emergency store a relight's pulse takes, 0 to 1.
func relight_store_share() -> float:
	return relight_cost() / emergency_store_capacity()


## The chance a relight strikes the plasma on the Head as it is now, 0 to 1:
## a healthy Head almost always relights; the odds fall with head_wear().
func relight_chance() -> float:
	return _plasma.relight_chance()


## True once the tunnel behind has been filled somewhere, so no continuous open
## tunnel reaches the surface. It stays sealed for the rest of the dive.
func tunnel_sealed() -> bool:
	return _tunnel.sealed()


## Seconds until a rescue reaches the Lithocraft. While stranded it counts
## down from the stranding; under way, what a rescue would take if the plasma
## were lost now. A fast run down the open tunnel behind plus a slow cut
## through the length the melt sealed, so a longer sealed length is slower.
func rescue_time() -> float:
	if stranded():
		return _stranding.rescue_left()
	return Stranding.rescue_time(_tunnel.open_metres(), _tunnel.sealed_metres())


## Metres from the Head back to the Tail, where the tunnel behind is made.
func vessel_length() -> float:
	return VESSEL_LENGTH_M


## The porosity below which the Medium the Tail leaves fills the tunnel in.
## For instruments that show the porosity trend against it.
func seal_porosity() -> float:
	return Tunnel.seal_porosity()


## How fast survey data goes up to the surface now, in metres of survey per
## second. Light up the open tunnel is fast, the more so the less of it a
## Glide left rough (link_light_share()); once sealed, it is sound through the
## rock: a trickle that follows how well the Medium the Lithocraft is in
## carries sound. 0 while the link is stopped
## (set_uploading()), paused (transmission_paused()), or stranded with the
## emergency store spent.
func link_rate() -> float:
	if not _link.uploading() or transmission_paused() or (stranded() and _stranding.store() <= 0.0):
		return 0.0
	return link_capacity()


## The survey record going up the link now, as one transmission: it is paid
## for only once all of it (its `length`, in metres of survey) is up. Held
## where it is while paused. Null with nothing aboard or the link stopped.
func transmission() -> SurveyStretch:
	return _link.transmission()


## Metres of transmission() that have reached the surface, 0 to its length.
## A cut link (set_uploading() off, or the tunnel sealing, which ends the
## light up it) sets it back to 0.
func transmission_sent() -> float:
	return _link.transmission_sent()


## Whether the link holds its transmission where it is, losing nothing: while
## Quiet Ship's shed has switched Comms off (power_switched_on()), under way, so
## the pause follows the shed's order and Comms' power priority. Stranded, the
## link runs on the emergency store instead, never paused.
func transmission_paused() -> bool:
	return not power_switched_on(PowerBudget.COMMS) and not stranded()


## The link's mode now: LINK_LIGHT up the open tunnel, LINK_SOUND through the
## rock once the melt has sealed it. Shown at Comms, never chosen; Comms'
## &"tunnel_about_to_seal" call warns before it changes. O(1).
func link_mode() -> StringName:
	return _tunnel.link_mode()


## How fast the link could carry, in metres of survey per second, whether or
## not it is sending: light up the open tunnel, a trickle of sound through
## sealed rock. Surface control's messages come down at this rate.
func link_capacity() -> float:
	return _tunnel.link_capacity(medium)


## The share of the light a tunnel lined with glass all the way up would carry
## that reaches the surface up the open tunnel, 0 to 1: 1 with no rough wall
## behind, less for each run of rough wall a Glide left (rough_tunnel_runs())
## and for every metre of it (rough_tunnel_metres()), as a rough light guide
## scatters light. 0 once the tunnel is sealed: the link is sound. O(1).
func link_light_share() -> float:
	return _tunnel.link_light_share()


## Metres of open tunnel behind the Tail a Glide left rough. O(1).
func rough_tunnel_metres() -> float:
	return _tunnel.rough_metres()


## How many separate runs of rough wall the open tunnel behind has: one per
## glided stretch, Glides with no glass between them counting as one. O(1).
func rough_tunnel_runs() -> int:
	return _tunnel.rough_runs()


## The tunnel behind, from where the Tail first left it to the Tail, as
## pieces of one wall each, oldest first: {from, to, wall}, `from` and `to`
## path distances (as glided_stretches()), `wall` TUNNEL_GLASS (crawled in
## porous rock), TUNNEL_ROUGH (glided in porous rock) or TUNNEL_SEALED (dense
## rock, however it was cut). The newest piece's `to` grows as the Tail moves;
## a new piece starts only where the wall changes, so there are a few per
## Glide and per Boundary crossed. A copy, O(pieces): a view that draws it
## reads it again when tunnel_wall_count() changes, and runs the newest piece
## on to the Tail itself (vessel_length() behind the Head).
func tunnel_walls() -> Array[Dictionary]:
	return _tunnel.walls()


## How many pieces tunnel_walls() has. O(1).
func tunnel_wall_count() -> int:
	return _tunnel.wall_count()


## What this dive has been paid so far: by the link under way, and at the
## surface for what was carried home.
func paid_this_dive() -> float:
	return _link.paid_this_dive()


## The frequency, in hertz, the scan's guess gives the Wobble in the Medium
## beyond the Boundary ahead: STANDBY's preview. Off the truth by an error
## that shrinks as the Inferred Boundary ahead is better resolved
## (wobble_ahead_confidence()), so a poor scan misleads; NAN with no scan of
## it. The guess holds through the crossing, as it was, until ACTIVE's
## Residual is inside the Band in the Medium entered, then looks to the next
## Boundary.
func wobble_ahead_frequency() -> float:
	return _look.guess().wobble.x


## The amplitude the scan's guess gives the Wobble ahead; as
## wobble_ahead_frequency().
func wobble_ahead_amplitude() -> float:
	return _look.guess().wobble.y


## How sure the guess of the Wobble ahead is, 0 (no scan of the Boundary
## ahead) to 1: the confidence of the Inferred Boundary ahead where the
## projected path crosses it (along the Head's direction when it crosses none
## the scan shows, or the vessel is not moving), so it comes from the scan's
## points alone and rises with more pulses, quieter ones and ones aimed there
## (spot_shot()).
func wobble_ahead_confidence() -> float:
	return _look.guess().confidence


## How big the spurious sines in the guess of the Wobble ahead are, their
## amplitudes summed: the most they add to the guess drawn (wobble_wave()
## for STANDBY). They shrink as the confidence rises.
func wobble_ahead_spurious() -> float:
	return _look.guess().spurious_reach()


## How far either way of the guess's true component (wobble_ahead_frequency())
## the Wobble ahead may lie, in hertz: the guess's spread, narrowing as the
## guess grows surer with clean pulses, never below what the scan resolves;
## the truth lies inside it. NAN with no scan of it.
func wobble_ahead_spread_frequency() -> float:
	return _look.guess().spread().x


## The guess's spread in amplitude; as wobble_ahead_spread_frequency().
func wobble_ahead_spread_amplitude() -> float:
	return _look.guess().spread().y


## True once the guess of the Wobble ahead is sure enough to say what
## STANDBY's Residual will be: a few clean pulses, never one under way. False
## with no scan of it.
func wobble_ahead_sure() -> bool:
	return _look.guess().sure()


## The odds, 0 to 1, that STANDBY's Residual stays inside the Band (band())
## once swapped in, against the rocks the guess of the Wobble ahead allows,
## each as likely as another (its spread): lower the wider the spread, the
## further STANDBY is tuned from the guess, and the narrower the Band. Like
## the predicted Residual it is only as true as the guess; NAN with no scan.
func standby_odds() -> float:
	return _look.guess().odds_in_band(_plasma.counter_wave(CHANNEL_STANDBY), band())


## What listening hears of the next Boundary ahead (Listening.Heard): where
## along the Head's line it lies and how far either way, how sure, its shape
## just ahead and whether the rock beyond is harder or softer. Nothing
## (hears() false) while the Head does not cut: at idle, in Quiet Ship, in a
## Glide and stranded. Worked out as the Head moves, so a view may ask each
## frame.
func listening() -> Listening.Heard:
	return _listening.heard()


## How far, metres, listening hears a Boundary now: the Head cutting as hard
## as it does through the rock it is in. 0 while it does not cut.
func listening_reach() -> float:
	return Listening.reach(_cutting, _medium_here().sound_carrying)


## Seconds until the Head reaches the Boundary ahead, the scan's best figure,
## with what listening hears (listening()):
## the distance along the Head's direction to the Inferred Boundary ahead at
## the speed now. It knows only what the scan returned, never the layout: a
## scan that puts a Boundary where none is is counted down to all the same.
## INF, reading "beyond boundary_countdown_cap()", when the scan cannot say
## better: no Inferred Boundary ahead, the vessel stopped, or further off
## than the cap. 0 once the Head has come to where the scan put a Boundary
## and no crossing was felt; run far enough past it, the scan was wrong and
## the countdown falls back to whatever patches lie further ahead.
func boundary_countdown() -> float:
	return _look.countdown(_speed)


## The countdown's plus-or-minus, in seconds: smaller the better resolved the
## Inferred Boundary ahead is, and growing for as long as the Head runs on
## past where the scan put it. INF while boundary_countdown() is.
func boundary_countdown_doubt() -> float:
	return _look.countdown_doubt(_speed)


## Metres to the next Boundary along the Head's direction, as listening or
## an echo has found it (#246, Navigation's NEXT BOUNDARY): INF while neither
## has. Like the countdown it knows only what was heard, never the layout.
## Constant work: the sighting the last look kept.
func boundary_ahead_m() -> float:
	return _look.sighting_metres()


## How far either way of boundary_ahead_m() the Boundary may truly lie,
## metres: wide on listening alone, tight once echoes firm it. INF while
## nothing has found it.
func boundary_ahead_doubt_m() -> float:
	return _look.sighting_doubt()


## Where the vessel is expected to cross the next Boundary (#246), in the
## world frame (as head_position()): where the projected path meets the
## Inferred Boundary ahead (spot_shot_crossing()), or, on listening alone,
## boundary_ahead_m() along the Head's direction. NAN in every part while
## nothing has found the Boundary, and during a Glide. Constant work: the
## crossing the last step found (_find_crossing()), never a walk of the path,
## however long the projected path is.
func expected_crossing() -> Vector3:
	if gliding() or is_inf(boundary_ahead_m()):
		return Vector3(NAN, NAN, NAN)
	var crossing := spot_shot_crossing()
	return crossing if crossing.is_finite() else _position + _direction * boundary_ahead_m()


## How far either way along the path the expected crossing may truly lie,
## metres; INF while there is none. Constant work, as expected_crossing().
func expected_crossing_doubt_m() -> float:
	if not expected_crossing().is_finite():
		return INF
	var doubt := boundary_ahead_doubt_m()
	if spot_shot_crossing().is_finite():
		doubt = minf(doubt, spot_shot_crossing_doubt())
	return doubt


## The seconds beyond which the countdown says no more than "beyond this".
func boundary_countdown_cap() -> float:
	return _look.countdown_cap()


## The title of the Scenario being played, "" for none.
func scenario_title() -> String:
	return _checklist.title()


## The Orders' goals in order, each {id, text, achieved}.
func orders() -> Array[Dictionary]:
	return _checklist.orders()


## The depth the Orders send the dive to, metres below the surface: the
## deepest a goal sets (Scenario.Goal.target_depth), NAN if none sets one.
func target_depth() -> float:
	return _checklist.target_depth()


## The Checklist's phases in order, each {title, steps}; each step {id, text,
## station (&"" for none), action (the key-map action that does it, &"" for
## none), also (a second action it may take, &"" for none), state
## (STEP_PENDING, STEP_DONE or STEP_MISSED)}.
func checklist() -> Array[Dictionary]:
	return _checklist.phases()


## The index of the phase now running in checklist().
func checklist_phase() -> int:
	return _checklist.phase()


## The next step to do, as a step of checklist() plus {phase, step} indices,
## or {} when none is left.
func next_step() -> Dictionary:
	return _checklist.next_step()


## The survey records aboard in the order the link sends them, the
## transmission() first: the crew's order, changed only by move_in_queue()
## and sort_upload_queue(); a new record joins at its foot. A copy.
func upload_queue() -> Array[SurveyStretch]:
	return _link.queue()


## Metres the vessel has still to go before the Tail seals the tunnel behind
## in the dense rock the Head has entered (the light up it lost, the link
## dropping to sound); NAN while no seal is coming. O(1).
func metres_to_seal() -> float:
	return _tunnel.seal_in(_distance, VESSEL_LENGTH_M)


## Surface control's messages that have arrived this dive, oldest first.
func surface_messages() -> Array[String]:
	return _checklist.arrived()


## How many of surface control's messages are still coming down the link.
func messages_on_the_way() -> int:
	return _checklist.on_the_way()


## What has been paid so far for survey data that has reached the surface.
## Data still aboard earns nothing.
func paid() -> float:
	return _link.paid()


## Whether the link sends the survey aboard up; see set_uploading().
func uploading() -> bool:
	return _link.uploading()


## The sort the crew last asked of the queue (sort_upload_queue()), one of
## the UPLOAD_* sorts; UPLOAD_OLDEST_FIRST, the order recorded, until they
## ask. The queue may have changed since: moves, and records joining its foot.
func last_upload_sort() -> StringName:
	return _link.last_sort()


## The survey stretches whose data has reached the surface and been paid for,
## in the order they arrived. A copy.
func uploaded_survey() -> Array[SurveyStretch]:
	return _link.uploaded()


## Heat made in the last step by everything that draws power, per second.
func heat_produced() -> float:
	return _heat.produced()


## Heat sent into the Column in the last step, per second.
func heat_to_column() -> float:
	return _heat.to_column()


## Heat sent outward through the hull in the last step, per second.
func heat_outward() -> float:
	return _heat.outward()


## The hull's temperature in kelvin. Heat sent outward warms it until it is hot
## enough above the surrounding Medium to shed that heat.
func vessel_temperature() -> float:
	return _heat.vessel_temperature()


## The temperature in kelvin the hull settles toward if nothing changes: hot
## enough above the surrounding Medium to shed the heat now sent outward
## (with the Head dark, the heat soaking in less what the pumps carry away).
## Less heat into the Column settles it hotter. For Thermal's heat split.
func hull_settling_temperature() -> float:
	return _heat.settling_temperature()


## The share of the survey's value lost to the heat sent into the Column now,
## 0 (none sent: the record is pristine) to 1: what each metre of Column
## takes up cooks its record, so more heat in, or a slower Head spreading it
## over less Column, loses more. Quiet Ship's shutters are not counted here.
## For Thermal's heat split.
func column_record_lost() -> float:
	return 1.0 - _heat.unheated_share(_speed)


## Which way the hull's temperature is going, and how fast: kelvin per second
## over the last step, above 0 while it warms, below 0 while it cools, 0 once
## it has settled at the heat it sheds. 0 too once the dive has stopped (dead
## or surfaced), when no step runs to change it. For the Thermal gauge's trend
## mark.
func hull_warming_rate() -> float:
	return 0.0 if dead() or surfaced() else _hull_warming


## Temperature in kelvin of the Medium around the vessel now: the Medium's own
## temperature plus the planet's warming with depth, so it rises even within
## one Medium and the hull has less room to shed heat the deeper it goes.
func surroundings_temperature() -> float:
	return Heat.surroundings(_medium_here(), depth())


## Damage heat has done to the vessel so far, 0 (none) to 1. It only grows
## while the hull is hotter than it can bear.
func vessel_wear() -> float:
	return _heat.vessel_wear()


## What is left of the hull, 1 (whole) to 0 (failed): heat wear taken away.
## At 0 the hull fails and the crew dies.
func hull_integrity() -> float:
	return 1.0 - _heat.vessel_wear()


## How fast the hull is losing integrity now, per second: 0 while it bears its
## heat; above its rated temperature, faster the further over and the deeper
## down, where the rock's pressure stresses it harder.
func hull_creep_rate() -> float:
	return _heat.creep_rate()


## True while heat is wearing the hull now (hull_creep_rate() above 0) and
## time runs: stranded too, as heat soaks in with the Head dark; false once
## the crew is dead or surfaced, when advance() no longer steps. The view's
## sparks and shake play exactly while this holds.
func hull_taking_damage() -> bool:
	return (_heat.taking_damage() or _glide_slapping) and not (dead() or surfaced())


## The stress the rock's pressure puts on the hull now, 1 at the surface and
## greater deeper down. It multiplies how fast an overheated hull creeps, and
## how hard the hull groans.
func hull_stress() -> float:
	return _heat.stress()


## True while heat threatens the vessel: the hull is close to the temperature
## at which heat damages it, or the heat now sent outward will take it past
## that if nothing changes. Comes on before any damage is done.
func heat_warning() -> bool:
	return _heat.warning()


## Hull temperature in kelvin at which heat_warning() comes on regardless of
## where the hull is heading. For gauges.
func hull_warning_temperature() -> float:
	return _heat.warning_temperature()


## Hull temperature in kelvin above which heat wears the vessel. For gauges.
func hull_damage_temperature() -> float:
	return _heat.damage_temperature()


## The stranding clock: seconds until heat soaking in from the melt and rock
## round the vessel fails the hull with the Head dark. Shorter deeper, where
## the rock is hotter and presses harder, and the more worn the hull. While
## stranded it runs live, with Thermal's pumps cooling at the heat split for
## as long as the emergency store lasts (the link, and a running
## self-destruct dumping it into the hull, drawing on it too, as
## _step_stranded() draws them); under way, what it would be if the plasma
## were lost now, the pumps stopped. INF if the hull would bear the heat for
## ever.
func stranding_clock() -> float:
	if dead():
		return 0.0
	if not stranded() or (_heat_split <= 0.0 and _dump_draw() <= 0.0):
		return _heat.time_to_fail(surroundings_temperature(), depth(), 0.0, 0.0)
	var lasts := _stranding.store() / (_dump_draw() + _cooling_draw() + _link_draw())
	return _heat.time_to_fail(surroundings_temperature(), depth(), _heat_split, lasts,
			_dump_draw())


# --- Steering -------------------------------------------------------------

## Turns the Head toward the Course (or the Drive's override) for dt seconds at
## this speed, and moves it along the arc: one step of the turning rule
## (ProjectedPath.turned()), from where the Head is now.
func _steer(speed: float, dt: float) -> void:
	var turned := ProjectedPath.turned(_turning(), _drive.wanted_direction(),
			_effective_steering_effort(), speed, dt)
	_position = turned.position
	_direction = turned.direction
	_bearing = turned.bearing
	_steering = turned.steering


## The hardest the Head steers now: the Drive's effort, or the gentle share of
## it the Drive's autopilot keeps to.
func _effective_steering_effort() -> float:
	return _drive.effective_effort(autopilot(STATION_DRIVE))


## The Head as it is now, for the turning rule to step from.
func _turning() -> ProjectedPath.Turning:
	return ProjectedPath.Turning.new(_position, _direction, _bearing, _steering)


## Adds the Head's place to the remembered path, merging short or straight
## pieces so a long dive stays small. The place is kept whole, not only its
## depth: a wavy Boundary lies at a depth that depends on where it is crossed.
func _remember_path() -> void:
	var last := _path_distances.size() - 1
	var piece := _distance - _path_distances[last]
	if piece <= 0.0:
		return
	var mergeable := false
	if last > 0:
		var previous := _path_distances[last] - _path_distances[last - 1]
		var previous_way := (_path_places[last] - _path_places[last - 1]) / previous
		var way := (_position - _path_places[last]) / piece
		mergeable = previous < _PATH_SAMPLE_M or previous_way.distance_to(way) < 1e-6
	if mergeable:
		_path_distances[last] = _distance
		_path_places[last] = _position
	else:
		_path_distances.append(_distance)
		_path_places.append(_position)


## The world place of the path at a distance along it. Behind the start of the
## dive the path is taken as straight down from the surface.
func _place_at_distance(along_path: float) -> Vector3:
	if along_path <= 0.0:
		return _path_places[0] + Vector3.UP * -along_path
	var last := _path_distances.size() - 1
	if along_path >= _path_distances[last]:
		return _path_places[last]
	var i := _path_distances.bsearch(along_path, false)
	var d0 := _path_distances[i - 1]
	var d1 := _path_distances[i]
	return _path_places[i - 1].lerp(_path_places[i], (along_path - d0) / (d1 - d0))


# --- Power ----------------------------------------------------------------

## Shares the Reactor's output among the Stations for this step, by the
## shortfall rule (PowerBudget); in a Glide the jet takes nearly all of it.
func _share_power() -> void:
	var powered_to := _shed.powered_to()
	if _glide.active():
		_budget.share_in_glide(_plasma.stability() * _glide.output(PowerBudget.full_output()), powered_to)
	else:
		_budget.share(_plasma.stability(), _head_activity, _power, _steering, _heat_split, powered_to)


# --- Column features ------------------------------------------------------

## Records the observed feature for as much of this step as it spends between
## the Head and the Tail. The slower the vessel, the longer it stays.
func _record_observed_feature(dt: float, travelled: float) -> void:
	var feature := _survey.observe(dt, travelled, _distance, _recording_quality(), VESSEL_LENGTH_M,
			_up_along_bore(), _in_column)
	if feature != null:
		_end_assay(feature)
	_end_assays_at_tail(_distance + travelled)


## Every assay read in part whose feature is now out through the Tail, the
## Head at `distance`, ends with what was read (#193).
func _end_assays_at_tail(distance: float) -> void:
	for ended in _survey.assays_out_through_tail(distance, VESSEL_LENGTH_M):
		_end_assay(ended)


## A feature's assay ends, read in full or as far as it was: its record joins
## the data aboard, to pay once it is up the link. Raises &"assay_ended".
func _end_assay(feature: ColumnFeature) -> void:
	var record := SurveyStretch.feature_record(feature, _medium_at_distance(feature.at).name)
	_link.keep(record)
	_survey.count_record(record, feature)
	_events.append({type = &"assay_ended", id = feature.id, kind = feature.kind,
			sureness = record.quality, complete = feature.is_recorded(), worth = record.value()})


## Adds the features the Head cut past in this step, placed along the path
## where it met them.
func _find_features(depth_before: float, depth_after: float, travelled: float) -> void:
	for entry in _layout.features_between(depth_before, depth_after):
		var template: ColumnFeature = entry[1]
		if not _survey.has_found(template):
			var share := inverse_lerp(depth_before, depth_after, entry[0])
			_survey.find(template, _distance + travelled * share)


## Adds a feature for each target whose body the Head cut into in this step,
## from `place_before` to where it is now: of the target's own kind, as long
## as a straight cut through it from there, placed along the path where the
## Head met it. A target only passed by is never found. A step begun inside a
## body not yet found (a Glide ended in it, #159) finds it where the step
## ends, as long as the rest of it from there: the Crawl out through it fills
## the Column, and the part glided through is never seen. (Where the step
## began is the Glide's end, which has no Column: column_absent().)
func _find_targets(place_before: Vector3) -> void:
	var travelled := place_before.distance_to(_position)
	if travelled <= 0.0:
		return
	var way := (_position - place_before) / travelled
	for body in _layout.targets():
		if _survey.has_found_target(body.label):
			continue
		var into := travelled if body.holds(place_before) else -1.0
		if into < 0.0:
			for crossing in body.crossings(place_before, _position):
				if crossing[1]:
					into = crossing[0]
					break
		if into < 0.0:
			continue
		var met: Vector3 = place_before + way * into
		_survey.find_target(body.label, ColumnFeature.new(body.kind, body.chord(met, way), body.worth),
				_distance + into)


func _in_column(feature: ColumnFeature) -> bool:
	var behind := _distance - feature.at
	return behind >= 0.0 and behind <= VESSEL_LENGTH_M and not column_absent(behind)


# --- Boundaries -----------------------------------------------------------

## Raises boundary_crossed when this step took the Head from `place_before`
## into another Medium, and boundary_approaching once for each Boundary the
## Head's line meets within reach ahead, reach counted in depth along that
## line (where it meets the surface, not the Boundary's mean depth).
func _watch_boundaries(place_before: Vector3) -> void:
	var before := _layout.medium_at_point(place_before)
	var after := _medium_here()
	if after != before:
		_announced_boundary = NAN
		_announced_index = -1
		if _glide.active():
			_glide.crossed(_look.guess())  # The rock it is in now, as the scan had it.
		_look.felt_crossing(_distance)
		_events.append({type = &"boundary_crossed", from = before.name, to = after.name,
				depth = depth(), distance = _distance})
		_on_boundary_crossed(before, after)
		if _glide.active():
			# Look on past it now, not once the step is over, so a second
			# Boundary met within the same step hands on the guess of the
			# rock beyond that one (#159).
			_look_ahead()
	var down := -_direction.y
	if _glide.active() or is_equal_approx(depth(), -place_before.y) or absf(down) < 1e-6:
		return  # In a Glide no Shift is due, so nothing is announced.
	var met := _layout.meets(_position, _position + _direction * _BOUNDARY_APPROACH_M / absf(down))
	met = met.filter(func(m: Array) -> bool: return m[0] > 0.0)
	if met.is_empty():
		return
	var ahead: float = depth() + down * met[0][0]
	if met[0][1] == _announced_index:
		_announced_boundary = ahead  # The same Boundary, met a little elsewhere.
		return
	_announced_index = met[0][1]
	_announced_boundary = ahead
	var beyond: Medium = met[0][3]
	_events.append({type = &"boundary_approaching", from = after.name, to = beyond.name,
			depth = ahead, depth_to_go = absf(ahead - depth())})


## Looks ahead along the Head's direction, after the Head has moved or a
## pulse has returned (LookAhead.look()). Where the Boundary ahead is, when it
## comes and how sure that is are the look-ahead's, from the patches alone;
## the layout gives it only the Wobble the echoes carry (_wobble_beyond()). A
## guess held through a crossing stays as it was until ACTIVE's Residual is
## inside the Band in the Medium entered, so STANDBY still reads against the
## rock it was prepared for when it is swapped in.
func _look_ahead() -> void:
	var inferred := _scan.inferred()
	var boundary := _boundary_ahead()
	_listen(boundary)
	_find_crossing()  # Held or not: the spot shot is aimed at it.
	if _look.holding():
		if out_of_band() or _glide.idle():
			return  # At a Glide's idle the guess of the rock round it holds.
		_look.settle()
	# The guess's errors are fixed by which Boundary it is (its mean depth),
	# never by where the line meets it, so a guess never jitters as it moves.
	var seed: int = hash(NAN) if boundary.is_empty() else _layout.boundary_seed(boundary[1])
	_look.look(inferred, _position, _direction, _distance, _wobble_beyond(boundary), seed, _found.crossing,
			_listening.heard())


## Looks for where the projected path crosses the Inferred Boundary ahead
## (LookAhead.shot_at() into _found), afresh only when the scan, the Drive's
## setting, the stretch of path just crossed or a stretch of ground covered
## could have moved it; stopped, the way the Head points too. A walk of the
## whole projected path over the patches, dearer the longer the path (about
## 11 ms on the slowest turn's 589 points): only ever in a step, never in a
## query, so no screen's frame pays for it.
func _find_crossing() -> void:
	var looking_for := [_scan.revision(), floori(_distance / _CROSSING_EVERY_M), _speed > 0.0,
			_drive.wanted_direction(), _effective_steering_effort(),
			ceili(_look.spent_ahead(_distance) / _CROSSING_EVERY_M),
			_direction if _speed <= 0.0 else Vector3.ZERO]
	if looking_for == _crossing_for:
		return
	_crossing_for = looking_for
	_found = LookAhead.shot_at(_scan.inferred(), _path_ahead(), _direction, _look.spent_ahead(_distance))


## Listening hears the next Boundary the Head's line meets (`boundary`, as
## _boundary_ahead() gives it) by the Head's own cutting (Listening.hear()):
## the layout tells it the truth, which it degrades.
func _listen(boundary: Array) -> void:
	if boundary.is_empty() or stranded():
		_listening.hear(0.0, 0.0, _position, _direction, INF, Vector3.UP, 0.0, 0)
		return
	var index: int = boundary[1]
	var at: Vector3 = _position + _direction * float(boundary[0])
	_listening.hear(_cutting, _medium_here().sound_carrying, _position, _direction, boundary[0],
			_surface_normal(index, at), MediumLayout.contrast_between(boundary[2], boundary[3]),
			_layout.boundary_seed(index))


## The normal of Boundary `index`'s surface under `place`, unit length, up.
func _surface_normal(index: int, place: Vector3) -> Vector3:
	var depth := _layout.boundary_depth_at(index, place.x, place.z)
	var east := _layout.boundary_depth_at(index, place.x + _NORMAL_STEP_M, place.z) - depth
	var south := _layout.boundary_depth_at(index, place.x, place.z + _NORMAL_STEP_M) - depth
	# Depth is down, so the surface's height falls as depth rises.
	return Vector3(east, _NORMAL_STEP_M, south).normalized()


## The projected path, or, with the vessel not moving, the line the Head
## points along: where it will go when it moves.
func _path_ahead() -> PackedVector3Array:
	var path := projected_path()
	return path if path.size() > 1 else PackedVector3Array([_position, _position + _direction])


## A pulse just sent at a Glide's idle, where the guess of the rock round the
## vessel is held: its echoes are of that rock, so they firm the guess
## (LookAhead.firm()), the more the clearer they are heard over the vessel's
## own noise, as any pulse's echoes are. The Wobble they carry is the rock's
## (_wobble()), as _wobble_beyond()'s is: the guess degrades it by its doubt.
func _firm_held_guess() -> void:
	if not _look.holding() or not _glide.idle():
		return
	var clarity := Echoes.clarity(navigation_supplied(), _heard_noise())
	_look.firm(_wobble(), clarity, _IDLE_GUESS_SEED + _glide.stretches().size())


## The next Boundary the Head's line meets, as MediumLayout.next_meet() gives
## it ([metres, index, Medium before, Medium after]), or [] for none. For what
## the echoes carry (_wobble_beyond()) only: nothing the crew reads of where
## or when a Boundary comes is taken from it.
func _boundary_ahead() -> Array:
	return _layout.next_meet(_position, _direction)


## The Wobble the echoes carry, which the scan's guess degrades by its doubt:
## that of the Medium beyond the Boundary the Head's line meets next
## (_boundary_ahead()), or, with no Boundary ahead, of the Medium the Head is
## in and stays in.
func _wobble_beyond(boundary: Array) -> Vector2:
	if boundary.is_empty():
		return _wobble()
	return Plasma.wobble_in(boundary[3])


## A Boundary crossed. The Wobble has changed (the plasma is handed the new
## one each step); what follows here is the tunnel behind.
func _on_boundary_crossed(from: Medium, to: Medium) -> void:
	_tunnel.crossed(from.porosity, to.porosity, _distance)


# --- Autopilots and calls -------------------------------------------------

## The steadying rules of Stations whose autopilot is engaged (the Reactor's
## tuning of ACTIVE is in Plasma.tend(), the Drive's gentle steering in _steer()). Steady
## conditions leave every setting as it was. The Drive backs its power off to
## what the wall can grip once the grip waves slip: the slipped share only
## made heat and noise.
func _steady_autopilots(dt: float) -> void:
	if _self_destructing:
		return  # Self-destruct holds every setting.
	if autopilot(STATION_DRIVE) and _slip > 0.0:
		_power *= 1.0 - _slip
	if autopilot(STATION_THERMAL) and heat_warning():
		_heat_split = minf(1.0, _heat_split + _AUTOPILOT_SPLIT_RATE * dt)


## Works out which Stations call, why and how urgently, from the state after
## this step, each offered as far along its range as things have gone
## (StationCalls.offer()), then settled: begun or changed, a call is announced
## and sounds, and a warning that sounds anew returns the time rate to normal.
func _update_calls() -> void:
	var calls := {}
	_reactor_call(calls)
	if heat_warning():
		var over := (vessel_temperature() - hull_warning_temperature()) \
				/ (hull_damage_temperature() - hull_warning_temperature())
		StationCalls.offer(calls, STATION_THERMAL, &"heat_warning", over)
	if _glide.contact_share() > 0.0 or _glide_slapping:
		# Held by the Drive's autopilot, whose loose rule lets the Glide past the
		# slack as it holds, off the line only reports (#161); by hand it warns.
		StationCalls.offer(calls, STATION_DRIVE, &"off_glide_line", _glide.contact_share(),
				autopilot(STATION_DRIVE))
	if _glide.active():
		var seconds_left := minf(_glide.left(_position) / maxf(_speed, 1e-6),
				_heat.head_seconds_left(_budget.drive_draw(), _head_cooling()))
		if _glide.dropping_out() or seconds_left <= Glide.ending_call_seconds():
			StationCalls.offer(calls, STATION_DRIVE, &"glide_ending",
					1.0 - seconds_left / Glide.ending_call_seconds())
	# A planned low power is the crew's choice: a Station short under it only
	# reports, until the Reactor gives less than the Habitat needs.
	for starved in [[STATION_THERMAL, thermal_supplied()], [STATION_NAVIGATION, navigation_supplied()]]:
		if starved[1] < 1.0:
			StationCalls.offer(calls, starved[0], &"starved", 1.0 - starved[1], planned_low_power())
	var tail_to_go := _tunnel.seal_call(_distance, VESSEL_LENGTH_M)
	if not is_nan(tail_to_go):
		StationCalls.offer(calls, STATION_COMMS, &"tunnel_about_to_seal", tail_to_go)
	if _survey.observed() < 0:
		for feature in _survey.features():
			if not feature.is_recorded() and _in_column(feature):
				var to_tail := (_distance - feature.at) / VESSEL_LENGTH_M
				StationCalls.offer(calls, STATION_BORE, &"feature_in_column", to_tail)
	_calls.settle(calls, _events, _self_destructing)


func _reactor_call(calls: Dictionary) -> void:
	if _glide.idle() and not stranded():
		StationCalls.offer(calls, STATION_REACTOR, &"head_at_idle", 0.0)
	elif stranded():
		StationCalls.offer(calls, STATION_REACTOR, &"stranded", 0.0)
	elif plasma_lost():
		StationCalls.offer(calls, STATION_REACTOR, &"plasma_lost", 0.0)
	elif out_of_band():
		StationCalls.offer(calls, STATION_REACTOR, &"out_of_band", _plasma.out_share(_wobble()))
	elif not is_nan(_announced_boundary) and not StationCalls.boundary_call_waits(
			residual(CHANNEL_STANDBY), band(), boundary_countdown()):
		# Untuned, the call comes as soon as the Boundary is announced; both the
		# Residual predicted and the countdown are the scan's, so a misleading
		# scan can hold the call back as it misleads the countdown.
		var to_go := absf(_announced_boundary - depth()) / _BOUNDARY_APPROACH_M
		StationCalls.offer(calls, STATION_REACTOR, &"boundary_approaching", 1.0 - to_go)


# --- Self-destruct --------------------------------------------------------

## Self-destruct under way: the vessel mismanaging itself on purpose, the
## Reactor at full power with all heat outward (the design record's intent).
## The Reactor has no power setting of its own: it runs at full output while
## the Head runs (Quiet Ship off) and the plasma holds, and the Drive at full
## beside the other Stations' base loads draws nearly all of it, all of which
## becomes heat. Thermal sends all that heat outward through the hull. Should the
## plasma be lost meanwhile and the Lithocraft strand, self-destruct runs on
## as the stranded dump (_step_stranded()).
func _mismanage() -> void:
	_power = 1.0
	_quiet_ship = false
	_heat_split = 0.0
	# Out of any Glide and its idle: the Head runs hot against the rock.
	_glide.drop_out()
	_glide.spin_up()


# --- Stranding -----------------------------------------------------------

## A relight, asked for while stranded: refused if the store cannot pay its
## pulse; otherwise the pulse is spent and the plasma lights or not by its
## chance, against `roll` (0 to 1; the relights' own luck when negative).
## Lit, the stranding is over. Raises &"relight_result".
func _try_relight(roll := -1.0) -> void:
	var cost := relight_cost()
	var chance := relight_chance()
	var outcome := &"refused"
	if _stranding.pay(cost):
		outcome = &"failed"
		if _plasma.relight(_wobble(), roll if roll >= 0.0 else _relight_random.randf()):
			outcome = &"lit"
			_stranding.relit()
	_events.append({type = &"relight_result", outcome = outcome, chance = chance,
			spent = 0.0 if outcome == &"refused" else cost, store = emergency_store()})


## Carries out what losing the plasma or the hull comes to, as the Stranding
## decides: death when the hull fails (_die()), stranded while sealed in
## (_strand()), or brought home through the open tunnel (_bring_home()).
func _check_stranded() -> void:
	var outcome := _stranding.check(plasma_lost(), _tunnel.sealed(), _heat.failed())
	if outcome == Stranding.DIED:
		_die()
	elif outcome == Stranding.STRANDED:
		_strand()
	elif outcome == Stranding.BROUGHT_HOME:
		_bring_home()


## Losing the plasma while sealed in strands the Lithocraft, on the emergency
## store, and calls the rescue. The survey data not yet up the link stays
## aboard: the link can still send it, on the store, as insurance against the
## hull failing before the rescue arrives.
func _strand() -> void:
	_glide.halt()
	_speed = 0.0
	_slip = 0.0
	# Thermal's pumps stop with the Head; the crew restarts them on the store.
	# A self-destruct running on as the dump would restore them on a cancel,
	# so the pumps it keeps for the crew stop too.
	_heat_split = 0.0
	if _self_destructing:
		_crew_settings.heat_split = 0.0
	_stranding.call_rescue(Stranding.rescue_time(_tunnel.open_metres(), _tunnel.sealed_metres()))
	_events.append({type = &"stranded", depth = depth(), distance = _distance,
			aboard = unsold_value(), aboard_stretches = _link.stretches_aboard(), paid = paid(),
			rescue_time = rescue_time(), clock = stranding_clock()})


## A step while stranded: nothing moves and the Head is dark. Heat soaks into
## the hull from the melt and rock round it, and Thermal's pumps carry it into
## the Column at the heat split, on the emergency store. The link sends the
## survey aboard on the store too, as far as it pays for both. The hull worn
## through, the crew dies.
func _step_stranded(dt: float) -> void:
	if _relight_asked:
		_relight_asked = false
		_try_relight()
		if not stranded():
			_update_calls()
			return
	var dumped := 0.0
	if _self_destructing:
		_heat_split = 0.0  # The pumps stop: every bit of the store's heat stays in.
		dumped = _stranding.draw(_dump_draw() * dt) / dt
	var cooling := 0.0
	var cooling_draw := _cooling_draw() * dt
	if cooling_draw > 0.0:
		cooling = _heat_split * _stranding.draw(cooling_draw) / cooling_draw
	var hull_before := _heat.vessel_temperature()
	_heat.soak(surroundings_temperature(), cooling, depth(), dt, dumped)
	_hull_warming = (_heat.vessel_temperature() - hull_before) / dt
	var link_draw := _link_draw() * dt
	if link_draw > 0.0:
		_link.send(link_rate() * dt * _stranding.draw(link_draw) / link_draw)
	_check_stranded()
	if dead():
		return
	if _stranding.wait_for_rescue(dt):
		_rescue()
		return
	_update_calls()


## What self-destruct dumps from the emergency store into the hull per second
## while stranded, else 0. Drawn first. The one reckoning of it:
## _step_stranded() draws it and stranding_clock() counts on it.
func _dump_draw() -> float:
	return _SELF_DESTRUCT_DUMP if _self_destructing and stranded() else 0.0


## What Thermal's pumps draw from the emergency store per second at the heat
## split while stranded. The one reckoning of it: _step_stranded() draws it
## and stranding_clock() counts on it.
func _cooling_draw() -> float:
	return PowerBudget.cooling_draw(_heat_split)


## What the link draws from the emergency store per second while stranded:
## its draw while it has survey aboard to send, else 0. The one reckoning of
## it: _step_stranded() draws it and stranding_clock() counts on it.
func _link_draw() -> float:
	return _link.draw(link_rate())


## The hull has failed and the crew is dead. The survey data not yet up the
## link is lost with them; what reached the surface stays paid. The rebuy is
## shown but not charged: there is no balance yet to take it from. A running
## Sweep ends (&"sweep_ended"). Raises &"hull_failed".
func _die() -> void:
	var lost_stretches := _link.stretches_aboard()
	var lost := _lose_unsold()
	var cause := &"self_destruct" if _self_destructing else &"heat"
	_death_cause = cause
	_outcome = _ended(&"dead", cause, _stranding.stranded_for(), depth())
	_self_destructing = false
	_glide.halt()
	if _sweep.running():
		_end_sweep(false)  # Nobody left to hear it.
	_speed = 0.0
	_slip = 0.0
	_calls.silence()
	_events.append({type = &"hull_failed", cause = cause, depth = depth(), distance = _distance,
			lost = lost, lost_stretches = lost_stretches, rebuy = _stranding.rebuy(),
			rebuy_charged = 0.0, amount = paid_this_dive(), total_paid = paid()})


## Discards the survey data still aboard, which never reached the surface, and
## returns its value.
func _lose_unsold() -> float:
	var lost_value := unsold_value()
	_survey.forget(_link.aboard(), lost_value)
	_link.lose_aboard()
	return lost_value


## The plasma is lost but the tunnel behind is open all the way up: the
## Lithocraft is brought home up it to the surface with the crew and everything
## aboard, as after surfacing (_come_home()). Raises &"brought_home", then
## &"paid".
func _bring_home() -> void:
	var from_depth := depth()
	_position = Vector3.ZERO
	_come_home({type = &"brought_home", depth = from_depth, distance = _distance})


## The rescue has reached the stranded Lithocraft and brought it, the crew
## and everything aboard back up to the surface, as after surfacing
## (_come_home()), the rescue billed in proportion to how long it took. Raises
## &"rescued", then &"paid".
func _rescue() -> void:
	var from_depth := depth()
	var took := _stranding.rescue_took()
	_stranding.rescued()
	_position = Vector3.ZERO
	_come_home({type = &"rescued", depth = from_depth, distance = _distance,
			rescue_time = took}, took)


# --- Surfacing and the sale -----------------------------------------------

## The Head has come back up to the surface under its own power
## (_come_home()). Raises &"surfaced", then &"paid".
func _surface() -> void:
	_position.y = 0.0  # The Head rests at the surface.
	_come_home({type = &"surfaced", distance = _distance})


## The Lithocraft is at the surface, however it got there: it rests there, the
## `arrival` event is raised, the survey still aboard (the last part-stretch
## included) is sold, the dive's repairs (and a rescue that took
## `rescue_seconds`) are paid for out of it, and &"paid" is raised with what
## this dive was paid and why. The dive is over; new_dive() starts another.
func _come_home(arrival: Dictionary, rescue_seconds := 0.0) -> void:
	_outcome = _ended(arrival.type, &"" if arrival.type == &"surfaced" else _plasma.lost_by(),
			rescue_seconds, arrival.get("depth", 0.0))
	_rest_at_surface()
	_events.append(arrival)
	var carried := _sell_aboard()
	_events.append(_link.payment(arrival, carried, _pay_for_repairs(rescue_seconds)))


## The dive is over with the Lithocraft at the surface: it stops, a running
## Sweep ends (&"sweep_ended"), no Station calls, and time runs at normal rate
## until new_dive().
func _rest_at_surface() -> void:
	_glide.halt()
	if _sweep.running():
		_end_sweep(false)  # The dive is over: nothing is prospected at the surface.
	_speed = 0.0
	_slip = 0.0
	_surfaced = true
	_self_destructing = false  # Home alive: nothing left to destroy.
	_calls.silence()


## Sells the survey still aboard, the last part-stretch included, and returns
## what it was paid.
func _sell_aboard() -> float:
	_keep(_survey.close_part(_distance))
	for feature in _survey.end_open_assays():
		_end_assay(feature)  # Home with the Column still in the Bore: sold as read.
	return _link.sell_aboard()


## How far the scan shows the way for a Glide, as last worked out along one
## way (_scan_shows_along()):
## from where, along which way, against which fit of the scan, and how far
## (BoundaryFit.furthest(); below 0 never worked out).
class ReachWorked:
	var from := Vector3.ZERO
	var along := Vector3.ZERO
	var patches: Array[BoundaryPatch] = []
	var metres := -1.0


## Takes what repairing the dive's wear costs out of what this dive earned, a
## rescue that took `rescue_seconds` included, and returns the Repairs. It
## never takes more than the dive earned: the rest is covered, so the dive
## pays at least 0.
func _pay_for_repairs(rescue_seconds := 0.0) -> SurveyLink.Repairs:
	return _link.pay_for(SurveyLink.Repairs.new(_stranding.hull_repair(vessel_wear()),
			_stranding.head_repair(head_wear()), _stranding.rescue_cost(rescue_seconds)))


# --- The tunnel behind ----------------------------------------------------

## The Tail leaves the tunnel behind it (Tunnel.leave()): lined or rough in
## porous rock, as the Head crawled or glided there, filled in dense rock.
func _update_tunnel() -> void:
	var tail := _distance - VESSEL_LENGTH_M
	if tail > _tunnel.tail_at():
		var was_sealed := _tunnel.sealed()
		_tunnel.leave(tail, _medium_at_distance(tail).porosity, _glide.glided_within, _events)
		if _tunnel.sealed() and not was_sealed:
			_link.lose_transmission()  # The light up the tunnel is gone.


## Seals the whole tunnel behind (Tunnel.seal_all()), losing the transmission
## the light up it was carrying.
func _seal_all() -> void:
	if not _tunnel.sealed():
		_link.lose_transmission()
	_tunnel.seal_all(_events)


# --- Survey ---------------------------------------------------------------

## Records the Column passing through the Bore between two distances along the
## path; each stretch it completes joins the data aboard.
func _record_survey(from: float, to: float) -> void:
	for stretch in _survey.record(from, to, _recording_quality(), shuttered(), _medium_at_distance):
		_link.keep(stretch)


## A stretch the survey closed joins the data aboard; null is none.
func _keep(stretch: SurveyStretch) -> void:
	if stretch != null:
		_link.keep(stretch)


## How well the Bore Station records the Column right now, 0 to 1. Pristine
## until something spoils the Column: heat sent into it (ticket #7) and Quiet
## Ship shuttering the Bore instruments (ticket #13) lower it here.
func _recording_quality() -> float:
	return Survey.recording_quality(shuttered(), _heat.unheated_share(_speed))


## The Medium of the Column at a distance along the path: the Medium at the
## place the path had there.
func _medium_at_distance(along_path: float) -> Medium:
	return _layout.medium_at_point(_place_at_distance(along_path))


# --- Scan -----------------------------------------------------------------

## Hands the Sweep's points heard since its last batch into the cloud, and
## looks ahead again if it changed.
func _hand_in_sweep() -> void:
	if _scan.hand_in_sweep():
		_look_ahead()


## Sends one pulse of the Beam, its cone of rays round its axis (the heading
## swung by the crew's aim, beam_axis(); Beam.rays()), at its width, none of
## them behind the vessel. Each echo comes from a
## Boundary, where the Medium changes and part of the sound is reflected. An
## echo is weaker the further it travelled and the worse the Media carried
## it, and is heard as Scan.hear() says.
func _send_pulse() -> void:
	var drowned := _glide.active()
	if drowned:
		_scan.pulse_drowned()  # The jet drowns every echo: nothing returns.
	else:
		var rays := _beam.rays(beam_axis(), _scan.random(), _direction)
		_scan.take_pulse(head_position(), rays, _layout.echoes_along.bind(_beam.gain(), _beam.reach()),
				navigation_supplied(), _heard_noise(), _dive_time)
	_transducer.fired()  # Heard at the heat it went out at.
	_beam.sent()
	_events.append({type = &"pulse_sent", quiet_ship = _quiet_ship, width = _beam.width(),
			by_itself = _scan.pulse_by_itself(), drowned = drowned})


## Sends the Reactor's spot shot (spot_shot()): aimed from the Head at where
## the projected path crosses the Inferred Boundary ahead, at the narrowest
## width whose cone takes in where on the path the crossing may truly lie
## (LookAhead.doubt_metres() either way of it), or dead ahead at the narrowest
## when the path crosses none the scan shows. Its echoes are heard as any
## pulse's, through the same transducer, which it heats; Navigation's Beam is
## left as it was. Drowned in a Glide, as any pulse is.
func _send_spot_shot() -> void:
	var shot := _shot()
	var width := shot.width
	var drowned := _glide.active()
	if drowned:
		_scan.pulse_drowned()
	else:
		var gain := Echoes.gain_of(Beam.half_angle_of(width))
		_scan.take_pulse(head_position(), Beam.rays_of(width, shot.axis, _scan.random(), _direction),
				_layout.echoes_along.bind(gain, Echoes.reach(gain)), navigation_supplied(), _heard_noise(),
				_dive_time)
	_transducer.fired()
	_events.append({type = &"spot_shot_sent", width = width, aimed = shot.aimed(), drowned = drowned})


## Where the spot shot would go now: the crossing as the last step found it
## (_find_crossing()), aimed from where the Head is (LookAhead.aimed_from()).
## Constant time, never a walk of the path: a crew's command between steps
## reaches it at the next step.
func _shot() -> LookAhead.Shot:
	var looking_for := [_found, _position, _direction]
	if _shot_now == null or looking_for != _shot_for:
		_shot_for = looking_for
		_shot_now = LookAhead.aimed_from(_found, _position, _direction)
	return _shot_now


## The running Sweep's time goes on by a step: the rays now due are cast from
## where the Head is now (each a pulse through the transducer, heating it;
## none while it is locked, #197), along the spiral turned about the way it points now,
## and each echo is placed as if from where the Sweep began about its first
## axis (Sweep.where_placed()). Each batch's points are handed into the cloud
## together; a finished Sweep ends.
func _listen_to_sweep(dt: float) -> void:
	if not _sweep.running():
		return
	var reach := minf(_sweep.running_range(), Echoes.reach(Sweep.gain()))
	for index in _sweep.due(dt):
		# A ray is a pulse (#197): a locked transducer sends none, and each
		# one sent heats it.
		if _transducer.locked():
			continue
		_transducer.heated(Sweep.heat_per_ray(_sweep.running_range()))
		var direction := _sweep.direction(index, heading())
		var before: ScanPoint = null
		for echo in _layout.echoes_along(_position, direction, Sweep.gain(), reach):
			var heard := _scan.hear_sweep(echo, _sweep.where_placed(index, echo[0]), navigation_supplied(),
					_heard_noise(), _dive_time, before)
			if heard != null:
				before = heard
	if _sweep.hand_in_due():
		_hand_in_sweep()
	if _sweep.finished():
		_end_sweep(true)


## Ends the running Sweep, what it has heard handed in. Raises &"sweep_ended".
func _end_sweep(finished: bool) -> void:
	_hand_in_sweep()
	_sweep.stop()
	_events.append({type = &"sweep_ended", finished = finished})

