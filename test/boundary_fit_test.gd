# The Inferred Boundary fit, tested on points alone: plain ScanPoints in,
# BoundaryPatches out, no simulation and no layout. Assert relationships,
# never tuned constants (ADR 0001).
extends GdUnitTestSuite


## Test values only: points over a square of ground `across` metres on a side
## centred on the origin, `spacing` apart, at height y = `height` plus
## `slope_x` metres per metre eastward, each nudged a little (deterministic)
## so they are not perfectly flat.
func _sheet(height: float, across := 60.0, spacing := 4.0, confidence := 0.6,
		returned_at := 0.0, slope_x := 0.0) -> Array[ScanPoint]:
	var points: Array[ScanPoint] = []
	var half := across * 0.5
	var i := 0
	var x := -half
	while x <= half:
		var z := -half
		while z <= half:
			var wobble := sin(float(i) * 12.9898) * 0.3
			points.append(ScanPoint.new(Vector3(x, height + slope_x * x + wobble, z),
					confidence, 60.0, 0, returned_at))
			i += 1
			z += spacing
		x += spacing
	return points


func _mean_confidence(patches: Array[BoundaryPatch]) -> float:
	var total := 0.0
	for patch in patches:
		total += patch.confidence
	return total / maxf(patches.size(), 1)


func _mean_support(patches: Array[BoundaryPatch]) -> float:
	var total := 0.0
	for patch in patches:
		total += patch.support
	return total / maxf(patches.size(), 1)


func test_with_no_points_there_is_no_surface() -> void:
	assert_int(BoundaryFit.fit([] as Array[ScanPoint]).size()).is_equal(0)


func test_one_lone_point_is_not_a_surface() -> void:
	var lone: Array[ScanPoint] = [ScanPoint.new(Vector3(0, -60, 0), 1.0, 60.0, 0, 0.0)]
	assert_int(BoundaryFit.fit(lone).size()).is_equal(0)


func test_the_surface_lies_where_the_points_are() -> void:
	var patches := BoundaryFit.fit(_sheet(-60.0))

	assert_int(patches.size()).is_greater(0)
	for patch in patches:
		assert_float(patch.centre.y).is_between(-61.0, -59.0)
		# Level points make a level surface.
		assert_float(patch.normal.dot(Vector3.UP)).is_greater(0.99)


func test_the_patches_cover_the_points_and_no_further() -> void:
	var patches := BoundaryFit.fit(_sheet(-60.0, 60.0))

	assert_int(patches.size()).is_greater(0)
	for patch in patches:
		assert_int(patch.corners().size()).is_equal(4)
		for corner in patch.corners():
			assert_float(absf(corner.x)).is_less_equal(30.001)
			assert_float(absf(corner.z)).is_less_equal(30.001)


func test_more_supporting_points_give_higher_confidence() -> void:
	var sparse := BoundaryFit.fit(_sheet(-60.0, 60.0, 6.0))
	var dense := BoundaryFit.fit(_sheet(-60.0, 60.0, 3.0))

	assert_float(_mean_support(dense)).is_greater(_mean_support(sparse))
	assert_float(_mean_confidence(dense)).is_greater(_mean_confidence(sparse))
	for patch in dense:
		assert_float(patch.confidence).is_between(0.0, 1.0)


func test_more_confident_points_give_higher_confidence() -> void:
	var doubtful := BoundaryFit.fit(_sheet(-60.0, 60.0, 4.0, 0.2))
	var sure := BoundaryFit.fit(_sheet(-60.0, 60.0, 4.0, 0.9))

	assert_float(_mean_confidence(sure)).is_greater(_mean_confidence(doubtful))


func test_two_boundaries_make_two_surfaces_and_nothing_between() -> void:
	var points := _sheet(-40.0)
	points.append_array(_sheet(-90.0))

	var patches := BoundaryFit.fit(points)

	var upper := 0
	var lower := 0
	for patch in patches:
		if absf(patch.centre.y + 40.0) < 1.0:
			upper += 1
		elif absf(patch.centre.y + 90.0) < 1.0:
			lower += 1
		else:
			fail("a surface at y = %.1f, where no points are" % patch.centre.y)
	assert_int(upper).is_greater(0)
	assert_int(lower).is_greater(0)


