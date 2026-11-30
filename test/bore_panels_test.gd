# The Bore Station as a pair of panels (#199, the prototype's Ride along):
# three strips, COLUMN, ASSAY and CHAMBERS; the zoomed Column riding along
# with the Arm's lock; marks A and B placed by clicking it in a click mode;
# the core sample plan and the chambers NOT FITTED; and the pair held beside
# the crew wherever they ride the Arm. Asserts relationships, never tuned
# constants (ADR 0001).
extends GdUnitTestSuite

const Habitat := preload("res://view/habitat.gd")
const STEP := 1.0 / 60.0
## The First dive's iron concretions lie just above this depth: starting here
## puts them some metres behind the Head. A test value (lock_on_test.gd's).
const PAST_THE_CONCRETIONS := 131.5


func _run(habitat: Node3D, seconds: float) -> void:
	for i in int(seconds / STEP):
		habitat._physics_process(STEP)


## The First dive past the concretions, halted, the crew seated at the Bore
## Station by the Arm, laid out.
func _seated() -> Node3D:
	var habitat := DiveTestKit.staged_habitat(self)
	var sim: DiveSimulation = habitat.simulation()
	sim.start_below(PAST_THE_CONCRETIONS)
	sim.set_power(0.0)
	habitat.seat_at(DiveSimulation.STATION_BORE)
	_run(habitat, 3.0)
	await DiveTestKit.laid_out(self)
	return habitat


func _view(habitat: Node3D) -> BoreStation:
	for view in habitat._views:
		if view is BoreStation:
			return view
	return null


## Looks onto the Bore Station's reading named `reading` and clicks.
func _click(habitat: Node3D, reading: StringName) -> bool:
	var bore := DiveTestKit.station(habitat, "Bore Station")
	var index := -1
	for i in bore.face().readings.size():
		if bore.instrument(i) == reading:
			index = i
	assert_int(index).override_failure_message("the Bore Station has no %s" % reading).is_greater_equal(0)
	habitat.look_onto(bore.reading_point(index))
	return habitat.press_under_dot()


func _words(habitat: Node3D) -> String:
	var view := _view(habitat)
	var words := view.station.screen().texts()
	words.append_array(view.panel().texts())
	words.append_array(view.detail().texts())
	return "\n".join(words)


func _locked(habitat: Node3D) -> ColumnFeature:
	var sim: DiveSimulation = habitat.simulation()
	var feature: ColumnFeature = sim.features_in_column()[0]
	sim.set_observed_feature(feature.id)
	return feature


# --- The marks ----------------------------------------------------------------

func _sim() -> DiveSimulation:
	var sim := Scenario.first_dive().start()
	sim.start_below(PAST_THE_CONCRETIONS)
	return sim


func test_a_mark_goes_on_the_column_only_in_its_click_mode() -> void:
	var sim := _sim()
	var marks := BoreMarks.new()

	assert_bool(marks.place(sim, 6.0)).is_false()
	marks.toggle_mode(BoreMarks.MODE_A)
	assert_bool(marks.place(sim, 6.0)).is_true()

	assert_float(BoreMarks.behind(sim, marks.a)).is_equal_approx(6.0, 0.001)
	# A moves the mode on to B, and B to none.
	assert_str(marks.mode).is_equal(BoreMarks.MODE_B)
	assert_bool(marks.place(sim, 8.0)).is_true()
	assert_str(marks.mode).is_equal(BoreMarks.MODE_NONE)
	assert_float(marks.length()).is_equal_approx(2.0, 0.001)


func test_no_mark_goes_off_the_column_inside_the_vessel() -> void:
	var sim := _sim()
	var marks := BoreMarks.new()
	marks.toggle_mode(BoreMarks.MODE_A)

	assert_bool(marks.place(sim, -0.2)).is_false()
	assert_bool(marks.place(sim, DiveSimulation.VESSEL_LENGTH_M + 0.2)).is_false()
	assert_bool(is_nan(marks.a)).is_true()


func test_b_is_held_within_the_bracket_of_a_third_of_the_column() -> void:
	var sim := _sim()
	var marks := BoreMarks.new()
	marks.toggle_mode(BoreMarks.MODE_A)
	marks.place(sim, 1.0)
	marks.place(sim, DiveSimulation.VESSEL_LENGTH_M - 0.5)

	assert_float(marks.length()).is_equal_approx(BoreMarks.bracket_m(), 0.001)
	assert_float(BoreMarks.bracket_m()).is_less(DiveSimulation.VESSEL_LENGTH_M)


