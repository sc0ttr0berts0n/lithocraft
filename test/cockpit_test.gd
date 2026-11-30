# The Cockpit, the Drive's seat (#180). Its seat at the seam of down: given
# the felt up, it faces the Head and rolls about the Bore only. Then a real
# Habitat, keys sent as the engine sends them: F at the Drive takes the crew
# in, F or Esc out, and in it W/S, A/D and Q/E steer and the Drive is attended.
extends GdUnitTestSuite

const Habitat := preload("res://view/habitat.gd")
const STEP := 1.0 / 60.0
## Long enough for any carry to finish, however it is tuned.
const PLENTY := 30.0

const LEVEL := Vector3.UP
const DIVING := Vector3.BACK      # down is toward the Head (-Z)
const CLIMBING := Vector3.FORWARD # down is toward the Tail (+Z)


func _ups() -> Array[Vector3]:
	var ups: Array[Vector3] = [LEVEL, DIVING, CLIMBING, Vector3.DOWN, Vector3.RIGHT]
	for degrees in [5.0, 30.0, 60.0, 85.0, 120.0]:
		var a := deg_to_rad(degrees)
		ups.append(Vector3(0, cos(a), sin(a)))
		ups.append(Vector3(sin(a) * 0.6, cos(a), -sin(a) * 0.8).normalized())
	return ups


func test_the_cockpit_faces_the_head_in_every_attitude() -> void:
	for up in _ups():
		var seat := Cockpit.settled(up, Basis())

		assert_float((-seat.z).dot(DiveSimulation.TOWARD_HEAD)).override_failure_message(
				"faces %s for up %s" % [-seat.z, up]).is_equal_approx(1.0, 1e-5)
		assert_float(seat.determinant()).is_equal_approx(1.0, 1e-5)


func test_the_cockpit_rolls_the_crew_as_upright_as_facing_the_head_allows() -> void:
	for up in _ups():
		var seat := Cockpit.settled(up, Basis())
		var across := up - DiveSimulation.TOWARD_HEAD * up.dot(DiveSimulation.TOWARD_HEAD)
		if across.length() < 0.1:
			continue

		assert_float(seat.y.dot(across.normalized())).is_equal_approx(1.0, 1e-5)


func test_with_down_along_the_bore_the_cockpit_keeps_the_roll_it_had() -> void:
	var tilted := Cockpit.settled(Vector3(1, 1, 0).normalized(), Basis())

	for up in [DIVING, CLIMBING]:
		var seat := Cockpit.settled(up, tilted)

		assert_float(seat.y.dot(tilted.y)).is_equal_approx(1.0, 1e-5)
		assert_float((-seat.z).dot(DiveSimulation.TOWARD_HEAD)).is_equal_approx(1.0, 1e-5)


func test_the_cockpit_sits_by_the_head_end_cap_whatever_the_ring_does() -> void:
	var eye := Habitat.cockpit_eye()
	var radius := Vector2(eye.x, eye.y).length()

	assert_float(eye.z).is_less(Habitat.ring_z(0.0))
	assert_float(eye.z).is_greater(-Habitat.LENGTH / 2.0)
	assert_float(radius).is_greater(Habitat.BORE_RADIUS)
	assert_float(radius).is_less(Habitat.OUTER_RADIUS)


func test_the_cockpit_sits_right_in_front_of_the_front_window() -> void:
	var eye := Habitat.cockpit_eye()
	var radius := Vector2(eye.x, eye.y).length()
	var to_cap := eye.z + Habitat.LENGTH / 2.0

	# Over the window's ring, nearer the end cap than the ring of Stations is.
	assert_float(radius).is_greater(Habitat.WINDOW_INNER)
	assert_float(radius).is_less(Habitat.WINDOW_OUTER)
	assert_float(to_cap).is_less(Habitat.ring_z(0.0) + Habitat.LENGTH / 2.0)


# --- The seated view (#205) -------------------------------------------------

