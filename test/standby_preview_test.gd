# STANDBY's preview, the scan's guess of the Wobble ahead, and the Boundary
# countdown with its doubt, tested at the simulation's interface. Both are as
# sure as the Inferred Boundary ahead, which comes from points alone. Assert
# relationships, never tuned constants (ADR 0001).
extends GdUnitTestSuite

const ACTIVE := DiveSimulation.CHANNEL_ACTIVE
const STANDBY := DiveSimulation.CHANNEL_STANDBY
## Depth of the test layouts' one Boundary, metres.
const BOUNDARY_M := 80.0
## The test layouts' rock carries sound well, so a pulse returns echoes from
## well above the Boundary.
const SOUND_CARRYING := 0.6


## Under way in soft rock above one Boundary into hard rock.
func _dive() -> DiveSimulation:
	var sim := DiveSimulation.new(MediumLayout.layered([[0.0, DiveTestKit.soft(SOUND_CARRYING)], [BOUNDARY_M, DiveTestKit.hard(SOUND_CARRYING)]]))
	sim.set_power(0.5)
	DiveTestKit.run(sim, 5.0, 0.1)
	return sim


## A dive that has not scanned.
func _unscanned() -> DiveSimulation:
	return _dive()


## A dive whose only scan is one pulse sent under way, in its own noise.
func _poorly_scanned() -> DiveSimulation:
	var sim := _dive()
	sim.pulse()
	sim.advance(0.1)
	return sim


## A dive that stopped for a Quiet Ship scan of several pulses, under way
## again.
func _well_scanned() -> DiveSimulation:
	var sim := _dive()
	DiveTestKit.quiet_scan(sim, 6)
	DiveTestKit.run(sim, 5.0, 0.1)
	return sim


func _truth() -> Vector2:
	return DiveTestKit.wobble_in(DiveTestKit.hard(SOUND_CARRYING))


# --- The guess ----------------------------------------------------------------

func test_with_no_scan_the_guess_is_spurious_sines_only() -> void:
	var sim := _unscanned()

	assert_float(sim.wobble_ahead_confidence()).is_equal(0.0)
	assert_bool(is_nan(sim.wobble_ahead_frequency())).is_true()
	assert_bool(is_nan(sim.wobble_ahead_amplitude())).is_true()
	assert_float(sim.wobble_ahead_spurious()).is_greater(0.0)
	# There is a guess to draw all the same, and it moves.
	var sizes := DiveTestKit.swells(func(t: float) -> float: return sim.wobble_wave(STANDBY, t), 1.0, 3)
	assert_float(sizes.max()).is_greater(0.0)
	# With nothing to read it against, STANDBY has no predicted Residual.
	assert_bool(is_nan(sim.residual(STANDBY))).is_true()
	assert_bool(is_nan(sim.residual_wave(STANDBY, 0.0))).is_true()
	assert_bool(is_nan(sim.counter_wave(STANDBY, 0.0))).is_false()


func test_the_boundary_approaching_call_tells_the_guess_nothing() -> void:
	var sim := _unscanned()

	assert_dict(DiveTestKit.run_until(sim, &"boundary_approaching")).is_not_empty()

	# Unscanned, the guess is as sure as listening hears the Boundary (#243),
	# and no surer for the call.
	assert_float(sim.wobble_ahead_confidence()).is_equal_approx(sim.listening().confidence, 1e-6)


func test_a_better_resolved_boundary_gives_a_guess_closer_to_the_true_wobble_and_weaker_spurious_sines() -> void:
	var poor := _poorly_scanned()
	var well := _well_scanned()
	var truth := _truth()

	assert_float(poor.wobble_ahead_confidence()).is_greater(0.0)
	assert_float(well.wobble_ahead_confidence()).is_greater(poor.wobble_ahead_confidence())
	var poor_guess := DiveTestKit.wobble_ahead(poor)
	var well_guess := DiveTestKit.wobble_ahead(well)
	assert_float(absf(poor_guess.x - truth.x)).is_greater(0.0)
	assert_float(absf(well_guess.x - truth.x)).is_less(absf(poor_guess.x - truth.x))
	assert_float(absf(poor_guess.y - truth.y)).is_greater(0.0)
	assert_float(absf(well_guess.y - truth.y)).is_less(absf(poor_guess.y - truth.y))
	assert_float(well.wobble_ahead_spurious()).is_less(poor.wobble_ahead_spurious())
	assert_float(poor.wobble_ahead_spurious()).is_less(_unscanned().wobble_ahead_spurious())


