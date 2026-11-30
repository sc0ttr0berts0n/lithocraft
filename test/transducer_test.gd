# Navigation's transducer heat, and the Reactor's spot shot (#192), tested at
# the simulation's interface: pulses and time in, the transducer's heat, how
# clearly echoes are heard, refusals and STANDBY's guess out. Assert
# relationships, never tuned constants (ADR 0001).
extends GdUnitTestSuite


## Test values only: one rock down to `first` metres, then a Boundary every
## 20 m between it and a denser one, to well past any pulse's reach.
func _banded(first := 200.0) -> MediumLayout:
	var layers := [[0.0, _lighter()]]
	for i in 60:
		layers.append([first + i * 20.0, _lighter() if i % 2 == 1 else _denser()])
	return MediumLayout.layered(layers)


func _lighter() -> Medium:
	return Medium.new(&"lighter", 2.0, 2.0, 0.3, 300.0, 1.0, {&"quartz": 1.0}, 0.5)


func _denser() -> Medium:
	return Medium.new(&"denser", 3.0, 2.0, 0.25, 300.0, 1.0, {&"quartz": 1.0}, 0.5)


## Engages Quiet Ship and waits until the vessel has stopped.
func _go_quiet(sim: DiveSimulation) -> void:
	sim.set_quiet_ship(true)
	for i in 600:
		sim.advance(0.1)
		if sim.speed() == 0.0 and sim.noise() == 0.0:
			return


## Pulses by hand, a step apart, until the transducer is at the top.
func _heat_to_the_top(sim: DiveSimulation) -> void:
	for i in 100:
		if sim.transducer_locked():
			return
		sim.pulse()
		sim.advance(0.1)


func _count(events: Array[Dictionary], type: StringName) -> int:
	return events.filter(func(e: Dictionary) -> bool: return e.type == type).size()


## A dive in soft rock that Glides 100 m with no scan at all, so it stops
## past what the scan showed, the guess of the rock round it held and unsure.
func _glided_blind() -> DiveSimulation:
	var sim := DiveSimulation.new(MediumLayout.layered([[0.0, DiveTestKit.soft()], [400.0, DiveTestKit.hard()]]))
	sim.set_autopilot(DiveSimulation.STATION_REACTOR, true)
	sim.advance(0.1)
	sim.plot_glide(100.0)
	sim.start_glide()
	DiveTestKit.fly_glide(sim, true)
	assert_str(sim.glide_state()).is_equal(DiveSimulation.GLIDE_IDLE)
	return sim


## A vessel some way down and under way, its Course plotted well off the way
## it points so its projected path curves toward the Boundary below; the
## Thermal and Reactor autopilots keep it whole.
func _curving() -> DiveSimulation:
	var sim := DiveSimulation.new(_banded(160.0))
	sim.start_below(100.0)
	sim.set_autopilot(DiveSimulation.STATION_THERMAL, true)
	sim.set_autopilot(DiveSimulation.STATION_REACTOR, true)
	sim.set_power(1.0)
	sim.set_steering_effort(1.0)
	sim.set_course(90.0, 20.0)
	DiveTestKit.run(sim, 20.0, 0.5)
	return sim


# --- The transducer's heat ---------------------------------------------------

func test_a_dive_starts_with_the_transducer_cool() -> void:
	var sim := DiveSimulation.new(_banded())

	assert_float(sim.transducer_heat()).is_equal(0.0)
	assert_bool(sim.transducer_locked()).is_false()


func test_each_pulse_heats_the_transducer_and_the_heat_bleeds_off_by_itself() -> void:
	var sim := DiveSimulation.new(_banded())
	_go_quiet(sim)

	sim.pulse()
	sim.advance(0.1)
	var once := sim.transducer_heat()
	sim.pulse()
	sim.advance(0.1)
	var twice := sim.transducer_heat()
	DiveTestKit.run(sim, 30.0)

	assert_float(once).is_greater(0.0)
	assert_float(twice).is_greater(once)
	assert_float(sim.transducer_heat()).is_less(twice)


func test_a_hotter_transducer_gives_a_less_sure_pulse_than_a_cool_one() -> void:
	var cool := DiveSimulation.new(_banded())
	var hot := DiveSimulation.new(_banded())
	for sim in [cool, hot]:
		_go_quiet(sim)
	_heat_to_the_top(hot)

	assert_float(hot.transducer_heat()).is_greater(hot.transducer_mark())
	assert_float(hot.echo_clarity(1.0)).is_less(cool.echo_clarity(1.0))


