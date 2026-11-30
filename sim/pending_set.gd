## The Drive's autopilot's pending set (#195): the changes made while the
## autopilot holds the Drive that wait for EXEC, as a Boeing flight
## management computer shows a modified flight plan dashed and lights EXEC until
## it is pressed. It holds a pending Course (compass heading and pitch,
## degrees) and a pending Glide plot (metres), each there or not.
##
## Plain data: what pends, when it becomes live and when it is dropped are
## the simulation's rules (DiveSimulation.set_course(), plot_glide(),
## exec_pending()). Owned by the simulation, which answers for it (a
## subsystem: see docs/conventions/simulation-interface.md).
class_name PendingSet
extends RefCounted

var _has_course := false
var _heading := 0.0
var _pitch := 0.0
var _has_glide := false
var _glide := 0.0


## A Course to wait for EXEC: the heading wrapped to 0..360, the pitch held
## to -90..90, as the live Course is (DriveSteering.plot()).
func pend_course(heading_degrees: float, pitch_degrees: float) -> void:
	_has_course = true
	_heading = fposmod(heading_degrees, 360.0)
	_pitch = clampf(pitch_degrees, -90.0, 90.0)


func drop_course() -> void:
	_has_course = false


## A Glide plot to wait for EXEC, metres (never less than 0).
func pend_glide(metres: float) -> void:
	_has_glide = true
	_glide = maxf(metres, 0.0)


func drop_glide() -> void:
	_has_glide = false


func has_course() -> bool:
	return _has_course


func heading() -> float:
	return _heading


func pitch() -> float:
	return _pitch


func has_glide() -> bool:
	return _has_glide


func glide() -> float:
	return _glide


## Whether anything waits for EXEC.
func is_empty() -> bool:
	return not (_has_course or _has_glide)
