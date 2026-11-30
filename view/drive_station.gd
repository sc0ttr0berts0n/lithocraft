## The Drive Station's view logic (StationView): its pair of panels (#195,
## variant B, after Elite), its status lines, its keys and clicks, and the
## Cockpit's (#180), the Drive's seat, a place inside the Drive, which shows
## the primary flight display (FlightDisplay).
class_name DriveStation
extends StationView

## How much one press moves the Drive's power and steering effort.
const POWER_STEP := 0.1
const EFFORT_STEP := 0.1
## How long, in dive seconds, the glance says what EXEC or the autopilot
## letting go did to the pending set.
const SAID_S := 3.0

## The Cockpit at the front window, which the Habitat places and the Arm
## holds; the flight display is shown there.
var cockpit: Cockpit
## The Arm, which carries the crew into the Cockpit and out.
var arm: Arm
## The Drive's settings: they hold when the crew walks away. The Course
## (Navigation's) and any override are read from the simulation.
var power_setting := 0.0
var effort_setting := 1.0
## The speed and the depth over the last minutes, for the SPEED and DEPTH
## close-ups' plots (#223): view state, sampled each step whether or not the
## crew is at the Drive.
var speed_history := ReadingHistory.new()
var depth_history := ReadingHistory.new()

## The left panel (the glance) and the right (the selected strip's
## close-up).
var _glance: DriveGlance
var _detail: DriveDetail
## What the pending set was at the last step, to say what became of it: the
## autopilot, whether anything pended, and the live Course and Glide plot.
var _was := {}
## When EXEC last made the pending set live, and when the autopilot letting
## go last dropped it, in dive seconds.
var _executed_at := -INF
var _dropped_at := -INF


func paired() -> bool:
	return true


## The Drive's pair of panels (#195): on the left the Elite glance
## (DriveGlance), on the right the selected strip's close-up (DriveDetail).
## The primary flight display (FlightDisplay) is the Cockpit's. The Scenario
## set the Drive up (a drill may start under way): the copies of its
## settings follow the simulation's.
func build(room: Node3D) -> void:
	power_setting = sim.power()
	effort_setting = sim.steering_effort()
	_glance = DriveGlance.new()
	_glance.sim = sim
	_detail = DriveDetail.new()
	_detail.sim = sim
	_detail.glance = _glance
	_detail.speed_history = speed_history
	_detail.depth_history = depth_history
	_glance.detail = _detail
	station.screen().set_instrument(_glance)
	station.right_panel().set_instrument(_detail)
	var display := FlightDisplay.new()
	display.sim = sim
	room.add_child(display)
	room.add_child(cockpit)
	cockpit.show_display(display.get_texture())


## The glance, for tests and tools.
func glance() -> DriveGlance:
	return _glance


## The Drive's status lines, under the close-up on its right panel
## (DriveDetail.show_lines()): the Course as Navigation's screen writes it
## (course_line()), then whether the Drive follows it or how far nudges in
## the Cockpit have taken it off (CourseDeviation, the words Navigation's
## screen uses too), or how the dive ended; following it rolled off upright,
## the roll (roll_words()); then the Glide. Under the glance, one line: the
## autopilot's pending set (pending_line()). The Drive's autopilot may have
## moved its power, so the copy follows it. The speed and depth go into
## their histories.
func show(at: bool) -> void:
	speed_history.note(sim.dive_time(), sim.speed())
	depth_history.note(sim.dive_time(), sim.depth())
	# Its panels fold out while the crew is at it, as the Reactor's do.
	station.set_open(at)
	power_setting = sim.power()
	station.set_supplied(sim.drive_supplied())
	var line: Variant = ["Following the Course", StationTheme.ENGAGED]
	if sim.surfaced():
		line = "SURFACED  %s start menu" % KeyMap.label(&"new_dive")
	elif sim.dead():
		line = ["%s  %s start menu" % [death_headline(sim), KeyMap.label(&"new_dive")], StationTheme.WARNING]
	elif sim.overriding():
		line = ["off Course: %s  %s back to the Course" % [CourseDeviation.of(sim),
				KeyMap.label(&"end_override")], StationTheme.SELECTED]
	elif not sim.held_upright():
		line = ["Following the Course, %s  %s back upright" % [roll_words(sim.roll()),
				KeyMap.label(&"hold_upright")], StationTheme.SELECTED]
	if _detail:
		_detail.show_lines([course_line(sim), line, _glide_drive_line(sim)])
	_follow_pending()
	station.show_lines([])
	if _glance:
		_glance.show_caption(pending_line(sim, sim.dive_time() - _executed_at, sim.dive_time() - _dropped_at))