## The seated camera's half angles across and up its view, radians: the crew's
## camera's field of view, up and down, on the widest screen the game is
## played or shot on (16:9).
const _VIEW_UP := deg_to_rad(40.0)
const _VIEW_ACROSS := 0.9811  # atan(tan(40 degrees) * 16 / 9)


## Where a point (Habitat frame) is in the seated crew's view for this up: in
## the eyes' own frame (-z ahead), the seat's basis turned by Cockpit.LOOK.
func _in_eyes(point: Vector3, up: Vector3) -> Vector3:
	var eyes := Transform3D(Cockpit.settled(up, Basis()) * Basis(Vector3.RIGHT, Cockpit.LOOK),
			Habitat.cockpit_eye())
	return eyes.affine_inverse() * point


func _seen(in_eyes: Vector3) -> bool:
	if in_eyes.z >= 0.0:
		return false
	var ahead := -in_eyes.z
	return absf(atan2(in_eyes.y, ahead)) < _VIEW_UP and absf(atan2(in_eyes.x, ahead)) < _VIEW_ACROSS


## Level and every dive, the ring of Stations by the Head end cap. (In a climb
## shallower than the ring's slide to the Tail end, the gimbals lean the
## screens toward the Head end cap and a corner may reach the view's edge.)
func test_no_station_screen_is_in_the_seated_view_level_or_diving() -> void:
	var half_screen := GimballedStation.SCREEN_SIZE / 2.0 + Vector2.ONE * GimballedStation.CASING
	var keys_edge := -(GimballedStation.SCREEN_SIZE.x / 2.0 + GimballedStation.KEYS_GAP \
			+ GimballedStation.KEYS_WIDTH + GimballedStation.CASING)
	for degrees in range(0, 91, 15):
		var a := deg_to_rad(degrees)
		var up := Vector3(0, cos(a), sin(a))
		for place in DiveTestKit.station_places():
			var pivot := Habitat.pivot(place)
			var cradle := GimballedStation.settled_cradle(pivot, up, Basis())
			# Points over the whole screen and its key panel, edges and all.
			for i in 7:
				for j in 5:
					var x := lerpf(keys_edge, half_screen.x, i / 6.0)
					var y := lerpf(-half_screen.y, half_screen.y, j / 4.0)
					var point := pivot + cradle * (GimballedStation.SCREEN_CENTRE + Vector3(x, y, 0.0))
					assert_bool(_seen(_in_eyes(point, up))).override_failure_message(
							"%s's screen at %s is in the seated view, up %s" % [
							DiveTestKit.station_name(place), point, up]).is_false()


func test_the_flight_display_sits_low_in_front_of_the_eyes_clear_of_the_view_ahead() -> void:
	var lowest_top := INF
	for corner in Cockpit.display_corners(16.0 / 9.0):
		var in_eyes := Basis(Vector3.RIGHT, Cockpit.LOOK).inverse() * corner
		var below := -atan2(in_eyes.y, -in_eyes.z)
		# All of it in view, all of it below the middle of the view.
		assert_float(below).is_less(_VIEW_UP)
		assert_float(below).is_greater(0.0)
		lowest_top = minf(lowest_top, below)
	# Its top edge well clear of the view ahead: at least a sixth of the
	# view's half height below its middle.
	assert_float(lowest_top).is_greater(_VIEW_UP / 6.0)


func test_any_of_the_end_caps_lettering_in_the_seated_view_reads_the_right_way_round() -> void:
	var habitat := DiveTestKit.staged_habitat(self)
	var labels := habitat.find_children("*", "Label3D", true, false)
	assert_int(labels.size()).is_greater(0)
	for up in [LEVEL, DIVING, CLIMBING, Vector3(0, 1, 1).normalized(), Vector3(0, 1, -1).normalized()]:
		var seat := Cockpit.settled(up, Basis())
		for label: Label3D in labels:
			if not _seen(_in_eyes(label.position, up)):
				continue
			# Readable from its +z side, its x the reader's right, y up.
			assert_float(label.basis.z.dot(Habitat.cockpit_eye() - label.position)).is_greater(0.0)
			assert_float(label.basis.x.dot(seat.x)).is_greater(0.0)
			assert_float(label.basis.y.dot(seat.y)).is_greater(0.0)