func test_below_the_mark_a_pulse_is_heard_as_clearly_as_on_a_cool_transducer() -> void:
	var cool := DiveSimulation.new(_banded())
	var warm := DiveSimulation.new(_banded())
	for sim in [cool, warm]:
		_go_quiet(sim)
	warm.pulse()
	warm.advance(0.1)
	cool.advance(0.1)

	assert_float(warm.transducer_heat()).is_between(0.0, warm.transducer_mark())
	assert_float(warm.echo_clarity(1.0)).is_equal_approx(cool.echo_clarity(1.0), 1e-6)


func test_a_hot_transducer_firms_a_held_guess_less_per_pulse() -> void:
	# At a Glide's idle each pulse takes a share of the guess's doubt away,
	# the more the clearer it is heard.
	var cool := _glided_blind()
	var hot := _glided_blind()
	cool.pulse()  # The first idle pulse rebuilds the guess; then it cools.
	cool.advance(0.1)
	DiveTestKit.run(cool, 60.0)
	for i in 100:
		if hot.transducer_heat() > hot.transducer_mark():
			break
		hot.pulse()
		hot.advance(0.1)
	assert_bool(hot.transducer_locked()).is_false()
	assert_float(cool.transducer_heat()).is_less(cool.transducer_mark())
	var cool_before := cool.wobble_ahead_confidence()
	var hot_before := hot.wobble_ahead_confidence()

	hot.pulse()
	hot.advance(0.1)
	cool.pulse()
	cool.advance(0.1)

	var cool_doubt_left := (1.0 - cool.wobble_ahead_confidence()) / (1.0 - cool_before)
	var hot_doubt_left := (1.0 - hot.wobble_ahead_confidence()) / (1.0 - hot_before)
	assert_float(hot_doubt_left).is_greater(cool_doubt_left)


func test_a_transducer_at_the_top_refuses_a_pulse_until_it_cools() -> void:
	var sim := DiveSimulation.new(_banded())
	_go_quiet(sim)
	_heat_to_the_top(sim)
	sim.take_events()
	var sent := sim.pulses_sent()

	sim.pulse()
	sim.spot_shot()
	sim.advance(0.1)
	var refused := sim.take_events()

	assert_int(sim.pulses_sent()).is_equal(sent)
	assert_int(_count(refused, &"pulse_refused")).is_equal(2)
	assert_int(_count(refused, &"pulse_sent") + _count(refused, &"spot_shot_sent")).is_equal(0)

	for wait in 600:
		if not sim.transducer_locked():
			break
		sim.advance(0.5)
	sim.pulse()
	sim.advance(0.1)

	assert_float(sim.transducer_heat()).is_less_equal(sim.transducer_mark() + 0.5)
	assert_int(sim.pulses_sent()).is_equal(sent + 1)


func test_the_beam_pulsing_by_itself_waits_for_a_locked_transducer() -> void:
	var sim := DiveSimulation.new(_banded())
	sim.set_autopilot(DiveSimulation.STATION_THERMAL, true)
	sim.set_power(1.0)
	DiveTestKit.run(sim, 5.0, 0.1)
	_heat_to_the_top(sim)
	sim.set_beam_pulsing(true)
	var sent := sim.pulses_sent()

	for wait in 600:
		if not sim.transducer_locked():
			break
		assert_int(sim.pulses_sent()).is_equal(sent)
		sim.advance(0.1)
	DiveTestKit.run(sim, 60.0, 0.1)

	assert_int(sim.pulses_sent()).is_greater(sent)


# --- The Reactor's spot shot ----------------------------------------------------

func test_the_spot_shot_heats_the_transducer_as_any_pulse_does() -> void:
	var by_hand := DiveSimulation.new(_banded())
	var spot := DiveSimulation.new(_banded())
	for sim in [by_hand, spot]:
		_go_quiet(sim)
	by_hand.pulse()
	spot.spot_shot()
	by_hand.advance(0.1)
	spot.advance(0.1)

	assert_float(spot.transducer_heat()).is_greater(0.0)
	assert_float(spot.transducer_heat()).is_equal_approx(by_hand.transducer_heat(), 1e-6)
	assert_int(spot.pulses_sent()).is_equal(1)