func test_a_sloping_sheet_of_points_makes_a_sloping_surface() -> void:
	# Deeper to the east (+X): a surface falling eastward faces up and east.
	var patches := BoundaryFit.fit(_sheet(-60.0, 60.0, 3.0, 0.8, 0.0, -0.3))

	assert_int(patches.size()).is_greater(0)
	for patch in patches:
		assert_float(patch.normal.x).is_greater(0.05)
		assert_float(patch.normal.y).is_greater(0.0)


func test_a_steeper_sheet_of_points_makes_a_steeper_surface() -> void:
	var gentle := BoundaryFit.fit(_sheet(-60.0, 60.0, 3.0, 0.8, 0.0, -0.1))
	var steep := BoundaryFit.fit(_sheet(-60.0, 60.0, 3.0, 0.8, 0.0, -0.5))

	var gentle_tilt := 0.0
	var steep_tilt := 0.0
	for patch in gentle:
		gentle_tilt += patch.normal.x / gentle.size()
	for patch in steep:
		steep_tilt += patch.normal.x / steep.size()
	assert_float(steep_tilt).is_greater(gentle_tilt)


func test_a_surface_is_as_old_as_its_points() -> void:
	var older := BoundaryFit.fit(_sheet(-60.0, 60.0, 4.0, 0.6, 5.0))
	var newer := BoundaryFit.fit(_sheet(-60.0, 60.0, 4.0, 0.6, 50.0))

	assert_float(older[0].returned_at).is_less(newer[0].returned_at)
	for patch in older:
		assert_float(patch.returned_at).is_equal_approx(5.0, 0.001)


# --- The Inferred Boundary ahead ------------------------------------------------

## A level patch of ground `depth` metres down, centred under the origin.
func _level_patch(depth: float, confidence: float, centre_x := 0.0) -> BoundaryPatch:
	return BoundaryPatch.new(Vector3(centre_x, -depth, 0.0), Vector3.UP, Vector2(12.0, 12.0), 10,
			confidence, 0.0)


func test_the_boundary_ahead_is_found_along_the_line_and_only_ahead() -> void:
	var patches: Array[BoundaryPatch] = [_level_patch(50.0, 0.6)]

	var down := BoundaryFit.ahead(patches, Vector3.ZERO, Vector3.DOWN)
	var slanted := BoundaryFit.ahead(patches, Vector3.ZERO, Vector3(0.1, -1.0, 0.0).normalized())

	assert_float(down.x).is_equal_approx(50.0, 1e-4)
	assert_float(down.y).is_equal_approx(0.6, 1e-6)
	assert_float(slanted.x).is_greater(down.x)
	# Behind the Head, or well off to the side of the line: no Boundary ahead.
	assert_bool(is_inf(BoundaryFit.ahead(patches, Vector3.ZERO, Vector3.UP).x)).is_true()
	assert_bool(is_inf(BoundaryFit.ahead(patches, Vector3(200.0, 0.0, 0.0), Vector3.DOWN).x)).is_true()
	assert_float(BoundaryFit.ahead(patches, Vector3.ZERO, Vector3.UP).y).is_equal(0.0)
	assert_bool(is_inf(BoundaryFit.ahead([] as Array[BoundaryPatch], Vector3.ZERO, Vector3.DOWN).x)).is_true()


func test_a_few_stray_echoes_short_of_a_well_supported_surface_are_not_the_boundary_ahead() -> void:
	var stray := _level_patch(30.0, 0.1)
	var surface := _level_patch(60.0, 0.8)

	var found := BoundaryFit.ahead([stray, surface] as Array[BoundaryPatch], Vector3.ZERO, Vector3.DOWN)

	assert_float(found.x).is_equal_approx(60.0, 1e-4)
	assert_float(found.y).is_equal_approx(0.8, 1e-6)
	# A nearer surface about as sure is the one ahead.
	var nearer := BoundaryFit.ahead([_level_patch(30.0, 0.7), surface] as Array[BoundaryPatch],
			Vector3.ZERO, Vector3.DOWN)
	assert_float(nearer.x).is_equal_approx(30.0, 1e-4)


