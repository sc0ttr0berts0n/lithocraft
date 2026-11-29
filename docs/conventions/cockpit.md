# The Cockpit

The Drive's seat (#180, `view/cockpit.gd`, `Cockpit`); its keys are in `key-map.md`.

- A seat at the Head end cap (`habitat.gd::cockpit_eye()`: the Drive's angle round the ring, `COCKPIT_RADIUS` out, 1 m from the cap), facing the Head in every attitude and rolling only about the Bore toward the felt up (keeping its roll while down lies along the Bore); it shows the Drive's `FlightDisplay` texture low in front of the eyes.
  The Arm holds the seat on behalf of a Station (`sit(station)`, `stand()`, `seat(..., in_seat)`, `in_seat()`; `station()` stays the Drive) and its rail follows the crew's z there, not the ring; the Habitat tells it the seat's pose each step (`set_seat`) before `step`.
  Seated, `_at()` is true for the Drive alone, false for every Station during the carry, and `_wheres()` is [ANYWHERE, COCKPIT, DRIVE]. `seat_in_cockpit()` / `in_cockpit()` are the Habitat's; the seated look is `Cockpit.LOOK`, and the screenshot tool's `--look cockpit` (`ShotPlan.LOOK_COCKPIT`) seats there.
  Q / E roll calls `nudge_heading` only while the Drive steers straight up or down and no Glide runs (the lean); anywhere else a notice says the Lithocraft rolls only there, since the simulation's vessel does not roll.
