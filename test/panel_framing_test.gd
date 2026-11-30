# Tests of right click framing a panel (#239): the eye turned and moved
# until the panel fills the screen square-on, the centre dot worked across
# it, and letting go. The geometry first, as plain data; then in a staged
# Habitat.
extends GdUnitTestSuite

const FOV := 80.0
## The window shapes a player may have: wide, the usual, old, square, tall.
const ASPECTS: Array[float] = [21.0 / 9.0, 16.0 / 9.0, 4.0 / 3.0, 1.0, 9.0 / 16.0]


## A panel somewhere in the room, turned some way: a pair's right panel off
## the face's middle.
func _panel_face() -> Transform3D:
	var turned := Basis(Vector3(0.3, 1.0, 0.2).normalized(), 1.1)
	return Transform3D(turned, Vector3(1.4, -0.9, 0.6))


func _panel_rect() -> Rect2:
	return Rect2(Vector2(0.1, -0.36), GimballedStation.pair_panel_size(1))


## Where a point (Habitat frame) lands on a screen seen from `eye` with a
## vertical field of view `fov` degrees and this aspect: -1 to 1 across and
## up, and how far ahead of the eye it is.
func _on_screen(eye: Transform3D, point: Vector3, aspect: float) -> Vector3:
	var local := eye.affine_inverse() * point
	var half_height := tan(deg_to_rad(FOV) / 2.0)
	var ahead := -local.z
	return Vector3(local.x / (ahead * half_height * aspect), local.y / (ahead * half_height), ahead)


func _corners(face: Transform3D, rect: Rect2) -> Array[Vector3]:
	var corners: Array[Vector3] = []
	for x: float in [rect.position.x, rect.end.x]:
		for y: float in [rect.position.y, rect.end.y]:
			corners.append(face * Vector3(x, y, 0.0))
	return corners


func test_framed_the_panel_fills_the_screen_square_on_centred_with_a_margin_at_any_window_shape() -> void:
	var face := _panel_face()
	var rect := _panel_rect()
	for aspect in ASPECTS:
		var eye := PanelFraming.framed_eye(face, rect, FOV, aspect)
		var widest := 0.0
		var middle := Vector2.ZERO
		var depths: Array[float] = []
		for corner in _corners(face, rect):
			var seen := _on_screen(eye, corner, aspect)
			widest = maxf(widest, maxf(absf(seen.x), absf(seen.y)))
			middle += Vector2(seen.x, seen.y) / 4.0
			depths.append(seen.z)

		# Contained: every corner on the screen, the panel's longer way to
		# about 95% of it.
		assert_float(widest).override_failure_message("aspect %f fills %f" % [aspect, widest]) \
				.is_between(0.93, 0.97)
		# Centred.
		assert_float(middle.length()).is_less(0.001)
		# Square-on: every corner as far ahead.
		for depth in depths:
			assert_float(depth).is_greater(0.0)
			assert_float(depth).is_equal_approx(depths[0], 0.0001)


# In a staged Habitat.


## A Habitat seated at `station`, stepped long enough for the panels to
## fold out, and laid out.
func _seated_at(station: String) -> Node3D:
	var habitat := DiveTestKit.staged_habitat(self)
	habitat.simulation().set_power(0.5)
	habitat.seat_at(DiveTestKit.station_sim_name(station))
	_step(habitat, 180)
	await DiveTestKit.laid_out(self)
	return habitat


func _step(habitat: Node3D, steps: int) -> void:
	for i in steps:
		habitat._physics_process(1.0 / 60.0)


## A pair's panel `side` in face coordinates, from its published size and
## place: the crew's right is face +x and cradle -x.
func _pair_rect(side: int) -> Rect2:
	var size := GimballedStation.pair_panel_size(side)
	var middle_x := -GimballedStation.pair_panel_x(side)
	return Rect2(Vector2(middle_x - size.x / 2.0, -size.y / 2.0), size)


