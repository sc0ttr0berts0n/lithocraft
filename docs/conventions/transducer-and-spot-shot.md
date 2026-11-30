# The transducer and the spot shot

**The transducer** (#192, `sim/transducer.gd`, `Transducer`, a subsystem owned as `_transducer`): every pulse heats it (the spot shot's too, the Sweep's not yet: #197), and it bleeds the heat off by Newton cooling each step, stranded too.
Past its mark (`transducer_mark()`) it raises the margin in `Echoes.heard_noise(noise, grade, weakening)`, so every echo, the Sweep's too, is heard less clearly; every hearing goes through `DiveSimulation._heard_noise()`.
At the top every pulse is refused (`&"pulse_refused" {station}`) until it has cooled back to the mark (`transducer_locked()`); the self-pulsing Beam keeps counting ground while locked and fires once cooled.
`transducer_heat()`, `transducer_mark()` and `transducer_locked()` are the queries; Navigation's status line shows the heat (`NavigationStation._listening_line()`).
A test that sends many pulses waits out a locked transducer in a bounded loop: `advance()` does nothing once the dive is over, so an unbounded wait hangs.

**The spot shot** (`DiveSimulation.spot_shot()`, the Reactor's P) aims itself where the projected path crosses the Inferred Boundary ahead (`LookAhead.crossing_on()`), at the narrowest Beam width whose cone takes in the stretch of path where the crossing may lie (`LookAhead.doubt_metres()`, `Beam.narrowest_taking_in()`), WIDE if none; with no crossing it goes dead ahead at narrow.
It has its own axis and width (`Beam.rays_of()`, `Beam.half_angle_of()`) and never calls `_beam.sent()`, so `scan.md`'s "only `_send_pulse()` reads the aim" still holds and Navigation's Beam, aim, switch and autopilots are left as they were; it raises `&"spot_shot_sent" {width, aimed, drowned}`.
`LookAhead.look()` takes a `crossing`: STANDBY's guess is as sure as the patch where the path crosses (this overtakes `look-ahead.md`'s "along the Head's direction" for the guess only), so a shot there firms it more than a pulse dead ahead.
Where the path turns off the patches, the Boundary ahead is carried as its nearest patch's plane at confidence 0; with no crossing, or stopped, the guess falls back to dead ahead.
The crossing is worked out again only when the scan, the Drive's setting or a 5 m stretch changes it; the countdown and `rock_ahead()` stay dead ahead.
