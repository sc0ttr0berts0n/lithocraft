# Navigation's pair of panels

- **Navigation is a pair** (#197) with two tabs on its left panel (`NavigationStrips`, the paced screen, which refreshes `NavigationDetail`), U switching them: PLOT holds SCOPE, BEAM and GLIDE PLOT; PROSPECT holds SWEEP, TARGETS and TARGET.
  The pick (design 32) dropped MAP: the SCOPE's plan zoomed out is the map, and the moving map is gone with its tests.
- One `ScanDisplay` viewport is shown on both panels, small on a strip and full on a close-up, drawn sharp at the pair's pixels with the pair's font: size it with `set_pixels()` and read `area()`, never `size`.
- `ScanDisplay` gained `framed`, `shown_view`, `span_m` (`ZOOM_STEPS_M`: 100 m, 500 m, 2 km, 10 km, one key, C), `exaggeration()`, `orbit` / `holding` / `spring_back()` (the world-up 3D view, G, dragged to orbit, springing back), `pane_rects()`, `course_at()`, `font_size` / `font`, static `slice_weight()`, `signed_degrees()` and `minutes()`; `ScanLabels` has a `font`.
- SCOPE is the plan (north up, `plan_place(offset)`) over the section, sliced along the live Course's heading with the Beam's width faint (`section_place(offset, slice_degrees, exaggeration)`), "V.E. xn" at its foot, "+n deg true" on the path, HEADING and PITCH dials (`CourseDial`, coarse 15 deg, fine 1 deg), COURSE TO TARGET and EXEC.
  The pair's must-show words (the span, V.E., "true", PENDING) may lie over the scan (`must = true`).
  The density palette's key sits at the plan's top right (`plan_key()`), and words keep off it.
- **EXEC at Navigation** (Backspace, `exec_navigation`): amber while a Course is pending, drawn dashed amber (a Glide plot never pends, #240); `course_to_target(label)` pends under the Drive's autopilot, as a dialled Course does.
- A click or drag on the scope goes through `NavigationStation.hover()` and the keyless `plot_click` and `scope_orbit`; the 3D drag is tested through `hover()` and `dot_on()` only.
- PROSPECT: `SweepSpiral` draws the Sweep, `BeamAim` the Beam's aim on BEAM, and TARGET looks down the projected path (`DownThePath`, `offset_of()`, `outer_ring()`).
  `SweepSpiral` (#242) draws each ray sent as a dot on an equal-area (Lambert) disc (`share_out()`), the latest green; dots, not a line, since the golden angle jumps 137.5 degrees a ray.
- **Listening's band** (#243, `ListeningBand`, `view/listening_band.gd`, placed with `place`): drawn under the scan in `ScanDisplay._draw_under_scan()`, five nested outline-free white fills where the heard Boundary may lie, narrowing as it closes; harder or softer is a query field only, not drawn.
  The dive's track behind is `remembered_track()`, one dim line.
- Status lines are `NavigationStation._lines()`, split per close-up by `NavigationDetail.LINES`, at each close-up's foot.
- F4 (`debug_next_scan_view`) still stages the 3D view for a shot; the recipes reach the tabs, strips and zoom with `--key`.
- Words: "train of pulses" for the Sweep's rays (never "Burst"); the traveling cylinder is described, not named.
- **The dials turn as dials** (#226): over a dial (`NavigationDetail.DIALS`, unframed places over each `CourseDial`) the wheel turns it a fine step, Shift or a sideways notch a coarse one (`dial_wheel`).
  A click on a dial begins a drag (keyless `dial_drag`) that turns it a step each `DRAG_PX_PER_STEP` the dot moves (`DRAG_PX_PER_COARSE_STEP` with Shift), the heading clockwise for right or up, the pitch's bug following the dot up or down, until let go.
  Both go through `NavigationStation.hover()` and `_turn_dial()`, from the Course as dialled, so they pend under the Drive's autopilot as the keys do; tests hand in `pressing` and `coarse`.
- No DIVE / LEVEL / CLIMB (#226, design 32): no presets and no 1 / 2 / 3; the Checklist's plotting steps name `plot_pitch_step` and say "the PITCH dial down to straight down" or "up to straight up". SCOPE's row is ZOOM, 3D VIEW, PULSE and QUIET SHIP, as the prototype's.
- **BEAM's cone in section** (`BeamCone`, #226) sits beside `BeamAim`: upright, across the level way the Beam points (the spot shot's onward when it points straight up or down), fitted to the reach; the cone and its reach arc, the heading faint, the path dashed, the crossing ringed green when the cone covers it (`covers_crossing()`), amber when it misses.
  It reads `spot_shot_crossing()`, cached per step, never the costly `spot_shot_section()`.
- **The calmer plan** (#226): on the pair's plan (`ScanDisplay.pair_plan()`) the survey's crosses show only from 2 km across (`SURVEY_PLAN_FROM_M`), one to a `SURVEY_PLAN_GAP_PX` square and fainter (`plan_crosses()`, `calm_crosses()`).
  There a level patch (`PLAN_EDGELESS_UP`) keeps its fill but loses its edge: seen from above the survey's level patches tiled the plan in a lattice. The framed views and the section are unchanged.
- **The Orders' depth** (`target_depth()`, #226) is a dashed cyan line across the section with "ORDERS' DEPTH n m" at its right, or at the pane's top or foot with "above" or "below" while off it (`orders_depth_y()`, must show).
- **The ground above** (#233): `PlanSurface` (`view/plan_surface.gd`, a plain class) holds the dune crests and the surface camp, scenery in the view that no rule reads, in `head_position()`'s world frame at surface level.
  `ScanDisplay` draws them under the slice band while `PlanSurface.shown(span_m)` (from `SHOWN_FROM_M`, 2 km across): crests as faint grey contours worked out around the vessel so they cover any span, the camp as a square labelled CAMP, ENTRY beside the track's start at 10 km only, and "SURFACE  DUNES ABOVE" at the plan's foot.
  The words are grey, never amber (amber means caution), and move aside or drop when there is no room.
- Left after #226: the wheel takes one step a notch, so a trackpad's many small events turn a dial fast.
