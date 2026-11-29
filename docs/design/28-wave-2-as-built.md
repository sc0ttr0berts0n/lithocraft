# Wave 2 of spec #168, as built

Wave 2 (29 November 2026) built #169 (STANDBY after a Glide from the Crawl), #176 (power priorities and the ship's noise floor), #171 (steps name their deeds, and Navigation shows the next pulse) and #180 (the Cockpit) side by side.
Vocabulary follows `GLOSSARY.md`.

## The size test is gone (overturns #164's decision)

- **The developer dropped the line limit on `sim/dive_simulation.gd`** on 29 November 2026, overturning #164's "the gain is held by a size test" (`27-wave-1-as-built.md`).
  Their reason: "lets not put a number on a qualitative goal. the class needs to make sense. it needs to be the best it can be and be extensible without an arbitrary limit."
- `test/dive_simulation_size_test.gd` is deleted.
  The rule now is qualitative (`simulation-interface.md`, "Subsystems"): `DiveSimulation` is the simulation's one interface and the conductor of the step; a body of state and rules that stands on its own belongs in its own subsystem class; the reviewer judges whether the class makes sense and stays extensible, not its length (`docs/conventions/review.md`).
- After this wave the file is about 3,660 lines; no code was moved to save lines.

## STANDBY after a Glide from the Crawl (#169)

- **Only the order was wrong**: `start_glide()` now reads the rock the Glide begins in (the guess held, or else the Wobble felt on the plasma) before `_glide.start()`, while the plasma still feels the rock. Three lines reordered, no subsystem added.
- A Glide from the Crawl that crosses no Boundary leaves STANDBY guessing the rock it began in, and a Shift at idle tuned to that guess lands in the Band.

## Power priorities and the noise floor (#176)

- **Every system has a power priority**, 1 to 5, the design's defaults (`26-station-panels.md`, `24-after-first-full-dive.md`): 1 the Reactor at idle, the Arm, Navigation and Thermal; 2 Comms; 3 the Bore Station; 4 the Habitat lights; 5 the Fabricator. The Reactor is the supply, so its 1 only means it is never shed.
- **The Drive has no priority**: it is served last from what the systems leave, as before. Within priority 1 the Arm is served first, then Navigation, then Thermal.
- **Quiet Ship switches off everything above priority 1** through `share(..., powered_to)`; a system switched off asks nothing, while one shed by a real shortage keeps its ask, so it reads as starved.
- **The new systems' steady draws are small**, and the Reactor's full output went from 1.1 to 1.11 so a full Drive still fits beside them.
- **The noise floor is a new subsystem, `NoiseFloor`**: the moving Head (hum, grip waves, jet), the Reactor's idle hum and each system's draw times its loudness. `noise()` keeps its meaning (the moving Head's part, 0 at idle); `noise_floor()` is the sum, and what every pulse is heard against.
- **A pulse's clarity is its echo over the heard noise** (`Echoes.clarity()`), and each pulse module grade (1 to 3) lowers the margin it needs; grade 1 hears exactly as before. The grade is kept between dives; priorities reset each dive.
- Model only: `set_power_priority` and `fit_pulse_module` have no key or screen.
- Real basis: an echo sounder's detection is signal against its own vessel's noise, the propulsion loudest, then the pumps and machinery that run.

## Steps name their deeds; the Beam's countdown (#171)

- **Four steps now say what deed ticks them**: the Beam's own pulsing names the ground it must cover (read from `Beam.pulse_every()`, so the tuned 15 m is never copied into text); "Narrow the Beam, then pulse" ticks on a pulse at narrow width and names the `pulse` key; "Sweep for target A" ticks when the Sweep finishes with the region narrowed; "Turn for home" ticks as the Lithocraft rises.
- **The countdown is on Navigation's scan strip**, the Beam label ("PULSE IN 12 m", falling as the vessel covers ground), not on the status line, which is in `habitat.gd`. On a display too narrow for the whole label at the smallest font, the countdown is left out.
- **"No manual tick" is a test**: no public command names the Checklist or a tick, and every public Checklist method other than `tend()` returns a value.
- Every step id has its required words in `test/scenario_test.gd::_STEP_WORDS`.

## The Cockpit (#180)

- **A seat at the Head end cap**, at the Drive's angle round the ring, facing the Head in every attitude and rolling only about the Bore toward the felt up; with down along the Bore it keeps the roll it had. The Drive's flight display is drawn low in front of the eyes.
- **F at the Drive goes in, F or Esc comes out to the Arm.** Seated, Esc leaves the Cockpit rather than letting go of the mouse; Space still lets go.
- **W pitches down (toward diving), S up; A / D yaw**: the Drive's own nudges, finely in a Glide.
- **Q / E roll only while the Drive steers straight up or down and no Glide runs** (turning the lean); anywhere else a notice says the Lithocraft rolls only there, because the simulation's vessel does not roll.
- **R is the Drive's autopilot in the Cockpit**, since E rolls there. Every other Drive key still works seated.
- **Being seated attends the Drive alone**; on the way in, during the Arm's carry, no Station is attended.
- **The Beam's aim keys changed only their text**, "beam roll left / right" (F / H) and "beam pitch down / up" (K / I); their action names stay, since Scenario steps name them.
- The screenshot tool gained `--look cockpit` (`ShotPlan.LOOK_COCKPIT`), which seats the crew there (integrator, from #180's note).
- The whole suite found the Cockpit's "seat" and "yaw" (avoided for Station and Lean) and its room colours; the integrator listed them as other senses (`convention_test.gd`: the Cockpit is the Drive's seat by its glossary entry, and #180 names A / D yaw) and `cockpit.gd` as a room script, not a screen (`station_theme_test.gd`).

## For the developer

- Should the Beam's countdown also replace "pulses as it goes" on Navigation's status line (`habitat.gd::_beam_line()`)? Left unchanged (#171). Answered: yes, one wording everywhere (the orchestrator's call), wave 4 with #201 (`29-wave-3-as-built.md`).
- Is the Drive outside the power priorities right, or should it have one (#176)? Answered: priority 2, built in #177.
- `set_power_priority` and `fit_pulse_module` exist with no key or screen: a model only, as #176 asked (#176).
- Roll is dead off vertical and in a Glide, since the vessel cannot roll; #180's "Q/E steer" holds only straight up or down (#180). Answered: it should roll in any attitude, upright to gravity by default (#204).
- Which way W pitches: down, toward diving, as built (#180). Answered: yes.
- Where the seat sits on the end cap once the front window (#181) is in (#180). Answered: right in front of the front window, with a good view of it, with #181.

## Notes for later tickets

- #177 (two-second shedding) steps `PowerBudget.share()`'s `powered_to` down from 5 to 1 over its two seconds; today `_share_power()` passes 1 under Quiet Ship or `LOWEST_PRIORITY`.
- #192's transducer heat raises the margin a pulse needs in `Echoes.heard_noise()`, where the pulse module grade already acts.