func test_neighbouring_patches_of_one_surface_are_read_together() -> void:
	var patches: Array[BoundaryPatch] = [_level_patch(58.0, 0.5, -5.0), _level_patch(62.0, 0.5, 5.0)]

	var found := BoundaryFit.ahead(patches, Vector3.ZERO, Vector3.DOWN)

	assert_float(found.x).is_equal_approx(60.0, 1e-4)


func test_the_fit_never_reads_the_layout() -> void:
	# The fit is given points and nothing else: no Medium, no layout, no
	# simulation is named anywhere in it.
	for path in ["res://sim/boundary_fit.gd", "res://sim/boundary_patch.gd"]:
		var source: String = (load(path) as GDScript).source_code
		for word in ["MediumLayout", "Medium", "DiveSimulation", "_layout"]:
			assert_bool(source.contains(word)) \
					.override_failure_message("%s names %s" % [path, word]) \
					.is_false()


func test_the_scan_shows_the_rock_as_far_as_the_furthest_boundary_on_the_line() -> void:
	var near := _level_patch(40.0, 0.6)
	var far := _level_patch(150.0, 0.6)
	var aside := _level_patch(400.0, 0.9, 200.0)

	var both := BoundaryFit.furthest([near, far, aside] as Array[BoundaryPatch], Vector3.ZERO,
			Vector3.DOWN)
	var one := BoundaryFit.furthest([near] as Array[BoundaryPatch], Vector3.ZERO, Vector3.DOWN)

	assert_float(both).is_equal_approx(150.0, 1e-4)
	assert_float(one).is_equal_approx(40.0, 1e-4)
	assert_float(BoundaryFit.furthest([] as Array[BoundaryPatch], Vector3.ZERO, Vector3.DOWN)) \
			.is_equal(0.0)
	# Nothing ahead on the line, nothing shown.
	assert_float(BoundaryFit.furthest([near, far] as Array[BoundaryPatch], Vector3.ZERO,
			Vector3.UP)).is_equal(0.0)
# --- The rock beyond, as the echoes say (#122) ---------------------------------

## These points, each carrying this contrast (ScanPoint.contrast).
static func _telling(points: Array[ScanPoint], contrast: float) -> Array[ScanPoint]:
	for point in points:
		point.contrast = contrast
	return points


func test_a_patch_carries_its_points_contrast_weighted_by_their_confidence() -> void:
	var firm := _telling(_sheet(-50.0, 12.0, 4.0, 0.9), 0.4)
	var faint := _telling(_sheet(-50.0, 12.0, 4.0, 0.1), -0.4)

	var patches := BoundaryFit.fit(firm + faint)

	assert_int(patches.size()).is_greater(0)
	for patch in patches:
		# The surer points outweigh the fainter: the patch leans their way.
		assert_float(patch.contrast).is_greater(0.0)
		assert_float(patch.contrast).is_less(0.4)


func test_a_patch_whose_points_say_nothing_of_the_rock_says_nothing_either() -> void:
	for patch in BoundaryFit.fit(_sheet(-50.0, 12.0)):
		assert_bool(is_nan(patch.contrast)).is_true()


func test_the_rock_beyond_is_read_from_the_side_the_line_comes_from() -> void:
	# The rock below this surface is harder than the rock above it.
	var patch := BoundaryPatch.new(Vector3(0.0, -50.0, 0.0), Vector3.UP, Vector2(12.0, 12.0), 10, 0.6, 0.0, 0.3)
	var patches: Array[BoundaryPatch] = [patch]

	var from_above := BoundaryFit.ahead(patches, Vector3.ZERO, Vector3.DOWN)
	var from_below := BoundaryFit.ahead(patches, Vector3(0.0, -100.0, 0.0), Vector3.UP)

	# Diving onto it, the rock beyond is harder; climbing onto it, softer.
	assert_float(from_above.z).is_greater(0.0)
	assert_float(from_below.z).is_less(0.0)
	assert_float(patch.beyond(Vector3.ZERO)).is_greater(0.0)
	assert_float(patch.beyond(Vector3(0.0, -100.0, 0.0))).is_less(0.0)
	# No Boundary ahead: nothing to say of the rock beyond.
	assert_bool(is_nan(BoundaryFit.ahead(patches, Vector3.ZERO, Vector3.UP).z)).is_true()