func test_the_guess_drawn_is_its_true_component_summed_with_the_spurious_sines() -> void:
	var sim := _poorly_scanned()
	var guess := DiveTestKit.wobble_ahead(sim)

	# Further from zero, at its fullest, than its true component alone could be.
	var sizes := DiveTestKit.swells(func(t: float) -> float: return sim.wobble_wave(STANDBY, t), 1.0, 30)
	assert_float(sizes.max()).is_greater(guess.y)
	assert_float(sizes.max()).is_less_equal(guess.y + sim.wobble_ahead_spurious() + 1e-4)


func test_a_channels_waves_at_once_are_its_waves_moment_by_moment_scanned_or_not() -> void:
	for sim: DiveSimulation in [_unscanned(), _poorly_scanned()]:
		DiveTestKit.tune(sim, ACTIVE, DiveTestKit.wobble(sim) * Vector2(1.1, 0.8))
		sim.advance(0.1)
		for channel: StringName in [ACTIVE, STANDBY]:
			var waves := sim.waves(channel, 3.0, 12)
			assert_int((waves.wobble as PackedFloat64Array).size()).is_equal(13)
			for i in 13:
				var t := -3.0 + i * 0.25
				assert_float(waves.wobble[i]).is_equal_approx(sim.wobble_wave(channel, t), 1e-9)
				assert_float(waves.counter[i]).is_equal_approx(sim.counter_wave(channel, t), 1e-9)
				var residual := sim.residual_wave(channel, t)
				assert_bool(is_nan(waves.residual[i])).is_equal(is_nan(residual))
				if not is_nan(residual):
					assert_float(waves.residual[i]).is_equal_approx(residual, 1e-9)


func test_more_pulses_sharpen_the_guess() -> void:
	var sim := _poorly_scanned()
	var before := sim.wobble_ahead_confidence()
	var spurious := sim.wobble_ahead_spurious()

	DiveTestKit.quiet_scan(sim, 3)

	assert_float(sim.wobble_ahead_confidence()).is_greater(before)
	assert_float(sim.wobble_ahead_spurious()).is_less(spurious)


# --- The predicted Residual ---------------------------------------------------

func test_standbys_predicted_residual_is_its_counter_wave_against_the_guess() -> void:
	var sim := _poorly_scanned()
	var guess := DiveTestKit.wobble_ahead(sim)
	var active_before := sim.residual(ACTIVE)
	# STANDBY starts as ACTIVE: the soft rock's Counter-wave.
	var before := sim.residual(STANDBY)
	assert_float(before).is_greater(sim.band())

	# Frequency first: the predicted Residual's beats go, its steady part stays.
	DiveTestKit.tune(sim, STANDBY, Vector2(guess.x, sim.counter_wave_amplitude(STANDBY)))
	assert_float(sim.residual_beat(STANDBY)).is_equal_approx(0.0, 1e-6)
	assert_float(sim.residual_steady(STANDBY)).is_greater(0.0)
	assert_float(sim.residual(STANDBY)).is_less(before)
	# Then amplitude: flat against the guess, whatever the truth is.
	DiveTestKit.tune(sim, STANDBY, guess)
	assert_float(sim.residual(STANDBY)).is_equal_approx(0.0, 1e-6)
	# The truth would not be flat.
	DiveTestKit.tune(sim, STANDBY, _truth())
	assert_float(sim.residual(STANDBY)).is_greater(0.0)

	# Preparing STANDBY does not move ACTIVE's Residual.
	assert_float(sim.residual(ACTIVE)).is_equal(active_before)


## Prepares STANDBY until its predicted Residual is flat, swaps it in on the
## crossing, and gives the wear on the Head some seconds on.
func _wear_after_a_swap_prepared_flat(sim: DiveSimulation) -> float:
	DiveTestKit.tune(sim, STANDBY, DiveTestKit.wobble_ahead(sim))
	assert_float(sim.residual(STANDBY)).is_equal_approx(0.0, 1e-6)
	assert_dict(DiveTestKit.run_until(sim, &"boundary_crossed")).is_not_empty()
	sim.shift()
	DiveTestKit.run(sim, 10.0, 0.1)
	return sim.head_wear()


