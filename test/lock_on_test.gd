# Observing a feature by hand from the Arm (#179): found in the Column from
# the Arm, clicked to lock on, and ridden along the Bore with. A real Habitat,
# stepped by hand, its look turned and its keys pressed as a crew member's
# would be. Asserts relationships, never tuned constants (ADR 0001).
extends GdUnitTestSuite

const Habitat := preload("res://view/habitat.gd")
const STEP := 1.0 / 60.0
## The First dive's iron concretions lie just above this depth: starting this
## far down puts them some metres behind the Head, in the Habitat's stretch of
## the Bore, well along it from the ring of Stations. A test value.
const PAST_THE_CONCRETIONS := 131.5


## The First dive started past a feature, stopped, the crew seated at the Bore
## Station by the Arm.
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


## Where the feature is drawn on the Column in the Bore (Habitat frame): round
## the Column where the Habitat turns every feature, along it where it is.
func _on_the_column(habitat: Node3D, feature: ColumnFeature) -> Vector3:
	var sim: DiveSimulation = habitat.simulation()
	var a: float = habitat.column_strip().features_face * TAU
	return Vector3(cos(a), sin(a), 0.0) * Habitat.COLUMN_RADIUS \
			+ Vector3(0.0, 0.0, Habitat.column_z(sim.distance() - feature.at))


