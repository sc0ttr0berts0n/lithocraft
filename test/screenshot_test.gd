# Tests at the screenshot tool's seam (tools/screenshot/shot_plan.gd): the
# arguments of one shot in, a Habitat staged for it out, read through the
# Habitat's simulation. The picture itself needs a window, so it is checked
# by running the tool (docs/conventions/running-and-testing.md, "Ad-hoc
# checks"), not here. The last tests are a sheet's (shot_sheet.gd): a list of
# named shots in, their plans and where each tile goes on the sheet out.
extends GdUnitTestSuite


func _plan(args: Array) -> ShotPlan:
	return ShotPlan.parse(PackedStringArray(args + ["--out", "unused.png"]))


## The Habitat of the shot these arguments ask for, staged and in the tree.
func _staged(args: Array) -> Node:
	return DiveTestKit.staged_shot(self, args + ["--out", "unused.png"])


func test_a_shot_runs_the_named_scenario_to_its_time_with_the_crew_at_the_station() -> void:
	var habitat := _staged(["--scenario", "First dive", "--look", "Drive", "--time", "3"])

	var sim: DiveSimulation = habitat.simulation()
	assert_str(sim.scenario_title()).is_equal(Scenario.first_dive().title)
	assert_float(sim.dive_time()).is_equal_approx(3.0, 2.0 * ShotPlan.STEP)
	assert_bool(sim.attended(DiveSimulation.STATION_DRIVE)).is_true()
	assert_bool(sim.attended(DiveSimulation.STATION_REACTOR)).is_false()


func test_a_scenario_is_found_by_its_title_however_it_is_spaced() -> void:
	var habitat := _staged(["--scenario", "shift-drill", "--look", "Reactor", "--time", "0"])

	assert_str(habitat.simulation().scenario_title()).is_equal(Scenario.shift_drill().title)


func test_a_command_acts_from_its_time_on() -> void:
	var early := _staged(["--look", "Drive", "--time", "6", "--do", "1 set_power 1"])
	var late := _staged(["--look", "Drive", "--time", "6", "--do", "5 set_power 1"])
	var never := _staged(["--look", "Drive", "--time", "6"])

	assert_float(early.simulation().depth()).is_greater(late.simulation().depth())
	assert_float(late.simulation().depth()).is_greater(never.simulation().depth())


func test_commands_are_sent_in_time_order_whatever_order_they_are_given_in() -> void:
	var habitat := _staged(["--look", "Navigation", "--time", "3",
			"--do", "2 set_course 90 0", "--do", "1 set_course 45 0"])

	assert_float(habitat.simulation().course_heading()).is_equal(90.0)


func test_commands_for_the_same_time_are_sent_in_the_order_given() -> void:
	var up := _staged(["--look", "Drive", "--time", "1",
			"--do", "1 set_power 0.2", "--do", "1 set_power 0.7"])
	var down := _staged(["--look", "Drive", "--time", "1",
			"--do", "1 set_power 0.7", "--do", "1 set_power 0.2"])

	assert_float(up.simulation().power()).is_greater(down.simulation().power())


func test_a_command_that_needs_the_crew_at_a_station_works_seated_there() -> void:
	var override := ["--time", "2", "--do", "1 nudge_pitch -1"]
	var at_the_drive := _staged(["--look", "Drive"] + override)
	var elsewhere := _staged(["--look", "Thermal"] + override)

	assert_bool(at_the_drive.simulation().overriding()).is_true()
	assert_bool(elsewhere.simulation().overriding()).is_false()


func test_the_same_shot_twice_stages_the_same_dive() -> void:
	var shot := ["--look", "Drive", "--time", "20", "--do", "0 set_power 1",
			"--do", "5 set_course 30 60", "--do", "8 set_autopilot thermal true"]
	var first: DiveSimulation = _staged(shot).simulation()
	var second: DiveSimulation = _staged(shot).simulation()

	assert_float(first.depth()).is_greater(0.0)
	assert_float(second.depth()).is_equal(first.depth())
	assert_float(second.heading_degrees()).is_equal(first.heading_degrees())
	assert_float(second.vessel_temperature()).is_equal(first.vessel_temperature())


