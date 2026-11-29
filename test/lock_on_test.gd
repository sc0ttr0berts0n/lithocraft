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
