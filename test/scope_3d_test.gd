# Navigation's 3D view (#246, the prototype picked in design 41): tested by
# where it puts a place in the world (Scope3D's static functions), which
# Boundary surface it draws and how, and what the scope's 3D pane shows of a
# real dive. A place on the screen is (x to the right, y down the screen).
# Assert relationships, never tuned constants (ADR 0001).
extends GdUnitTestSuite

const BEARINGS: Array[float] = [0.0, 60.0, 90.0, 200.0, 315.0]


## Level and along this compass heading, as the simulation's frame has it.
func _onward(bearing: float) -> Vector3:
	var b := deg_to_rad(bearing)
	return Vector3(sin(b), 0.0, -cos(b))


func test_deeper_lies_lower_and_ahead_lies_to_the_right_at_every_heading() -> void:
	for bearing in BEARINGS:
		var here := Scope3D.place(Vector3(20.0, -30.0, 10.0), bearing)
		var deeper := Scope3D.place(Vector3(20.0, -130.0, 10.0), bearing)
		assert_float(deeper.y).is_greater(here.y)
		assert_float(absf(deeper.x - here.x)).is_less(0.001)
		assert_float(Scope3D.place(_onward(bearing) * 100.0, bearing).x).is_greater(0.0)


func test_ahead_lies_further_from_the_eye_than_behind_so_the_eye_is_a_little_behind() -> void:
	for bearing in BEARINGS:
		var eye := Scope3D.eye(bearing)
		assert_float(eye.dot(_onward(bearing))).is_less(0.0)
		assert_float(eye.y).is_greater(0.0)


func test_nearer_the_eye_is_drawn_brighter() -> void:
	var bearing := 40.0
	var eye := Scope3D.eye(bearing)
	var span := 500.0
	var near := Scope3D.fade(eye * 100.0, Vector3.ZERO, eye, span)
	var middle := Scope3D.fade(Vector3.ZERO, Vector3.ZERO, eye, span)
	var far := Scope3D.fade(-eye * 100.0, Vector3.ZERO, eye, span)
	assert_float(near).is_greater_equal(middle)
	assert_float(middle).is_greater(far)
	assert_float(far).is_greater(0.0)


func test_idle_it_sways_a_little_both_ways_and_back() -> void:
	var least := INF
	var most := -INF
	for i in 300:
		var degrees := Scope3D.sway_degrees(i * 0.1)
		least = minf(least, degrees)
		most = maxf(most, degrees)
	assert_float(least).is_less(0.0)
	assert_float(most).is_greater(0.0)
	assert_float(most).is_less(Scope3D.ABOVE_DEG)
	# It swings slowly: a frame's turn is a small share of the swing.
	assert_float(absf(Scope3D.sway_degrees(1.0 / 60.0) - Scope3D.sway_degrees(0.0))).is_less(most * 0.05)


## A level patch of Inferred Boundary over the cell of ground at `x`, `z`
## (cells 16 m), `height` m up, tilted by `slope` (rise in y per metre east),
## covering `side` metres of it a side (its points' span).
func _patch(x: float, z: float, height: float, slope := 0.0, side := 16.0) -> BoundaryPatch:
	var normal := Vector3(-slope, 1.0, 0.0).normalized()
	return BoundaryPatch.new(Vector3(x * 16.0 + 8.0, height, z * 16.0 + 8.0), normal, Vector2(side, side), 10, 0.9, 0.0)


func test_the_surface_drawn_is_the_one_the_path_crosses_and_those_joined_to_it() -> void:
	var patches: Array[BoundaryPatch] = []
	for x in range(-3, 4):
		for z in range(-3, 4):
			patches.append(_patch(x, z, -100.0 + x * 2.0))   # the Boundary ahead, gently sloping
			patches.append(_patch(x, z, -160.0))   # another, deeper
	patches.append(_patch(40, 40, -100.0))   # far off, apart from it
	var crossing := Vector3(8.0, -100.0, 8.0)

	var surface := Scope3D.next_surface(patches, crossing, 500.0)

	assert_int(surface.size()).is_equal(49)
	for patch in surface:
		assert_float(patch.centre.y).is_greater(-130.0)
	# Out of reach of the crossing, a joined patch is left off.
	assert_int(Scope3D.next_surface(patches, crossing, 20.0).size()).is_less(surface.size())
	# Nothing found where nothing was heard.
	assert_int(Scope3D.next_surface(patches, Vector3(8.0, -130.0, 8.0), 500.0).size()).is_equal(0)