func test_the_room_s_lights_have_faded_as_play_would_by_the_shot_s_time() -> void:
	# #201: the lights fade on the view's frames, and a shot drew only a few of
	# them, so "Habitat dimmed by Quiet Ship" showed a lit room.
	var lit: Node = _staged(["--look", "crew", "--time", "30", "--do", "0 set_power 1"])
	var shed: Node = _staged(["--look", "crew", "--time", "30", "--do", "0 set_power 1",
			"--do", "20 set_quiet_ship true"])
	var shed_sim: DiveSimulation = shed.simulation()

	assert_float(HabitatLights.lit_share(shed_sim)).is_less(HabitatLights.lit_share(lit.simulation()))
	assert_float(shed.room_lights().level()).is_equal_approx(HabitatLights.lit_share(shed_sim), 0.001)
	assert_float(lit.room_lights().level()).is_equal_approx(HabitatLights.lit_share(lit.simulation()), 0.001)


func test_time_is_dive_time_so_a_skip_counts_for_what_it_ran() -> void:
	var habitat := _staged(["--look", "Reactor", "--time", "62", "--do", "1 debug_skip 60"])

	assert_float(habitat.simulation().dive_time()).is_equal_approx(62.0, 2.0 * ShotPlan.STEP)


func test_a_shot_after_the_dive_has_ended_is_still_reached() -> void:
	var habitat := _staged(["--look", "Drive", "--time", "3", "--do", "1 debug_surface"])

	assert_bool(habitat.simulation().surfaced()).is_true()


func test_a_debug_command_the_simulation_refuses_fails_the_shot() -> void:
	var plan := _plan(["--look", "Drive", "--time", "3", "--do", "1 debug_surface",
			"--do", "2 debug_skip 10"])
	var habitat: Node = auto_free(plan.make_habitat())
	add_child(habitat)

	assert_str(plan.stage(habitat)).contains("debug_skip")


func test_the_screen_space_layer_is_hidden_unless_asked_for() -> void:
	var clean := _staged(["--look", "Drive", "--time", "0"])
	var with_notice := _staged(["--look", "Drive", "--time", "0", "--overlay"])

	assert_bool(clean.get_node("Overlay").visible).is_false()
	assert_bool(with_notice.get_node("Overlay").visible).is_true()
	assert_bool(with_notice.get_node("%DiveView").visible).is_false()


func test_the_checklist_panel_is_shown_when_asked_for_and_the_orders_are_left_unread() -> void:
	var plain := _staged(["--look", "Drive", "--time", "1"])
	var with_checklist := _staged(["--look", "Drive", "--time", "1", "--checklist"])

	assert_bool((plain.get(&"_checklist") as ChecklistPanel).is_visible_in_tree()).is_false()
	assert_bool((with_checklist.get(&"_checklist") as ChecklistPanel).is_visible_in_tree()).is_true()
	assert_bool(with_checklist.get_node("%DiveView").visible).is_false()
	# Opening it in a shot is not the crew pressing Tab: the dive is as staged.
	assert_str(DiveTestKit.step_state(with_checklist.simulation(), &"read_orders")).is_equal(DiveSimulation.STEP_PENDING)


func test_a_station_is_seen_through_the_crews_eyes_and_the_bore_from_outside_it() -> void:
	var seated := _staged(["--look", "Thermal", "--time", "1"])
	var seated_camera := seated.get_viewport().get_camera_3d()
	var seated_to_pivot := seated_camera.global_position.distance_to(
			DiveTestKit.station_pivot("Thermal"))
	seated.free()
	var bore := _staged(["--look", "bore", "--time", "1"])
	var bore_camera := bore.get_viewport().get_camera_3d()

	assert_float(seated_to_pivot).is_less(1.5)
	assert_float(bore_camera.global_position.distance_to(ShotPlan.bore_eye())).is_less(0.01)
	# Clear of every Station, and looking at the Column on the Bore's axis.
	for place in DiveTestKit.station_places():
		assert_float(bore_camera.global_position.distance_to(
				DiveTestKit.station_pivot(DiveTestKit.station_name(place)))).is_greater(1.0)
	var eye := bore_camera.global_position
	var to_axis := Vector3(-eye.x, -eye.y, 0.0).normalized()
	assert_float((-bore_camera.global_basis.z).dot(to_axis)).is_greater(0.999)
	# Level with the ring of Stations, where the crew work and the Column's
	# features pass the Bore Station.
	assert_float(eye.z).is_equal_approx(DiveTestKit.station_pivot("Bore Station").z, 0.001)
	# And it goes with the ring when the ring has slid to the Tail end.
	assert_float(ShotPlan.bore_eye(1.0).z).is_equal_approx(ShotPlan.Habitat.ring_z(1.0), 0.001)
	assert_float(ShotPlan.bore_eye(1.0).z).is_greater(eye.z)


