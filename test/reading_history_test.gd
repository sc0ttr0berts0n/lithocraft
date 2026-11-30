# A reading's recent past as a close-up plots it (ReadingHistory, #223): view
# state of a short fixed length, sampled on dive time. Relationships, never
# tuned values.
extends GdUnitTestSuite


func test_a_sample_is_taken_once_per_sample_time_however_often_it_is_noted() -> void:
	var history := ReadingHistory.new()
	var t := 0.0
	while t < 10.0 * ReadingHistory.SAMPLE_S - 0.001:
		history.note(t, t)
		t += 1.0 / 60.0

	assert_int(history.size()).is_equal(10)


func test_it_keeps_only_its_fixed_length_newest_last() -> void:
	var history := ReadingHistory.new()
	var count := ReadingHistory.LENGTH + 25
	for i in count:
		history.note(i * ReadingHistory.SAMPLE_S, float(i))

	var kept := history.values()
	assert_int(kept.size()).is_equal(ReadingHistory.LENGTH)
	assert_float(kept[kept.size() - 1]).is_equal(float(count - 1))
	assert_float(kept[0]).is_equal(float(count - ReadingHistory.LENGTH))
	for i in range(1, kept.size()):
		assert_float(kept[i]).is_greater(kept[i - 1])


func test_a_new_dive_starts_the_history_again() -> void:
	var history := ReadingHistory.new()
	for i in 20:
		history.note(100.0 + i * ReadingHistory.SAMPLE_S, 5.0)
	history.note(0.0, 1.0)

	assert_int(history.size()).is_equal(1)
	assert_float(history.values()[0]).is_equal(1.0)


func test_higher_values_plot_higher_unless_the_plot_is_turned_over() -> void:
	var history := ReadingHistory.new()
	history.note(0.0, 0.0)
	history.note(1.0, 0.0)
	var box := Rect2(0.0, 0.0, 200.0, 100.0)

	assert_float(history.place(0, 8.0, box, 0.0, 10.0).y).is_less(history.place(0, 2.0, box, 0.0, 10.0).y)
	assert_float(history.place(0, 8.0, box, 10.0, 0.0).y).is_greater(history.place(0, 2.0, box, 10.0, 0.0).y)
	# Older samples lie further left.
	assert_float(history.place(0, 1.0, box, 0.0, 10.0).x).is_less(history.place(1, 1.0, box, 0.0, 10.0).x)


func test_the_span_is_the_least_and_most_kept() -> void:
	var history := ReadingHistory.new()
	for i in 5:
		history.note(i * ReadingHistory.SAMPLE_S, [3.0, 7.0, 1.0, 4.0, 2.0][i])

	assert_vector(history.span()).is_equal(Vector2(1.0, 7.0))
