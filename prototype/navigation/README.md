# Navigation, one scope (prototype, throwaway)

Issue #245, spec #238, design `docs/design/41-navigation-rethought.md`. Never merged into `dev`.

Open `prototype/navigation/index.html` in a browser (double-click it). Right click the screen to switch between framed and seen from the Arm. The debug panel at the bottom left sets up situations. A hash sets one up for a screenshot, e.g. `index.html#near,z1,nodebug` (`near`, `wrong`, `off45`, `glide`, `pend`, `arm`, `rose`, `3d`, `ap0`, `z0`..`z4`).

## The screen

One 16:9 screen, 1600 by 900. The scope is the Station: the plan, north up, with the section beside it, sliced along the Course's heading. Controls are docked round the scope's edges:

- **Top**: SPEED, DEPTH, NEXT BOUNDARY (metres and time, amber under 30 s, red under 5 s, "—" until Listening or an echo has found it), NEXT PULSE (metres and time), GLIDE ENDS. Lamps for AUTOPILOT, QUIET SHIP and GLIDE.
- **Left**: the Beam (WIDE / MIDDLE / NARROW, PULSE, EVERY 15 m, the transducer's heat), the Sweep, QUIET SHIP.
- **Right foot**: the HEADING and PITCH dials (wheel, drag, Shift for the coarse step), COURSE TO TARGET, EXEC (lit only while a Course is pending under the Drive's autopilot), and the Glide plot (its length, with no EXEC).
- **Bottom**: zoom (100 m, 250 m, 500 m, 2 km, 10 km; C out, Shift+C in), ARC / ROSE (R), 3D VIEW (G), and the Target (‹ › and Y, its range and how far it is off the nose).

On the scope:

- **The Beam's cone** is the 3D cone's outline projected onto the plan and onto the section. Drag its tip handle, or anywhere inside it, to swing it: on the plan across, on the section up and down. Drag the ring on its edge, or turn the wheel over it, to widen or narrow it. Its echoes land inside it, coloured by the density of the rock beyond the Boundary, and are white for a moment when fresh.
- **The Sweep** winds a golden-angle, equal-area spiral from the Beam's edge out to square across the vessel. While it runs, its ray is shown.
- **Targets** are diamonds on the plan and the section, faded in the section the further they lie off the slice. Click one to select it.
- **ARC**: the vessel sits back from the centre, opposite its nose, inside a compass arc with two range rings (0.2 and 0.4 of the span). **ROSE** centres it.
- **The projected path** is dashed white. The live Course is cyan and a pending one dashed amber; the heading bug on the compass follows each. The Glide plot is violet.
- **The next automatic pulse** is a tick across the projected path.
- **Listening** is a soft, drifting band where the next Boundary may lie: a gradient with ripples running through it, unlike the crisp echo points. It appears about 150 m out (less in rock that carries sound poorly), about ±20 m wide, narrowing to ±3 m at 30 m. Far off, its shape is flattened, and it firms as the vessel nears. It goes quiet at a halt, in Quiet Ship and in a Glide.
- **The section** prints the Course's true pitch on the Course line, "V.E. ×n" when exaggerated (×2 at 500 m, ×5 at 2 km, ×10 at 10 km), the surface or "SURFACE n m ↑", and the Orders' depth. The rock it draws comes from the echoes: a Boundary line with its density's colour below it, only where echoes have landed in the slice.

## Cut, and why

| Today's feature | Fate | Why |
|---|---|---|
| PLOT / PROSPECT tabs, the strips, U | Cut | One screen. Prospecting is the Sweep and the Target marks on the same scope. |
| The separate BEAM aim disc and BEAM's cone in section | Cut | The cone is drawn on the scope and aimed there. |
| The look down the path (TARGET, traveling cylinder, bullseye rings) | Cut | Plan and section already show the Target off the path, and RANGE and OFF NOSE give the number. It gave a third way of reading direction on a screen that now has only two panes. **The developer may want it back**; it would replace the plan as the 3D view does. |
| Click the plan to set heading, click the section to set pitch | Cut | Clicks on the scope now aim the Beam and select Targets. Two meanings for one click would fight. The Course is set on the dials or by COURSE TO TARGET. |
| Status lines at the foot | Cut | They were sentences repeating the figures. Every figure now has one place. |
| The pair's words over the scan ("click sets the heading", "sliced along the heading") | Cut | No sentences, no captions. |
| EXEC for the Glide plot | Cut | Spec: a Glide plot never pends. |
| The surface's dune crests and CAMP on the plan | Cut from the prototype | Scenery. Easy to restore at 2 km and over; it is not part of the question. |
| The survey's crosses on the plan | Cut from the prototype | Same: not part of the question. Worth restoring at 2 km and over if the plan feels empty zoomed out. |
| Keys J/L, Z/X and Backspace for the dials and EXEC | Kept | Labelled as keys only, on the dials and EXEC. |
| 3D VIEW (G), drag to orbit, springs back | Kept | The developer said it "really helps". It replaces the plan while held on; crude here. |
| Transducer heat | Kept, as a bar | Pulsing and the Sweep heat it; a full bar blocks PULSE. |
| EVERY 15 m (the Beam pulsing by itself) | Kept | Design 41, round 4: it stays for now. |
| QUIET SHIP | Kept | Cleaner echoes; it silences Listening. |
| Orders' depth, V.E. label, true pitch, the remembered track, the density key | Kept | |

## Choices for the developer

1. **Plan beside section, or plan over section.** Side by side gives the plan a square 760 px and the section a 660 by 430 strip. Stacked would make both wide and short.
2. **Is the look down the path missed?** It is cut here (see above).
3. **Click-to-plot is gone** so that the scope's clicks can aim the Beam. Is that the right trade?
4. **The ARC / ROSE key is R** here. The game's keys need checking for a clash.
5. **Listening's look**: a misty white band with ripples. Does it read as "the next Boundary is somewhere in here" without words, and is it distinct enough from the echoes?
6. **NEXT BOUNDARY shows "—"** until Listening or an echo has found the Boundary where the path crosses it. The alternative is to always show STANDBY's guess.