# --- The rock's density, as the echoes' times say (#175) ------------------------

## These points, each carrying this speed of the rock its sound came through
## (ScanPoint.interval_speed), out by this share, and from above or below.
static func _timed(points: Array[ScanPoint], speed: float, error: float, from_above: bool,
		contrast := NAN) -> Array[ScanPoint]:
	for point in points:
		point.interval_speed = speed
		point.interval_error = error
		point.from_above = from_above
		point.contrast = contrast
	return points


func test_a_patch_reads_the_density_of_the_rock_its_sound_came_through() -> void:
	var slow := BoundaryFit.fit(_timed(_sheet(-50.0, 12.0), 1500.0, 0.05, true))
	var fast := BoundaryFit.fit(_timed(_sheet(-50.0, 12.0), 4500.0, 0.05, true))

	for patch in slow:
		assert_bool(patch.sounded_above).is_true()
		assert_bool(patch.sounded_below).is_false()
		# Faster rock is denser rock.
		assert_float(patch.density_above).is_less(fast[0].density_above)
		assert_float(patch.density_above).is_equal_approx(RockSound.density_of(1500.0), 1e-3)
		# Nothing says what is under it.
		assert_bool(is_nan(patch.density_below)).is_true()


func test_the_rock_beyond_a_patch_is_worked_out_from_its_contrast_and_less_surely() -> void:
	var into_harder := BoundaryFit.fit(_timed(_sheet(-50.0, 12.0), 2000.0, 0.05, true, 0.4))
	var into_softer := BoundaryFit.fit(_timed(_sheet(-50.0, 12.0), 2000.0, 0.05, true, -0.4))

	for patch in into_harder:
		assert_bool(patch.sounded_below).is_false()
		assert_float(patch.density_below).is_greater(patch.density_above)
		assert_float(patch.density_spread_below).is_greater(patch.density_spread_above)
	for patch in into_softer:
		assert_float(patch.density_below).is_less(patch.density_above)


func test_surer_points_give_a_narrower_density_and_more_of_them_narrower_still() -> void:
	var noisy := BoundaryFit.fit(_timed(_sheet(-50.0, 12.0, 4.0), 3000.0, 0.2, true))
	var clean := BoundaryFit.fit(_timed(_sheet(-50.0, 12.0, 4.0), 3000.0, 0.02, true))
	var many := BoundaryFit.fit(_timed(_sheet(-50.0, 12.0, 2.0), 3000.0, 0.2, true))

	assert_float(clean[0].density_spread_above).is_less(noisy[0].density_spread_above)
	assert_float(many[0].density_spread_above).is_less(noisy[0].density_spread_above)


func test_the_density_between_two_surfaces_is_the_layer_s_whichever_side_says() -> void:
	# The upper surface heard from above, its rock below worked out; the
	# lower heard from above too, its sound having come through the layer.
	var upper := _timed(_sheet(-40.0, 12.0), 1200.0, 0.05, true, 0.5)
	var lower := _timed(_sheet(-80.0, 12.0), 4000.0, 0.05, true)
	var patches := BoundaryFit.fit(upper + lower)

	var within := BoundaryFit.density_at(patches, Vector3(0.0, -60.0, 0.0))
	var over := BoundaryFit.density_at(patches, Vector3(0.0, -20.0, 0.0))
	assert_float(within.x).is_greater(over.x)
	# Sounded, the layer's own speed outweighs the guess across the surface
	# (the upper's contrast says rather less than the layer's own sound).
	var guessed := RockSound.density_beyond(RockSound.density_of(1200.0), 0.5)
	assert_float(absf(within.x - RockSound.density_of(4000.0))).is_less(absf(within.x - guessed))
	assert_float(within.z).is_greater(0.0)
	# Off the patches' ground, the scan says nothing.
	assert_bool(is_nan(BoundaryFit.density_at(patches, Vector3(500.0, -60.0, 0.0)).x)).is_true()


