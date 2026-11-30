## The Drive Station's view logic (StationView): its primary flight display,
## its status lines, its keys, and the Cockpit's (#180), the Drive's seat,
## a place inside the Drive.
class_name DriveStation
extends StationView

## How much one press moves the Drive's power and steering effort.
const POWER_STEP := 0.1
const EFFORT_STEP := 0.1

## The Cockpit at the front window, which the Habitat places and the Arm
## holds; the Drive shows its flight display there too.
var cockpit: Cockpit
## The Arm, which carries the crew into the Cockpit and out.
var arm: Arm
## The Drive's settings: they hold when the crew walks away. The Course
## (Navigation's) and any override are read from the simulation.
var power_setting := 0.0
var effort_setting := 1.0


## The Drive's primary flight display on its screen, and the same picture in
## the Cockpit. The Scenario set the Drive up (a drill may start under way):
## the copies of its settings follow the simulation's.
func build(room: Node3D) -> void:
	power_setting = sim.power()
	effort_setting = sim.steering_effort()
	var display := FlightDisplay.new()
	display.sim = sim
	room.add_child(display)
	var flight := display.get_texture()
	station.show_display(flight, FlightDisplay.instrument_shares())
	room.add_child(cockpit)
	cockpit.show_display(flight)


## The Drive Station's status lines, under its primary flight display
## (FlightDisplay, which reads depth, speed, attitude, heading, the Course,
## power, grip and steering itself): the Course as Navigation's screen writes
## it (course_line()), then whether the Drive follows it or how far its
## nudges have taken it off (CourseDeviation, the words Navigation's screen
## uses too), or how the dive ended; following it rolled off upright, the
## roll (roll_words()). The Drive's autopilot may have moved its
## power, so the copy follows it.
func show(_at: bool) -> void:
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
	station.show_lines([course_line(sim), line, _glide_drive_line(sim)])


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


## The Course keys override the Course, starting from what the Drive steers
## toward now.
func _key_nudge_pitch(index: int) -> void:
	sim.nudge_pitch(minus_plus(index))


func _key_nudge_heading(index: int) -> void:
	sim.nudge_heading(minus_plus(index))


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


## The Drive's own roll keys: left / right, as the Cockpit's Q / E.
func _key_roll(index: int) -> void:
	sim.nudge_roll(minus_plus(index))


## Back upright to gravity: the roll's default (DiveSimulation.hold_upright()).
func _key_hold_upright(_index: int) -> void:
	sim.hold_upright()


## Cockpit: the Drive's autopilot, its E taken by the roll there.
func _key_autopilot_cockpit(_index: int) -> void:
	_switch_autopilot()
