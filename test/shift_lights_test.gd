# The Reactor's shift lights (#184, the developer's race-car shift lights):
# filling from the outside toward the middle as the Head nears a Boundary,
# all lit in the shift colour within the confinement time either side of the
# crossing, a miss flashing after; counted in confinement times, so a worn
# Head's are lit later and for less.
extends GdUnitTestSuite

const FRESH := 0.25


func test_with_no_boundary_the_lights_are_dark() -> void:
	assert_str(ShiftLights.reading(INF, FRESH).phase).is_equal(ShiftLights.DARK)
	assert_int(ShiftLights.reading(INF, FRESH).lit).is_equal(0)


func test_far_off_none_are_lit_and_nearer_more_are() -> void:
	var lit := []
	for seconds: float in [60.0, 6.0, 4.0, 2.0, 1.0, 0.5]:
		lit.append(ShiftLights.reading(seconds, FRESH).lit)
	assert_int(lit[0]).is_equal(0)
	for i in range(1, lit.size()):
		assert_int(lit[i]).is_greater_equal(lit[i - 1])
	assert_int(lit[-1]).is_greater(lit[1])
	# Never all before the window: all lit is the moment to Shift.
	assert_int(lit[-1]).is_less(ShiftLights.PAIRS)


func test_within_the_confinement_time_either_side_of_the_crossing_all_show_the_shift() -> void:
	for shown: Dictionary in [ShiftLights.reading(FRESH * 0.9, FRESH), ShiftLights.reading(0.0, FRESH),
			ShiftLights.reading(INF, FRESH, true, FRESH * 0.5)]:
		assert_str(shown.phase).is_equal(ShiftLights.SHIFT)
		assert_int(shown.lit).is_equal(ShiftLights.PAIRS)
	assert_str(ShiftLights.reading(FRESH * 1.5, FRESH).phase).is_equal(ShiftLights.FILLING)


func test_past_the_confinement_time_after_the_crossing_they_flash_a_miss() -> void:
	var miss := ShiftLights.reading(INF, FRESH, true, FRESH * 1.5)
	assert_str(miss.phase).is_equal(ShiftLights.MISS)
	var on := ShiftLights.colours(miss, 0.0)
	var off := ShiftLights.colours(miss, ShiftLights.BLINK_S * 1.5)
	assert_that(on[0]).is_equal(StationTheme.CAUTION_COLOUR)
	assert_that(off[0]).is_not_equal(on[0])


func test_a_worn_heads_shorter_confinement_time_lights_later_and_for_less() -> void:
	var worn := FRESH * 0.75
	# At the same countdown a worn Head shows fewer lit, or as few.
	var fewer := 0
	for seconds: float in [6.0, 4.0, 3.0, 2.0, 1.0, 0.5]:
		var fresh_lit: int = ShiftLights.reading(seconds, FRESH).lit
		var worn_lit: int = ShiftLights.reading(seconds, worn).lit
		assert_int(worn_lit).is_less_equal(fresh_lit)
		if worn_lit < fresh_lit:
			fewer += 1
	assert_int(fewer).is_greater(0)
	# And all lit for a shorter stretch: a countdown inside a fresh Head's
	# window but outside a worn one's.
	var between := (FRESH + worn) / 2.0
	assert_str(ShiftLights.reading(between, FRESH).phase).is_equal(ShiftLights.SHIFT)
	assert_str(ShiftLights.reading(between, worn).phase).is_equal(ShiftLights.FILLING)
	assert_str(ShiftLights.reading(INF, worn, true, between).phase).is_equal(ShiftLights.MISS)


func test_the_lights_fill_from_the_outside_toward_the_middle() -> void:
	var colours := ShiftLights.colours({phase = ShiftLights.FILLING, lit = 2}, 0.0)
	var count := 2 * ShiftLights.PAIRS
	assert_int(colours.size()).is_equal(count)
	for i in count:
		var outer := mini(i, count - 1 - i) < 2
		assert_bool(colours[i] == StationTheme.NOW_COLOUR).is_equal(outer)
	var shift := ShiftLights.colours({phase = ShiftLights.SHIFT, lit = ShiftLights.PAIRS}, 0.0)
	for colour in shift:
		assert_that(colour).is_equal(StationTheme.ENGAGED_COLOUR)


func test_the_lights_take_over_from_the_track_only_for_the_last_seconds() -> void:
	assert_bool(ShiftLights.takes_over(ShiftLights.reading(60.0, FRESH))).is_false()
	assert_bool(ShiftLights.takes_over(ShiftLights.reading(30.0, FRESH))).is_false()
	assert_bool(ShiftLights.takes_over(ShiftLights.reading(INF, FRESH, true, 10.0))).is_true()
	# They take over exactly when the first pair lights, before the window
	# opens: the track until then (#241: the last few seconds, not the 30 s
	# warning's).
	var first := 0.0
	for tenths in range(300, 0, -1):
		var shown := ShiftLights.reading(tenths / 10.0, FRESH)
		assert_bool(ShiftLights.takes_over(shown)).is_equal(shown.lit > 0)
		if first == 0.0 and shown.lit > 0:
			first = tenths / 10.0
	assert_float(first).is_greater(FRESH)
	assert_float(first).is_less(30.0)
	# A worn Head's take over later.
	var first_fresh := 0.0
	var first_worn := 0.0
	for tenths in range(300, 0, -1):
		var seconds := tenths / 10.0
		if first_fresh == 0.0 and ShiftLights.takes_over(ShiftLights.reading(seconds, FRESH)):
			first_fresh = seconds
		if first_worn == 0.0 and ShiftLights.takes_over(ShiftLights.reading(seconds, FRESH * 0.75)):
			first_worn = seconds
	assert_float(first_worn).is_less(first_fresh)
