## The Bore Station's view logic (StationView): its survey panel, its status
## lines and its Drive halt. Observing itself is from the Arm, a click on a
## feature in the Column (ArmRiding, #179).
class_name BoreStation
extends StationView

## The Drive, whose copy of its throttle follows the Drive halt.
var drive: DriveStation
## How far behind the Head a place along the Bore is (Habitat.behind_head_at()).
var behind_head_at: Callable


## The survey as it is recorded (quality per stretch, story 14), in the body
## of its screen's frame.
func build(_room: Node3D) -> void:
	var survey := SurveyPanel.new()
	survey.sim = sim
	survey.zoom = PANEL_ZOOM
	survey.watched_at = DiveSimulation.STATION_BORE
	station.screen().set_instrument(survey)


func show(_at: bool) -> void:
	station.show_lines(_status_lines())


## The status lines: what the survey is worth, and each feature in the
## Column, the one locked on to marked as the crew's choice (out of reach once
## they are not alongside it) and a recorded one as done.
func _status_lines() -> Array:
	var in_column := sim.features_in_column()
	var lines := []
	lines.append("Survey value %d" % roundi(sim.survey_value()))
	if sim.gliding() or sim.column_absent(behind_head_at.call(station.position.z)):
		lines.append(["No Column in the Bore: melted by the Glide", StationTheme.CAUTION])
	var observed := sim.observed_feature()
	var found_observed := false
	for feature in in_column:
		var where := sim.distance() - feature.at
		var state := "RECORDED" if feature.is_recorded() else "%d%%" % roundi(100.0 * feature.recorded)
		var marker := ">" if feature.id == observed else " "
		if feature.id == observed and not feature.is_recorded() and not sim.observing_alongside():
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


## The Drive halt, to stop and look. The Drive's throttle is the simulation's
## now, so the Drive's copy follows it.
func _key_drive_halt(_index: int) -> void:
	sim.halt_drive()
	drive.follow_power()


func _key_autopilot_bore(_index: int) -> void:
	_switch_autopilot()
