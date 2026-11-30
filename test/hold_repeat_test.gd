# A control held down repeats as a held key does (#194): plain view logic.
extends GdUnitTestSuite


## The repeats over `seconds` held, in frames of `frame` seconds.
func _held(repeat: HoldRepeat, seconds: float, frame := 1.0 / 60.0) -> int:
	var count := 0
	for i in roundi(seconds / frame):
		count += repeat.step(frame, true)
	return count


func test_a_press_only_held_a_moment_does_not_repeat() -> void:
	var repeat := HoldRepeat.new()
	repeat.start()

	assert_int(_held(repeat, HoldRepeat.DELAY_S * 0.8)).is_equal(0)


func test_held_longer_it_repeats_more() -> void:
	var short := HoldRepeat.new()
	var long := HoldRepeat.new()
	short.start()
	long.start()

	var few := _held(short, HoldRepeat.DELAY_S * 2.0)
	var many := _held(long, HoldRepeat.DELAY_S * 4.0)

	assert_int(few).is_greater(0)
	assert_int(many).is_greater(few)


func test_the_repeats_do_not_hang_on_the_frame_rate() -> void:
	var smooth := HoldRepeat.new()
	var choppy := HoldRepeat.new()
	smooth.start()
	choppy.start()

	assert_int(_held(smooth, 2.0, 1.0 / 120.0)).is_equal(_held(choppy, 2.0, 1.0 / 20.0))


func test_let_go_it_stops_until_pressed_again() -> void:
	var repeat := HoldRepeat.new()
	repeat.start()
	_held(repeat, HoldRepeat.DELAY_S * 2.0)

	assert_int(repeat.step(1.0 / 60.0, false)).is_equal(0)
	assert_bool(repeat.holding()).is_false()
	assert_int(_held(repeat, HoldRepeat.DELAY_S * 3.0)).is_equal(0)


func test_never_pressed_it_never_repeats() -> void:
	assert_int(_held(HoldRepeat.new(), HoldRepeat.DELAY_S * 3.0)).is_equal(0)
