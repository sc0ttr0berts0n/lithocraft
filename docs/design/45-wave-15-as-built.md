# Wave 15, as built

Wave 15 (30 November 2026) finished #246 (Navigation as one scope, spec #238, design 41) in two tickets: the reworked 3D view, and the wide panel's desk and lamp cleared from the crew's eye.
Vocabulary follows `GLOSSARY.md`; the conventions are in `screen-navigation-pair.md`, `station-screens.md`, `screenshot-recipes.md` and `cost-budget.md`.

## The 3D view (#246)

- `Scope3D` (`view/scope_3d.gd`, a plain class) draws the prototype's 3D view in the section's place (G): the level disc with rings, a tick every 30° and N; stalks to three path points and each Target; the next Inferred Boundary as a contoured sheet in the colour of the rock beyond, fading at its edges.
  Also listening's glow with rippling rings; the Beam's translucent cone; the path as a rod, thicker and brighter nearer; the expected crossing's ring on the Boundary; a dart for the vessel; the surface overhead.
- Nearer is brighter, echo dust included; idle it sways ±5° over 14 s; a drag orbits it and it springs back.
- The section's pitch label is `ScanDisplay.pitch_label()`: "+20°", with " TRUE" only while the vertical exaggeration is over 1, in the Course's cyan.
- The implementer's choices, each a cut from the prototype or a reading of it, with why:
  - No perspective: every place on the scope is a linear projection (`place`), which the scan's cached marks rely on; depth comes from the fade, the nearer rod, the sway and the orbit instead.
  - The sheet shows only what the scan returned: flooded from the patch at the expected crossing (else where listening hears, else the Boundary ahead) across neighbours within 10 m of height, to 0.6 of the span, with holes where nothing was heard. Drawing more would claim knowledge the scan does not have (design 11's Inferred Boundaries).
  - Over level survey ground the sheet is plain, no contours: a level patch crosses no contour.
  - The surface overhead is grey, its plane surfaceward blue, not the prototype's amber: amber means caution on every panel (design 13's colour language).
  - Targets in 3D are diamonds and stalks, no fuzzy region; the rod is the projected path's cyan, the cone the Beam's.
  - The 3D survey crosses follow the plan's calm rule (none under 2 km); the scan layer draws points only.
  - The old world-up view is kept only as the framed display's debug candidate.
- Real basis: an orthographic projection keeps equal lengths equal across the view, as engineering drawings and block diagrams of relief do; a slight sway gives the eye parallax for depth; a contour every fifth bolder is a topographic map's index contour.

## The desk and lamp clear of Navigation's panel (#246)

- Navigation's wide panel hung in the pivot's plane, so its gimbal's yoke and bob and the desk and lamp under it stood between the crew's eye and the face.
- It now hangs `WIDE_AHEAD` (0.16 m: the yoke's 0.13 m, the casing, a margin) in front of its pivot, centred on it, and hides its own gimbal; its desk moved forward with it, under the panel's foot, its top 2 cm below the casing. Full size kept, 1.71 m wide.
- The implementer's choice: move the panel in front of the gimbal rather than shrink it, which would have left it about 1.12 m wide, two thirds of the size picked; centred on the pivot so every corner is in view from the Arm's hold.
- `habitat_layout_test` holds that nothing of the desk or the gimbal lies between the face and the eye, from the Arm's hold and the framing camera at five aspects, and that the whole panel is in view.

## The integrator's seams

- No conflicts: the two tickets touched different files.
- **A fault in the 3D view, fixed here**: a square of the Boundary's sheet is not flat, so seen near edge-on its corners crossed on the screen, and the engine logged "Invalid polygon data, triangulation failed" each redraw over a sloping Boundary. Faces are now filled through `Scope3D.fillable()` (the face, or the two triangles of a diagonal that fill), tested.
- **The cost budget** now shows the 3D view for its whole run, pressed as G is after the warm-up, and fails if a condition ends without it drawn; it was drawn on every frame of all ten conditions, with the Boundary's sheet in six. COST OK: mean frame 7.2 baselines (budget 13), worst 58.2 (budget 60), the worst a Reactor frame (PlasmaDisplay) in "steering effort at zero", not Navigation's.
- **The screenshot sheet** at 85 shots outgrew the largest GPU texture (16384 px) and the tool's 300 s: `navigation-scope.txt` (the one scope, 27 shots with this wave's) is cut from `navigation.txt` (the candidate views before #246).
  `ShotSheet.too_big()` refuses a list past `MOST_PX` before a shot is taken, `shot_recipes_test` fails a recipe that would, and a sheet past twenty shots gets 15 s more for each.
- New tiles in `navigation-scope.txt`: the 3D view diving and mid-turn, a sloping Boundary contoured (the First dive steered to the granite's steepest fold near the line down, about 5°), and the pitch label with TRUE at 500 m.

## For the developer

- No perspective in the 3D view (the implementer's choice above): depth is read from fade, sway and orbit.
- Over level survey ground the Boundary is a plain faint sheet without contours.
- Navigation's panel now sits 0.16 m forward of the other Stations' and hides its gimbal.
- The Target's fuzzy region (the Orders' place before prospecting) is still drawn under its diamond on the plan, large at 250 m; the prototype drew diamonds only. Kept because the diamond alone would claim a precision the Orders do not give; yours to cut.
- The cost budget's worst frame is 58.2 baselines against 60, in a Reactor frame; none of it is the 3D view's.
- Untraced: "Unicode parsing error … 7ffffa–7ffffe" lines in every Navigation run (and the cost run), two "Rect2 size is negative" errors and many `SpotShotSection._draw_boundary` normalize warnings in the cost run.