func _point_on(station: GimballedStation, at: Vector2) -> Vector3:
	return station.face().transform * Vector3(at.x, at.y, 0.0)


## Where each corner of a pair's panel lands on the window, as shares of it
## from its middle (-1 to 1), seen through the camera drawing the Habitat.
func _corners_seen(habitat: Node3D, station: GimballedStation, side: int) -> Array[Vector2]:
	var camera := habitat.get_viewport().get_camera_3d()
	var window := habitat.get_viewport().get_visible_rect().size
	var seen: Array[Vector2] = []
	var rect := _pair_rect(side)
	for x: float in [rect.position.x, rect.end.x]:
		for y: float in [rect.position.y, rect.end.y]:
			var point := _point_on(station, Vector2(x, y))
			assert_bool(camera.is_position_behind(point)).is_false()
			seen.append(camera.unproject_position(point) / window * 2.0 - Vector2.ONE)
	return seen


func _assert_framed(habitat: Node3D, station: GimballedStation, side: int) -> void:
	var widest := 0.0
	var middle := Vector2.ZERO
	for corner in _corners_seen(habitat, station, side):
		widest = maxf(widest, maxf(absf(corner.x), absf(corner.y)))
		middle += corner / 4.0
	assert_float(widest).override_failure_message("panel %d fills %f" % [side, widest]).is_between(0.93, 0.97)
	assert_float(middle.length()).is_less(0.01)


func test_a_right_click_frames_the_panel_under_the_dot_one_of_a_pair_at_a_time() -> void:
	for side in 2:
		var habitat := await _seated_at("Reactor")
		var reactor := DiveTestKit.station(habitat, "Reactor")
		habitat.look_onto(_point_on(reactor, _pair_rect(side).get_center()))

		assert_bool(habitat.frame_under_dot()).is_true()
		_step(habitat, 60)

		assert_bool(habitat.framed()).is_true()
		_assert_framed(habitat, reactor, side)


## Seated at the Reactor with its panel `side` framed and the view eased in.
func _framed_at_reactor(side: int) -> Node3D:
	var habitat := await _seated_at("Reactor")
	var reactor := DiveTestKit.station(habitat, "Reactor")
	habitat.look_onto(_point_on(reactor, _pair_rect(side).get_center()))
	habitat.frame_under_dot()
	_step(habitat, 60)
	return habitat


## Where the centre dot meets the Reactor's face now, face coordinates.
func _dot_on_face(habitat: Node3D) -> Vector2:
	var reactor := DiveTestKit.station(habitat, "Reactor")
	var pointer: Transform3D = habitat._dot.pointer()
	return Pointing.on_face(pointer.origin, -pointer.basis.z, reactor.face())


func test_framed_the_mouse_moves_the_dot_across_the_panel_and_holds_it_inside() -> void:
	var habitat := await _framed_at_reactor(1)
	var reactor := DiveTestKit.station(habitat, "Reactor")
	var rect := _pair_rect(1)
	var start := _dot_on_face(habitat)

	habitat.look(Vector2(40.0, 0.0))
	var right := _dot_on_face(habitat)
	habitat.look(Vector2(0.0, 40.0))
	var down := _dot_on_face(habitat)

	assert_float(right.x).is_greater(start.x)
	assert_float(right.y).is_equal_approx(start.y, 0.0001)
	assert_float(down.y).is_less(right.y)
	# However far the mouse runs, the dot stays on the panel framed.
	for far: Vector2 in [Vector2(1e5, 0.0), Vector2(0.0, 1e5), Vector2(-1e5, 0.0), Vector2(0.0, -1e5)]:
		habitat.look(far)
		assert_bool(rect.has_point(_dot_on_face(habitat))).is_true()
		assert_object(habitat.under_dot().get("station")).is_same(reactor)
	# The view stays framed: the head did not turn.
	_assert_framed(habitat, reactor, 1)


