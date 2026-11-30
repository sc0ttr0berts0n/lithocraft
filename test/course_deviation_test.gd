# The deviation as the screens state it (ticket #65): the Drive's screen
# says it, and nothing while the Drive follows the Course; Navigation's one
# scope (#246) leaves it to the Drive and shows the same Course on its dials. The words are plain static code
# (CourseDeviation), tested directly; the screens through a staged Habitat.
extends GdUnitTestSuite


## A Habitat staged as a screenshot's is, the crew seated at the Drive.
func _staged(commands: Array) -> Node:
	var args := ["--look", "Drive", "--time", "3", "--out", "unused.png"]
	for command: String in commands:
		args.append_array(["--do", command])
	var habitat := DiveTestKit.staged_shot(self, args)
	await DiveTestKit.laid_out(self)
	return habitat


## Everything written on the screen of the Station with this name, and on
## a pair's right panel (the Drive's status lines are there, #195).
func _written(habitat: Node, station_name: String) -> String:
	var station := DiveTestKit.station(habitat, station_name)
	var words := station.screen().texts()
	if station.right_panel() and station.right_panel().instrument().has_method(&"texts"):
		words.append_array(station.right_panel().instrument().call(&"texts"))
	# Navigation's one screen (#246) writes on its one panel.
	for screen in station.screen().root().find_children("*", "NavigationScreen", true, false):
		words.append_array((screen as NavigationScreen).texts())
	return "\n".join(words)


func test_no_deviation_is_no_words() -> void:
	assert_str(CourseDeviation.text(0.0, 0.0)).is_empty()


func test_a_deviation_is_said_as_up_or_down_and_left_or_right() -> void:
	assert_str(CourseDeviation.text(-30.0, 0.0)).is_equal("30 deg up")
	assert_str(CourseDeviation.text(15.0, 0.0)).is_equal("15 deg down")
	assert_str(CourseDeviation.text(0.0, -45.0)).is_equal("45 deg left")
	assert_str(CourseDeviation.text(-30.0, 15.0)).is_equal("30 deg up, 15 deg right")


func test_following_the_course_neither_screen_says_the_drive_is_off_it() -> void:
	var habitat := await _staged(["0 set_power 1"])

	assert_str(CourseDeviation.of(habitat.simulation())).is_empty()
	assert_str(_written(habitat, "Drive")).contains("Following the Course")
	assert_str(_written(habitat, "Drive").to_lower()).not_contains("off course")
	assert_str(_written(habitat, "Navigation").to_lower()).not_contains("off the course")


func test_nudged_off_the_course_both_screens_state_the_same_deviation() -> void:
	# Off a Course that is not straight down, where heading means something.
	var habitat := await _staged(["0 set_power 1", "0 set_course 0 60", "1 nudge_pitch -1", "1 nudge_pitch -1", "2 nudge_heading 1"])

	var deviation := CourseDeviation.of(habitat.simulation())
	assert_str(deviation).contains("up").contains("right")
	assert_str(_written(habitat, "Drive")).contains("off Course: " + deviation)
	# Navigation states no deviation since its one scope (#246): the Drive does.
	assert_str(_written(habitat, "Navigation").to_lower()).not_contains("off the course")


func test_both_screens_write_the_same_course() -> void:
	var habitat := await _staged(["0 set_course 30 60", "1 nudge_pitch -1"])

	var sim: DiveSimulation = habitat.simulation()
	var course := "Course %03.0f  %+.0f deg" % [sim.course_heading(), sim.course_pitch()]
	assert_str(_written(habitat, "Drive")).contains(course)
	# Navigation's dials show the same Course (#246).
	var dials := DiveTestKit.station(habitat, "Navigation").screen().root().find_children("*", "CourseDial", true, false)
	assert_str((dials[0] as CourseDial).figure()).contains("%03d" % roundi(sim.course_heading()))