## The Bore Station's name in the simulation is &"bore", which is also what
## --look calls the Bore: the two are different looks.
func test_the_bore_station_is_seen_seated_at_it_not_as_the_bore() -> void:
	var seated := _staged(["--look", "Bore Station", "--time", "1"])
	var camera := seated.get_viewport().get_camera_3d()

	assert_bool(seated.simulation().attended(DiveSimulation.STATION_BORE)).is_true()
	assert_float(camera.global_position.distance_to(DiveTestKit.station_pivot("Bore Station"))).is_less(1.5)
	seated.free()
	var bore := _staged(["--look", "bore", "--time", "1"])
	assert_bool(bore.simulation().attended(DiveSimulation.STATION_BORE)).is_false()
	assert_array(Array(ShotPlan._look_names())).contains(["bore", "crew"])


func test_arguments_that_make_no_shot_say_why() -> void:
	var shot := ["--look", "Drive", "--time", "5"]
	for wrong in [
		["--look", "Drive"],
		["--time", "5"],
		["--look", "Galley", "--time", "5"],
		["--look", "Drive", "--time", "soon"],
		shot + ["--scenario", "Second dive"],
		shot + ["--do", "set_power 1"],
		shot + ["--do", "1 fly_home"],
		shot + ["--do", "1 _step 1"],
		shot + ["--do", "1 set_power"],
		shot + ["--do", "1 set_power 1 2"],
		shot + ["--do", "6 set_power 1"],
		shot + ["--zoom", "2"],
		shot + ["--scenario"],
	]:
		assert_str(_plan(wrong).error).override_failure_message(
				"no error for %s" % [wrong]).is_not_empty()
	assert_str(_plan(shot).error).is_empty()


func test_the_bore_station_is_a_station_and_not_the_view_into_the_bore() -> void:
	var seated := _staged(["--look", "Bore Station", "--time", "1"])
	var camera := seated.get_viewport().get_camera_3d()

	assert_bool(seated.simulation().attended(DiveSimulation.STATION_BORE)).is_true()
	assert_float(camera.global_position.distance_to(
			DiveTestKit.station_pivot("Bore Station"))).is_less(1.5)


func test_the_column_is_seen_from_the_bore_station_turned_round_to_it() -> void:
	var seated := _staged(["--look", "Bore Station", "--time", "1"])
	var seat := seated.get_viewport().get_camera_3d().global_position
	seated.free()
	var turned := _staged(["--look", "column", "--time", "1"])
	var camera := turned.get_viewport().get_camera_3d()

	# The crew's own eyes at the Bore Station, looking square at the Bore's
	# axis instead of the screen.
	assert_bool(turned.simulation().attended(DiveSimulation.STATION_BORE)).is_true()
	assert_float(camera.global_position.distance_to(seat)).is_less(0.01)
	var to_axis := Vector3(-seat.x, -seat.y, 0.0).normalized()
	assert_float((-camera.global_basis.z).dot(to_axis)).is_greater(0.999)


func test_a_look_can_be_tilted_up_and_turned_from_where_the_eyes_are() -> void:
	var plain := _staged(["--look", "crew", "--time", "1"])
	var plain_camera := plain.get_viewport().get_camera_3d()
	var eye := plain_camera.global_position
	var ahead := -plain_camera.global_basis.z
	var up := plain_camera.global_basis.y
	var right := plain_camera.global_basis.x
	plain.free()
	var tilted := _staged(["--look", "crew", "--time", "1", "--tilt", "60"])
	var tilted_camera := tilted.get_viewport().get_camera_3d()
	var tilted_eye := tilted_camera.global_position
	var tilted_ahead := -tilted_camera.global_basis.z
	tilted.free()
	var turned := _staged(["--look", "crew", "--time", "1", "--turn", "90"])
	var turned_camera := turned.get_viewport().get_camera_3d()

	# The same eyes, looking up the room's height...
	assert_float(tilted_eye.distance_to(eye)).is_less(0.01)
	assert_float(tilted_ahead.dot(up)).is_greater(0.8)
	assert_float(tilted_ahead.dot(ahead)).is_greater(0.4)
	# ...or round to the crew's right, still level.
	assert_float(turned_camera.global_position.distance_to(eye)).is_less(0.01)
	assert_float((-turned_camera.global_basis.z).dot(right)).is_greater(0.999)
	assert_float(turned_camera.global_basis.y.dot(up)).is_greater(0.999)


func test_a_tilt_or_turn_that_is_not_a_number_of_degrees_makes_no_shot() -> void:
	assert_str(_plan(["--look", "crew", "--time", "1", "--tilt", "up"]).error).is_not_empty()
	assert_str(_plan(["--look", "crew", "--time", "1", "--turn", "left"]).error).is_not_empty()


