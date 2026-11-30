# Navigation's drawing of the Sweep (SweepSpiral): how it places the rays.
# Assert relationships, never tuned constants (ADR 0001).
extends GdUnitTestSuite


## Rays of a whole Sweep begun at a narrow Beam's edge, as drawn on a unit disc.
func _drawn(from_deg: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for index in Sweep.rays():
		out.append(SweepSpiral.place(index, from_deg, Vector2.ZERO, 1.0))
	return out


func test_its_points_lie_about_evenly_over_the_disc_from_the_beam_s_edge_to_the_rim() -> void:
	var from := 10.0
	var inner := SweepSpiral.share_out(from)
	# Three rings of the disc between the Beam's edge and the rim, by radius.
	var edges: Array[float] = [inner, lerpf(inner, 1.0, 1.0 / 3.0), lerpf(inner, 1.0, 2.0 / 3.0), 1.0]
	var counts: Array[int] = [0, 0, 0]
	for at in _drawn(from):
		for i in 3:
			if at.length() >= edges[i] and at.length() < edges[i + 1]:
				counts[i] += 1
	var per: Array[float] = []
	for i in 3:
		per.append(counts[i] / (edges[i + 1] * edges[i + 1] - edges[i] * edges[i]))

	for i in range(1, 3):
		assert_float(per[i] / per[0]).is_between(0.9, 1.1)


func test_its_first_point_is_at_the_beam_s_edge_and_its_last_at_the_rim() -> void:
	var drawn := _drawn(20.0)

	assert_float(drawn[0].length()).is_between(SweepSpiral.share_out(20.0), SweepSpiral.share_out(21.0))
	assert_float(drawn[-1].length()).is_between(0.99, 1.0)


func test_further_off_the_axis_is_drawn_further_out() -> void:
	assert_float(SweepSpiral.share_out(0.0)).is_equal_approx(0.0, 1e-6)
	assert_float(SweepSpiral.share_out(60.0)).is_greater(SweepSpiral.share_out(30.0))
	assert_float(SweepSpiral.share_out(90.0)).is_equal_approx(1.0, 1e-6)