# --- In a real Habitat ----------------------------------------------------

func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	return event


func _press(habitat: Node3D, action: StringName, index := 0) -> void:
	habitat._unhandled_input(_key(KeyMap.binding(action).keys[index]))


func _steps(habitat: Node3D, seconds: float) -> void:
	for i in int(seconds / STEP):
		habitat._physics_process(STEP)


func _at_the_drive() -> Node3D:
	var habitat := DiveTestKit.staged_habitat(self, Scenario.first_dive())
	habitat.seat_at(DiveSimulation.STATION_DRIVE)
	habitat._physics_process(STEP)
	return habitat


func _in_the_cockpit() -> Node3D:
	var habitat := _at_the_drive()
	_press(habitat, &"enter_cockpit")
	_steps(habitat, PLENTY)
	return habitat


func test_f_at_the_drive_takes_the_crew_into_the_cockpit() -> void:
	var habitat := _at_the_drive()
	assert_bool(habitat.in_cockpit()).is_false()

	_press(habitat, &"enter_cockpit")
	_steps(habitat, PLENTY)

	assert_bool(habitat.in_cockpit()).is_true()
	var eye: Transform3D = habitat._crew.eye()
	assert_float(eye.origin.distance_to(Habitat.cockpit_eye())).is_less(0.05)
	assert_float((-eye.basis.z).dot(DiveSimulation.TOWARD_HEAD)).is_greater(0.99)


func test_f_or_esc_takes_the_crew_out_of_the_cockpit_to_the_arm_at_the_drive() -> void:
	for index in KeyMap.binding(&"leave_cockpit").keys.size():
		var habitat := _in_the_cockpit()

		_press(habitat, &"leave_cockpit", index)
		_steps(habitat, PLENTY)

		assert_bool(habitat.in_cockpit()).is_false()
		assert_bool(habitat._arm.is_holding()).is_true()
		assert_bool(habitat.simulation().attended(DiveSimulation.STATION_DRIVE)).is_true()


func test_esc_in_the_cockpit_leaves_it_and_keeps_the_mouse() -> void:
	# Esc leaves the Cockpit; only an Esc outside it lets go of the mouse.
	var habitat := _in_the_cockpit()
	var found := KeyMap.find(KEY_ESCAPE, habitat._wheres())

	assert_str(String(found.action)).is_equal("leave_cockpit")


func test_being_in_the_cockpit_attends_the_drive_and_only_the_drive() -> void:
	var habitat := _in_the_cockpit()
	var sim: DiveSimulation = habitat.simulation()

	for name in [DiveSimulation.STATION_REACTOR, DiveSimulation.STATION_NAVIGATION,
			DiveSimulation.STATION_THERMAL, DiveSimulation.STATION_BORE, DiveSimulation.STATION_COMMS]:
		assert_bool(sim.attended(name)).override_failure_message("%s attended" % name).is_false()
	assert_bool(sim.attended(DiveSimulation.STATION_DRIVE)).is_true()


func test_on_the_way_in_the_drive_is_not_attended() -> void:
	var habitat := _at_the_drive()

	_press(habitat, &"enter_cockpit")
	_steps(habitat, 0.2)

	assert_bool(habitat.in_cockpit()).is_false()
	assert_bool(habitat.simulation().attended(DiveSimulation.STATION_DRIVE)).is_false()


func test_in_the_cockpit_w_and_s_pitch_down_and_up() -> void:
	for index in 2:
		var habitat := _in_the_cockpit()
		var sim: DiveSimulation = habitat.simulation()
		sim.set_course(sim.course_heading(), 30.0)
		var before := sim.steered_pitch()

		_press(habitat, &"cockpit_pitch", index)

		assert_bool(sim.overriding()).is_true()
		if index == 0:
			assert_float(sim.steered_pitch()).is_greater(before)
		else:
			assert_float(sim.steered_pitch()).is_less(before)


