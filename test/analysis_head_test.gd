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
## How far out from its middle a chain link and the rail's tube reach,
## metres (ArmView draws them), each a little over.
const _LINK_REACH := 0.04
const _RAIL_REACH := 0.035


func _habitat(below := PAST_THE_CONCRETIONS) -> Node3D:
	var habitat := DiveTestKit.staged_habitat(self)
	var sim: DiveSimulation = habitat.simulation()
	sim.start_below(below)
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
	_assert_on(head.spot_position(), feature, on_feature)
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


# The spot within the feature's outline as the Column draws it: along the
# Bore within its length, round the Column within its width.
func _assert_on(spot: Vector3, feature: ColumnFeature, middle: Vector3) -> void:
	assert_float(_radius(spot)).is_equal_approx(Habitat.COLUMN_RADIUS, 0.001)
	assert_float(absf(spot.z - middle.z)).is_less(feature.size_m / 2.0)
	var across: float = FeatureLook.LOOKS[feature.kind].across
	if across > 0.0:
		var round_m := absf(Vector2(spot.x, spot.y).angle_to(Vector2(middle.x, middle.y))) * Habitat.COLUMN_RADIUS
		assert_float(round_m).is_less(across / 2.0)


# Seen from where the crew ride alongside (#214): nothing of the Arm (its
# carriage, its chain or its rail) or of the head itself lies between the
# crew's eyes and the spot. Each part is taken as the sphere round it, which
# hides more than it does. Mid-Bore, and for the first of each kind of the
# First dive's features level with the lowest the crew's eyes can ride, so
# they cannot ride below it to look up at it.
func test_riding_alongside_the_crew_see_the_spot_past_the_arm_and_the_head() -> void:
	var mid := _habitat()
	_assert_spot_seen(mid, "mid-Bore")
	# The lowest the eyes ride: the rail's run stops short of the Head end,
	# by as much of the body as hangs below the eyes.
	var lowest_eye: float = (mid._arm as Arm).eyes_run().x
	var eye_behind_head := Habitat.behind_head_at(lowest_eye)
	var kinds_seen := {}
	for placed in MediumLayout.first_dive().features():
		var feature: ColumnFeature = placed[1]
		if not kinds_seen.has(feature.kind):
			kinds_seen[feature.kind] = true
			_assert_spot_seen(_habitat(placed[0] + eye_behind_head), feature.kind)


func _assert_spot_seen(habitat: Node3D, case: String) -> void:
	var head: AnalysisHead = habitat.analysis_head()
	var feature := _feature(habitat)
	habitat.look_onto(_on_the_column(habitat, feature))
	habitat.lock_on_under_dot()
	_run(habitat, 3.0)
	assert_bool(head.spot_shown()).override_failure_message("spot off: " + case).is_true()
	_assert_on(head.spot_position(), feature, _on_the_column(habitat, feature))

	var arm: Arm = habitat._arm
	var arm_view: ArmView = habitat.find_children("*", "ArmView", true, false)[0]
	arm_view._process(0.0)
	var eye: Vector3 = habitat._crew.view().origin
	var spot := head.spot_position()
	var rail_radius := Habitat.BORE_RADIUS + Habitat.RAIL_GAP
	var nearest := {link = INF, rail = INF}
	var through := {carriage = false, head = false}
	var samples := 400
	for i in samples:
		var at := eye.lerp(spot, float(i) / samples)
		if at.distance_to(spot) < 0.03:
			break
		through.carriage = through.carriage or _inside(arm_view._carriage, at)
		through.head = through.head or _inside(head._body, at)
		for link in arm.chain():
			nearest.link = minf(nearest.link, at.distance_to(link))
		var off_rail := Vector2(_radius(at) - rail_radius, at.z - arm.rail_z()).length()
		nearest.rail = minf(nearest.rail, off_rail)
	assert_bool(through.carriage).override_failure_message("carriage: " + case).is_false()
	assert_bool(through.head).override_failure_message("head: " + case).is_false()
	assert_float(nearest.link).override_failure_message("chain: " + case).is_greater(_LINK_REACH)
	assert_float(nearest.rail).override_failure_message("rail: " + case).is_greater(_RAIL_REACH)


# Whether a point (Habitat frame) lies inside a drawn box.
func _inside(box: MeshInstance3D, point: Vector3) -> bool:
	var local := box.global_transform.affine_inverse() * point
	return box.mesh.get_aabb().has_point(local)
