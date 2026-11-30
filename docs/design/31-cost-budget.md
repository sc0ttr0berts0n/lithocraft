# The cost budget on a quiet machine (#207)

Ticket #207 (29 November 2026), widened by the orchestrator after wave 4: the cost budget had failed once each on a lone slow frame, and after wave 4 failed for real on two conditions' mean frames.
It was built alone, with no other agent's Godot on the machine, so its measurements are clean.
Vocabulary follows `GLOSSARY.md`; how the budget works is `docs/conventions/cost-budget.md`.

## What was measured

- **Load was not the growth**: on the quiet machine, four runs of dev at c3436f8 put "the hull at its worst" at 13.3 to 13.6 baselines against 13 every time, and "seated at the Reactor" at about 12.8; the loaded machine's 14.2 and 13.6 were the same growth with a little load on it.
- **Navigation's scan display was most of it**: about 7.8 ms a redraw with a full cloud, every second frame, nearly all of it the rock's colours and the 578 patches (about 4 ms) and the 4,200 points (about 3 ms), each put through the view's `place` one call at a time.
- **The lone worst frames are real**: a pulse into a full point cloud, every pulse, about 33 ms (51 baselines) on the quiet machine: the pulse's 300 rays through the layout (about 10 ms), the whole Boundary fit done again (about 14 ms of 4,200 points in 544 cells), and the scan display drawn afresh.
  A loaded machine stretched that frame to 133 baselines; the Glide plotted's 70 was a pulse by the Beam's own switch, stretched the same way.
- **Some lone frames are noise**: about one run in ten on the quiet machine, one part that is otherwise cheap (the moving map's redraw, a Station's status lines) took 15 to 20 ms more once, in no condition in particular, and never again in the next run.

## What was changed

- **The scan's layer is drawn only when it would look otherwise**: each pane draws in three layers, under the scan, the scan's own marks (the rock's colours, the patches, the points) and over it.
  The middle one is drawn again only when the cloud or view changes, where the world lies on the pane moves by half a pixel, or a second of the dive passes (the fade then steps by about a hundredth of a point's brightness, which the eye cannot tell).
  Its look was checked against the old drawing in four Navigation shots: the same pixels, but for a few points a pixel's rounding apart (the old drawing differs as much from one run to the next).
- **The whole cloud goes through the view at once**: every view's `place` is linear in the offset, so it is one transform, and the cloud and the patches' corners go through it in one engine call; each point's colour and size are worked out once a fetch.
- **A refit works out only the cells that changed**: a cell's patches are its points' alone, so `BoundaryFit.refit()` keeps each cell's patches while it holds the very points it held, and the patches are the whole fit's (a test holds it to that).
- **A worst frame over budget is played again**: when nothing else went over, `cost.sh` plays the drill again in a fresh process and fails only a condition whose worst frame goes over both times; a lone one is printed and not believed.
  The drill plays the same every run and a fresh process meets every first use afresh, so any hitch the game makes goes over both times.
  A 60 ms delay put in one frame of the Thermal gauge failed both runs; the same delay put in a frame at random passed on the second.
- No budget was loosened.

## The numbers, quiet machine, baselines

| Condition | before (4 runs) | after (4 runs) | budget |
|---|---|---|---|
| The hull at its worst, mean | 13.3 to 13.6 | 7.9 to 8.1 | 13 |
| Seated at the Reactor, mean | 12.8 to 12.9 | 7.6 to 7.7 | 13 |
| Gliding, mean | 9.0 to 9.4 | 7.2 to 7.3 | 13 |
| Worst frame (a full cloud's pulse) | 50.2 to 52.6 | 36.3 to 38.2 | 60 |

## For the developer

- **The pulse into a full cloud is still a hitch a player could feel**, about 21 to 27 ms on this machine (a frame and a half at 60 per second), once a pulse while the cloud is full; about 10 ms of it is the pulse's rays through the wavy Boundaries, which is the simulation's own physics and was left alone.
- The Reactor's plasma display, which grew with #174's fan, was not touched: with the scan display cheaper, "seated at the Reactor" has room.