func test_the_spot_shot_leaves_navigation_s_beam_as_it_was() -> void:
	var sim := _curving()
	sim.set_beam_width(DiveSimulation.BEAM_WIDE)
	sim.set_beam_aim(-30.0, 10.0)
	sim.set_beam_pulsing(true)
	sim.set_autopilot(DiveSimulation.STATION_NAVIGATION, true)
	var next_pulse_in := sim.beam_next_pulse_in()
	sim.take_events()

	sim.spot_shot()
	sim.advance(0.1)
	var events := sim.take_events()

	assert_int(_count(events, &"spot_shot_sent")).is_equal(1)
	assert_str(sim.beam_width()).is_equal(DiveSimulation.BEAM_WIDE)
	assert_vector(sim.beam_aim()).is_equal(Vector2(-30.0, 10.0))
	assert_bool(sim.beam_pulsing()).is_true()
	assert_bool(sim.autopilot(DiveSimulation.STATION_NAVIGATION)).is_true()
	assert_bool(sim.autopilot(DiveSimulation.STATION_REACTOR)).is_true()
	# Its own pulse is not the Beam's: the Beam's next is no nearer for it.
	assert_float(sim.beam_next_pulse_in()).is_less_equal(next_pulse_in)
	assert_float(sim.beam_next_pulse_in()).is_greater(0.0)


func test_the_spot_shot_is_aimed_at_where_the_path_crosses_the_boundary_the_scan_shows() -> void:
	var sim := _curving()
	sim.pulse()  # A first look, so the scan shows the Boundary below.
	sim.advance(0.1)
	sim.take_events()
	var before := sim.pulses_sent()
	var origin := sim.head_position()

	sim.spot_shot()
	sim.advance(0.1)
	var sent: Array[Dictionary] = sim.take_events().filter(
			func(e: Dictionary) -> bool: return e.type == &"spot_shot_sent")
	var points := sim.points().filter(func(p: ScanPoint) -> bool: return p.pulse >= before)
	var mean := Vector3.ZERO
	for point: ScanPoint in points:
		mean += (point.position - origin).normalized()

	assert_int(sent.size()).is_equal(1)
	assert_bool(sent[0].aimed).is_true()
	assert_int(points.size()).is_greater(0)
	# Its echoes come from off the way the Head points, toward the turn.
	assert_float(mean.normalized().angle_to(sim.heading())).is_greater(deg_to_rad(10.0))


func test_on_a_straight_path_the_spot_shot_is_the_narrowest() -> void:
	var sim := DiveSimulation.new(_banded(160.0))
	sim.start_below(100.0)
	sim.set_autopilot(DiveSimulation.STATION_THERMAL, true)
	sim.set_power(1.0)
	DiveTestKit.run(sim, 5.0, 0.5)
	sim.pulse()
	sim.advance(0.1)
	sim.take_events()

	sim.spot_shot()
	sim.advance(0.1)
	var sent: Array[Dictionary] = sim.take_events().filter(
			func(e: Dictionary) -> bool: return e.type == &"spot_shot_sent")

	assert_bool(sent[0].aimed).is_true()
	assert_str(sent[0].width).is_equal(DiveSimulation.BEAM_NARROW)


func test_with_nothing_on_the_scan_the_spot_shot_goes_dead_ahead() -> void:
	var sim := DiveSimulation.new(_banded())
	_go_quiet(sim)

	sim.spot_shot()
	sim.advance(0.1)
	var sent: Array[Dictionary] = sim.take_events().filter(
			func(e: Dictionary) -> bool: return e.type == &"spot_shot_sent")

	assert_bool(sent[0].aimed).is_false()


func test_the_spot_shot_firms_standby_s_guess_more_than_a_pulse_dead_ahead_when_the_path_curves() -> void:
	var ahead := _curving()
	var spot := _curving()
	for sim in [ahead, spot]:
		sim.pulse()  # The same first look in both, the Beam at its middle width.
		sim.advance(0.1)
	assert_float(spot.wobble_ahead_confidence()).is_equal_approx(ahead.wobble_ahead_confidence(), 1e-9)

	ahead.pulse()
	spot.spot_shot()
	ahead.advance(0.1)
	spot.advance(0.1)

	assert_float(spot.wobble_ahead_confidence()).is_greater(ahead.wobble_ahead_confidence())


