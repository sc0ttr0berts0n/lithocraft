# The Reactor's spot shot as the crew see it before they send it (#221): its
# aim, its width, how much it would firm the guess, and the Inferred Boundary
# about its crossing in section. Tested at the simulation's interface, and the
# look-ahead's rules on patches alone. Assert relationships, never tuned
# constants (ADR 0001).
extends GdUnitTestSuite


## Test values only: one rock down to `first` metres, then a Boundary every
## 20 m between it and a denser one.
func _banded(first := 200.0) -> MediumLayout:
	var layers := [[0.0, _rock(&"lighter", 2.0)]]
	for i in 60:
		layers.append([first + i * 20.0, _rock(&"lighter", 2.0) if i % 2 == 1 else _rock(&"denser", 3.0)])
	return MediumLayout.layered(layers)


func _rock(rock_name: StringName, hardness: float) -> Medium:
	return Medium.new(rock_name, hardness, 2.0, 0.3, 300.0, 1.0, {&"quartz": 1.0}, 0.5)


## Under way and turning toward a Course off the way the Head points, with a
## first look at the Boundary below.
func _curving() -> DiveSimulation:
	var sim := DiveSimulation.new(_banded(160.0))
	sim.start_below(100.0)
	sim.set_autopilot(DiveSimulation.STATION_THERMAL, true)
	sim.set_autopilot(DiveSimulation.STATION_REACTOR, true)
	sim.set_power(1.0)
	sim.set_steering_effort(1.0)
	sim.set_course(90.0, 20.0)
	DiveTestKit.run(sim, 20.0, 0.5)
	sim.pulse()
	sim.advance(0.1)
	sim.take_events()
	return sim


func _sent(sim: DiveSimulation) -> Dictionary:
	var sent: Array[Dictionary] = sim.take_events().filter(
			func(e: Dictionary) -> bool: return e.type == &"spot_shot_sent")
	return sent[0]


# --- Its aim and width, as the simulation sends it ----------------------------

func test_the_width_shown_is_the_width_the_shot_goes_out_at() -> void:
	var sim := _curving()
	var shown := sim.spot_shot_width()

	sim.spot_shot()
	sim.advance(0.1)

	assert_str(_sent(sim).width).is_equal(shown)
	assert_float(sim.spot_shot_half_angle()).is_equal(Beam.half_angle_of(shown))


func test_the_shot_is_aimed_from_the_head_at_the_crossing_on_the_projected_path() -> void:
	var sim := _curving()
	var crossing := sim.spot_shot_crossing()

	assert_bool(is_nan(crossing.x)).is_false()
	assert_float(sim.spot_shot_axis().angle_to(crossing - sim.head_position())).is_less(1e-3)
	# Off the way the Head points, toward the turn.
	assert_float(sim.spot_shot_axis().angle_to(sim.heading())).is_greater(deg_to_rad(5.0))
	# On the projected path, past the Head.
	var path := sim.projected_path()
	var nearest := INF
	for i in range(1, path.size()):
		nearest = minf(nearest, Geometry3D.get_closest_point_to_segment(crossing, path[i - 1], path[i])
				.distance_to(crossing))
	assert_float(nearest).is_less(0.5)


func test_the_shot_s_echoes_come_from_about_its_shown_axis() -> void:
	var sim := _curving()
	var axis := sim.spot_shot_axis()
	var origin := sim.head_position()
	var before := sim.pulses_sent()

	sim.spot_shot()
	sim.advance(0.1)
	var points := sim.points().filter(func(p: ScanPoint) -> bool: return p.pulse >= before)
	var mean := Vector3.ZERO
	for point: ScanPoint in points:
		mean += (point.position - origin).normalized()

	assert_int(points.size()).is_greater(0)
	assert_float(mean.normalized().angle_to(axis)).is_less(mean.normalized().angle_to(sim.heading()))


func test_with_nothing_on_the_scan_it_shows_dead_ahead_at_the_narrowest() -> void:
	var sim := DiveSimulation.new(_banded())

	assert_bool(is_nan(sim.spot_shot_crossing().x)).is_true()
	assert_vector(sim.spot_shot_axis()).is_equal_approx(sim.heading(), Vector3.ONE * 1e-6)
	assert_str(sim.spot_shot_width()).is_equal(DiveSimulation.BEAM_NARROW)
	assert_float(sim.spot_shot_crossing_doubt()).is_equal(0.0)
	assert_int(sim.spot_shot_section(50.0, 50.0, 9).places.size()).is_equal(0)


func test_asking_where_it_would_go_sends_nothing() -> void:
	var sim := _curving()
	var sent := sim.pulses_sent()
	var heat := sim.transducer_heat()

	sim.spot_shot_width()
	sim.spot_shot_axis()
	sim.spot_shot_section(40.0, 40.0, 9)
	sim.advance(0.1)

	assert_int(sim.pulses_sent()).is_equal(sent)
	assert_float(sim.transducer_heat()).is_less_equal(heat)


