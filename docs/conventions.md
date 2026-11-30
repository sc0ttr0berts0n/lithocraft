# Conventions

How the code is put together and the rules for changing it.
Read before changing `sim/`, `view/` or `test/`.
Each public method's meaning is in its doc comment; this file holds what the code does not say.

This file is the index.
Read it, then only the topic files for the area the ticket touches.
Each line gives the file, the sections of the old single file it holds, and when to read it.
The old "Extension points" and "Subsystems" sections are spread by topic; their paragraphs are named below by their bold leads.

## Always

- [conventions/layout.md](conventions/layout.md): Layout. Read when adding, moving or looking for a file: what lives in `sim/`, `view/`, `assets/` and `test/`, and how files are written.
- [conventions/running-and-testing.md](conventions/running-and-testing.md): What runs when, Running (the suite, the scene smoke check, Ad-hoc checks), Testing, Gotchas. Read before running the suite, the scene smoke check or an ad-hoc check, and before writing any test.
- [conventions/simulation-interface.md](conventions/simulation-interface.md): The simulation's interface, Frames and units, the rules of Subsystems. Read before adding or changing any command, query, event, per-step work or tuned constant on `DiveSimulation`, or any class in `sim/`.
- [conventions/lint.md](conventions/lint.md): The lint. Read when the lint fails, or before changing `.gdlintrc`, `.gitattributes` or `tools/lint/`: what `python tools/lint/lint.py` checks, what it cannot, and installing it.
- [conventions/cost-budget.md](conventions/cost-budget.md): The cost budget. Read before adding a simulation query a screen polls, changing what one costs or how often a screen asks, or adding per-frame work to a screen: what `tools/cost/cost.sh` measures, its budget, and how to read its report.
- [conventions/screenshot-recipes.md](conventions/screenshot-recipes.md): Screenshot recipes. Read when a ticket changes a Station screen or a view, and when reviewing one: the lists under `tools/screenshot/recipes/`, their one command, and what a ticket and its reviewer owe them.
- [conventions/review.md](conventions/review.md): Review standards. Read when reviewing a ticket's diff, in place of the other topic files, and before handing a ticket over for review: the judgement calls no test can make, and what counts as a finding.

## The simulation, by area (the old Extension points and Subsystems)

- [conventions/stations-and-autopilots.md](conventions/stations-and-autopilots.md): A new Station call, Autopilots. Read when a Station gains a command, a call or an autopilot rule, or a test needs a Station to steady itself.
- [conventions/power-and-heat.md](conventions/power-and-heat.md): A new power-drawing system, Reactor output, Heat. Read when touching the power budget, the heat split, hull temperature, hull wear (creep) or the Thermal Station.
- [conventions/plasma-and-shift.md](conventions/plasma-and-shift.md): The plasma and the Shift, The Shift dial, The confinement time. Read when touching the Reactor: stability, tuning, ACTIVE and STANDBY, the Shift, Head wear, relighting or losing the plasma.
- [conventions/transducer-and-spot-shot.md](conventions/transducer-and-spot-shot.md): The transducer, The spot shot, The Sweep. Read when touching what a pulse costs, the transducer's heat and lock, how an echo is heard, the Reactor's spot shot and where it aims, or the Sweep (moved here from `scan.md` in wave 6).
- [conventions/look-ahead.md](conventions/look-ahead.md): The look-ahead. Read when touching the Inferred Boundary ahead, the Boundary countdown, STANDBY's guess of the Wobble beyond, its spread, odds and firming, or the Pretune and Shift steps that read them.
- [conventions/stranding-and-endings.md](conventions/stranding-and-endings.md): Stranding, rescue and death, The emergency store, Self-destruct, How a dive ended, New dives. Read when touching anything after the plasma is lost, how a dive ends, `outcome()`, or what a new dive resets.
- [conventions/survey-and-payment.md](conventions/survey-and-payment.md): Survey quality, Payment, New minerals. Read when touching the Column's record, the link, what a dive pays, the repair bill or a mineral.
- [conventions/scan.md](conventions/scan.md): The point cloud, Drawing the scan, Inferred Boundaries, The projected path. Read when touching pulses, `points()`, the Boundary fit, the projected path, or any view that shows Boundaries or the rock ahead.
- [conventions/rock-estimate.md](conventions/rock-estimate.md): The rock beyond a Boundary. Read when touching what an echo carries of the rock (`ScanPoint.contrast`), how wrong it is, `rock_ahead()`, surface control's expected rocks, or how the scan views draw and name the rock.
- [conventions/targets.md](conventions/targets.md): Targets. Read when touching a target: its body (`TargetBody`), the Orders' fuzzy place and its narrowing (`TargetRegion`), its echoes, finding and identifying it in the Column, its pay, its drawing, or the Prospecting drill.
- [conventions/scenarios-and-checklist.md](conventions/scenarios-and-checklist.md): Scenarios, Phase triggers. Read when touching a Scenario, its start state, the Orders, the Checklist's phases, steps and triggers, or surface control's messages.
- [conventions/checklist-follower.md](conventions/checklist-follower.md): The Checklist follower. Read when adding or renaming a step of the First dive or the Glide drill, or when the follower fails: its tables, its kinds of entry and what it measures.
- [conventions/glide.md](conventions/glide.md): The Glide. Read when touching the Glide, or anything it meets: the step, the Wobble on the plasma, the Column in the Bore, power and heat in a Glide, the tunnel it leaves and the light up it (the link), or the seams left for #126 to #128.
- [conventions/glide-look.md](conventions/glide-look.md): The Glide seen, heard and felt. Read when touching how the view shows a Glide: the melt in the Bore (`BoreMelt`), its light and glow, the roar (`JetRoar`), the jet's shake, or how any view draws the tunnel behind (`TunnelLook`).
- [conventions/debug-commands.md](conventions/debug-commands.md): Debug commands. Read when adding or using a `debug_*` command or a debug menu key.

