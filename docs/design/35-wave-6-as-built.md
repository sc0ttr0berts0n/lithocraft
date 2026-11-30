# Wave 6, as built

Wave 6 (29 November 2026) built #212 (one vessel length), #211 (the pulse's hitch), #204 (the vessel rolls), #214 (the looker's fixes) and #218 (the pair panels' look) side by side.
Vocabulary follows `GLOSSARY.md`.

## One vessel length (#212)

- **The simulation holds the length**: `DiveSimulation.VESSEL_LENGTH_M`, 12.6 m (it was a private 12.0), read by `vessel_length()`; the view's room derives from it (`Habitat.LENGTH` is it less the Head's cap), since the simulation cannot depend on the view.
- **The Tail cap is the simulation's Tail**: the Column's rock stub beyond the cap is gone, not moved; the Column ends at the cap and the melt's slump begins there (`AftWindow.melt_begins_z()`).
- **What moved with it**: features stay in the Column 0.6 m longer, so assays run to the cap; the Assay's time to the Tail, the seal call, a Glide's `column_absent` and the tunnel's start are 0.6 m further back. No observing test changed.
- **Kept (orchestrator)**: the tunnel and bead are drawn from the Tail chamber's mouth (cap plus the chamber's depth) while the simulation makes the tunnel at the cap, so walls and seals show 0.9 m deeper; that is the chamber's own depth.

## The pulse's hitch (#211)

- **Cheaper casting, not spreading**: spreading a pulse's rays over frames would change when points arrive and the shared random order, so rays are cast more cheaply instead (`MediumLayout._meet_wavy()`: each wavy Boundary's three waves stored flat, depth worked inline with the same samples), about 5.4 to 2.6 ms.
- **The fit is kept point by point** (`BoundaryFit.Cells`): `Scan` tells it of every join, replacement, eviction and survey sounding, and a refit fits only the changed cells; `BoundaryFit.refit()` is gone.
- **Bit for bit**: points and patches are identical over 165 pulses; a pulse's step went from 9 to 11 ms to 5 to 7, and the full cloud's worst frame from about 15 ms to 12, now the moving map's redraw.

## The vessel rolls (#204)

- **`VesselRoll`** holds the vessel's top as a world direction, carried round with the Head and rolled at a limited rate (20 degrees a second, tuned) toward upright plus any roll the crew asked for; one Roll Nudge is 15 degrees.
- **Held upright is the default**; a Roll Nudge leaves it as a Nudge leaves the Course, and the Drive's B, or engaging its autopilot, puts it back.
- **Straight up or down, upright is the top facing the Lean** (the underside straight up), so the next pitch Nudge pulls the Head the way the top faces; there, outside a Glide, a roll turns the Lean as Q / E did and the vessel rolls with it.
- **Everything that needs the vessel's top reads it**: felt gravity, the Beam's axis and cone fans, the attitude ball, the forward scope's plane.
- **Keys**: Q / E in the Cockpit and the Drive's new N / M roll in any attitude, Crawl or Glide; B is back upright; the old "rolls only straight up or down" notice is gone. A roll Nudge needs the Drive attended and disengages its autopilot; rolling stops while stranded.
- Real basis: a vessel in a round bore turns about its own axis freely, as a drill string does; only the rate is tuned (ADR 0001).

## The looker's fixes (#214)

- **The Assay's spot is no longer hidden by the Arm's carriage**: locked on, the eyes ride 0.3 m down the Bore from the feature (`ArmRiding.EYES_BELOW_M`; the chain hangs below), and the spot moves up the feature by however much the rail's end keeps the eyes short (`ArmRiding.spot_z`), set a little round toward the head inside the feature's outline; dot and spark drawn larger.
- **The density palette's chips** are evenly spaced in Oklab lightness, each a similar hue step on (least neighbour gap 0.080, was 0.056); sandstone is now terracotta; the run stays earth, rose, mauve, lilac, lighter as denser.
- **A faint fill on a backdrop is opaque in its chip's own hue** (`DensityPalette.colour(..., over)`), so a faint rose no longer sinks to maroon; the moving map uses it.
- **Quiet Ship reads blue**: the plasma's idle glow is a third of what it was (`PlasmaLook.IDLE_GLOW` 0.25 to 0.08), below the dim blue lamps through the window.
- **Kept (orchestrator, design 25)**: until about 40 s after the shed the cooling funnel's orange mixes into the room's blue.

## The pair panels' look (#218)