func test_a_mark_rides_down_the_bore_with_the_column_and_is_gone_past_the_tail() -> void:
	var sim := _sim()
	sim.set_power(1.0)
	var marks := BoreMarks.new()
	marks.toggle_mode(BoreMarks.MODE_A)
	marks.place(sim, DiveSimulation.VESSEL_LENGTH_M - 0.3)
	var was := BoreMarks.behind(sim, marks.a)

	DiveTestKit.run(sim, 5.0, 0.1)
	marks.forget_gone(sim)
	if not is_nan(marks.a):
		assert_float(BoreMarks.behind(sim, marks.a)).is_greater(was)
	DiveTestKit.run(sim, 600.0)
	marks.forget_gone(sim)

	assert_bool(is_nan(marks.a)).is_true()


# --- The panels -----------------------------------------------------------------

func test_the_bore_station_is_a_pair_with_its_keys_on_its_controls() -> void:
	var habitat := await _seated()
	var bore := DiveTestKit.station(habitat, "Bore Station")
	assert_object(bore.right_panel()).is_not_null()
	assert_object(bore.key_list()).is_null()

	var shown := {}
	for button in bore.buttons():
		if button.framed:
			shown[button.key_text()] = true
	for binding in KeyMap.bindings_at(DiveSimulation.STATION_BORE):
		if binding.where != DiveSimulation.STATION_BORE:
			continue
		for i in binding.keys.size():
			var key := KeyMap.label(binding.action, i) if binding.keys.size() > 1 else KeyMap.label(binding.action)
			assert_bool(shown.has(key)).override_failure_message("%s is on no control" % key).is_true()


func test_three_strips_and_a_click_on_one_selects_it() -> void:
	var habitat := await _seated()
	var view := _view(habitat)
	assert_int(view.marks.strip).is_equal(BoreMarks.COLUMN)
	var words := _words(habitat)
	for strip in BoreMarks.STRIPS:
		assert_str(words).contains(strip)

	assert_bool(_click(habitat, &"pick_assay")).is_true()
	assert_int(view.marks.strip).is_equal(BoreMarks.ASSAY)
	assert_bool(_click(habitat, &"pick_chambers")).is_true()
	assert_int(view.marks.strip).is_equal(BoreMarks.CHAMBERS)


func test_the_core_sample_plan_and_the_chambers_are_not_fitted() -> void:
	var habitat := await _seated()
	assert_str(_words(habitat)).contains("CORE SAMPLE PLAN")
	assert_str(_words(habitat)).contains("NOT FITTED")
	_click(habitat, &"pick_chambers")
	_run(habitat, STEP)

	assert_str("\n".join(_view(habitat).detail().texts())).contains("NOT FITTED")
	assert_bool(_view(habitat).detail().slices()[0].is_visible_in_tree()).is_false()


func test_clicking_the_zoomed_column_in_mark_a_mode_puts_mark_a_where_the_click_is() -> void:
	var habitat := await _seated()
	var view := _view(habitat)
	var sim: DiveSimulation = habitat.simulation()
	# Out of a click mode, a click on the zoomed Column places nothing.
	_click(habitat, &"mark_column_10")
	assert_bool(is_nan(view.marks.a)).is_true()

	assert_bool(_click(habitat, &"mark_0")).is_true()
	assert_str(view.marks.mode).is_equal(BoreMarks.MODE_A)
	var wanted := view.detail().slice_metres(10)
	assert_bool(_click(habitat, &"mark_column_10")).is_true()

	assert_float(BoreMarks.behind(sim, view.marks.a)).is_equal_approx(wanted, 0.001)
	# A later slice lies further toward the Tail.
	_click(habitat, &"mark_column_30")
	assert_float(BoreMarks.behind(sim, view.marks.b)).is_greater(BoreMarks.behind(sim, view.marks.a))


