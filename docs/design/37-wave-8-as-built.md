# Wave 8, as built

Wave 8 (30 November 2026) closed the panels' gaps from wave 7's side-by-sides and built the last pair: #222 (the screenshot tool presses keys), #223 (the panels' gaps), #221 (the Reactor's spot-shot diagram) and #197 (Navigation's PLOT and PROSPECT).
Every Station is now a pair.
Vocabulary follows `GLOSSARY.md`; the conventions are in `docs/conventions/screen-*.md`, Navigation's pair in `screen-navigation-pair.md`.

## The screenshot tool presses keys (#222)

- `--key "<seconds> <action> [index]"` presses a key-map action or a keyless strip or tab command through `Habitat.run_key()`, on shot, flat and sheet lines; the index defaults to 0, as a key or a control passes it.
- An unknown action is refused when the arguments are read, against every `_key_*` handler, so a renamed action fails `shot_recipes_test`.
- New tiles: Thermal's SPLIT, GLIDE HEAT, STRANDING and EMERGENCY STORE; the Reactor's POWER tab, stranded too; Comms' QUEUE, LINK, MESSAGES, RESCUE and STORE; the Bore's ASSAY and CHAMBERS; the Drive's Glide close-up.
- Recipe fixes: stranded tiles start below the surface (`debug_strand` is refused at it); locked-on Bore tiles look from the Column, where the Arm carries the crew.

## The panels' gaps (#223)

- **°C on the panels, kelvin in the simulation**: Thermal shows °C everywhere, as the prototype does, through one conversion (`ThermalGauge.celsius()`).
- **History** for HULL, SPEED and DEPTH: two minutes of dive time (240 samples, one each half second), view state on the Station, so a new dive clears it. HULL's thresholds read "warns N" and "bears N" (about 50 °C apart); the speed plot runs from 0 to at least the glance's crawl scale, depth over at least a metre; Thermal's scale bar and trend arrow stay, the chart under them.
- **PAID · name** in green for 4 dive-seconds when a record pays, seen by `paid()` rising as the record leaves `transmission()`: no new event.
- **The Comms "stray band"** was an image viewer's downscaling: pixel-checked uniform, nothing changed (orchestrator accepted).
- **The Bore's zoom names its rocks** in the widest part of each run no feature covers.

## The spot shot's section (#221)

- Queries test-first (`spot_shot_width()`, `_half_angle()`, `_axis()`, `_crossing()`, `_crossing_doubt()`, `_onward()`, `_firming()`, `_section()`), from `LookAhead.shot_at()` and `section_of()`; the shot sent is the shot drawn.
- **An upright side view**: across level toward the crossing, up is up, one scale, angles true, the same convention as Navigation's PLAN and SECTION; a straight-down dive draws the path down the panel, not to the right as the prototype's level staging did.
- **"firms ×n"**: how clearly the shot's echo off the crossing would be heard now over how clearly a cool transducer would hear it over the same noise; 1.00 cool. The simulation could say it, so it is shown.
- The doubt is a faint band either side, the stretch where the crossing may lie brighter. No last-shot line: the simulation keeps no last shot.
- Real basis: a sonar's beam drawn on a section is a cone of its half-power angle; doubt as a band is a survey's error bar.

## Navigation's pair (#197)

- **PLOT**: SCOPE, BEAM, GLIDE PLOT. **PROSPECT**: SWEEP, TARGETS, TARGET (looking down the projected path). U switches them.
- **SCOPE** is the plan (north up) over the section sliced along the live Course, the Beam's width faint; four zoom steps, 100 m to 10 km; the section's vertical exaggeration said ("V.E. x4"), the path's true pitch beside it.
  Its HEADING and PITCH dials go coarse 15° on letters, fine 1° on the arrows (the Reactor's tuning habit); COURSE TO TARGET; its own EXEC on Backspace (Enter is the start menu's); a world-up 3D view, dragged to orbit, springing back.
- **The Sweep heats the transducer**, heat per ray growing with range so a Sweep heats about as fast at every range, levelling near 35% from cold, under the 50% mark; a locked transducer sends no rays. Real basis: a transducer's duty cycle heats it, and longer listening means fewer pulses a second but longer ones.
- **The moving map is gone** (orchestrator's decision): the pick dropped MAP, the plan zoomed out is the map; `MovingMap`, its tests and its cost entry were deleted and the density palette's key moved to the plan's top right.
- Words: "train of pulses", never "Burst"; the traveling cylinder is described, not named.
- **Left for #226**: the dials take no wheel or drag; DIVE / LEVEL / CLIMB (1 / 2 / 3) came back; the survey grid's crosses crowd the plan; no dune contours or camp; BEAM's close-up lacks the cone's section; PULSE and QUIET SHIP only on BEAM; nothing draws the Orders' target depth since the map went.

## The integrator's seams

- The merges were clean but for `reactor.txt`, where dev's looker had moved "PULSE and the transducer's heat" to 9 s; kept, with #222's POWER tiles.
- **The cost budget** was over on the merge: the spot shot's section, fetched every frame at the Reactor (about 3.5 ms a call), put "seated at the Reactor" at 16.7 baselines against 13. The section is now fetched only when stale; the run after: COST OK, seated at the Reactor 7.6 ms mean (11.8 baselines), the worst frame 20.0 ms (31 against 60).
- NavigationDetail scaled its click places by the point cloud's size before it was laid out (a non-finite size error in the cost run); guarded.
- `scenario_test` sends COURSE TO TARGET among the crew's intentions, at a label no Orders name.
- Keys: Navigation's new keys bind nowhere else at Navigation; the Sweep's range moved from G / T to [ / ], since G is the scope's 3D view and T COURSE TO TARGET.
- Recipes: Comms' "transmission with a queue" reads LINK on SOUND (the tunnel has sealed by then); thermal's comments in °C; new tiles for #223's histories, PAID and rock names, #221's section and #197's tabs, strips, zoom and 3D view.

## For the developer

- The spot shot's section draws a vertical dive's path down the panel, not to the right (an upright view, as Navigation's).
- The moving map is gone, its key on the plan; the Orders' target depth is drawn nowhere for now (#226).
- Navigation's remaining gaps against the prototype are #226.