func test_a_flat_prediction_on_a_poorly_resolved_boundary_can_still_wear_the_head_and_on_a_well_resolved_one_does_not() -> void:
	assert_float(_wear_after_a_swap_prepared_flat(_poorly_scanned())).is_greater(0.0)
	assert_float(_wear_after_a_swap_prepared_flat(_well_scanned())).is_equal(0.0)


func test_standby_keeps_its_guess_through_the_crossing_until_the_residual_is_inside_the_band() -> void:
	var sim := _well_scanned()
	assert_dict(DiveTestKit.run_until(sim, &"boundary_crossed")).is_not_empty()
	var guess := DiveTestKit.wobble_ahead(sim)
	assert_bool(is_nan(guess.x)).is_false()

	DiveTestKit.run(sim, 2.0, 0.1)

	# Still the guess of the rock just entered, for the swap.
	assert_bool(sim.out_of_band()).is_true()
	assert_vector(DiveTestKit.wobble_ahead(sim)).is_equal(guess)
	DiveTestKit.tune(sim, STANDBY, guess)
	assert_float(sim.residual(STANDBY)).is_equal_approx(0.0, 1e-6)
	sim.shift()
	DiveTestKit.run(sim, 1.0, 0.1)
	# Settled: STANDBY looks to the next Boundary, and there is none.
	assert_bool(sim.out_of_band()).is_false()
	assert_bool(is_nan(sim.wobble_ahead_frequency())).is_true()


# --- The guess as a spread, and the odds (#174) -----------------------------

## The guess's spread, Vector2(frequency in hertz, amplitude): how far either
## way of its true component the Wobble beyond may lie.
func _spread(sim: DiveSimulation) -> Vector2:
	return Vector2(sim.wobble_ahead_spread_frequency(), sim.wobble_ahead_spread_amplitude())


func test_with_no_scan_there_is_no_spread_no_odds_and_nothing_sure() -> void:
	var sim := _unscanned()

	assert_bool(is_nan(sim.wobble_ahead_spread_frequency())).is_true()
	assert_bool(is_nan(sim.wobble_ahead_spread_amplitude())).is_true()
	assert_bool(is_nan(sim.standby_odds())).is_true()
	assert_bool(sim.wobble_ahead_sure()).is_false()


func test_the_guess_spread_narrows_with_clean_pulses() -> void:
	var sim := _poorly_scanned()
	var poor := _spread(sim)
	assert_float(poor.x).is_greater(0.0)
	assert_float(poor.y).is_greater(0.0)

	DiveTestKit.quiet_scan(sim, 2)
	var better := _spread(sim)
	DiveTestKit.quiet_scan(sim, 4)
	var best := _spread(sim)

	assert_float(better.x).is_less(poor.x)
	assert_float(better.y).is_less(poor.y)
	assert_float(best.x).is_less(better.x)
	assert_float(best.y).is_less(better.y)


func test_the_true_wobble_lies_inside_the_spread_however_poor_the_scan() -> void:
	var truth := _truth()
	for sim: DiveSimulation in [_poorly_scanned(), _well_scanned()]:
		var guess := DiveTestKit.wobble_ahead(sim)
		var spread := _spread(sim)
		assert_float(absf(truth.x - guess.x)).is_less_equal(spread.x)
		assert_float(absf(truth.y - guess.y)).is_less_equal(spread.y)


func test_the_guess_is_sure_only_once_well_scanned() -> void:
	assert_bool(_poorly_scanned().wobble_ahead_sure()).is_false()
	assert_bool(_well_scanned().wobble_ahead_sure()).is_true()


func test_a_wider_spread_gives_lower_odds_of_staying_in_the_band() -> void:
	var poor := _poorly_scanned()
	var well := _well_scanned()
	# Each STANDBY tuned flat against its own guess.
	for sim: DiveSimulation in [poor, well]:
		DiveTestKit.tune(sim, STANDBY, DiveTestKit.wobble_ahead(sim))
		assert_float(sim.residual(STANDBY)).is_equal_approx(0.0, 1e-6)

	assert_float(_spread(poor).x).is_greater(_spread(well).x)
	assert_float(poor.standby_odds()).is_greater_equal(0.0)
	assert_float(poor.standby_odds()).is_less(well.standby_odds())
	assert_float(well.standby_odds()).is_less_equal(1.0)