## The glance's line for the autopilot's pending set (#195): what waits for
## EXEC; for SAID_S after, that EXEC made it live or that the autopilot
## letting go dropped it; else whether Course changes wait for EXEC
## (the autopilot holds) or act at once (hand-flying).
static func pending_line(of: DiveSimulation, since_executed: float, since_dropped: float) -> Array:
	var engaged := of.autopilot(DiveSimulation.STATION_DRIVE)
	if engaged and of.has_pending():
		return ["PENDING · %s · %s EXEC makes it live" % [DriveDetail.pending_text(of), KeyMap.label(&"exec_drive")],
				StationTheme.CAUTION]
	if engaged and since_executed < SAID_S:
		return ["EXEC · LIVE", StationTheme.ENGAGED]
	if not engaged and since_dropped < SAID_S:
		return ["AUTOPILOT OFF · PENDING SET DROPPED · Course changes act at once", StationTheme.CAUTION]
	if engaged:
		return ["autopilot holds · Course and Glide plot wait for EXEC", StationTheme.LEGEND]
	return ["hand-flying · Course changes act at once · no EXEC", StationTheme.LEGEND]


## Notes what became of the pending set since the last step: made live by
## EXEC (the live Course or plot changed as it went), or dropped as the
## autopilot let go.
func _follow_pending() -> void:
	var now := {engaged = sim.autopilot(DiveSimulation.STATION_DRIVE), pending = sim.has_pending(),
			live = Vector3(sim.course_heading(), sim.course_pitch(), sim.glide_plotted())}
	if _was.get(&"pending", false) and not now.pending:
		if _was.engaged and not now.engaged:
			_dropped_at = sim.dive_time()
		elif now.engaged and not (_was.live as Vector3).is_equal_approx(now.live):
			_executed_at = sim.dive_time()
	_was = now


## The vessel's roll in words: "rolled 30 deg right", or "upright" within
## half a degree.
static func roll_words(roll_degrees: float) -> String:
	if absf(roll_degrees) < 0.5:
		return "upright"
	return "rolled %d deg %s" % [roundi(absf(roll_degrees)), "right" if roll_degrees > 0.0 else "left"]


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


## The Drive's throttle is the simulation's now (the Bore Station's Drive
## halt): the copy follows it.
func follow_power() -> void:
	power_setting = sim.power()


## How hard to steer toward the Course.
func _set_effort(effort: float) -> void:
	effort_setting = clampf(snappedf(effort, EFFORT_STEP), 0.0, 1.0)
	sim.set_steering_effort(effort_setting)


## Share of power sent to advancing.
func _set_power(power: float) -> void:
	power_setting = clampf(snappedf(power, POWER_STEP), 0.0, 1.0)
	sim.set_power(power_setting)


## Power up (T) / down (G).
func _key_power_step(index: int) -> void:
	_set_power(power_setting - minus_plus(index) * POWER_STEP)


## Steering effort up (Y) / down (H).
func _key_effort_step(index: int) -> void:
	_set_effort(effort_setting - minus_plus(index) * EFFORT_STEP)


## Give up the override and steer toward the Course again.
func _key_end_override(_index: int) -> void:
	sim.end_override()


## Start the plotted Glide, or drop out of the running one.
func _key_glide(_index: int) -> void:
	if sim.glide_state() == DiveSimulation.GLIDE_GLIDING:
		sim.drop_out_of_glide()
	else:
		sim.start_glide()


func _key_autopilot_drive(_index: int) -> void:
	_switch_autopilot()


## EXEC (#195): the autopilot's pending Course and Glide plot made live.
func _key_exec_drive(_index: int) -> void:
	sim.exec_pending()


## A click on a strip of the glance: its close-up on the right panel
## (DriveGlance.STRIPS, by index). No key; the panel's own command.
func _key_drive_strip(index: int) -> void:
	if _glance and index >= 0 and index < DriveGlance.STRIPS.size():
		_glance.select(DriveGlance.STRIPS[index])


## The Arm carries the crew into the Cockpit (from the Drive, or catching
## them first if they stand at it).
func _key_enter_cockpit(_index: int) -> void:
	arm.sit(stop)


## Cockpit: the Arm carries the crew out, back to the Drive.
func _key_leave_cockpit(_index: int) -> void:
	arm.stand()


## Cockpit: W pitches down (toward diving), S up, as a stick pushed and pulled;
## the Drive's own nudge, so a Glide turns finely as at the Drive.
func _key_cockpit_pitch(index: int) -> void:
	sim.nudge_pitch(-minus_plus(index))


## Cockpit: A yaws left, D right (the Drive's heading nudge).
func _key_cockpit_yaw(index: int) -> void:
	sim.nudge_heading(minus_plus(index))


## Cockpit: Q rolls left, E right (DiveSimulation.nudge_roll()), in any
## attitude, in the Crawl and the Glide; straight up or down outside a Glide
## the roll turns the lean, and the vessel rolls with it.
func _key_cockpit_roll(index: int) -> void:
	sim.nudge_roll(minus_plus(index))


## Back upright to gravity: the roll's default (DiveSimulation.hold_upright()).
func _key_hold_upright(_index: int) -> void:
	sim.hold_upright()


## Cockpit: the Drive's autopilot, its E taken by the roll there.
func _key_autopilot_cockpit(_index: int) -> void:
	_switch_autopilot()
