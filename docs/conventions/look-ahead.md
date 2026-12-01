# The look-ahead

**The look-ahead** (`sim/look_ahead.gd`, `LookAhead`, a subsystem owned as `_look`): the Inferred Boundary ahead along the Head's direction, the Boundary countdown and the scan's guess of the Wobble beyond, looked at after each move and each pulse (`DiveSimulation._look_ahead()`).
It is handed the patches (`BoundaryFit.ahead()`, see `scan.md`), where the Head is and how far it has come, and never the layout: where a Boundary is, when it comes and how sure that is are functions of the points alone, so a scan that puts a Boundary where none is misleads the countdown and the guess alike.
It is told two things besides, both of which the crew have by other means: that a crossing was felt (`felt_crossing()`, from `_watch_boundaries()`), and the Wobble the echoes carry (`_wobble_beyond()`: the Medium's beyond the next Boundary the Head's line meets, `MediumLayout.next_meet()`, or the Medium's the Head is in when none lies ahead).
Which Boundary that is, never where the line meets it, seeds the guess's errors (its mean depth), so a guess does not jitter as the Head moves along a wavy surface.
A test scans its source for any name of the layout (`look_ahead_test.gd`), and it is tested on patches alone, as the fit is on points alone; new look-ahead behaviour goes there.
STANDBY's preview is that guess (`sim/wobble_guess.gd`, `WobbleGuess`): a sum of sines, the Wobble the echoes carry placed off the truth in frequency and amplitude, and spurious sines beside it.
Both shrink as `wobble_ahead_confidence()` rises, the error faster than the spurious sines; which way a Boundary's guess errs and its spurious sines are fixed by the Boundary, so a guess sharpens or blurs and never jitters.
That confidence is the Inferred Boundary's ahead, whether or not a Boundary truly lies there.
`wobble_ahead_frequency()` and `wobble_ahead_amplitude()` are the guess's true component (NAN with no Inferred Boundary ahead: no call or nearness ever tells it), `wobble_ahead_spurious()` the spurious sines' amplitudes summed, and `wobble_wave(CHANNEL_STANDBY, seconds)` the whole sum, never NAN.
STANDBY's predicted Residual (`residual*(CHANNEL_STANDBY)`) is its Counter-wave against the true component as guessed, so it reads flat on a guess that is wrong and the truth arrives at the Boundary; NAN, drawn "—", with no scan.
`residual_wave(CHANNEL_STANDBY, seconds)` keeps the spurious sines in it, a ripple no tuning removes and only a better scan does.
The guess is held as it was from a crossing until ACTIVE's Residual is inside the Band in the Medium entered (so STANDBY reads against the rock it was prepared for when it is swapped in), then looks to the next Boundary.
A crossing felt also spends whatever the scan put just ahead of it (`LookAhead._SCAN_OUT_M`): that was this Boundary, placed a little deep, not another.
`settling_in()` is true for that stretch and no other: a Residual outside the Band with no Boundary just crossed is a mistuned ACTIVE, not a crossing.
The Boundary countdown is `boundary_countdown()` and `boundary_countdown_doubt()`, seconds: the distance to the Inferred Boundary ahead over the speed now, and a plus-or-minus that shrinks with its confidence.
It reads only the scan, never the layout, and is INF ("> 5 min", `boundary_countdown_cap()`) with no Inferred Boundary ahead, when stopped, or beyond the cap.
Once the Head has come to where the scan put a Boundary with no crossing felt it reads 0, due, its plus-or-minus growing by every metre run past; run `_SCAN_OUT_M` past, the scan was wrong, and the countdown and the guess fall back to whatever patches lie further ahead.
The Checklist's "Pretune standby" steps hold while STANDBY's predicted Residual is inside the Band (`Scenario.standby_pretuned()`): they read the guess, which is what the crew can see, so they tick on a misleading guess and never with no scan.
A Scenario whose Checklist asks for a pretune therefore gives the crew a scan first: a pulse step before it, or a pulse sent in `prepare` (the Shift drill).
In the First dive that step is "Pulse until Navigation shows the Boundary ahead" (`Scenario.scan_shows_boundary_ahead()`: a guess exists, however many pulses it took), ticking at once when an earlier scan already shows it; surface control's survey counts, so the granite's ticks at once on the survey's faint guess (#118).
A Shift lets the Reactor's autopilot go and may leave the Residual outside the Band, so each Shift step of the First dive and the Shift drill is followed by "Select active and tune it until the Residual is inside the Band" (`Scenario.settled_in()`), which ticks at once after a Shift that left it inside.
Its "Shift" steps tick on `&"shift_result"` in that Medium, and the phase after a Boundary begins once the Residual is inside the Band there (`Scenario.settled_in()`), however it got there.
Step states reach the view and tests as `DiveSimulation.STEP_*`, as Station names do.

**The guess's spread and odds** (#174).
`WobbleGuess` is a distribution: `spread()` is its half-width either way of the true component, narrowing with confidence to a floor of what the scan resolves (3% in frequency, 0.03 in amplitude, wider than a tuning key's step), and the truth always lies inside it.
`sure()` is confidence of at least `_SURE` (0.8): about three Quiet Ship pulses, never one pulse under way.
`odds_in_band(counter, band)` counts a 9 by 9 grid of the Wobbles the spread allows, each as likely, spurious ripple left out; the simulation asks it through `standby_odds()`, with `wobble_ahead_spread_frequency()`, `wobble_ahead_spread_amplitude()` and `wobble_ahead_sure()` beside it.
`waves(CHANNEL_STANDBY, …)` also returns `guesses`, `residuals` and `inside` for five of the allowed Wobbles at a third of `steps` (`_SPREAD_COARSER`), for the cost budget; they are empty on ACTIVE and with no scan.
A guess held at a Glide's idle firms with each pulse (`LookAhead.firm(truth, clarity, seed)`, called by `_firm_held_guess()` after `_send_pulse()`): each pulse takes a share of the doubt left, more the cleaner it is heard.
The first idle pulse rebuilds the guess round the rock round the vessel, so its middle may jump once; a hold after a crossing does not firm.

**The crossing (#192).** STANDBY's guess is as sure as the scan is where the projected path crosses the Inferred Boundary ahead, not along the Head's direction: `transducer-and-spot-shot.md`.

**Listening (#243).** `Listening` (`sim/listening.gd`, owned as `_listening`) hears the next Boundary along the Head's line from the Head's own cutting (`_cutting`: the gripped share of the Drive's power times the Head's activity, 0 in a Glide, at idle and in Quiet Ship); it keeps no memory, so it drops the moment the cutting stops.
Its truth comes from the layout in `DiveSimulation._listen()` (`next_meet`, `MediumLayout.boundary_normal_at()`, `contrast_between`), called at the top of `_look_ahead()` before the holding check; reach and doubt are in the class, reach scaled by the rock's sound-carrying and the square root of the cutting, doubt by distance alone, and a zero-contrast Boundary is silent.
`LookAhead.look()` takes the `Listening.Heard` beside the patches and never the layout: heard nearer than any patch it becomes the sighting; where the scan has one too, the confidences combine as independent hearings (`LookAhead._together()`), which anything else that sounds the rock should use.
`Sighting.doubt` is the countdown's ± taken at look time, not `doubt_metres()` at query time; queries `listening()` and `listening_reach()`.
