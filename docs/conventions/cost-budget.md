# The cost budget

Tests assert relationships, so a query that is correct but slow passes them all; the cost budget is what catches it.
`tools/cost/cost.sh` (from Git Bash at the repo root, `GODOT_BIN` set as for the tests) prints `COST OK` and exits 0, or `COST OVER BUDGET` and exits 1; it takes about half a minute (a minute when it plays again) and is no part of `./test.sh`.

- It plays the Shift drill headless in a real Habitat, in the game's own 1/60 s steps, through ten conditions of 4 s of dive time each (`--seconds` changes that).
  The first eight seat the crew at Navigation: under way with a Boundary ahead (the quiet frame), a Glide plotted and waiting (#159), a Glide, a slow turn, steering effort at zero, low power, a full point cloud with pulses still coming, and a Sweep running.
  The slow turn steers at a fortieth of full effort, so its arc is about as long as the projection follows and the projected path is at its dearest (#161: at a tenth, the 60 m tightest turn left it a quarter as long).
  The Glide is dropped out of afterwards, the Head spun up with a Shift and the Crawl waited for, so the next condition crawls.
  The cloud is filled by a pulse a frame, skipping dive time (`debug_skip`) while the transducer refuses pulses and then until it is cool, so the measured pulses go out (#192).
  The Sweep is at its shortest range (its rays and batches come quickest), started on that full cloud and left running through the rest.
  The seventh seats the crew at the Reactor instead, so its screen is timed watched as well as unwatched.
  The eighth has the hull at its worst: heated at full power until it takes damage (`debug_skip`), then worn (`debug_wear_hull`) until it would fail within `HULL_WORST_S`, so every spark emitter spits and the groans come thick; the run fails if the sparks are short of their fullest as it ends.
  It is the dearest condition with the Reactor seated: after #207 each is about 8 baselines against 13 (they were 13.4 and 12.8), and gliding, where the scan's layer is drawn afresh every redraw, about 7.
  Navigation's scope shows its 3D view (#246, the dearer of the section's two pictures: the Boundary's contoured sheet, the rod, the cone) for the whole run, pressed as G is after the warm-up; the run fails if a condition ends without it shown or without Navigation's screen having drawn it, and each condition's line says how often it was drawn and how often with the Boundary's sheet.
  A new way to be slow gets a line in `tools/cost/cost.gd::CONDITIONS`.
- A frame is one Habitat step (the simulation's step, then every Station's status lines), one `_process` of every node that has one, and every redraw those ask for.
  `CostProbe` (`tools/cost/cost_probe.gd`) calls each itself and times it, and charges each cost to a Station by the name on its screen and to the part of the screen it was (the nearest named class: `Reactor / PlasmaDisplay`); a display that hangs off the Habitat itself names its Station in `CostProbe.SHOWN_AT`.
- Every simulation query is also timed alone, one call every few frames, on a twin simulation no screen reads, so a query that keeps its answer is timed working it out.
  One that takes arguments is called with representative ones, as a screen passes them (`CostProbe.argued()`: the Reactor screen's `waves()`, STANDBY's channel, the scan's oldest point and surface); `test/cost_budget_test.gd` fails on a query with arguments `argued()` gives none.
- Every budget is a count of baselines, the time a fixed piece of GDScript work takes in the same run, so a slower machine gets the same verdict: `CostBudget.MEAN_FRAME_BASELINES` for any condition's mean frame, `WORST_FRAME_BASELINES` for any one frame, `QUERY_BASELINES` for any one call of a query.
  They are generous, about twice the dearest condition's mean frame when they were set (#96), half again the worst frame seen, and four times the dearest query's; lower them when the game gets cheaper, never raise them to pass.
- A query a screen polls must stay inside the budget in every condition, however slowly the vessel moves or turns and however full the cloud is: run the command after adding one, or after changing what one costs or how often a screen asks.
- The report lists the cost by condition, by Station and part, and by query, and names the slowest Station and the slowest query; over budget, each sentence names the condition and what took longest in it.
- Headless nothing reaches a GPU: it measures the scripts' and the engine's work on the CPU (text shaping included), not drawing.
- The worst frame is real, and the same every run: since #211 (cheaper ray casting in `MediumLayout.meets()`, the fit kept by cell) a pulse's step is about 5 to 7 ms, and the full cloud's worst frame is the moving map's redraw falling with the scan's layer (it was a pulse into a full point cloud, about 37 baselines after #207 and 51 before).
  The other conditions' worst frames are about 15 to 25 baselines, each a redraw of the scan's layer and the panels falling together (the moving map's too, until #197 dropped it).
- Another program's moment on the machine can push one frame over by itself: about one run in ten on a quiet machine added 15 to 20 ms to one part that is otherwise cheap (the moving map, a status line), and a machine loaded by other agents' runs did it often (the full cloud's pulse frame went to 133 baselines once).
  So when nothing but a worst frame goes over, `cost.sh` plays the drill again in a fresh process (`cost.gd --again`, `CostBudget.played_again()`) and fails only a condition whose worst frame goes over both times; one over in one run alone is printed as `LONE FRAME`, not believed.
  The drill plays the same every run and a fresh process meets every first use afresh, so a hitch the game makes, even once, goes over both times: a 60 ms delay put in one frame of a screen did (#207); never rerun the command by hand to pass it.
- `tools/cost/` is GDScript, none of it loaded by the game; `CostBudget` and `CostProbe` are tested in `test/cost_budget_test.gd`, with costs made up in baselines; no test times anything.
