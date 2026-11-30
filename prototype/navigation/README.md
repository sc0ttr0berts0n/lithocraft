# Navigation, one scope (prototype, throwaway)

Issue #245, spec #238, design `docs/design/41-navigation-rethought.md`. Never merged into `dev`.

Open `prototype/navigation/index.html` in a browser (double-click it). Right click the screen to switch between framed and seen from the Arm. The debug panel at the bottom left sets up situations. A hash sets one up for a screenshot, e.g. `index.html#near,z1,nodebug` (`near`, `wrong`, `off45`, `glide`, `pend`, `arm`, `rose`, `3d`, `p45`, `ap0`, `z0`..`z4`).

## The screen

One 16:9 screen, 1600 by 900. The scope is the Station: the plan, north up, with the section beside it, sliced along the Course's heading. The section is as tall as the space allows, 660 by 640. Controls are docked round the scope's edges:

- **Top**: SPEED, DEPTH, NEXT BOUNDARY (metres and time, amber under 30 s, red under 5 s, "—" until Listening or an echo has found it), NEXT PULSE (metres and time), GLIDE ENDS. Lamps for AUTOPILOT, QUIET SHIP and GLIDE.
- **Left**: the Beam (one three-position width control, WID / MID / NAR with the lit pip current, a click or B cycling it; AHEAD, PULSE, EVERY 15 m, the transducer's heat), the Sweep, QUIET SHIP, the Glide plot (its length, with no EXEC).
- **Under the section**: compact HEADING and PITCH dials (wheel, drag, Shift for the coarse step), COURSE TO TARGET, and EXEC (lit only while a Course is pending under the Drive's autopilot).
- **Bottom**: zoom (100 m, 250 m, 500 m, 2 km, 10 km; C out, Shift+C in), ARC / ROSE, 3D VIEW, and the Target (‹ › and Y, its range and how far it is off the nose).

## Keys

Checked against `view/key_map.gd` on `origin/dev`.

| Key | Does | Note |
|---|---|---|
| B | Beam width: WID → MID → NAR → WID, as a click does | one key of today's `beam_width` pair (B / N); N is freed |
| P | PULSE | as today |
| R | AHEAD: the Beam's aim dead ahead along the path | today's `beam_aim_ahead` |
| V | SWEEP | today's `sweep`; S is walk (ANYWHERE) |
| Q | QUIET SHIP | as today |
| U | ARC / ROSE | U was PLOT / PROSPECT, freed by cutting the tabs. Every letter is taken at Navigation or ANYWHERE. |
| G | 3D VIEW | as today |
| C, Shift+C | zoom out, in | today's C, plus Shift for in |
| J / L, Z / X | heading, pitch | the prototype steps 1°, Shift 15° / 5°; the game's letters step 15° and its arrows 1° |
| T, Y, Backspace | COURSE TO TARGET, next Target, EXEC | as today |

On the scope:

- **The Beam's cone** is the 3D cone's outline projected onto the plan and onto the section. Drag its tip handle, or anywhere inside it, to swing it: on the plan across, on the section up and down. Drag the ring on its edge, or turn the wheel over it, to widen or narrow it. AHEAD (R) snaps it back along the path. Its echoes land inside it, coloured by the density of the rock beyond the Boundary, and are white for a moment when fresh. The width's word sits beside the axis, on the side away from the ring.
- **The Sweep** winds a golden-angle, equal-area spiral from the Beam's edge out to square across the vessel. While it runs, its ray is shown.
- **Targets** are diamonds on the plan and the section, faded in the section the further they lie off the slice. Click one to select it.
- **ARC**: the vessel sits back from the centre, opposite its nose. On the plan it sits inside a compass arc with two range rings (0.2 and 0.4 of the span). On the section it sits at the pane's inset edge, so the path runs through the middle and on to the far side: from pitch −20° to −45° it runs most of the section's height. **ROSE** centres it.
- **A pending Course** turns the section: while one waits, the section is sliced along the pending heading and set back along it, so the Target being turned to lies in it. Its foot then reads "SECTION n°" in amber.
- **The projected path** is dashed white. The live Course is cyan and a pending one dashed amber; the heading bug on the compass follows each.
- **The Glide plot** is violet, ending in a violet end bar with a flag. The next automatic pulse is a short white tick, and the Beam's handle is a white disc.
- **The density key and the ARC / ROSE word** take whichever corners of the plan lie furthest from the lines.
- **Listening** is a soft, drifting band where the next Boundary may lie: a gradient with ripples running through it, unlike the crisp echo points. It appears about 150 m out (less in rock that carries sound poorly), about ±20 m wide, narrowing to ±3 m at 30 m. Far off, its shape is flattened, and it firms as the vessel nears. It goes quiet at a halt, in Quiet Ship and in a Glide.
- **The section** prints the Course's true pitch on the Course line, "V.E. ×n" when exaggerated (×2 at 500 m, ×5 at 2 km, ×10 at 10 km), the surface or "SURFACE n m ↑", and the Orders' depth. The rock it draws comes from the echoes: a Boundary line with its density's colour below it, only where echoes have landed in the slice.

## The 3D view (G)

While on, the 3D view takes the section's place, so the plan you steer by stays. Drag it to orbit; let go and it springs back. Idle, it sways a few degrees back and forth over 14 s, for parallax.

- **A level disc** sits at the vessel's depth, with the plan's range rings, north and 30° ticks. Stalks drop from the disc to every Target and to three points along the path. A stalk's foot gives the bearing and range; its length gives how far below or above.
- **The next Boundary** is a translucent surface in its density's colour, with depth contours. The interval is 2 m at 100 m, 5 m at 250 m, 10 m at 500 m, 25 m at 2 km and 100 m at 10 km, every fifth contour bolder. It fades out at its edges.
- **Solid shapes for what matters**:
  - the path ahead as a thin tube, thicker and brighter nearer
  - the Beam as a translucent cone
  - Listening as a glow on the Boundary where the path will cross, with rings rippling out across the surface
  - a small dart for the vessel, showing its nose.
- **Depth fade**: nearer is brighter, farther dimmer, including the echo dust.
- **The surface overhead**: a dashed line up from the vessel with "SURFACE n m ↑", and a faint amber plane when the surface is within view.

## Cut, and why

| Today's feature | Fate | Why |
|---|---|---|
| PLOT / PROSPECT tabs, the strips, U | Cut | One screen. Prospecting is the Sweep and the Target marks on the same scope. U now toggles ARC / ROSE. |
| The separate BEAM aim disc and BEAM's cone in section | Cut | The cone is drawn on the scope and aimed there. AHEAD (R) stays. |
| The keys that aim the Beam: F / H across, K / I up | Cut from the prototype | Dragging the cone replaces them. Worth keeping in the game for keyboard players. |
| The look down the path (TARGET, traveling cylinder, bullseye rings) | Cut | Plan and section already show the Target off the path, and RANGE and OFF NOSE give the number. The 3D view's stalks now answer "a target down and 45° away". **The developer may want it back.** |
| Click the plan to set heading, click the section to set pitch | Cut | Clicks on the scope now aim the Beam and select Targets. Two meanings for one click would fight. The Course is set on the dials or by COURSE TO TARGET. |
| Status lines at the foot | Cut | They were sentences repeating the figures. Every figure now has one place. |
| The pair's words over the scan ("click sets the heading", "sliced along the heading") | Cut | No sentences, no captions. |
| EXEC for the Glide plot | Cut | Spec: a Glide plot never pends. |
| The surface's dune crests and CAMP on the plan | Cut from the prototype | Scenery. Easy to restore at 2 km and over; it is not part of the question. |
| The survey's crosses on the plan | Cut from the prototype | Same: not part of the question. Worth restoring at 2 km and over if the plan feels empty zoomed out. |
| Keys J/L, Z/X and Backspace for the dials and EXEC | Kept | Labelled as keys only, on the dials and EXEC. |
| 3D VIEW (G), drag to orbit, springs back | Kept, reworked | The developer said it "really helps". It now takes the section's place, not the plan's. |
| Transducer heat | Kept, as a bar | Pulsing and the Sweep heat it; a full bar blocks PULSE. |
| EVERY 15 m (the Beam pulsing by itself) | Kept | Design 41, round 4: it stays for now. |
| QUIET SHIP | Kept | Cleaner echoes; it silences Listening. |
| Orders' depth, V.E. label, true pitch, the remembered track, the density key | Kept | |

## Choices for the developer

1. **Is the look down the path missed?** It is cut here; the 3D view's stalks do part of its job.
2. **Click-to-plot is gone** so that the scope's clicks can aim the Beam. Is that the right trade?
3. **ARC / ROSE on U**, freed by the tabs. Every letter is otherwise taken at Navigation or ANYWHERE.
4. **Listening's look**: a misty white band with ripples (a glow with rings in 3D). Does it read as "the next Boundary is somewhere in here" without words, and is it distinct enough from the echoes?
5. **NEXT BOUNDARY shows "—"** until Listening or an echo has found the Boundary where the path crosses it. The alternative is to always show STANDBY's guess.
6. **The section turns to a pending Course.** The alternative is to keep it on the live Course and only draw the pending path.