func test_a_sloping_patch_crosses_contours_and_more_of_them_finer_while_a_level_one_crosses_none() -> void:
	var sloping := PackedVector3Array(_patch(0, 0, -100.0, 0.5).corners())
	var level := PackedVector3Array(_patch(0, 0, -103.0).corners())
	assert_int(Scope3D.contour_segments(level, 2.0).size()).is_equal(0)
	var coarse := Scope3D.contour_segments(sloping, 5.0)
	var fine := Scope3D.contour_segments(sloping, 2.0)
	assert_int(coarse.size()).is_greater(0)
	assert_int(fine.size()).is_greater(coarse.size())
	for segment: Array in fine:
		var a: Vector3 = segment[0]
		var b: Vector3 = segment[1]
		# Each contour is level, at its height.
		assert_float(a.y).is_equal_approx(b.y, 0.001)
		assert_float(a.y).is_equal_approx(segment[2], 0.001)


func test_the_contours_are_further_apart_the_wider_the_zoom() -> void:
	var steps := ScanDisplay.ZOOM_STEPS_M
	for i in range(1, steps.size()):
		assert_float(Scope3D.contour_interval(steps[i])).is_greater(Scope3D.contour_interval(steps[i - 1]))


func test_the_surface_is_one_sheet_following_its_patches_with_holes_where_none_lie() -> void:
	var patches: Array[BoundaryPatch] = []
	for x in range(-3, 4):
		for z in range(-3, 4):
			if x >= 1 and z <= -1:
				continue   # nothing heard here
			patches.append(_patch(x, z, -100.0 + x * 16.0 * 0.3, 0.3))   # one slope, rising east
	var middle := Vector3(8.0, -100.0, 8.0)
	var sheet := Scope3D.surface_sheet(patches, middle, 56.0, 14, Vector3(8.0, 0.0, 8.0))

	assert_int(sheet.size()).is_greater(0)
	assert_int(sheet.size()).is_less(14 * 14)
	var corners_at := {}
	for square: Dictionary in sheet:
		var corners: PackedVector3Array = square.corners
		assert_int(corners.size()).is_equal(4)
		for corner in corners:
			# It rises to the east as its patches do.
			assert_float(corner.y).is_equal_approx(-100.0 + (corner.x - 8.0) * 0.3, 2.0)
			# Neighbouring squares meet: a corner shared is at one height.
			var key := Vector2i(roundi(corner.x * 10.0), roundi(corner.z * 10.0))
			if corners_at.has(key):
				assert_float(corner.y).is_equal_approx(corners_at[key], 0.001)
			corners_at[key] = corner.y
	# None over the ground no patch covers.
	for square: Dictionary in sheet:
		var centre := Vector3.ZERO
		for corner: Vector3 in square.corners:
			centre += corner * 0.25
		assert_bool(centre.x > 2.0 * 16.0 + 1.0 and centre.x < 3.0 * 16.0 - 1.0 \
				and centre.z > -2.0 * 16.0 + 1.0 and centre.z < -16.0 - 1.0).is_false()
	# Patches cover only the ground their points span, so neighbours leave
	# gaps (BoundaryFit): the sheet spans them, no less whole for it.
	var narrow: Array[BoundaryPatch] = []
	for patch in patches:
		narrow.append(_patch((patch.centre.x - 8.0) / 16.0, (patch.centre.z - 8.0) / 16.0, patch.centre.y, 0.3, 6.0))
	assert_int(Scope3D.surface_sheet(narrow, middle, 56.0, 14, Vector3(8.0, 0.0, 8.0)).size()).is_greater(sheet.size() * 0.9)


# --- On the scope, in a dive --------------------------------------------------

## Test values only: a soft rock and a hard one by turns, a Boundary every
## 200 m.
func _banded() -> MediumLayout:
	var layers := []
	for i in 20:
		layers.append([i * 200.0, DiveTestKit.rock(1.0) if i % 2 == 0 else DiveTestKit.basalt(4.0, 1.0, 0.02)])
	return MediumLayout.layered(layers)


## A dive straight down, under way, pulsed until the Boundary ahead is found.
func _found_ahead() -> DiveSimulation:
	var sim := DiveSimulation.new(_banded())
	sim.set_autopilot(DiveSimulation.STATION_THERMAL, true)
	sim.set_autopilot(DiveSimulation.STATION_REACTOR, true)
	sim.set_power(1.0)
	DiveTestKit.run(sim, 60.0)
	for i in 6:
		sim.pulse()
		DiveTestKit.run(sim, 2.0)
	sim.take_events()
	assert_bool(sim.expected_crossing().is_finite()).is_true()
	return sim


## Navigation's one scope with its 3D view on, as NavigationScreen lays it out.
func _scope(sim: DiveSimulation) -> ScanDisplay:
	var display: ScanDisplay = auto_free(ScanDisplay.new())
	display.sim = sim
	display.framed = false
	display.shown_view = DiveSimulation.SCAN_VIEW_WORLD_UP
	add_child(display)
	display.set_pixels(Vector2i(1272, 700))
	display.panes_at = [Rect2(0.0, 0.0, 700.0, 700.0), Rect2(712.0, 0.0, 560.0, 580.0)]
	display._process(0.0)
	return display


