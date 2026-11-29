# The mouse's sensitivity (#173, the play test's finding 20): set on the start
# menu, kept between runs (PlayerSettings, in a file of the user's), and how
# far the same mouse travel turns the crew's look. Each test keeps its own
# settings file, never the player's.
extends GdUnitTestSuite

const ACROSS := Vector2(120, 0)
const DOWN := Vector2(0, 80)

var _path := ""


func before_test() -> void:
	_path = "user://test_settings_%d.cfg" % Time.get_ticks_usec()


func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_path))


func _held_crew(sensitivity: float) -> CrewMember:
	var crew: CrewMember = auto_free(CrewMember.new())
	crew.sensitivity = sensitivity
	crew.hold(GimballedStation.pose_for(Vector3(0, -2.2, 0), Basis()), GimballedStation.pose_look(), 0.0)
	return crew


## How far the look turned, radians, for this mouse travel.
func _turned(sensitivity: float, relative: Vector2) -> float:
	var crew := _held_crew(sensitivity)
	var before := -crew.view().basis.z
	crew.look(relative)
	return before.angle_to(-crew.view().basis.z)


func test_with_nothing_kept_the_sensitivity_is_the_default() -> void:
	assert_float(PlayerSettings.mouse_sensitivity(_path)).is_equal(PlayerSettings.SENSITIVITY_DEFAULT)


func test_a_sensitivity_set_is_kept_for_the_next_run() -> void:
	var lower := PlayerSettings.SENSITIVITY_DEFAULT * 0.5
	PlayerSettings.set_mouse_sensitivity(lower, _path)

	# A fresh read of the file, as the next run makes.
	assert_float(PlayerSettings.mouse_sensitivity(_path)).is_equal_approx(lower, 0.0001)
	PlayerSettings.set_mouse_sensitivity(lower * 3.0, _path)
	assert_float(PlayerSettings.mouse_sensitivity(_path)).is_equal_approx(lower * 3.0, 0.0001)


func test_a_sensitivity_is_held_within_its_least_and_most() -> void:
	assert_float(PlayerSettings.set_mouse_sensitivity(0.0, _path)).is_greater(0.0)
	assert_float(PlayerSettings.mouse_sensitivity(_path)).is_equal(PlayerSettings.SENSITIVITY_LEAST)
	PlayerSettings.set_mouse_sensitivity(1000.0, _path)
	assert_float(PlayerSettings.mouse_sensitivity(_path)).is_equal(PlayerSettings.SENSITIVITY_MOST)


func test_a_file_that_is_not_settings_gives_the_default() -> void:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string("not a settings file [[[")
	file.close()

	assert_float(PlayerSettings.mouse_sensitivity(_path)).is_equal(PlayerSettings.SENSITIVITY_DEFAULT)


func test_a_lower_sensitivity_turns_the_look_less_for_the_same_mouse_travel() -> void:
	for travel: Vector2 in [ACROSS, DOWN]:
		assert_float(_turned(0.5, travel)).is_less(_turned(1.0, travel))
		assert_float(_turned(1.0, travel)).is_less(_turned(2.0, travel))


func test_turning_the_look_onto_a_point_lands_on_it_at_any_sensitivity() -> void:
	for sensitivity: float in [PlayerSettings.SENSITIVITY_LEAST, 1.0, PlayerSettings.SENSITIVITY_MOST]:
		var crew := _held_crew(sensitivity)
		var eye := crew.view()
		var point := eye.origin + eye.basis * Vector3(0.4, -0.3, -2.0)

		crew.look_onto(point)

		var toward := (point - crew.view().origin).normalized()
		assert_float(toward.dot(-crew.view().basis.z)).is_greater(0.9999)


func test_the_start_menu_writes_the_sensitivity_as_a_multiple() -> void:
	assert_str(StartMenu.sensitivity_words(0.5)).contains("0.5")
	assert_str(StartMenu.sensitivity_words(1.25)).contains("1.25")