func test_the_odds_fall_as_standby_is_tuned_away_from_the_guess() -> void:
	var sim := _well_scanned()
	var guess := DiveTestKit.wobble_ahead(sim)
	DiveTestKit.tune(sim, STANDBY, guess)
	var on := sim.standby_odds()

	DiveTestKit.tune(sim, STANDBY, guess * Vector2(1.04, 1.0))
	var off := sim.standby_odds()
	DiveTestKit.tune(sim, STANDBY, guess * Vector2(1.15, 1.0))

	assert_float(off).is_less(on)
	assert_float(sim.standby_odds()).is_less(off)


func test_the_odds_fall_as_the_band_narrows() -> void:
	var fresh := _well_scanned()
	var worn := DiveSimulation.new(MediumLayout.layered([[0.0, DiveTestKit.soft(SOUND_CARRYING)], [BOUNDARY_M, DiveTestKit.hard(SOUND_CARRYING)]]))
	DiveTestKit.wear_head_gently(worn, 0.8)
	worn.set_power(0.5)
	DiveTestKit.run(worn, 5.0, 0.1)
	DiveTestKit.quiet_scan(worn, 6)
	DiveTestKit.run(worn, 5.0, 0.1)
	assert_float(worn.band()).is_less(fresh.band())
	# The same guess, the same STANDBY, a little off it in frequency.
	assert_vector(DiveTestKit.wobble_ahead(worn)).is_equal_approx(DiveTestKit.wobble_ahead(fresh), Vector2.ONE * 0.05)
	for sim: DiveSimulation in [fresh, worn]:
		DiveTestKit.tune(sim, STANDBY, DiveTestKit.wobble_ahead(fresh) * Vector2(1.05, 1.0))

	assert_float(worn.standby_odds()).is_less(fresh.standby_odds())


func test_the_drawn_spread_is_the_guess_and_its_rocks_residuals_are_the_odds() -> void:
	var sim := _poorly_scanned()
	DiveTestKit.tune(sim, STANDBY, DiveTestKit.wobble_ahead(sim))
	var waves := sim.waves(STANDBY, 3.0, 12)
	var guesses: Array = waves.guesses
	var residuals: Array = waves.residuals
	var inside: Array = waves.inside
	assert_int(guesses.size()).is_greater(1)
	assert_int(residuals.size()).is_equal(guesses.size())
	assert_int(inside.size()).is_equal(guesses.size())
	# The spread of guesses, now, reaches further either way than the guess alone.
	var now := PackedFloat64Array()
	for wave: PackedFloat64Array in guesses:
		assert_int(wave.size()).is_greater(1)
		now.append(wave[wave.size() - 1])
	assert_float(now[0]).is_not_equal(now[now.size() - 1])
	# Some of the rocks the poor guess allows leave STANDBY's Residual outside
	# the Band, and those are the rocks drawn outside it.
	assert_bool(inside.has(false)).is_true()
	for i in residuals.size():
		var reach := 0.0
		for value: float in residuals[i]:
			reach = maxf(reach, absf(value))
		if inside[i]:
			assert_float(reach).is_less_equal(sim.band() + 1e-6)
	# ACTIVE has no spread: the Wobble on the plasma is felt, not guessed.
	assert_array(sim.waves(ACTIVE, 3.0, 12).guesses).is_empty()


## A dive in soft rock over hard that Glides 100 m with no scan at all, so it
## stops past what the scan showed, the guess of the rock round it unsure.
func _glided_blind() -> DiveSimulation:
	var sim := DiveSimulation.new(MediumLayout.layered([[0.0, DiveTestKit.soft(SOUND_CARRYING)], [400.0, DiveTestKit.hard(SOUND_CARRYING)]]))
	sim.set_autopilot(DiveSimulation.STATION_REACTOR, true)
	sim.advance(0.1)
	sim.plot_glide(100.0)
	sim.start_glide()
	DiveTestKit.fly_glide(sim, true)
	assert_str(sim.glide_state()).is_equal(DiveSimulation.GLIDE_IDLE)
	return sim