## Looking at one Station while another is worked: attended in the same
## moment, before its command.
func test_a_station_attended_at_the_same_time_takes_its_command_while_another_is_looked_at() -> void:
	var habitat := _staged(["--look", "Navigation", "--time", "2",
			"--do", "1 set_attended drive true", "--do", "1 nudge_pitch -1"])

	assert_bool(habitat.simulation().overriding()).is_true()
	assert_bool(habitat.simulation().attended(DiveSimulation.STATION_DRIVE)).is_false()


## The view of the Station of this name in a staged Habitat.
func _view(habitat: Node, station_name: String) -> StationView:
	for view: StationView in habitat.get(&"_views"):
		if view.station.station_name == station_name:
			return view
	return null


func test_a_key_pressed_at_a_station_shows_its_result_in_the_shot() -> void:
	var plain := _staged(["--look", "Reactor", "--time", "2"])
	var power_tab := _staged(["--look", "Reactor", "--time", "2", "--key", "1 reactor_tab"])

	assert_that(_view(plain, "Reactor").get(&"_display").tab).is_equal(PlasmaDisplay.TAB_DIAL)
	assert_that(_view(power_tab, "Reactor").get(&"_display").tab).is_equal(PlasmaDisplay.TAB_POWER)


func test_a_keyless_command_with_its_index_is_pressed_as_a_click_on_its_control_would() -> void:
	var habitat := _staged(["--look", "Thermal", "--time", "2", "--key", "1 thermal_strip 1"])

	assert_int(_view(habitat, "Thermal").get(&"selected")).is_equal(ThermalStrips.SPLIT)


func test_a_key_that_acts_on_the_dive_acts_from_its_time_on() -> void:
	var early := _staged(["--look", "Thermal", "--time", "6", "--do", "0 set_power 1",
			"--key", "1 heat_split 1", "--key", "1 heat_split 1"])
	var never := _staged(["--look", "Thermal", "--time", "6", "--do", "0 set_power 1"])

	assert_float(early.simulation().heat_split()).is_greater(never.simulation().heat_split())


func test_keys_and_commands_for_the_same_time_are_sent_in_the_order_given() -> void:
	# The link's key starts a stopped link and stops a running one.
	var stopped_first := _staged(["--look", "Comms", "--time", "2",
			"--do", "1 set_uploading false", "--key", "1 link"])
	var pressed_first := _staged(["--look", "Comms", "--time", "2",
			"--key", "1 link", "--do", "1 set_uploading false"])

	assert_bool(stopped_first.simulation().uploading()).is_true()
	assert_bool(pressed_first.simulation().uploading()).is_false()


func test_a_key_that_makes_no_shot_says_why() -> void:
	var shot := ["--look", "Thermal", "--time", "5"]
	for wrong in [
		shot + ["--key", "thermal_strip"],
		shot + ["--key", "1 fly_home"],
		shot + ["--key", "1 thermal_strip one"],
		shot + ["--key", "1 thermal_strip 1 2"],
		shot + ["--key", "6 thermal_strip 1"],
		shot + ["--key"],
	]:
		assert_str(_plan(wrong).error).override_failure_message(
				"no error for %s" % [wrong]).is_not_empty()
	assert_str(_plan(shot + ["--key", "1 thermal_strip 1"]).error).is_empty()


const LIST := """# The Drive at rest and under way.
at rest: --look Drive --time 2

under way: --look Drive --time 2 --do "0 set_power 1"
the column: --scenario shift-drill --look column --time 1
"""
const SHOT_SIZE := Vector2i(1152, 648)


func test_a_list_gives_its_named_shots_in_the_order_of_its_lines() -> void:
	var sheet := ShotSheet.of(LIST)

	assert_str(sheet.error).is_empty()
	assert_array(sheet.shots.map(func(shot: Dictionary) -> String: return shot.name)).is_equal(
			["at rest", "under way", "the column"])
	assert_str(sheet.shots[2].plan.scenario.title).is_equal(Scenario.shift_drill().title)
	assert_bool(sheet.shots[2].plan.look == ShotPlan.LOOK_COLUMN).is_true()


func test_a_line_of_a_list_is_the_shot_its_arguments_make_alone() -> void:
	var sheet := ShotSheet.of(LIST)
	var listed: Node = auto_free(sheet.shots[1].plan.make_habitat())
	add_child(listed)
	assert_str(sheet.shots[1].plan.stage(listed)).is_empty()
	var alone := _staged(["--look", "Drive", "--time", "2", "--do", "0 set_power 1"])
	var at_rest := _staged(["--look", "Drive", "--time", "2"])

	assert_float(listed.simulation().depth()).is_equal(alone.simulation().depth())
	assert_float(listed.simulation().depth()).is_greater(at_rest.simulation().depth())