func test_in_the_cockpit_a_and_d_yaw_left_and_right() -> void:
	for index in 2:
		var habitat := _in_the_cockpit()
		var sim: DiveSimulation = habitat.simulation()
		# Off vertical, where heading means something.
		sim.set_course(sim.course_heading(), 30.0)
		var before := sim.steered_heading()

		_press(habitat, &"cockpit_yaw", index)

		var turned := wrapf(sim.steered_heading() - before, -180.0, 180.0)
		if index == 0:
			assert_float(turned).is_less(0.0)
		else:
			assert_float(turned).is_greater(0.0)


func test_in_the_cockpit_q_and_e_roll_straight_up_or_down_turning_the_lean() -> void:
	for index in 2:
		var habitat := _in_the_cockpit()
		var sim: DiveSimulation = habitat.simulation()
		sim.set_course(sim.course_heading(), 90.0)
		assert_bool(sim.steers_straight_up_or_down()).is_true()
		var before := sim.lean()

		_press(habitat, &"cockpit_roll", index)

		var turned := wrapf(sim.lean() - before, -180.0, 180.0)
		if index == 0:
			assert_float(turned).is_less(0.0)
		else:
			assert_float(turned).is_greater(0.0)
		# A roll leaves what the Drive steers for as it was: straight down.
		assert_bool(sim.steers_straight_up_or_down()).is_true()


func test_in_the_cockpit_off_vertical_q_and_e_roll_the_vessel_and_steer_nothing() -> void:
	for index in 2:
		var habitat := _in_the_cockpit()
		var sim: DiveSimulation = habitat.simulation()
		sim.set_course(sim.course_heading(), 30.0)
		var heading := sim.steered_heading()
		var pitch := sim.steered_pitch()

		_press(habitat, &"cockpit_roll", index)

		assert_float(sim.steered_heading()).is_equal(heading)
		assert_float(sim.steered_pitch()).is_equal(pitch)
		assert_bool(sim.held_upright()).is_false()
		for i in 120:
			habitat._physics_process(STEP)
		if index == 0:
			assert_float(sim.roll()).is_less(0.0)
		else:
			assert_float(sim.roll()).is_greater(0.0)


func test_in_the_cockpit_the_drive_autopilot_has_its_own_key() -> void:
	var habitat := _in_the_cockpit()
	var sim: DiveSimulation = habitat.simulation()
	var was := sim.autopilot(DiveSimulation.STATION_DRIVE)

	_press(habitat, &"autopilot_cockpit")

	assert_bool(sim.autopilot(DiveSimulation.STATION_DRIVE)).is_equal(not was)


func test_at_the_drive_out_of_the_cockpit_its_keys_do_what_they_do_there() -> void:
	var habitat := _at_the_drive()
	var sim: DiveSimulation = habitat.simulation()
	var pitch := sim.steered_pitch()
	var autopilot := sim.autopilot(DiveSimulation.STATION_DRIVE)

	_press(habitat, &"cockpit_pitch")
	_press(habitat, &"cockpit_roll", 1)

	# W walks (held, not a press) and E is the Drive's autopilot.
	assert_float(sim.steered_pitch()).is_equal(pitch)
	assert_bool(sim.autopilot(DiveSimulation.STATION_DRIVE)).is_equal(not autopilot)


func test_seated_in_the_cockpit_at_once_for_a_tool() -> void:
	var habitat := DiveTestKit.staged_habitat(self, Scenario.first_dive())

	habitat.seat_in_cockpit()
	habitat._physics_process(STEP)

	assert_bool(habitat.in_cockpit()).is_true()
	assert_bool(habitat.simulation().attended(DiveSimulation.STATION_DRIVE)).is_true()