func test_clean_pulses_at_a_glides_idle_firm_the_unsure_guess_of_the_rock_round_the_vessel() -> void:
	var sim := _glided_blind()
	var before := sim.wobble_ahead_confidence()
	assert_bool(sim.wobble_ahead_sure()).is_false()
	var spread := _spread(sim)

	for i in 4:
		sim.pulse()
		sim.advance(0.1)

	assert_float(sim.wobble_ahead_confidence()).is_greater(before)
	assert_bool(sim.wobble_ahead_sure()).is_true()
	if not is_nan(spread.x):
		assert_float(sim.wobble_ahead_spread_frequency()).is_less(spread.x)
		assert_float(sim.wobble_ahead_spread_amplitude()).is_less(spread.y)
	# Still the rock round the vessel, and the truth inside the spread.
	assert_str(sim.glide_state()).is_equal(DiveSimulation.GLIDE_IDLE)
	var truth := DiveTestKit.wobble_in(DiveTestKit.soft(SOUND_CARRYING))
	assert_float(absf(truth.x - sim.wobble_ahead_frequency())).is_less_equal(sim.wobble_ahead_spread_frequency())
	assert_float(absf(truth.y - sim.wobble_ahead_amplitude())).is_less_equal(sim.wobble_ahead_spread_amplitude())


func test_a_noisier_pulse_at_idle_firms_the_guess_less_than_a_quiet_one() -> void:
	var quiet := _glided_blind()
	var loud := _glided_blind()
	quiet.set_quiet_ship(true)
	DiveTestKit.run(quiet, 10.0, 0.1)
	assert_float(quiet.noise()).is_less(loud.noise())

	for sim: DiveSimulation in [quiet, loud]:
		sim.pulse()
		sim.advance(0.1)

	assert_float(loud.wobble_ahead_confidence()).is_less(quiet.wobble_ahead_confidence())


# --- The countdown --------------------------------------------------------------

func test_with_no_scan_the_countdown_knows_only_what_listening_hears() -> void:
	var sim := _unscanned()
	assert_bool(sim.listening().hears()).is_false()
	assert_bool(is_inf(sim.boundary_countdown())).is_true()
	assert_bool(is_inf(sim.boundary_countdown_doubt())).is_true()

	# The call comes (the Boundary is seconds away) and no point has returned:
	# the countdown knows the Boundary only as listening hears it (#243).
	assert_dict(DiveTestKit.run_until(sim, &"boundary_approaching")).is_not_empty()

	var heard := sim.listening()
	assert_bool(heard.hears()).is_true()
	assert_float(sim.boundary_countdown() * sim.speed()).is_equal_approx(heard.metres, 1e-3)
	assert_float(sim.boundary_countdown_doubt() * sim.speed()).is_equal_approx(heard.doubt, 1e-3)


func test_a_scanned_boundary_is_counted_down_to_with_a_doubt() -> void:
	var sim := _well_scanned()

	var first := sim.boundary_countdown()
	assert_float(first).is_greater(0.0)
	assert_float(first).is_less(sim.boundary_countdown_cap())
	assert_float(sim.boundary_countdown_doubt()).is_greater(0.0)
	# About right: the truth lies within a few doubts of the best figure.
	var true_seconds := (BOUNDARY_M - sim.depth()) / sim.speed()
	assert_float(absf(first - true_seconds)).is_less(3.0 * sim.boundary_countdown_doubt() + 1.0)
	DiveTestKit.run(sim, 5.0, 0.1)
	assert_float(sim.boundary_countdown()).is_less(first)


func test_the_countdowns_doubt_is_smaller_after_a_quiet_ship_scan_than_after_one_pulse_under_way() -> void:
	var poor := _poorly_scanned()
	var well := _well_scanned()
	# Both under way at the same depth.
	while poor.depth() < well.depth():
		poor.advance(0.1)

	assert_bool(is_inf(poor.boundary_countdown())).is_false()
	assert_float(poor.speed()).is_equal_approx(well.speed(), 1e-3)
	assert_float(well.boundary_countdown_doubt()).is_less(poor.boundary_countdown_doubt())


func test_stopped_the_boundary_is_never_reached() -> void:
	var sim := _well_scanned()

	sim.set_quiet_ship(true)
	DiveTestKit.run(sim, 60.0, 0.1)

	assert_float(sim.speed()).is_equal(0.0)
	assert_bool(is_inf(sim.boundary_countdown())).is_true()


# --- The scan alone ---------------------------------------------------------------

## Test values only: rock that sounds exactly like the soft rock (as hard and
## as open, so the Boundary between them returns no echo) and cuts as fast,
## but is stronger, so its Wobble is another.
func _soft_twin() -> Medium:
	var soft := DiveTestKit.soft(SOUND_CARRYING)
	return Medium.new(&"twin", soft.hardness, soft.strength + 2.0, soft.porosity, 300.0, 1.0,
			{&"quartz": 1.0}, SOUND_CARRYING)