## The view

- [conventions/habitat-parts.md](conventions/habitat-parts.md): The Habitat's parts (#216). Read before changing anything in `view/` the Habitat owns: what `habitat.gd` keeps, each Station's class (`StationView`) and which file a Station ticket edits, the other parts (the settings menu), and how a key finds its handler.
- [conventions/view.md](conventions/view.md): The view. Read before changing anything in `view/`: who owns the simulation, `_at`, what may be drawn over the crew's view, mouse look, pointing, Station places, the start menu, the end of a dive, hull feel and sound.
- [conventions/cockpit.md](conventions/cockpit.md): The Cockpit. Read when touching the Drive's seat: where it sits and faces, how the Arm holds it, what being seated attends, and how roll works.
- [conventions/station-screens.md](conventions/station-screens.md): The view's Station screens, the frame, the Theme and the colour language. Read when changing what every Station screen shares: `StationScreen`, `StationTheme`, Caution lamps, the key list, `GimballedStation`.
- [conventions/screen-thermal.md](conventions/screen-thermal.md): The view's Station screens, each Station's screen: the Thermal's. Read when changing Thermal's panels, `ThermalGauge`, `HeatFlow` or self-destruct's guard.
- [conventions/screen-reactor.md](conventions/screen-reactor.md): The view's Station screens, each Station's screen: the Reactor's. Read when changing the Reactor screen or `PlasmaDisplay`.
- [conventions/screen-drive.md](conventions/screen-drive.md): The view's Station screens, each Station's screen: the Drive's, and the deviation both the Drive and Navigation state. Read when changing the Drive's panels, the pending set, the Cockpit's `FlightDisplay`, its attitude ball (`AttitudeBall`), `FlightTape` or `CourseDeviation`.
- [conventions/screen-navigation.md](conventions/screen-navigation.md): The view's Station screens, each Station's screen: Navigation's. Read when changing Navigation's point cloud (`ScanDisplay`) or projected path display; and [conventions/screen-navigation-pair.md](conventions/screen-navigation-pair.md), its one scope (#246): read when changing `NavigationScreen`, the wide panel, the scope's panes, zoom and ARC, its dials, EXEC at Navigation, the Beam's or the Glide plot's controls.
- [conventions/observing-from-the-arm.md](conventions/observing-from-the-arm.md): Observing from the Arm (#179). Read when touching how the crew lock on to a feature, ride the Arm along the Column, or what counts as alongside it.
- [conventions/screen-comms.md](conventions/screen-comms.md): Comms' panels (#198). Read when changing `CommsStrips`, `CommsDetail`, the upload queue or how a row is dragged.
- [conventions/screen-bore.md](conventions/screen-bore.md): The Bore Station's panels (#199). Read when changing `BorePanel`, `BoreDetail`, the marks, or where the pair is held while riding.
- [conventions/key-map.md](conventions/key-map.md): Key map. Read before binding, moving or naming a key, adding a key prompt, or adding a debug menu key.

## Writing these files

- Record a new convention in the topic file it belongs to; start a new file, with its line here, only for a new topic.
- One sentence per line, so a search returns the sentence and not a wall. No line over 400 characters, no topic file over 12 KB, this index under 60 lines.
- `python tools/docs/check_docs.py` checks those limits, and that every reference to this file by section names a section listed here.