func test_a_list_that_makes_no_sheet_says_why_and_names_the_shot_at_fault() -> void:
	var good := "first: --look Drive --time 1\n"
	for wrong: Array in [
		["second: --look Galley --time 1", "second"],
		["second: --look Drive", "second"],
		["second: --look Drive --time 1 --do \"0 set_power 1", "second"],
		["second: --look Drive --time 1 --out second.png", "second"],
		["first: --look Thermal --time 1", "first"],
		["--look Drive --time 1", "line 2"],
		[": --look Drive --time 1", "line 2"],
	]:
		assert_str(ShotSheet.of(good + wrong[0]).error).override_failure_message(
				"no error naming %s for: %s" % [wrong[1], wrong[0]]).contains(wrong[1])
	assert_str(ShotSheet.of("# nothing yet\n\n").error).is_not_empty()
	assert_str(ShotSheet.of(good).error).is_empty()


func test_the_tools_arguments_for_a_sheet_that_make_none_say_why() -> void:
	for wrong in [
		["--sheet", "res://no/such/list.shots", "--out", "sheet.png"],
		["--sheet", "res://project.godot"],
		["--sheet", "res://project.godot", "--out", "sheet.png", "--look", "Drive"],
		["--sheet", "res://project.godot", "--out", "sheet.png", "--columns", "0"],
		["--sheet", "res://project.godot", "--out", "sheet.png", "--tile", "wide"],
	]:
		assert_str(ShotSheet.parse(PackedStringArray(wrong)).error).override_failure_message(
				"no error for %s" % [wrong]).is_not_empty()


func test_every_tile_has_its_own_place_on_the_sheet_under_its_own_label() -> void:
	var sheet := ShotSheet.of("\n".join(range(7).map(func(n: int) -> String: return "shot %d: --look Drive --time 1" % n)))
	sheet.lay_out(SHOT_SIZE)

	var whole := Rect2i(Vector2i.ZERO, sheet.size())
	var taken: Array[Rect2i] = []
	for i in sheet.shots.size():
		var label := sheet.label_rect(i)
		var tile := sheet.tile_rect(i)
		assert_bool(tile.size == sheet.tile).is_true()
		# The label rests on its own tile, as wide as it.
		assert_int(label.end.y).is_equal(tile.position.y)
		assert_int(label.position.x).is_equal(tile.position.x)
		assert_int(label.size.x).is_equal(tile.size.x)
		for rect: Rect2i in [label, tile]:
			assert_bool(whole.encloses(rect)).is_true()
			for other in taken:
				assert_bool(rect.intersects(other)).is_false()
			taken.append(rect)


func test_a_tile_is_its_shot_scaled_down_never_up_and_keeps_its_shape() -> void:
	var sheet := ShotSheet.of(LIST)
	sheet.lay_out(SHOT_SIZE)
	var usual := sheet.tile
	sheet.tile_width = SHOT_SIZE.x * 2
	sheet.lay_out(SHOT_SIZE)

	assert_int(usual.x).is_less(SHOT_SIZE.x)
	assert_float(float(usual.x) / usual.y).is_equal_approx(float(SHOT_SIZE.x) / SHOT_SIZE.y, 0.01)
	assert_bool(sheet.tile == SHOT_SIZE).is_true()


func test_more_columns_make_a_wider_and_shorter_sheet() -> void:
	var sizes := {}
	for columns: int in [1, 3, 5]:
		var sheet := ShotSheet.of(LIST)
		sheet.columns = columns
		sheet.lay_out(SHOT_SIZE)
		sizes[columns] = sheet.size()

	assert_int(sizes[3].x).is_greater(sizes[1].x)
	assert_int(sizes[3].y).is_less(sizes[1].y)
	# More columns than shots leave no empty ones.
	assert_bool(sizes[5] == sizes[3]).is_true()


func test_a_sheet_too_big_for_a_gpu_texture_says_so_and_a_small_one_does_not() -> void:
	var many := ShotSheet.of("\n".join(range(100).map(func(n: int) -> String: return "shot %d: --look Drive --time 1" % n)))
	many.lay_out(SHOT_SIZE)
	var few := ShotSheet.of(LIST)
	few.lay_out(SHOT_SIZE)

	assert_str(many.too_big()).contains("split")
	assert_str(few.too_big()).is_empty()