func test_the_zoomed_column_follows_the_arms_lock_and_names_what_it_is_locked_on() -> void:
	var habitat := await _seated()
	var view := _view(habitat)
	var sim: DiveSimulation = habitat.simulation()
	assert_str(_words(habitat)).contains("NOT LOCKED ON")

	var feature := _locked(habitat)
	_run(habitat, 3.0)
	await DiveTestKit.laid_out(self)
	var spot := view.spot_behind_head()
	var window := BoreDetail.zoom_window(sim, view.marks, spot)

	assert_bool(is_nan(spot)).is_false()
	assert_float(spot).is_between(window.x, window.y)
	# The spot is on the feature locked on to.
	assert_float(absf(spot - (sim.distance() - feature.at))).is_less_equal(feature.size_m)
	assert_str(_words(habitat)).contains("ARM LOCKED ON %s" % BorePanel.feature_name(feature).to_upper())


func test_the_zoomed_stretch_moves_down_the_bore_as_the_lock_does() -> void:
	var sim := _sim()
	var marks := BoreMarks.new()
	var near := BoreDetail.zoom_window(sim, marks, 4.0)
	var far := BoreDetail.zoom_window(sim, marks, 8.0)

	assert_float(far.x).is_greater(near.x)
	assert_float(far.y - far.x).is_equal_approx(near.y - near.x, 0.001)


func test_riding_the_arm_the_pair_is_held_beside_the_crew_on_their_right() -> void:
	var habitat := await _seated()
	var bore := DiveTestKit.station(habitat, "Bore Station")
	assert_bool(bore.is_held()).is_false()
	var feature := _locked(habitat)
	_run(habitat, 3.0)
	await DiveTestKit.laid_out(self)
	var arm: Arm = habitat._arm
	assert_bool(arm.riding()).is_true()

	assert_bool(bore.is_held()).is_true()
	var eye := arm.held_eye()
	var face := bore.face()
	var middle := face.transform * Vector3(face.bounds.get_center().x, face.bounds.get_center().y, 0.0)
	# Looking square at the Column from the Arm.
	var facing := BoreStation.facing_column(eye)
	var toward := facing.inverse() * (middle - eye.origin)
	# In front of the crew facing the Column and to their right, near enough
	# to read, and inside the room.
	assert_float(toward.z).is_less(0.0)
	assert_float(toward.x).is_greater(0.0)
	assert_float(toward.length()).is_less(2.0)
	for corner: float in [0.0, face.bounds.size.x]:
		var at := face.transform * Vector3(face.bounds.position.x + corner, 0.0, 0.0)
		assert_float(Vector2(at.x, at.y).length()).is_less(Habitat.OUTER_RADIUS)
		assert_float(Vector2(at.x, at.y).length()).is_greater(Habitat.BORE_RADIUS)
	# Its face turned to them.
	assert_float((eye.origin - face.transform.origin).dot(face.transform.basis.z)).is_greater(0.0)
	assert_object(feature).is_not_null()

	# Let go of the Arm: back at its place in the ring.
	var event := InputEventKey.new()
	event.physical_keycode = KeyMap.binding(&"arm").keys[0]
	event.pressed = true
	habitat._unhandled_input(event)
	_run(habitat, STEP * 2.0)
	assert_bool(bore.is_held()).is_false()


func test_in_a_glide_the_column_close_up_says_there_is_no_column() -> void:
	var habitat := DiveTestKit.staged_habitat(self)
	var sim: DiveSimulation = habitat.simulation()
	sim.plot_glide(300.0)
	sim.start_glide()
	_run(habitat, 1.0)
	_view(habitat).panel().refresh()

	assert_str(_words(habitat)).contains("No Column in the Bore")


# --- The rock's names on the zoom (#223) -----------------------------------------

func test_the_zoomed_column_names_the_rock_it_shows() -> void:
	var habitat := await _seated()
	var detail := _view(habitat).detail()
	var sim: DiveSimulation = habitat.simulation()
	var window := BoreDetail.zoom_window(sim, detail.marks, BorePanel.spot_of(sim, detail.spot_behind_head))
	var names := detail.zoom_rock_names()

	assert_int(names.size()).is_greater(0)
	var middle := sim.column_at((window.x + window.y) / 2.0)
	assert_array(Array(names)).contains([BorePanel.rock_name(middle)])


func test_a_run_too_narrow_for_its_name_goes_unnamed() -> void:
	var sim := _sim()
	var wide := BorePanel.rock_names(sim, Rect2(0.0, 0.0, 600.0, 100.0), 0.0, 5.0)
	var narrow := BorePanel.rock_names(sim, Rect2(0.0, 0.0, 40.0, 100.0), 0.0, 5.0)

	assert_int(wide.size()).is_greater(0)
	assert_int(narrow.size()).is_equal(0)
