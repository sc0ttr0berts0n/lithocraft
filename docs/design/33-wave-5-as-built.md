# Wave 5, as built

Wave 5 (29 November 2026) built #192 (transducer heat and the Reactor's spot shot, spec #187), #182 (the aft window, spec #168), #201 (wave 1's looker fixes) and #184 (the Reactor's pair of panels, spec #168) side by side.
Vocabulary follows `GLOSSARY.md`.

## Transducer heat and the spot shot (#192)

- **Every pulse heats Navigation's transducer**, the spot shot's too: 0.08 a pulse, bled off by Newton cooling with a 10 s constant; past its mark (0.5) the margin an echo needs rises, to three times at the top, so every echo, the Sweep's too, is heard less clearly.
- **At the top every pulse is refused** until it cools back to the mark; the self-pulsing Beam keeps counting ground while locked and fires once cooled.
- **The Sweep does not heat it yet** (the orchestrator: it should; added to #197).
- **The spot shot's width** (the orchestrator kept it): the narrowest whose cone takes in the stretch of path where the crossing may lie, WIDE if none, so an unsure Boundary gets a wider shot and a sure one a narrower, cleaner one; with no Inferred Boundary on the path it goes dead ahead at narrow.
- **It aims where the projected path crosses the Inferred Boundary ahead**; where the path turns off the patches, the Boundary is carried as its nearest patch's plane at confidence 0.
- **STANDBY's guess is as sure as the scan is where the path crosses**, so a shot there firms it more than a pulse dead ahead; with no crossing, or stopped, it falls back to dead ahead; the countdown and the rock ahead stay dead ahead.
- **It never touches Navigation's Beam**: width, aim, switch and autopilots are as they were.
- **Navigation shows the heat** (the integrator, for the ticket's criterion): "transducer n%" on its third status line, amber past the mark, "TRANSDUCER HOT: COOLING" while locked.
- **The Reactor's P** is the key; its SPOT SHOT control sits on the right panel's controls row after AUTOPILOT (the integrator, since every Reactor key is on a control): the left panel's row, where #184 meant it to go, is full at 624 px.
- Real basis: piezoelectric ceramics lose their coupling toward the Curie temperature, so sonar transducers run to a duty cycle; a shot aimed where the doubt lies teaches more than one aimed where it does not.

## The aft window (#182)

- **The Tail melts the Column as it leaves** and its spinner winds the melt onto the tunnel wall as a glowing spiral bead, like a glue gun; no Column remains behind the Tail in the view, and `column_at()` past the Tail is unchanged.
- **The bead is 0.35 m wide**, exaggerated (ADR 0001: tuned for play), laid at 1500 K and cooling with an 8 s constant, giving no light below the Draper point.
- **Dense rock (a sealed tunnel)** shows a glowing melt wall close behind, not a bead; a Glide's rough wall has no bead, and after a Glide the bead starts again once the Column cut since reaches the Tail.
- **The jet** leaves the Tail in a Glide with shock cells spaced 1.3 times the jet's width times the square root of M squared less one, M rising from 1 to 3 with thrust.
- **The spinner and the melt are pinned to where the Tail is**, one turn per bead width, so they stop when the vessel stops.
- **Words**: the Tail has a spinner, never a nozzle; the jet leaves the Tail; a sealed tunnel's melt is a fill, its lining a shell.
- **The 0.6 m Tail mismatch** between the view's Tail and the simulation's goes to #212 next wave (the orchestrator).
- Unverified by the agent: end-on, the spiral reads as near-concentric rings; from inside the jet shows only beyond about 7 m behind the Tail; the diamonds as stacked rings: the looker's to judge (`aft.txt`).
- Real basis: a supersonic jet's shock diamonds are spaced about 1.3 jet widths times the square root of M squared less one (Prandtl); glass glows visibly above the Draper point, about 800 K.

## The looker's fixes (#201)

- **World-up's "N"** tries its old places, then a grid out to 80 px nearest first, clear of the marks, falling back to forced placement; the surface ring is drawn whole or not at all.
- **The porosity trend's across axis** is metres behind the Head, as the data is; the comment that said time was in `recipes/column.txt`, and is fixed.
- **The tunnel panel's graph** starts below its last line, and a short panel draws everything smaller as a whole.
- **A status line may wrap**: `[text, meaning, most]`, an ellipsis past `most` lines; Comms' newest message wraps to three, older ones keep to one.
- **Navigation's Beam line** says "next pulse in N m" while pulsing by itself, else "by hand only".
- **Shots fade the room's lights** as play would: only `HabitatLights` runs alongside the staged dive; other view clocks stay 8 frames old.
- **Reading a whole Comms message** goes to #198 as a criterion (the orchestrator).

## The Reactor's pair of panels (#184)

- **Variant A, Two lanes**: a pair folding out from a hinge along the top edge while the crew is at the Reactor, folded back 0.7 rad otherwise (the most that keeps every place in the room clear in every down); the right panel follows the left a little behind.
- **The pair is 1.71 m wide**: the left 624x480 px, the right 496x480 px.
- **Left**: the ACTIVE and STANDBY lanes, the countdown, controls TUNING, FREQ, AMP, SHIFT; STANDBY shows faint candidate Wobbles under its Counter-wave and "PREDICTED n% IN >".
- **Right**, following the selected lane (design 26): STANDBY's fan with the odds large, the verdict and how sure; ACTIVE's Residual's size; the Band and Head wear bars, RELIGHT, AUTOPILOT and (the integrator's) SPOT SHOT.
- **Every control is clicked with the centre dot from the Arm**, the same as its key; clicking a lane's names picks it; a control that would do nothing is dimmed; a pair has no key list, every key being printed on its control.
- **The shift lights** take the logarithmic track's place for about the last 10 s on a fresh Head: filling white outside-in from 40 confinement times before the window, all green inside the confinement time either side, amber flashing for a miss; a worn Head's come later and stay green less.
- **The status lines stay on the left panel**, cramped; they move to #194's POWER tab (the orchestrator).
- **One click is one step**; holding a button does not repeat, and #194 adds hold-to-repeat (the orchestrator).
- Unverified by the agent: the "ACTIVE selected" tile and the whole sheet, and real mouse play.
- Real basis: a racing car's shift lights fill toward the change point and flash past it; an airliner's radio panel tunes STANDBY and swaps it in.

## The seams (integrator)

- **The four branches merged without a conflict**; `StationScreen._fit_status()` keeps both #201's wrapping fit and #184's width from the screen's own `size.x`.
- **Keys**: the Reactor has E, C, N / M, J / K, R, I and P; no place binds a key twice.
- **#184's test that every Reactor key is on a control** failed once #192's P was in; the integrator added the SPOT SHOT control on the right panel, the left panel's row having no room left.
- **Navigation's transducer heat** was not shown by #192; the integrator added it to the noise line, so the criterion is met.
- **Conventions**: the transducer and spot shot have their own file (`transducer-and-spot-shot.md`), `scan.md` being at its size; the aft window is in `glide-look.md`; the pair in `station-screens.md` and `screen-reactor.md`.
- **The aft window's recipe** is new: `tools/screenshot/recipes/aft.txt`; Navigation's recipe has two transducer tiles and the Reactor's a spot shot.
- **The cost budget's full-cloud fill broke on the transducer**: a pulse a frame locked it after about 13 and the cloud never filled (368 of 2000 points); the fill now skips dive time while it is locked, then until it is cool, so the measured pulses go out.
- **The cost budget holds on the merged branch**: COST OK, baseline 0.671 ms; mean frame 3.7 ms over every condition (5.5 baselines, budget 13), dearest the hull at its worst and seated at the Reactor, 4.56 and 4.54 ms (6.8 baselines); worst frame 13.7 ms, a pulse into the full cloud (20.5 baselines, budget 60); the Reactor's panels 0.54 ms of the mean frame, 1.19 ms seated there.

## For the developer

Calls kept, listed, not blocking:

- The spot shot's width is the narrowest that takes in where the crossing may lie, so doubt widens it (#192).
- The Sweep does not heat the transducer yet; #197 adds it.
- The bead is exaggerated at 0.35 m and its glow is short (8 s) (#182).
- The Reactor's pair folds 0.7 rad and opens only while the crew is at it; clicks step once, no repeat until #194 (#184).
- The Reactor's status lines are cramped on the left panel until #194's POWER tab.

## Notes for later tickets

- #212: the 0.6 m mismatch between the view's Tail and the simulation's.
- #197: the Sweep heats the transducer; `transducer_heat()` and `transducer_mark()` are ready.
- #194: the PULSE button beside SPOT SHOT on the right panel (the left's row is full), the POWER tab for the status lines, hold-to-repeat.
- #198: reading a whole Comms message.
- The looker: `aft.txt` whole, the shift-light and "ACTIVE selected" tiles in `reactor.txt`, the new Navigation tiles.