## Two dives given the same commands over ground that returns the same echoes:
## soft rock down to hard rock at 140 m, and the same with a Boundary the scan
## cannot see, into the soft rock's twin, at 60 m. Both scanned alike from the
## same depth and under way again.
func _alike_to_the_scan() -> Array[DiveSimulation]:
	var dives: Array[DiveSimulation] = []
	for layers in [[[0.0, DiveTestKit.soft(SOUND_CARRYING)], [140.0, DiveTestKit.hard(SOUND_CARRYING)]],
			[[0.0, DiveTestKit.soft(SOUND_CARRYING)], [60.0, _soft_twin()], [140.0, DiveTestKit.hard(SOUND_CARRYING)]]]:
		var sim := DiveSimulation.new(MediumLayout.layered(layers))
		sim.set_power(0.5)
		DiveTestKit.run(sim, 5.0, 0.1)
		DiveTestKit.quiet_scan(sim, 6)
		DiveTestKit.run(sim, 5.0, 0.1)
		dives.append(sim)
	return dives


func test_the_same_points_give_the_same_confidence_and_countdown_whatever_the_ground_really_is() -> void:
	var dives := _alike_to_the_scan()
	var plain := dives[0]
	var hidden := dives[1]
	assert_int(hidden.point_count()).is_equal(plain.point_count())
	assert_float(hidden.depth()).is_equal(plain.depth())

	assert_float(plain.wobble_ahead_confidence()).is_greater(0.0)
	assert_float(hidden.wobble_ahead_confidence()).is_equal(plain.wobble_ahead_confidence())
	assert_bool(is_inf(plain.boundary_countdown())).is_false()
	assert_float(hidden.boundary_countdown()).is_equal(plain.boundary_countdown())
	assert_float(hidden.boundary_countdown_doubt()).is_equal(plain.boundary_countdown_doubt())


func test_the_scan_can_mislead_an_inferred_boundary_far_from_the_next_real_one_is_still_counted_down_to() -> void:
	var hidden := _alike_to_the_scan()[1]
	var to_the_next_boundary := (60.0 - hidden.depth()) / hidden.speed()

	# The countdown is to where the scan put a Boundary, well beyond the one
	# the Head will meet first, and the guess is as sure as that scan.
	assert_float(hidden.boundary_countdown()).is_greater(to_the_next_boundary * 1.5)
	assert_bool(is_nan(hidden.wobble_ahead_frequency())).is_false()
	# The Boundary nobody saw comes first all the same.
	var crossed := DiveTestKit.run_until(hidden, &"boundary_crossed")
	assert_str(String(crossed.to)).is_equal("twin")


func test_the_countdown_does_not_wait_at_due_for_a_boundary_it_cannot_know_of() -> void:
	# Two dives the scan cannot tell apart, run on side by side: until a
	# crossing is felt in one of them, their countdowns stay the same.
	var dives := _alike_to_the_scan()
	var plain := dives[0]
	var hidden := dives[1]

	var steps := 0
	while hidden.medium().name == &"soft" and steps < 6000:
		assert_float(hidden.boundary_countdown()).is_equal(plain.boundary_countdown())
		assert_float(hidden.wobble_ahead_confidence()).is_equal(plain.wobble_ahead_confidence())
		plain.advance(0.1)
		hidden.advance(0.1)
		steps += 1

	assert_str(String(hidden.medium().name)).is_equal("twin")


func test_past_the_last_boundary_the_guess_never_has_a_wobble_of_no_frequency() -> void:
	# A scan made in noise puts the Boundary a little off where it is; past
	# it, with no Boundary left ahead, whatever the scan still shows ahead
	# must never read as a confident Wobble of 0 Hz.
	for pulses in range(1, 7):
		var sim := _dive()
		for i in pulses:
			sim.pulse()
			sim.advance(0.5)
		assert_dict(DiveTestKit.run_until(sim, &"boundary_crossed")).is_not_empty()

		for i in 600:
			DiveTestKit.cancel_wobble(sim)
			sim.advance(0.1)
			var frequency := sim.wobble_ahead_frequency()
			assert_bool(is_nan(frequency) or frequency > 0.0) \
					.override_failure_message("a guess of %f Hz, confidence %f" % [frequency, sim.wobble_ahead_confidence()]) \
					.is_true()