# --- Refitting only what changed (#207) ----------------------------------------

## Each patch as plain numbers, in the fit's order, to compare two fits by.
static func _described(patches: Array[BoundaryPatch]) -> Array:
	var found := []
	for patch in patches:
		# NAN is never equal to itself: an unknown density is written out.
		found.append(var_to_str([patch.centre, patch.normal, patch.size, patch.support, patch.confidence,
				patch.returned_at, patch.gap_above, patch.gap_below, patch.density_above, patch.density_below]))
	return found


## Cells told of every point that joins `cloud`, in its order.
static func _cells_of(cloud: Array[ScanPoint]) -> BoundaryFit.Cells:
	var cells := BoundaryFit.Cells.new()
	for point in cloud:
		cells.add(point)
	return cells


func test_cells_kept_point_by_point_give_the_whole_fit_s_patches_and_keep_those_of_cells_no_point_changed_in() -> void:
	var before := _sheet(-60.0, 60.0) + _sheet(-90.0, 60.0)
	var cells := _cells_of(before)
	var first := cells.patches()
	assert_array(_described(first)).is_equal(_described(BoundaryFit.fit(before)))

	# A new pulse's points over one corner of the ground, and the oldest gone,
	# so its cell's order in the fit moves.
	var after := before.slice(1)
	cells.remove(before[0])
	var pulse := _sheet(-70.0, 8.0, 2.0, 0.9, 5.0).map(func(p: ScanPoint) -> ScanPoint:
		p.position += Vector3(24.0, 0.0, 24.0)
		return p)
	for point: ScanPoint in pulse:
		cells.add(point)
	after.append_array(pulse)
	var second := cells.patches()
	assert_array(_described(second)).is_equal(_described(BoundaryFit.fit(after)))
	# Most of the ground is as it was: its patches are the very ones kept.
	var same := 0
	for patch in second:
		if first.has(patch):
			same += 1
	assert_int(same).is_greater(second.size() / 2)
	assert_int(same).is_less(second.size())


func test_cells_put_the_survey_s_soundings_first_and_forget_a_cell_emptied() -> void:
	var own := _sheet(-60.0, 60.0)
	var cells := _cells_of(own)
	# Soundings joining after the vessel's own points still come first in the
	# cloud (Scan.points()), and so in the fit.
	var surveyed: Array[ScanPoint] = []
	for point in _sheet(-61.0, 60.0, 8.0, 0.05):
		surveyed.append(ScanPoint.new(point.position, point.confidence, 60.0, -1, 0.0, true))
	for point in surveyed:
		cells.add(point)
	var cloud: Array[ScanPoint] = surveyed + own
	assert_array(_described(cells.patches())).is_equal(_described(BoundaryFit.fit(cloud)))

	# Every point of one cell of ground gone: the cell is gone from the fit.
	var corner := BoundaryFit.cell_of(own[0].position)
	var left: Array[ScanPoint] = []
	for point in cloud:
		if BoundaryFit.cell_of(point.position) == corner:
			cells.remove(point)
		else:
			left.append(point)
	assert_int(left.size()).is_less(cloud.size())
	assert_array(_described(cells.patches())).is_equal(_described(BoundaryFit.fit(left)))


func test_a_long_dive_s_inferred_boundaries_are_the_whole_fit_of_its_cloud() -> void:
	# Pulses past the cloud's capacity, so the oldest give way, replaced points
	# go and the survey is outheard: the scan's fit, kept point by point, is
	# still the fit of the cloud as it stands.
	var sim := Scenario.shift_drill().start()
	sim.set_autopilot(DiveSimulation.STATION_REACTOR, true)
	var past_full := 0
	for i in 6000:
		if past_full >= 20:
			break
		if sim.point_count() >= sim.point_capacity():
			past_full += 1
		# A locked transducer is waited out: the loop is bounded.
		if not sim.transducer_locked():
			sim.pulse()
		sim.advance(0.5)
	assert_int(sim.point_count()).is_equal(sim.point_capacity())
	assert_int(sim.survey_point_count()).is_greater(0)
	assert_array(_described(sim.inferred_boundaries())).is_equal(_described(BoundaryFit.fit(sim.points())))
