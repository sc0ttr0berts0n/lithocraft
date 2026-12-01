# The transducer and the spot shot

**The transducer** (#192, `sim/transducer.gd`, `Transducer`, a subsystem owned as `_transducer`): every pulse heats it (the spot shot's too, the Sweep's not yet: #197), and it bleeds the heat off by Newton cooling each step, stranded too.
Past its mark (`transducer_mark()`) it raises the margin in `Echoes.heard_noise(noise, grade, weakening)`, so every echo, the Sweep's too, is heard less clearly; every hearing goes through `DiveSimulation._heard_noise()`.
At the top every pulse is refused (`&"pulse_refused" {station}`) until it has cooled back to the mark (`transducer_locked()`); the self-pulsing Beam keeps counting ground while locked and fires once cooled.
`transducer_heat()`, `transducer_mark()` and `transducer_locked()` are the queries; Navigation's left column shows the heat as a bar (#246).
A test that sends many pulses waits out a locked transducer in a bounded loop: `advance()` does nothing once the dive is over, so an unbounded wait hangs.

**The spot shot** (`DiveSimulation.spot_shot()`, the Reactor's P) aims itself where the projected path crosses the Inferred Boundary ahead (`LookAhead.crossing_on()`), at the narrowest Beam width whose cone takes in the stretch of path where the crossing may lie (`LookAhead.doubt_metres()`, `Beam.narrowest_taking_in()`), WIDE if none; with no crossing it goes dead ahead at narrow.
It has its own axis and width (`Beam.rays_of()`, `Beam.half_angle_of()`) and never calls `_beam.sent()`, so `scan.md`'s "only `_send_pulse()` reads the aim" still holds and Navigation's Beam, aim, switch and autopilots are left as they were; it raises `&"spot_shot_sent" {width, aimed, drowned}`.
`LookAhead.look()` takes a `crossing`: STANDBY's guess is as sure as the patch where the path crosses (this overtakes `look-ahead.md`'s "along the Head's direction" for the guess only), so a shot there firms it more than a pulse dead ahead.
Where the path turns off the patches, the Boundary ahead is carried as its nearest patch's plane at confidence 0; with no crossing, or stopped, the guess falls back to dead ahead.
The crossing is worked out again only when the scan, the Drive's setting or a 5 m stretch changes it; the countdown and `rock_ahead()` stay dead ahead.

**The Sweep.**
`Sweep` (`sim/sweep.gd`, owned as `_sweep`) winds one narrow beam about the heading it began on, from the Beam's half-angle (`sweep_from_angle()`) out to 90 degrees, spaced for equal area (#242): ray i sits where the cosine of its off-axis angle has fallen evenly, (i + 1/2) / `rays()` of the way, turned the golden angle from the last, so rays per solid angle are even, none behind.
`Sweep.spiral_at()` is the one source for `direction()` and the view; `reached_angle()` follows the same curve and so rises quickly at first.
Each ray listens 2 x range / `_LISTEN_SPEED_M_S` (`sweep_duration()` is its rays times that, so a longer range takes longer), out to the range or `Echoes.reach(Sweep.gain())`, whichever is nearer; a step casts only the rays now due (`Sweep.due()`).
The smear is a picture drawn as if the scanner stood still: each ray leaves the Head as it is now (`Sweep.direction(index, heading())`) and is placed as if from where and how the Sweep began (`Sweep.where_placed()`).
Its points wait in `_sweep_heard` and go in a batch every `_HAND_IN_S` (`_hand_in_sweep()`: one `_take_in()`, then the look-ahead), so the fit and the views never change every step.
`start_sweep()` and `stop_sweep()` are readings; a Sweep cut short (`stop_sweep()`, or stranded) keeps what it heard; `&"sweep_started"` and `&"sweep_ended"` (`finished`) frame it.
A deaf mode (the Glide, #123) ends it with `_end_sweep(false)` and refuses `start_sweep()`.

**The spot shot's queries** (#221): `spot_shot_width()`, `spot_shot_half_angle()`, `spot_shot_axis()`, `spot_shot_crossing()`, `spot_shot_crossing_doubt()`, `spot_shot_onward()`, `spot_shot_firming()` and `spot_shot_section(behind, beyond, count)`, from `LookAhead.shot_at()` and `LookAhead.section_of()` (inner classes `Shot`, `Section`).
The aim and width come only from `DiveSimulation._shot()`, and `_send_spot_shot()` sends by that same `Shot`, so what is drawn is what is sent.
The crossing is found once, in the step, by `_find_crossing()` (`LookAhead.shot_at()` into `_found`, shared with STANDBY's guess in `_look_ahead()`, and again at the end of `advance()` for a command since the last step): a walk of the whole projected path, about 11 ms on the slowest turn, so never in a query.
`_shot()` only aims that `Shot` from where the Head is now (`LookAhead.aimed_from()`, constant work), so every `spot_shot_*` query but the section and `expected_crossing()` are constant work, and a crew's command reaches them at the next step; `spot_shot_section()` walks the patches every call, so a view asks only when what it shows would change (`SpotShotSection._stale()`).
**The Sweep heats the transducer** (#197, `Transducer.heated()`, `Sweep.heat_per_ray()`): heat per ray grows with range, so a Sweep heats about as fast at every range, levelling near 35% from cold, under the 50% mark; a locked transducer sends no rays.