- **The look is in shared classes**, for every pair to come: `StationTheme.pair_theme()` with its font, `dress()`, `panel_box()` and the pair's neutrals; `StationScreen.set_pair()`; `StationPanel.sharpen()`; `PanelButton`; `PlasmaDisplay` and `ReactorDetail` restyled.
- **The font is JetBrains Mono** (Apache 2.0, licence beside it in `assets/fonts/`), the nearest open font to the prototype's SF Mono; Medium stands for weight 600.
- **Drawn at twice their pixels**: a pair is laid out in its own pixels, the prototype's CSS pixels, and drawn at 2x, so small type and hairlines are crisp; single screens keep their Theme but take the dimmer legend grey.
- **The status lines are a POWER block on the Reactor's right panel** until #194's tab; SHIFT is amber only while a crossing wants it, AUTOPILOT green while on, RELIGHT amber while the plasma is lost.
- **STANDBY's candidates are a 5x5 grid** of 25 Wobbles (`WobbleGuess.drawn()`), about 1.2 ms of `waves()` on average, inside the cost budget.
- **A flat render** (`tools/screenshot/flat.sh`) draws a Station's panels flat under its prototype's picture (`tools/screenshot/prototypes/`), and every panel ticket now hands one back.
- **The developer approved the look** (29 November 2026): of the flat side-by-side of the Reactor pair against prototype variant A, "Yes, that's it." That meets #218's picture criterion and #184's "It follows variant A"; the lanes' shorter span and the panels' filtering came after and only bring it closer.
- **Differences left**: 25 grid lines in the fan, not 70 random; the controls on one row; the left header is the Station's; the right panel carries the bars, POWER lines and three buttons; titles tracked 2 px.

## The seams (integrator)

- **The five branches merged without a conflict**, in the order #212, #211, #204, #214, #218.
- **Keys**: the Drive gains N / M (roll) and B (back upright); seated in the Cockpit they still work, and the Cockpit binds none of them; no place binds a key twice.
- **The lanes' span (orchestrator's follow-up)**: `PlasmaDisplay.SPAN_S` 6 s to 2.5 s, about three cycles of a Wobble near 1.2 Hz, as the prototype shows; six seconds made the fan a busy weave.
- **The panels' faces filter as mipmaps would (orchestrator's follow-up)**: Godot's viewport textures have no mipmaps, so every panel face is now a small shader (`GimballedStation.FACE_SHADER`) averaging up to 4x4 taps over each screen pixel's footprint, one tap where a pixel covers a texel or less; the 9 to 10 px marks no longer alias in the room at 1152x648.
- **The point cloud's density fills stay blended (orchestrator's follow-up, not made)**: an opaque fill there would cover the grid and the surfaceward tint drawn under it, so switching `ScanDisplay` to `DensityPalette.colour(..., over)` is not small; the moving map alone uses it.
- **Conventions**: the Sweep moved from `scan.md` to `transducer-and-spot-shot.md`, `scan.md` being at its size; the roll is in `cockpit.md` and `screen-drive.md`, the pair's look in `station-screens.md` and `screen-reactor.md`, the vessel's length in `simulation-interface.md`.
- **Stale comments fixed**: `Beam.aim()`'s "the vessel does not roll", `_SPREAD_COARSER`'s "ten of them a frame".
- **Checks on the merged branch**: the whole suite, 1285 cases, passed; lint, docs check and both smoke checks clean; the glossary's new Avoid words were cut back to ones the code does not use in a plain sense ("bank" is the link's).
- **The cost budget holds**: COST OK, baseline 0.661 ms; mean frame 3.9 ms over every condition (6.0 baselines, budget 13), dearest seated at the Reactor and the hull at its worst, 4.6 ms; worst frame 13.1 ms, the moving map's redraw in a slow turn (19.8 baselines, budget 60), a full cloud's 12.0 ms; the Reactor 0.73 ms of the mean frame, 1.24 ms seated there; `waves()` 1.23 ms a call.
- **Pictures**: the flat side-by-side after the span change and an in-room shot at 1152x648 were looked at: three cycles in each lane, and the key letters, lamps and footer read clean in the room.

## For the developer

Calls kept, listed, not blocking:

- W / S / A / D in the Cockpit steer in the world's pitch and heading, the seat kept gravity-up, not in the rolled vessel's own axes (#204): a play-check.
- Whether a Glide's fine Nudges should turn with the rolled ball (#204).
- Straight up or down, upright means the top faces the Lean (#204).
- Engaging the Drive's autopilot puts the vessel back upright (#204).
- At Quiet Ship the room reads clearly blue only once the funnel's melt has cooled, about 40 s after the shed (#214, design 25).
- The tunnel drawn 0.9 m deeper than the simulation's, the Tail chamber's depth (#212).

## Notes for later tickets

- #194: the POWER tab for the status lines now on the right panel; PULSE beside SPOT SHOT.
- The looker: `reactor.txt` whole, the new rolled tiles in `drive.txt`, `navigation.txt`, `habitat.txt` and `cockpit.txt`, `aft.txt`'s new tile, `column.txt`'s Assay tiles, `navigation.txt`'s density tiles, `habitat.txt`'s Quiet Ship tiles.
- A feature well below the lowest the eyes can ride may still be partly hidden by the carriage; climbing and up across the Bore are not pictured (#214).
