# Wave 1 of spec #168, as built

Wave 1 (29 November 2026) built #164 (the simulation's main class split) and #173 (small fixes from the first full dive) side by side, and #189, the throwaway Station panels prototype.
Vocabulary follows `GLOSSARY.md`.

## The main class split (#164)

- **Eight subsystems moved out, the interface kept one class**: `PowerBudget`, `DriveSteering`, `StationCalls`, `Tunnel`, `SurveyLink`, `Survey`, `Scan` and `DebugCommands`; `DiveSimulation` keeps every command, query, event and constant, in the same order, and delegates.
  `sim/dive_simulation.gd` went from 4,641 lines to 3,619, and a three-dive headless trace is byte-identical to the base's, so nothing a player sees changed.
- **The tunnel and the link are split by what each holds**: `Tunnel` has the walls, the seal, the seal-coming call's share and the link's capacity and light share; `SurveyLink` has the survey aboard, the priority and switch, sending, what was paid and uploaded, `Repairs` and the paid event.
- **Payment lives in `SurveyLink`**, not a class of its own, because the same data (what is aboard, what was paid) moves between them.
- **`SurveyLink` is kept between dives**, because what was paid is kept: `_KEPT_BETWEEN_DIVES` names `_link` in place of `_paid` and `_uploaded`, and `_start_fresh()` calls its `begin_dive()`.
- **The debug commands stay `debug_*` methods on `DiveSimulation`**, since tests and the view find them by reflection and they act on the other subsystems; `DebugCommands` holds their constants, rules and the scan view's index.
- **Casting rays through the rock moved to `MediumLayout`** (`echoes_along()`, `boundary_seed()`, `contrast_between()`), since it reads the layout; `Scan` is scan side and is only handed echoes.
- `start_below()` and `debug_next_boundary()` now share one `_travel()`; `StationCalls` keeps each call's urgency range in one table, `_RANGES`; the Glide's cached reach (`ReachWorked`) stays in the main class, the Glide being out of scope.
- **The gain is held** by `test/dive_simulation_size_test.gd`, which fails past 3,700 lines.

## Small fixes from the first full dive (#173)

- **Holding a Reactor tuning key repeats it** at the keyboard's own repeat rate (OS key echo, not a timer of the game's); only the two tuning keys repeat.
- **The scan display's words keep off its points and Boundaries** in all three views, since they share one layout; only a pane's title and one scope ring number may lie over data, and only where nowhere else is clear, which keeps the existing label tests.
  The marks' grid is kept between redraws while they have not moved, because the first version put the cost budget's hull at its worst over its limit.
- **The surface is drawn on Navigation**: on the forward scope a line with the sky shaded above it, named "surface"; on world-up a ring over the vessel.
- **The Column in the Bore is drawn on whole pixels**, sampled four times over each pixel's footprint and interpolated between physics steps, for the flicker the play test saw as it scrolled.
- **The "density plot" is the tunnel panel's porosity trend** (the play test's transcript 2, 04:07 to 04:17); its axes are now labelled.
- **A mouse sensitivity slider is on the start menu**, kept in `user://settings.cfg`; default x1.00 (the old feel), range x0.2 to x2.0.

## The Station panels prototype (#189)

- Built on its branch (`prototype/station-panels`), variants listed on #189, awaiting the developer's pick in #190.

## For the developer

- Whether the default mouse sensitivity should drop below x1.00, since the play test found it too sensitive (#173).
- Whether more keys should repeat when held (the Drive's power and effort, the heat split); only the Reactor's two tuning keys do now (#173).
- Which Station panels variant to take (#190).
