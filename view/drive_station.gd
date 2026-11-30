## The Drive Station's view logic (StationView): its primary flight display,
## its status lines, its keys, and the Cockpit's (#180), the Drive's seat,
## a place inside the Drive.
class_name DriveStation
extends StationView

## How much one press moves the Drive's power and steering effort.
const POWER_STEP := 0.1
const EFFORT_STEP := 0.1
## A roll key pressed where the vessel cannot roll: how long its notice shows.
const ROLL_NOTICE_S := 4.0

## The Cockpit at the front window, which the Habitat places and the Arm
## holds; the Drive shows its flight display there too.
var cockpit: Cockpit
## The Arm, which carries the crew into the Cockpit and out.
var arm: Arm
## The centre notice, for a roll the vessel cannot make.
var notices: DiveNotices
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
## uses too), or how the dive ended. The Drive's autopilot may have moved its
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
	station.show_lines([course_line(sim), line, _glide_drive_line(sim)])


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


## Cockpit: Q rolls left, E right. The Lithocraft rolls only where rolling
## steers it: straight up or down, where a roll turns the lean (the way the
## next pitch tilts), as the Drive's heading nudge does there. Anywhere else,
## and in a Glide, the vessel does not roll (DiveSimulation.beam_aim()), and
## the notice says so.
func _key_cockpit_roll(index: int) -> void:
	if sim.steers_straight_up_or_down() and not sim.gliding():
		sim.nudge_heading(minus_plus(index))
		return
	notices.show([
		"The Lithocraft rolls only steering straight up or down, where %s turns the lean" % KeyMap.label(&"cockpit_roll"),
	], ROLL_NOTICE_S)


## Cockpit: the Drive's autopilot, its E taken by the roll there.
func _key_autopilot_cockpit(_index: int) -> void:
	_switch_autopilot()
