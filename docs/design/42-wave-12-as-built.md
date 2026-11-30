# Wave 12, as built

Wave 12 (30 November 2026) built four tickets of spec #238 (Navigation rethought, design 41): #242 (the equal-area Sweep), #241 (the shift lights at 5 s), #239 (right click frames a panel) and #243 (Listening).
Vocabulary follows `GLOSSARY.md`; the conventions are in `transducer-and-spot-shot.md`, `screen-navigation-pair.md`, `screen-reactor.md`, `habitat-parts.md`, `key-map.md` and `look-ahead.md`.

## The Sweep spaced for equal area (#242)

- **A golden-angle spiral**: ray i sits where the cosine of its off-axis angle has fallen evenly from the Beam's edge to square across, turned 137.5 degrees from the last, so each ray covers the same solid angle and rock off the axis gets as many echoes as rock ahead.
- `Sweep.spiral_at()` is the one source for the ray's direction and for the view; `reached_angle()` follows the same curve, so it rises quickly at first. The old equal-time turns (`_TURNS`) are gone.
- **Drawn on an equal-area (Lambert) disc** (decided by the implementer): a disc with angle laid out linearly would thin the rim to about 0.64 of the middle and undo the evenness on screen.
- **Dots, not a line** (decided by the implementer): each ray is a cyan dot, the latest green; a line joining rays 137 degrees apart scribbles.
- Real basis: a spiral scan is a radar's search pattern over a cone; the golden angle gives the most even spread of points (the sunflower's seeds).

## The shift lights at 5 s (#241)

- `ShiftLights.LEAD` halved, 40 to 20 confinement times, and the first pair lights at `LEAD`: a fresh Head's lights take over about 5.25 s before the window (about 8.6 s before); a worn Head's still later.
- The 30 s warning that drops the time rate is unchanged.

## Right click frames a panel (#239)

- **Right click frames the panel under the centre dot** at every Station, one of a pair at a time, easing (about 12 a second) on a camera of its own to square-on and contain-fitted at 95%, at any window aspect.
- **Framed, the mouse moves the dot**, held inside the panel, so a left click presses what is under it; Navigation's hover follows the dot. A second right click, riding the Arm, or the eyes moving more than 0.15 m against the panel lets go; nothing frames itself on arrival.
- Decided by the implementer, small and easy to change: the dot moves 1:1 with the mouse's pixels and ignores look sensitivity; a right click does not capture the mouse; the framed view does not shake; a click in the gap between a pair frames the nearer panel; held repeat is the left button's alone.
- A new key, `frame` (Right click, Anywhere), with a code of its own (`KeyMap.RIGHT_CLICK`); a framed click never locks onto a feature.

## Listening (#243)

- **The Head's own cutting is the source**: Listening hears the next Boundary along the Head's line in proportion to the gripped share of the Drive's power and the Head's activity, so nothing at idle, in Quiet Ship or in a Glide, and more cut, more heard.
- **Reach** about 165 m times how well the rock carries sound times the square root of the cutting: some 150 m in granite, 99 m in sandstone, 33 m in the First dive's sand.
- **Doubt** is 13% of the distance, never under 3 m, and the heard place errs by a fixed share of that doubt for each Boundary, so it sharpens as the vessel closes without jitter; confidence at most 0.12, so a pulse firms STANDBY's guess far more than the whole approach heard.
- It gives where the Boundary lies, its surface normal just ahead and whether the next rock is harder or softer (a query field, not drawn); a Boundary with no contrast is silent.
- **Combined with the scan** in the look-ahead: heard nearer than any scanned patch, it becomes the sighting; where the scan has one too, the two combine as independent hearings, so the countdown's ± is listening's whenever listening is surer.
- **Drawn as a soft white band** on the scope's plan and section, five nested fills without outlines, distinct from pulsed points.
- Decided by the implementer, small and easy to change: listening is instantaneous with no memory, so it drops the moment the cutting stops; doubt goes by distance alone.
- Real basis: seismic while drilling, which uses the drill bit's noise as its source.

## The integrator's seams

- The four merges were clean, in the order #242, #241, #239, #243; #242 and #243 both reach the scope's drawing but in different files (`SweepSpiral`, `ListeningBand` under `ScanDisplay`), and #239's key-map change binds no key another Station uses.
- Done here: the comment on `PlasmaDisplay.lights_take_over()` (10 s to 5 s), the glossary's Sweep, the conventions, the right click in the key map's table, and the recipes: the equal-area Sweep and Listening in `navigation.txt`, the shift lights at 6 s and 4 s in `reactor.txt`, three framed panels in `stations.txt`.
- The whole suite (1492 tests), the lint and the docs check passed after the merge; the cost budget: COST OK.
- #243 changed two tests outside its files: `standby_preview_test.gd` (the guess is now exactly as sure as listening when the call comes; the no-scan countdown knows only what listening hears) and `shift_test.gd` (the crossing tunes STANDBY to the hard rock's true Wobble).

## For the developer

- Is the Sweep's sunflower of dots what "still draws as a spiral" means? The alternative, one continuous wound line, cannot be equal-area.
- Should the framed view carry the Head's shudder and the slip's shake? It does not now.
- How Listening's band looks: pale white layers, nothing for harder or softer.
- Listening stops at once in Quiet Ship rather than keeping what it last heard.

## Notes for later tickets

- The screenshot tool frames only the panel under the dot as the look leaves it; a right panel needs an option such as `--frame right`.
- Framing has not been tried by hand with a real mouse (the input interception, an off-centre dot, the ease).
- Listening's band has blocky edges and has not been seen in the plan zoomed out or in the world-up view; the band 60 m off may lie below the section pane at 100 m.
- A Sweep's spiral redraw draws up to 1200 rectangles.
