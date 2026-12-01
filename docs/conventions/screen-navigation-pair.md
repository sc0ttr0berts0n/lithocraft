# Navigation's one scope

- **Navigation is one wide panel** (#246, the pick in design 41): `NavigationStation.wide()` is true, so the Habitat sets `GimballedStation.wide` (a pair with one panel and no right panel, `WIDE_PX` 1600×900, 16:9, as wide as a pair's panels and gap).
  It hangs from the pair's hinge, its top where a screen's is, and reaches lower: risen higher, its top went through the Tail end cap diving with the ring by the Tail end (`habitat_layout_test.gd` checks `pair_corners(fold, true)`).
  It hangs `WIDE_AHEAD` in front of its pivot, centred on it, so the gimbal's yoke and bob and its desk (`desk_box(true)`, under the panel's foot) never stand between the crew's eye and the face (wave 15); it hides its own gimbal.
  A wide panel's face is not in the pivot's plane: place things on it with `panel_face(fold, true)` or `face_transform()`, never at z = 0; `wide_bounds()` is centred on x = 0.
  `NavigationScreen` (`view/navigation_screen.gd`) is the whole panel; its header lays out the parts: the lamps and the readouts row (SPEED, DEPTH, NEXT BOUNDARY, NEXT PULSE, GLIDE ENDS), the left column (the Beam, the Sweep, QUIET SHIP, the Glide plot), the scope, the dials under the section, and the bottom row (zoom, ARC, 3D VIEW, the Target picked).
  NavigationStrips, NavigationDetail, BeamAim, BeamCone, DownThePath and SweepSpiral are gone, with their tests; there are no strips, tabs or status lines.
- One `ScanDisplay` viewport is the scope: `panes_at` non-empty lays it out side by side, pane 0 the plan and pane 1 the section or the 3D view (`pane_view(index)`; `scope_3d(index)` is true for the 3D view), drawn sharp at the panel's pixels: size it with `set_pixels()` and read `area()`, never `size`.
  `NavigationScreen._place()` hands it no panes and no pixels while the scope has no area (before the first layout): a pane of negative size errors where its picture is drawn.
  `pane_place()` and `pane_offset()` go between a pane's pixels and the world; `beam_handles(index)` gives the cone's disc and ring.
- The zoom is `ZOOM_STEPS_M` (100 m, 250 m, 500 m, 2 km, 10 km; the vertical exaggeration x1, x1, x2, x5, x10), `zoom_step(metres, by)`, stopping at its ends: C out, Shift+C in (`scope_zoom` index 0 and 1).
  ARC (the vessel set back, most of the scope ahead, `ARC_BACK_SHARE`) or ROSE (centred), U (`scope_arc`); ARC draws a compass arc with bearings in tens and a range ring, the Course bug, the next-pulse tick and the expected crossing's bow-tie with doubt brackets.
- The plan is north up (`plan_place(offset)`), the section sliced along the live Course's heading, turning to a pending Course, "SECTION n°", "V.E. xn" at its foot, and beside the path its pitch label (`pitch_label(degrees, stretch)`, "+20°", " TRUE" added only while V.E. > 1) in the Course's cyan.
  The must-show words (the span, V.E., "true", PENDING) may lie over the scan (`must = true`); the density palette's key sits at the plan's top right (`plan_key()`), and words keep off it.
- **The sim's queries for the readouts** (#246): `boundary_ahead_m()` and `boundary_ahead_doubt_m()` (the look-ahead's sighting, "—" until listening or an echo finds it), `expected_crossing()` and `expected_crossing_doubt_m()`, `beam_pulse_every()`, each constant work; `ScanDisplay.boundary_meaning(seconds)` colours NEXT BOUNDARY and the crossing (amber under 30 s, red under 5 s).
- **Scope clicks** go through `NavigationStation.hover()` and the keyless `scope_click` (index 0 the plan, 1 the section): on the Beam's cone a drag swings it (`aim_beam_toward(direction)`), on its ring or with the wheel widens it; on a Target's diamond picks it. `scope_orbit` drags the 3D view, springing back.
  `plot_click` and `navigation_strip` are gone.
