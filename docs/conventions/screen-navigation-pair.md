# Navigation's pair of panels

- **Navigation is a pair** (#197) with two tabs on its left panel (`NavigationStrips`, the paced screen, which refreshes `NavigationDetail`), U switching them: PLOT holds SCOPE, BEAM and GLIDE PLOT; PROSPECT holds SWEEP, TARGETS and TARGET.
  The pick (design 32) dropped MAP: the SCOPE's plan zoomed out is the map, and the moving map is gone with its tests.
- One `ScanDisplay` viewport is shown on both panels, small on a strip and full on a close-up, drawn sharp at the pair's pixels with the pair's font: size it with `set_pixels()` and read `area()`, never `size`.
- `ScanDisplay` gained `framed`, `shown_view`, `span_m` (`ZOOM_STEPS_M`: 100 m, 500 m, 2 km, 10 km, one key, C), `exaggeration()`, `orbit` / `holding` / `spring_back()` (the world-up 3D view, G, dragged to orbit, springing back), `pane_rects()`, `course_at()`, `font_size` / `font`, static `slice_weight()`, `signed_degrees()` and `minutes()`; `ScanLabels` has a `font`.
- SCOPE is the plan (north up, `plan_place(offset)`) over the section, sliced along the live Course's heading with the Beam's width faint (`section_place(offset, slice_degrees, exaggeration)`), "V.E. xn" at its foot, "+n deg true" on the path, HEADING and PITCH dials (`CourseDial`, coarse 15 deg, fine 1 deg), COURSE TO TARGET and EXEC.
  The pair's must-show words (the span, V.E., "true", PENDING) may lie over the scan (`must = true`).
  The density palette's key sits at the plan's top right (`plan_key()`), and words keep off it.
- **EXEC at Navigation** (Backspace, `exec_navigation`): amber while a set is pending, and a pending Course or Glide is drawn dashed amber; `course_to_target(label)` pends under the Drive's autopilot, as a dialled Course does.
- A click or drag on the scope goes through `NavigationStation.hover()` and the keyless `plot_click` and `scope_orbit`; the 3D drag is tested through `hover()` and `dot_on()` only.
- PROSPECT: `SweepSpiral` draws the Sweep, `BeamAim` the Beam's aim on BEAM, and TARGET looks down the projected path (`DownThePath`, `offset_of()`, `outer_ring()`).
  The dive's track behind is `remembered_track()`, one dim line.
- Status lines are `NavigationStation._lines()`, split per close-up by `NavigationDetail.LINES`, at each close-up's foot.
- F4 (`debug_next_scan_view`) still stages the 3D view for a shot; the recipes reach the tabs, strips and zoom with `--key`.
- Words: "train of pulses" for the Sweep's rays (never "Burst"); the traveling cylinder is described, not named.
- Left for #226: the dials take no wheel or drag; DIVE / LEVEL / CLIMB (1 / 2 / 3) came back; the survey grid's crosses crowd the plan; no dune contours or camp; BEAM's close-up lacks the cone's section; nothing draws `target_depth()`; PULSE and QUIET SHIP are only on BEAM.
