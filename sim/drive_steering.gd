## What the Drive steers for: the Course Navigation plots, the Drive's own
## override of it begun and moved by nudges, the lean a pitch nudge tilts
## toward while it steers straight up or down, and how hard it steers.
##
## Only an attended Drive's nudges begin and move an override; it holds until
## ended, nudged or plotted back onto the Course, or until the Drive's
## autopilot is engaged. The Course is Navigation's alone to plot.
##
## The lean: the compass heading, degrees, a pitch nudge tilts the Drive
## toward while it steers straight up or down, where a compass heading means
## nothing (the vessel's own gyro reference, a ball attitude display's pole).
## Read it through lean(): off vertical the lean is the heading the Drive
## steers for, and the one held only what it was when a command last
## snapshotted it.
##
## It knows nothing of where the Head is or the way it points: the Head's
## place, direction, bearing and steering are the simulation's (the turning
## rule is ProjectedPath's). Whether the Drive's autopilot is engaged is
## passed in.
##
## Owned by the simulation, which answers for it (a subsystem: see
## docs/conventions/simulation-interface.md).
class_name DriveSteering
extends RefCounted

## How far one nudge at the Drive moves what it steers for, degrees: small
## beside the quarter turn between a dive and level, so the Drive edges its
## way off the Course and cannot swing to a new one in a press. Tuned for
## play (ADR 0001); tests read nudge_degrees(), never this.
const _NUDGE_DEG := 15.0
## The most the Drive's autopilot steers, as a share of full steering: it
## follows the Course on an arc twice the tightest, cooler than turning hard.
## Tuned for play (ADR 0001); a half since #161 (a quarter before).
const _AUTOPILOT_STEERING_EFFORT := 0.5

## The Course: the pitch and compass heading to follow, degrees.
var _course_pitch := 90.0
var _course_heading := 0.0
## The Drive's override, steered toward instead of the Course while it lasts:
## heading and pitch in degrees.
var _overriding := false
var _override_heading := 0.0
var _override_pitch := 0.0
## The lean as last snapshotted (see lean()).
var _lean := 0.0
## The Drive's call: the hardest it will steer toward the Course, 0 to 1.
var _steering_effort := 1.0


## Plots the Course, degrees: the heading wrapped to 0..360, the pitch held
## to -90..90. An override that now steers for the Course itself ends.
func plot(heading_degrees: float, pitch_degrees: float) -> void:
	_lean = lean()
	_course_heading = fposmod(heading_degrees, 360.0)
	_course_pitch = clampf(pitch_degrees, -90.0, 90.0)
	_settle_override()


func set_effort(effort: float) -> void:
	_steering_effort = clampf(effort, 0.0, 1.0)


## A nudge of what the Drive steers for by these degrees: begins the override
## from what it steers for now, or moves it on. While it steers straight up or
## down a heading nudge turns the lean and nothing else.
func nudge(heading_degrees: float, pitch_degrees: float) -> void:
	_lean = lean()
	if steers_straight_up_or_down() and not is_zero_approx(heading_degrees):
		_lean = fposmod(_lean + heading_degrees, 360.0)
		return
	# Off vertical the lean is the heading steered for; from vertical, the
	# way a pitch nudge tilts.
	_override_heading = fposmod(_lean + heading_degrees, 360.0)
	_override_pitch = clampf(steered_pitch() + pitch_degrees, -90.0, 90.0)
	_overriding = true
	_settle_override()


## Gives up an override: the Drive steers toward the Course again.
func end_override() -> void:
	_lean = lean()
	_overriding = false


## An override that steers for the Course itself is no override: the Drive
## follows the Course again.
func _settle_override() -> void:
	if _overriding and is_zero_approx(deviation_pitch()) and is_zero_approx(deviation_heading()):
		_overriding = false


func course_heading() -> float:
	return _course_heading


func course_pitch() -> float:
	return _course_pitch


## The Course as a unit direction in the world frame.
func course_direction() -> Vector3:
	return direction_of(_course_heading, _course_pitch)


func overriding() -> bool:
	return _overriding


func steered_heading() -> float:
	return _override_heading if _overriding else _course_heading


func steered_pitch() -> float:
	return _override_pitch if _overriding else _course_pitch


func deviation_pitch() -> float:
	return steered_pitch() - _course_pitch


## Zero while the Drive follows the Course, and while either it or the Course
## points straight up or down, where heading means nothing.
func deviation_heading() -> float:
	if not _overriding or absf(_override_pitch) >= 90.0 or absf(_course_pitch) >= 90.0:
		return 0.0
	return wrapf(_override_heading - _course_heading, -180.0, 180.0)


func lean() -> float:
	return _lean if steers_straight_up_or_down() else steered_heading()


func steers_straight_up_or_down() -> bool:
	return absf(steered_pitch()) >= 90.0


## The direction the Drive steers toward, in the world frame.
func wanted_direction() -> Vector3:
	return direction_of(steered_heading(), steered_pitch())


func effort() -> float:
	return _steering_effort


## The hardest the Head steers now: the Drive's effort, or the gentle share of
## it the Drive's autopilot keeps to while engaged.
func effective_effort(autopilot_engaged: bool) -> float:
	return minf(_steering_effort, _AUTOPILOT_STEERING_EFFORT) if autopilot_engaged else _steering_effort


static func nudge_degrees() -> float:
	return _NUDGE_DEG


## The most the Drive's autopilot steers, as a share of full steering.
static func autopilot_effort() -> float:
	return _AUTOPILOT_STEERING_EFFORT


## A unit vector in the world frame for a compass heading and pitch, degrees.
static func direction_of(heading_degrees: float, pitch_degrees: float) -> Vector3:
	var p := deg_to_rad(pitch_degrees)
	var h := deg_to_rad(heading_degrees)
	return Vector3(cos(p) * sin(h), -sin(p), -cos(p) * cos(h)).normalized()


## The heading and pitch, degrees, of the way `offset` (world frame) points,
## as direction_of() takes them: Vector2(heading 0..360, pitch -90..90).
## Straight up or down the heading is 0.
static func aim_at(offset: Vector3) -> Vector2:
	var level := Vector2(offset.x, -offset.z)
	var heading := 0.0 if level.is_zero_approx() else fposmod(rad_to_deg(atan2(level.x, level.y)), 360.0)
	return Vector2(heading, rad_to_deg(atan2(-offset.y, level.length())))