func test_the_3d_view_takes_the_section_s_place_beside_the_plan() -> void:
	var display := _scope(_found_ahead())
	assert_bool(display.scope_3d(1)).is_true()
	assert_bool(display.scope_3d(0)).is_false()
	assert_str(String(display.pane_view(0))).is_equal(String(DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION))
	var area := display.pane_rects()[1].size
	assert_bool(Rect2(Vector2.ZERO, area).has_point(display.pane_place(1, Vector3.ZERO))).is_true()


func test_the_boundary_drawn_is_the_one_the_path_crosses_and_the_ring_lies_on_it() -> void:
	var sim := _found_ahead()
	var display := _scope(sim)
	var crossing := sim.expected_crossing()

	var surface := display.scope_surface()
	assert_int(surface.size()).is_greater(0)
	# The layers lie level, 200 m apart: every patch drawn is of the one crossed.
	for patch in surface:
		assert_float(absf(patch.centre.y - crossing.y)).is_less(50.0)
	var ring := display.crossing_ring()
	assert_int(ring.size()).is_greater(8)
	var middle := Vector3.ZERO
	for at in ring:
		middle += at
	middle /= ring.size()
	var off := crossing - sim.head_position()
	assert_float(Vector2(middle.x - off.x, middle.z - off.z).length()).is_less(1.0)
	for at in ring:
		var world := at + sim.head_position()
		assert_float(absf(surface[0].height_at(world.x, world.z) - world.y)).is_less(Scope3D.SAME_SURFACE_M)


func test_the_3d_view_finds_the_next_boundary_where_next_boundary_puts_it() -> void:
	# On listening alone: never pulsed, the Boundary heard ahead.
	var heard := DiveSimulation.new(_banded())
	heard.set_autopilot(DiveSimulation.STATION_THERMAL, true)
	heard.set_autopilot(DiveSimulation.STATION_REACTOR, true)
	heard.set_power(1.0)
	for i in 6000:
		if heard.listening().hears() and is_finite(heard.boundary_ahead_m()):
			break
		heard.advance(0.1)
	assert_int(heard.pulses_sent()).is_equal(0)
	assert_float(heard.boundary_ahead_m()).is_less(INF)
	var on_listening := _scope(heard).surface_at()
	var said := heard.head_position() + heard.heading() * heard.boundary_ahead_m()
	assert_float(on_listening.distance_to(said)).is_less(0.01)

	# In a Glide, where no crossing is drawn.
	var sim := _found_ahead()
	sim.plot_glide(100.0)
	sim.start_glide()
	for i in 600:
		sim.advance(0.1)
		if sim.gliding() and is_finite(sim.boundary_ahead_m()):
			break
	assert_bool(sim.gliding()).is_true()
	assert_bool(sim.expected_crossing().is_finite()).is_false()
	var in_glide := _scope(sim).surface_at()
	said = sim.head_position() + sim.heading() * sim.boundary_ahead_m()
	assert_float(in_glide.distance_to(said)).is_less(0.01)


func test_the_3d_view_names_north_and_itself() -> void:
	var display := _scope(_found_ahead())
	var texts: Array = (display.label_boxes().labels as Array).map(func(word: Array) -> String: return word[0])
	assert_array(texts).contains(["N", "3D"])


func test_idle_the_3d_view_sways_and_dragged_it_turns() -> void:
	var display := _scope(_found_ahead())
	var ahead := Vector3.DOWN * 80.0 + Vector3.RIGHT * 40.0
	var before := display.pane_place(1, ahead)
	display._process(3.5)
	var swayed := display.pane_place(1, ahead)
	assert_float(swayed.distance_to(before)).is_greater(1.0)
	# The plan beside it never sways.
	var plan := display.pane_place(0, ahead)
	display._process(3.5)
	assert_float(display.pane_place(0, ahead).distance_to(plan)).is_less(0.001)


# A sheet's square is not flat, so seen near edge-on its four corners can
# cross on the screen; the engine cannot fill such a face and says so each
# redraw (found in integration, wave 15). Every piece drawn must fill.
func test_a_square_seen_crossed_is_drawn_in_pieces_that_fill() -> void:
	var crossed := PackedVector2Array([Vector2(0, 0), Vector2(40, 30), Vector2(40, 0), Vector2(0, 30)])
	var plain := PackedVector2Array([Vector2(0, 0), Vector2(40, 0), Vector2(40, 30), Vector2(0, 30)])

	assert_bool(Geometry2D.triangulate_polygon(crossed).is_empty()).is_true()
	for face in [crossed, plain]:
		var pieces := Scope3D.fillable(face)
		assert_bool(pieces.is_empty()).is_false()
		for piece in pieces:
			assert_bool(Geometry2D.triangulate_polygon(piece).is_empty()).is_false()
	assert_int(Scope3D.fillable(plain).size()).is_equal(1)
