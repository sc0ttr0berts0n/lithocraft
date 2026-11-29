# The Bore Station's analysis head and its laser spot seen on the glass
# (#193): a real Habitat, stepped by hand, the crew locking on from the Arm
# as lock_on_test.gd does. Asserts relationships, never tuned constants
# (ADR 0001).
extends GdUnitTestSuite

const Habitat := preload("res://view/habitat.gd")
const STEP := 1.0 / 60.0
## The First dive's iron concretions lie just above this depth: starting this
## far down puts them some metres behind the Head, in the Habitat's stretch of
## the Bore. A test value, as lock_on_test.gd's.
const PAST_THE_CONCRETIONS := 131.5


func _habitat() -> Node3D:
	var habitat := DiveTestKit.staged_habitat(self)
	var sim: DiveSimulation = habitat.simulation()
	sim.start_below(PAST_THE_CONCRETIONS)
	sim.set_power(0.0)
	habitat.seat_at(DiveSimulation.STATION_BORE)
	_run(habitat, 0.5)
	return habitat


func _run(habitat: Node3D, seconds: float) -> void:
	for i in int(seconds / STEP):
		habitat._physics_process(STEP)


func _feature(habitat: Node3D) -> ColumnFeature:
	var in_column: Array[ColumnFeature] = habitat.simulation().features_in_column()
	assert_array(in_column).is_not_empty()
	return in_column[0]


func _on_the_column(habitat: Node3D, feature: ColumnFeature) -> Vector3:
	var sim: DiveSimulation = habitat.simulation()
	var a: float = habitat.column_strip().features_face * TAU
	return Vector3(cos(a), sin(a), 0.0) * Habitat.COLUMN_RADIUS \
			+ Vector3(0.0, 0.0, Habitat.column_z(sim.distance() - feature.at))


func _radius(point: Vector3) -> float:
	return Vector2(point.x, point.y).length()


func test_with_nothing_locked_on_the_head_rides_the_rail_and_its_spot_is_off() -> void:
	var habitat := _habitat()
	var head: AnalysisHead = habitat.analysis_head()

	assert_bool(head.spot_shown()).is_false()
	# On the Arm's rail, outside the glass.
	assert_float(_radius(head.head_position())).is_greater(Habitat.BORE_RADIUS)
	assert_float(head.head_position().z).is_equal_approx(habitat._arm.rail_z(), 0.0001)


func test_locked_on_and_alongside_the_spot_lies_on_the_feature_through_the_glass() -> void:
	var habitat := _habitat()
	var head: AnalysisHead = habitat.analysis_head()
	var feature := _feature(habitat)
	habitat.look_onto(_on_the_column(habitat, feature))
	habitat.lock_on_under_dot()
	_run(habitat, 3.0)
	assert_bool(habitat.simulation().observing_alongside()).is_true()

	assert_bool(head.spot_shown()).is_true()
	var on_feature := _on_the_column(habitat, feature)
	assert_float(head.spot_position().distance_to(on_feature)).is_less(0.05)
	# The head is outside the glass and aims in through it at the spot.
	assert_float(_radius(head.head_position())).is_greater(Habitat.BORE_RADIUS)
	var toward := (head.spot_position() - head.head_position()).normalized()
	assert_float(head.aim().dot(toward)).is_greater(0.99)
	# Off to one side of the face, so it is not in the crew's line of sight.
	var head_round := Vector2(head.head_position().x, head.head_position().y)
	var face_round := Vector2(on_feature.x, on_feature.y)
	assert_float(absf(head_round.angle_to(face_round))).is_greater(0.1)

	# Letting go switches the spot off.
	habitat.look_onto(_on_the_column(habitat, _feature(habitat)))
	habitat.lock_on_under_dot()
	_run(habitat, 0.1)
	assert_bool(head.spot_shown()).is_false()


func test_the_spark_flares_at_each_shot_and_fades_between() -> void:
	var shot := 1.0 / AnalysisHead.SHOT_RATE
	assert_float(AnalysisHead.spark_at(-1.0)).is_equal(0.0)
	assert_float(AnalysisHead.spark_at(0.0)).is_greater(AnalysisHead.spark_at(shot * 0.5))
	assert_float(AnalysisHead.spark_at(shot)).is_greater(AnalysisHead.spark_at(shot * 0.99))