func test_framed_a_click_presses_the_control_under_the_dot() -> void:
	var habitat := await _framed_at_reactor(0)
	var sim: DiveSimulation = habitat.simulation()
	var reactor := DiveTestKit.station(habitat, "Reactor")
	assert_str(sim.selected_channel()).is_equal(DiveSimulation.CHANNEL_STANDBY)
	var index := -1
	for i in reactor.face().readings.size():
		if reactor.instrument(i) == &"pick_active":
			index = i

	habitat.look_onto(reactor.reading_point(index))

	assert_bool(habitat.framed()).is_true()
	assert_bool(habitat.press_under_dot()).is_true()
	assert_str(sim.selected_channel()).is_equal(DiveSimulation.CHANNEL_ACTIVE)


func test_a_second_right_click_lets_go_and_the_view_is_the_crews_again() -> void:
	var habitat := await _framed_at_reactor(1)
	var crew_view: Transform3D = habitat._crew.view()

	assert_bool(habitat.frame_under_dot()).is_false()
	_step(habitat, 60)

	assert_bool(habitat.framed()).is_false()
	var camera := habitat.get_viewport().get_camera_3d()
	assert_vector(camera.global_position).is_equal_approx(habitat._crew.view().origin, Vector3.ONE * 0.05)
	# The mouse turns the head again.
	habitat.look(Vector2(100.0, 0.0))
	assert_bool(habitat._crew.view().basis.is_equal_approx(crew_view.basis)).is_false()


func test_carried_on_to_the_next_station_lets_go_and_arriving_frames_nothing() -> void:
	var habitat := await _framed_at_reactor(1)

	habitat.run_key(&"next_station", 1)
	_step(habitat, 600)

	assert_bool(habitat.framed()).is_false()


func test_riding_the_arm_lets_go() -> void:
	var habitat := await _seated_at("Bore Station")
	var bore := DiveTestKit.station(habitat, "Bore Station")
	habitat.look_onto(_point_on(bore, _pair_rect(0).get_center()))
	assert_bool(habitat.frame_under_dot()).is_true()
	_step(habitat, 10)

	var arm: Arm = habitat._arm
	arm.ride(1, 0, Vector3.UP, habitat._crew.view().basis)
	_step(habitat, 2)

	assert_bool(arm.riding()).is_true()
	assert_bool(habitat.framed()).is_false()


func test_nothing_frames_itself_on_arriving_at_any_station() -> void:
	var habitat := await _seated_at("Navigation")

	assert_bool(habitat.framed()).is_false()


func test_framed_a_stations_keys_still_work() -> void:
	var habitat := await _framed_at_reactor(1)
	var sim: DiveSimulation = habitat.simulation()
	var before := sim.autopilot(DiveSimulation.STATION_REACTOR)

	habitat._unhandled_input(_key(KEY_E))

	assert_bool(sim.autopilot(DiveSimulation.STATION_REACTOR)).is_not_equal(before)
	assert_bool(habitat.framed()).is_true()


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


func test_a_right_click_off_every_panel_frames_nothing() -> void:
	var habitat := await _seated_at("Reactor")
	habitat.look_onto(Vector3.ZERO)

	assert_bool(habitat.frame_under_dot()).is_false()
	assert_bool(habitat.framed()).is_false()


func _button(index: MouseButton) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.pressed = true
	return event


func test_the_right_click_is_its_own_key_anywhere_and_the_left_click_still_presses() -> void:
	var wheres: Array = [KeyMap.ANYWHERE]

	var right := KeyMap.find(KeyMap.code_of(_button(MOUSE_BUTTON_RIGHT)), wheres)
	var left := KeyMap.find(KeyMap.code_of(_button(MOUSE_BUTTON_LEFT)), wheres)

	assert_str(right.get("action", &"")).is_equal("frame")
	assert_str(left.get("action", &"")).is_equal("click")
	# F1 names it as the developer would.
	assert_str(KeyMap.label(&"frame")).is_equal("[Right click]")