- **The Beam's width** is one control, WID · MID · NAR with the current lit, B (`beam_width`) cycling them; AHEAD (R) aims it dead ahead. F / H and K / I (aim), [ / ] (the Sweep's range) and E (the autopilot, its state in the header) are keyboard-only.
- **EXEC at Navigation** (Backspace, `exec_navigation`): lit only while a Course is pending, drawn dashed amber (a Glide plot never pends, #240); `course_to_target(label)` pends under the Drive's autopilot, as a dialled Course does.
- **The Glide plot** is in the left column, its length a button that does what M does (`plot_glide_all`), with − and + and its REACH; drawn violet on the scope (`StationTheme.PLANNED_COLOUR`) with a flag at its end.
- **Listening's band** (#243, `ListeningBand`, `view/listening_band.gd`, placed with `place`): drawn under the scan in `ScanDisplay._draw_under_scan()`, five nested outline-free white fills where the heard Boundary may lie, narrowing as it closes; harder or softer is a query field only, not drawn.
  The dive's track behind is `remembered_track()`, one dim line.
- **The 3D view** (#246, `Scope3D`, `view/scope_3d.gd`, a plain class of static drawing and geometry): G (`scope_3d`) puts it in the section's place.
  Its projection is linear, no perspective, since every `place` must be (`_world_to_pane`, `_marks_key`).
  Depth is shown by fading (`Scope3D.fade()`, nearer brighter, echo dust too), the nearer rod, the idle sway and the drag's orbit (`scope_orbit`, springing back).
  The sway is `Scope3D.sway_degrees(_clock)` (±5° over 14 s), so a shot shows it 8 frames in; the frame carries `eye` and `centre` for `fade()`.
  It draws the level disc (rings, a tick every 30°, N), stalks to three path points and each Target (a diamond, no fuzzy region), the path as a rod in the projected path's cyan and the Beam's translucent cone.
  Also listening's glow with rippling rings, the expected crossing's ring on the Boundary (`crossing_ring()`), the vessel as a dart, and the surface overhead (a dashed line, "SURFACE n m ↑", a faint plane once near).
  Its scan layer draws points only, and words keep off points only.
  The next Inferred Boundary is a sheet of only what the scan returned (`scope_surface()`, `Scope3D.next_surface()`): flooded from the patch at `ScanDisplay.surface_at()` (the expected crossing, else `boundary_ahead_m()` along the Head's line, so it agrees with NEXT BOUNDARY) across neighbours within 10 m of height, to 0.6 of the span.
  It is resampled 26×26 (`surface_sheet()`), with holes where nothing was heard, in the rock beyond's colour, contoured every 2/5/10/25/100 m by zoom, every fifth bolder; level survey ground shows a plain sheet.
  It is cached, found again only when the scan revision, the zoom, or the crossing's cell and height band change.
  A square of the sheet is not flat, so seen near edge-on its corners can cross on the screen: it is filled through `Scope3D.fillable()`, never `draw_colored_polygon` on the raw face (the engine logs a triangulation error each redraw otherwise; found in integration, wave 15).
  The survey's crosses follow the plan's calm rule (none under 2 km). The framed display's debug candidate alone keeps the old world-up view.
- F4 (`debug_next_scan_view`) still stages the 3D view for a shot (the world-up candidate turns it on); the recipes reach ARC / ROSE, the zoom and the 3D view with `--key`.
- Words: "train of pulses" for the Sweep's rays (never "Burst"); the traveling cylinder is described, not named. The panel's words are labels and figures, never sentences (`panel_wording_test.gd`, #244).
- **The dials turn as dials** (#226): over a dial (`NavigationScreen.DIALS`, unframed places over each `CourseDial`) the wheel turns it a fine step, Shift or a sideways notch a coarse one (`dial_wheel`).
  A click on a dial begins a drag (keyless `dial_drag`) that turns it a step each `DRAG_PX_PER_STEP` the dot moves (`DRAG_PX_PER_COARSE_STEP` with Shift), the heading clockwise for right or up, the pitch's bug following the dot up or down, until let go.
  Both go through `NavigationStation.hover()` and `_turn_dial()`, from the Course as dialled, so they pend under the Drive's autopilot as the keys do; tests hand in `pressing` and `coarse`.
- No DIVE / LEVEL / CLIMB (#226, design 32): no presets and no 1 / 2 / 3; the Checklist's plotting steps name `plot_pitch_step` and say "the PITCH dial down to straight down" or "up to straight up".
- **The calmer plan** (#226): on the plan the survey's crosses show only from 2 km across (`SURVEY_PLAN_FROM_M`), one to a `SURVEY_PLAN_GAP_PX` square and fainter (`plan_crosses()`, `calm_crosses()`).
  There a level patch (`PLAN_EDGELESS_UP`) keeps its fill but loses its edge: seen from above the survey's level patches tiled the plan in a lattice.
- **The Orders' depth** (`target_depth()`, #226) is a dashed cyan line across the section with "ORDERS' DEPTH n m" at its right, or at the pane's top or foot with "above" or "below" while off it (`orders_depth_y()`, must show).
- **The ground above** (#233): `PlanSurface` (`view/plan_surface.gd`, a plain class) holds the dune crests and the surface camp, scenery in the view that no rule reads, in `head_position()`'s world frame at surface level.
  `ScanDisplay` draws them under the slice band while `PlanSurface.shown(span_m)` (from `SHOWN_FROM_M`, 2 km across): crests as faint grey contours, the camp as a square labelled CAMP, ENTRY beside the track's start at 10 km only, and "SURFACE  DUNES ABOVE" at the plan's foot.
  The words are grey, never amber (amber means caution), and move aside or drop when there is no room.
- Left after #246: the Target's fuzzy region is still drawn under its diamond on the plan, large at 250 m.
- Left after #226: the wheel takes one step a notch, so a trackpad's many small events turn a dial fast.