# --- How much it would firm the guess -------------------------------------------

func test_a_cool_transducer_firms_fully_and_a_hot_one_less() -> void:
	var sim := _curving()
	for i in 100:
		if sim.transducer_heat() > sim.transducer_mark():
			break
		var cool := sim.spot_shot_firming()
		assert_float(cool).is_equal_approx(1.0, 1e-6)
		sim.pulse()
		sim.advance(0.1)

	assert_float(sim.spot_shot_firming()).is_less(1.0)
	assert_float(sim.spot_shot_firming()).is_greater(0.0)


# --- The look-ahead's rules, on patches alone ----------------------------------

## A path from the origin, down and turning toward +x: points a metre apart.
func _turning_path() -> PackedVector3Array:
	var path := PackedVector3Array([Vector3.ZERO])
	var place := Vector3.ZERO
	for i in 120:
		var angle := minf(float(i) / 30.0, 1.0) * deg_to_rad(80.0)
		place += Vector3(sin(angle), -cos(angle), 0.0)
		path.append(place)
	return path


func _level(depth: float, confidence: float, width := 200.0) -> BoundaryPatch:
	return BoundaryPatch.new(Vector3(0.0, -depth, 0.0), Vector3.UP, Vector2(width, width), 10, confidence, 0.0)


func test_a_surer_boundary_lets_the_shot_go_narrower() -> void:
	# Close ahead, the path turned level and meeting a steep surface across
	# the line of sight, where the crossing's doubt spans the most angle.
	var path := PackedVector3Array([Vector3.ZERO, Vector3(0.0, -3.0, 0.0), Vector3(1.0, -4.2, 0.0),
			Vector3(3.0, -4.5, 0.0), Vector3(60.0, -4.5, 0.0)])
	var unsure: Array[BoundaryPatch] = [_steep(0.02)]
	var sure: Array[BoundaryPatch] = [_steep(0.9)]

	var wide := LookAhead.shot_at(unsure, path, Vector3.DOWN)
	var narrow := LookAhead.shot_at(sure, path, Vector3.DOWN)

	assert_bool(narrow.aimed()).is_true()
	assert_vector(wide.crossing).is_equal_approx(narrow.crossing, Vector3.ONE * 1e-6)
	assert_float(wide.doubt).is_greater(narrow.doubt)
	assert_float(Beam.half_angle_of(wide.width)).is_greater(Beam.half_angle_of(narrow.width))


## A surface standing nearly upright 8 m along +x.
func _steep(confidence: float) -> BoundaryPatch:
	return BoundaryPatch.new(Vector3(8.0, -5.0, 0.0), Vector3(-1.0, 0.05, 0.0).normalized(), Vector2(40.0, 40.0),
			10, confidence, 0.0)


func test_the_section_passes_through_the_crossing_and_follows_the_surface() -> void:
	# A surface rising toward +x.
	var tilted := BoundaryPatch.new(Vector3(0.0, -50.0, 0.0), Vector3(-0.2, 1.0, 0.0).normalized(),
			Vector2(400.0, 400.0), 10, 0.8, 0.0)
	var patches: Array[BoundaryPatch] = [tilted]
	var shot := LookAhead.shot_at(patches, _turning_path(), Vector3.DOWN)

	var section := LookAhead.section_of(patches, shot.crossing, Vector3.RIGHT, Vector3.ZERO, 20.0, 20.0, 5)

	assert_int(section.places.size()).is_equal(5)
	assert_vector(section.places[2]).is_equal_approx(shot.crossing, Vector3.ONE * 1e-3)
	assert_float(section.places[4].y).is_greater(section.places[0].y)


func test_the_section_is_less_sure_where_it_is_carried_past_the_patches() -> void:
	var patches: Array[BoundaryPatch] = [_level(50.0, 0.9, 30.0)]
	var crossing := Vector3(0.0, -50.0, 0.0)

	var section := LookAhead.section_of(patches, crossing, Vector3.RIGHT, Vector3(0.0, 0.0, 0.0), 60.0, 60.0, 7)

	# The middle is over the patch; the ends lie beyond it, carried on level.
	assert_float(section.doubts[0]).is_greater(section.doubts[3])
	assert_float(section.doubts[6]).is_greater(section.doubts[3])
	assert_float(section.places[0].y).is_equal_approx(-50.0, 1e-3)


func test_the_section_keeps_to_the_surface_the_crossing_is_on() -> void:
	var patches: Array[BoundaryPatch] = [_level(50.0, 0.9), _level(70.0, 0.9)]
	var crossing := Vector3(0.0, -50.0, 0.0)

	var section := LookAhead.section_of(patches, crossing, Vector3.RIGHT, Vector3.ZERO, 40.0, 40.0, 5)

	for place in section.places:
		assert_float(place.y).is_equal_approx(-50.0, 1e-3)