func _press(habitat: Node3D, code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	habitat._unhandled_input(event)


func _locked_on(habitat: Node3D) -> ColumnFeature:
	var feature := _feature(habitat)
	habitat.look_onto(_on_the_column(habitat, feature))
	habitat.lock_on_under_dot()
	return feature


func test_a_click_on_a_feature_from_the_arm_locks_on_and_riding_along_observes_it() -> void:
	var habitat := _habitat()
	var sim: DiveSimulation = habitat.simulation()
	assert_int(sim.observed_feature()).is_equal(-1)

	var feature := _locked_on(habitat)
	assert_int(sim.observed_feature()).is_equal(feature.id)
	# Seated, the crew are a way along the Bore from it.
	assert_bool(sim.observing_alongside()).is_false()
	_run(habitat, 3.0)

	# The Arm carried the crew along the Bore to it: alongside, it is observed.
	assert_bool(sim.observing_alongside()).is_true()
	assert_float(_feature(habitat).recorded).is_greater(0.0)


func test_a_click_on_the_column_away_from_any_feature_locks_on_to_nothing() -> void:
	var habitat := _habitat()
	var sim: DiveSimulation = habitat.simulation()
	var feature := _feature(habitat)
	# Round the Column where it is, but along it a way off.
	var elsewhere := _on_the_column(habitat, feature) + Vector3(0.0, 0.0, 2.0)

	habitat.look_onto(elsewhere)
	habitat.lock_on_under_dot()

	assert_int(sim.observed_feature()).is_equal(-1)


func test_riding_along_the_bore_the_crew_work_the_bore_station_and_can_halt_the_drive() -> void:
	var habitat := _habitat()
	var sim: DiveSimulation = habitat.simulation()
	_locked_on(habitat)
	_run(habitat, 1.0)
	assert_bool(sim.attended(DiveSimulation.STATION_BORE)).is_true()
	assert_bool(sim.attended(DiveSimulation.STATION_DRIVE)).is_false()
	sim.set_power(0.5)
	_run(habitat, 2.0)
	assert_float(sim.speed()).is_greater(0.0)

	_press(habitat, KeyMap.binding(&"drive_halt").keys[0])
	_run(habitat, 1.0)

	assert_float(sim.power()).is_equal(0.0)
	assert_float(sim.speed()).is_equal(0.0)


func test_letting_go_of_the_arm_lets_go_of_the_feature() -> void:
	var habitat := _habitat()
	var sim: DiveSimulation = habitat.simulation()
	_locked_on(habitat)
	_run(habitat, 1.0)

	_press(habitat, KeyMap.binding(&"arm").keys[0])

	assert_int(sim.observed_feature()).is_equal(-1)


func test_f_at_the_bore_station_no_longer_observes() -> void:
	var habitat := _habitat()
	var sim: DiveSimulation = habitat.simulation()
	assert_bool(sim.attended(DiveSimulation.STATION_BORE)).is_true()

	_press(habitat, KEY_F)
	_run(habitat, 0.5)

	assert_int(sim.observed_feature()).is_equal(-1)


# --- The Arm reaches whatever the crew can see (#231) ---------------------------

## The First dive started so the first of its features lies at `z` along the
## Bore (Habitat frame), stopped, the crew seated at the Bore Station; with the
## feature found there.
func _with_a_feature_at(z: float) -> Dictionary:
	var placed: Array = MediumLayout.first_dive().features()[1]
	var habitat := DiveTestKit.staged_habitat(self)
	var sim: DiveSimulation = habitat.simulation()
	sim.start_below(placed[0] + Habitat.behind_head_at(z))
	sim.set_power(0.0)
	habitat.seat_at(DiveSimulation.STATION_BORE)
	_run(habitat, 0.5)
	var nearest: ColumnFeature = null
	for feature in sim.features_in_column():
		if nearest == null or absf(Habitat.column_z(sim.distance() - feature.at) - z) \
				< absf(Habitat.column_z(sim.distance() - nearest.at) - z):
			nearest = feature
	return {habitat = habitat, feature = nearest}


## The feature as the simulation has it now (features_in_column() hands out
## copies).
func _now(habitat: Node3D, feature: ColumnFeature) -> ColumnFeature:
	for found: ColumnFeature in habitat.simulation().found_features():
		if found.id == feature.id:
			return found
	return null


func _lock_on(habitat: Node3D, feature: ColumnFeature) -> void:
	habitat.look_onto(_on_the_column(habitat, feature))
	habitat.lock_on_under_dot()
	assert_int(habitat.simulation().observed_feature()).is_equal(feature.id)


func test_a_feature_by_either_end_of_the_room_is_reached_and_observed() -> void:
	# Diving: the Head end is the floor, where a feature lies by the crew's
	# feet; the Tail end is the ceiling, by their head.
	var rail_end := Habitat.LENGTH / 2.0 - Habitat.RAIL_END_GAP
	for z in [-rail_end + 0.1, rail_end - 0.1]:
		var staged := _with_a_feature_at(z)
		var habitat: Node3D = staged.habitat
		_lock_on(habitat, staged.feature)
		_run(habitat, 4.0)

		assert_bool(habitat.simulation().observing_alongside()) \
				.override_failure_message("not alongside a feature at %.2f" % z).is_true()
		assert_float(_now(habitat, staged.feature).recorded).is_greater(0.0)
		assert_bool(habitat._riding.out_of_reach).is_false()


func test_the_rideable_run_spans_the_column_in_the_room() -> void:
	var staged := _with_a_feature_at(0.0)
	var arm: Arm = staged.habitat._arm
	var furthest := arm.furthest_reach()
	var rail_end := Habitat.LENGTH / 2.0 - Habitat.RAIL_END_GAP
	# From the Head end of the rail's run to the Tail end cap, the body inside
	# the room at both ends.
	assert_float(furthest.x).is_less_equal(-rail_end + 0.001)
	assert_float(furthest.y).is_greater_equal(Habitat.LENGTH / 2.0)
	var run := arm.eyes_run()
	var body := CrewBody.extent(1.0)
	assert_float(run.x - body.x).is_greater_equal(-Habitat.LENGTH / 2.0)
	assert_float(run.y + body.y).is_less_equal(Habitat.LENGTH / 2.0)


func test_a_feature_that_will_leave_before_the_crew_can_reach_it_turns_the_ring_amber() -> void:
	var staged := _with_a_feature_at(2.0)
	var habitat: Node3D = staged.habitat
	var sim: DiveSimulation = habitat.simulation()
	var feature: ColumnFeature = staged.feature
	_lock_on(habitat, feature)
	_run(habitat, STEP)
	# Stopped, the crew can ride to it: the ring is the observing one.
	assert_bool(habitat._riding.out_of_reach).is_false()
	var ring: MeshInstance3D = habitat._riding.feature_ring
	var colour := (ring.material_override as StandardMaterial3D).albedo_color
	assert_that(colour).is_equal(FeatureLook.OBSERVING_COLOUR)

	# Time run fast enough that the Column outruns the Arm.
	sim.set_power(0.5)
	sim.set_time_rate(sim.max_time_rate())
	var flagged := false
	for i in 120:
		_run(habitat, STEP)
		if sim.observed_feature() != feature.id or not ring.visible:
			break
		if habitat._riding.out_of_reach:
			flagged = true
			break
	assert_bool(flagged).is_true()
	# Flagged while it is still in the room, before it is lost.
	assert_bool(ring.visible).is_true()
	colour = (ring.material_override as StandardMaterial3D).albedo_color
	assert_that(colour).is_equal(StationTheme.CAUTION_COLOUR)
	assert_bool(_now(habitat, feature).is_recorded()).is_false()
