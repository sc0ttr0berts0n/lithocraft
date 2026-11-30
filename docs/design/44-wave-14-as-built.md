# Wave 14, as built

Wave 14 (30 November 2026) built two tickets of spec #238 (Navigation rethought, design 41): #244 (the wording cull) and #246 (Navigation as one scope), the second all but its reworked 3D view.
Vocabulary follows `GLOSSARY.md`; the conventions are in `station-screens.md`, `screen-navigation-pair.md`, `screen-navigation.md`, `screen-reactor.md`, `screen-drive.md` and `key-map.md`.

## The wording cull (#244)

- Explanatory words came off every Station's panels: close-up subtitles, how-to captions, status lines that change no decision, a word repeated over its own readings (SURFACE CONTROL over its messages). Overlays (notices, the outcome and end screens, the Checklist, the start menu) keep theirs, and surface control's messages on Comms are its own words.
- `panel_wording_test.gd` stages each Station in a list of states and fails any visible label that reads as a sentence; since this wave's merge its list holds Navigation's one scope too, which passes.
- The implementer's choices: STANDBY reads GUESS UNSURE (no Band named until sure) then GUESS SURE, with no "pulse to firm the guess"; verdicts lost their prefixes (IN BAND, NO WOBBLE, NO SCAN); the unsure prediction plot's band-edge labels went; the Drive's glance shows no line while hand-flying or while the autopilot holds; PENDING lost its "EXEC makes it live".
- Buttons shortened: BACK TO COURSE, COCKPIT, START GLIDE. Key hints dropped from status lines where a panel button does the same.
- `StationView.glide_refusal_words()` are short capitals ("QUIET SHIP", "HEAD AT HEAT LIMIT"). The Bore Station reads "ARM NOT LOCKED ON · BRACKET 4.2 m"; CORE SAMPLE PLAN says NOT FITTED once.
- Real basis: an airliner's displays carry labels and figures; the procedure lives in the checklist, not on the instrument.

## Navigation as one scope (#246)

- Navigation is one 16:9 panel at 1600×900 (`GimballedStation.wide`), as wide as a pair: lamps; SPEED, DEPTH, NEXT BOUNDARY, NEXT PULSE and GLIDE ENDS along the top; the Beam, the Sweep, QUIET SHIP and the Glide plot down the left; the plan beside the section (or the 3D view in its place); the dials with COURSE TO TARGET and EXEC; the zoom, ARC, 3D VIEW and the Target along the bottom.
- The scope gained ARC and ROSE, a 250 m zoom step (V.E. x1, x1, x2, x5, x10), a compass arc with bearings in tens and a range ring, the Course bug, the next-pulse tick, the expected crossing as a bow-tie with doubt brackets, the Beam's cone dragged to swing and its ring to widen, Target diamonds clicked to pick, the violet Glide plot with its flag, and the section turning to a pending Course.
- New queries: `boundary_ahead_m()`, `boundary_ahead_doubt_m()`, `expected_crossing()`, `expected_crossing_doubt_m()`, `beam_pulse_every()`; new command `aim_beam_toward(direction)`. NEXT BOUNDARY reads the look-ahead's sighting, "—" until listening or an echo finds it.
- The implementer's choices: the Glide plot is drawn in `StationTheme.PLANNED_COLOUR`; OFF NOSE became OFF HEADING; the SHIP legend went; M sits on the Glide plot's length button; [ ] and E are keyboard-only (E's state in the header); the zoom stops at its ends; ‹ has no key; the dunes and camp stay at 2 km and over.
- Navigation's status lines went, so it no longer states the Drive's deviation: the Drive does.
- Gone: NavigationStrips, NavigationDetail, BeamAim, BeamCone, DownThePath, SweepSpiral and their tests (SWEEP's Lambert disc with them).
- Real basis: an airliner's navigation display (ARC and ROSE, the range ring, the heading bug, the track's tick marks) is one instrument with its controls round it.

## The integrator's seams

- Two conflicts, both in tests both tickets edited (`course_deviation_test.gd`, `glide_screens_test.gd`): the Drive keeps #244's words, Navigation #246's.
- **The wide panel went through the Tail end cap.** The new test (`pair_corners(fold, wide_bounds())` in `habitat_layout_test.gd`) found its top 8 cm through the cap diving steeply with the ring by the Tail end: its foot was where the pair's is, so it rose 24 cm higher.
- Fixed by hanging it from the pair's hinge, its top where a screen's is, so it reaches lower instead; it then clears as the pair did.
- Keys given out (the implementer's asks): U is `scope_arc` (ARC / ROSE, was `navigation_tab`); C zooms out and Shift+C in (`scope_zoom` index 0 and 1); B alone cycles the Beam's width, N is free; R's text is AHEAD.
- Shift+C needed Shift in the key map: `KeyMap.code_of()` adds `KEY_MASK_SHIFT` to a key pressed with Shift held, and `find()` falls back to the key alone where nothing binds the Shifted code (tested).
- Corrected: the Navigation, Reactor and Drive recipes and a comment in `plasma_display.gd`; `navigation.txt`'s strip and tab tiles became scope tiles. #246's stray probe uid file is removed.

## For the developer

- Three removals leave no how-to on the panels: STANDBY no longer says to pulse to firm the guess; the Bore Station no longer says how to lock on; Comms' STORE no longer says to stop the link to keep the store for a relight.
- The reworked 3D view (level disc, stalks, a contoured Boundary surface, a tube path, glow) is not built: today's world-up 3D view takes the section's place. #246 stays open for it.
- The Target's fuzzy region is still drawn under its diamond, large on the plan at 250 m.
- One pulse firms the expected crossing about as much as listening at 100 m; a few pulses tighten it clearly (tuned constants).
- Navigation's wide panel hangs lower than the pair did (integrator's fix above): its foot is about 24 cm below the other Stations' feet.
- The section's "+20 deg true" label reads close to words; a footer "Time x1 [.] faster [/] acknowledge" shows in the flat render.

## Notes for later tickets

- Not yet looked at: the Drive's shorter buttons from the Arm's hold (`stations.txt`), the wide panel in the room and its right-click framing, and the new `navigation.txt` scope tiles.
- "Unicode parsing error … 7ffffb" lines in Habitat runs are untraced.