func test_a_spot_shot_in_a_glide_is_drowned() -> void:
	var sim := DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock(1.0)))
	sim.set_autopilot(DiveSimulation.STATION_THERMAL, true)
	sim.set_power(1.0)
	DiveTestKit.run(sim, 30.0)
	sim.plot_glide(200.0)
	sim.start_glide()
	DiveTestKit.run(sim, 2.0, 0.1)
	var points := sim.point_count()
	sim.take_events()

	sim.spot_shot()
	sim.advance(0.1)
	var sent: Array[Dictionary] = sim.take_events().filter(
			func(e: Dictionary) -> bool: return e.type == &"spot_shot_sent")

	assert_bool(sim.gliding()).is_true()
	assert_bool(sent[0].drowned).is_true()
	assert_int(sim.point_count()).is_equal(points)


# --- The Sweep's heat (#197) ------------------------------------------------------

## A quiet, halted vessel in _banded(), its Sweep set to `range_m`, begun.
func _sweeping(range_m: float) -> DiveSimulation:
	var sim := DiveSimulation.new(_banded())
	_go_quiet(sim)
	sim.set_sweep_range(range_m)
	sim.start_sweep()
	return sim


## Runs a Sweep to its end; the most heat the transducer reached on the way.
func _hottest_until_ended(sim: DiveSimulation) -> float:
	var hottest := sim.transducer_heat()
	for i in 4000:
		sim.advance(0.5)
		hottest = maxf(hottest, sim.transducer_heat())
		if not sim.sweep_running():
			break
	return hottest


func test_a_sweep_heats_the_transducer_as_a_burst_of_pulses_does() -> void:
	var still := DiveSimulation.new(_banded())
	_go_quiet(still)
	var sim := _sweeping(DiveSimulation.SWEEP_RANGES[1])

	DiveTestKit.run(sim, 20.0, 0.5)
	DiveTestKit.run(still, 20.0, 0.5)

	assert_float(sim.transducer_heat()).is_greater(still.transducer_heat())
	assert_int(sim.pulses_sent()).is_equal(still.pulses_sent())


func test_one_sweep_from_cold_stays_under_the_mark_at_every_range() -> void:
	for range_m in DiveSimulation.SWEEP_RANGES:
		var sim := _sweeping(range_m)
		var hottest := _hottest_until_ended(sim)
		assert_float(hottest).is_greater(0.0)
		assert_float(hottest).is_less(sim.transducer_mark())


func test_a_sweep_heats_it_about_as_fast_at_every_range_its_further_rays_louder_and_fewer() -> void:
	var short := _sweeping(DiveSimulation.SWEEP_RANGES[0])
	var long := _sweeping(DiveSimulation.SWEEP_RANGES[-1])

	DiveTestKit.run(short, 30.0, 0.5)
	DiveTestKit.run(long, 30.0, 0.5)

	assert_float(long.transducer_heat()).is_equal_approx(short.transducer_heat(), short.transducer_heat() * 0.2)


func test_a_second_sweep_straight_after_the_first_starts_from_the_heat_it_left() -> void:
	var sim := _sweeping(DiveSimulation.SWEEP_RANGES[0])
	var cold := sim.transducer_heat()
	_hottest_until_ended(sim)

	sim.start_sweep()

	assert_bool(sim.sweep_running()).is_true()
	assert_float(sim.transducer_heat()).is_greater(cold + 0.1)


func test_a_sweep_adds_its_heat_to_the_beams_so_pulsing_through_it_reaches_the_mark_sooner() -> void:
	var alone := DiveSimulation.new(_banded())
	_go_quiet(alone)
	var sim := _sweeping(DiveSimulation.SWEEP_RANGES[1])
	DiveTestKit.run(sim, 30.0, 0.5)
	DiveTestKit.run(alone, 30.0, 0.5)
	var presses := {}
	for each: DiveSimulation in [alone, sim]:
		for i in 100:
			if each.transducer_heat() > each.transducer_mark():
				presses[each] = i
				break
			each.pulse()
			each.advance(0.5)

	assert_int(presses[sim]).is_less(presses[alone])


func test_a_locked_transducer_sends_none_of_the_sweeps_rays() -> void:
	var sim := _sweeping(DiveSimulation.SWEEP_RANGES[1])
	_heat_to_the_top(sim)
	# What it heard before locking is handed in within a batch's time.
	DiveTestKit.run(sim, 1.5, 0.1)
	var heard := sim.points().filter(func(p: ScanPoint) -> bool: return p.pulse < 0).size()

	DiveTestKit.run(sim, 2.0, 0.1)

	assert_bool(sim.transducer_locked()).is_true()
	assert_bool(sim.sweep_running()).is_true()
	assert_int(sim.points().filter(func(p: ScanPoint) -> bool: return p.pulse < 0).size()).is_equal(heard)
