# Wave 4 of spec #168, as built

Wave 4 (29 November 2026) built #174 (STANDBY's guess as a spread with odds), #175 (density colours the rock), #193 (locking on is an Assay), #191 (Comms, the sixth Station) and #181 with #205 (the front window and the Cockpit's seat) side by side.
Vocabulary follows `GLOSSARY.md`.

## STANDBY's guess as a spread (#174)

- **The guess is a distribution, not a figure**: `WobbleGuess.spread()` is a half-width either way of its true component, narrowing with confidence to a floor of what the scan resolves, and the truth always lies inside it.
- **The floor is 3% in frequency and 0.03 in amplitude**, wider than a tuning key's step (2%, 0.02), so the keys are finer than the guess resolves.
- **Sure is confidence of 0.8 or more**: about three Quiet Ship pulses, never one pulse under way (the orchestrator kept it).
- **The odds** count a 9 by 9 grid of the Wobbles the spread allows, each as likely, spurious ripple left out; a sure guess on a big Wobble with a worn Head may still show odds under 100%, which is true, since the Band is narrower (the orchestrator kept it).
- **The screen** draws the guess as faint lines, a fuzzy trace as wide as the spread sharing the guess's phase, and the predicted Residual as a fan against the Band, amber where a line leaves it; it prints "PREDICTED n% IN", "GUESS SURE", "GUESS UNSURE" or "NO SCAN AHEAD", and "PULSE TO FIRM THE GUESS", and no Hz or amplitude for the guess. Only STANDBY's lane hides BAND until sure.
- **Five lines a lane at a third of the resolution**, for the cost budget.
- **The orchestrator's addition**: pulses at a Glide's idle firm the held guess (`LookAhead.firm()`), each removing a share of the doubt, more the cleaner it is heard; the first idle pulse rebuilds the guess round the rock round the vessel, so its middle may jump once.
- Real basis: a spectral estimate from noisy data is a peak with a spread that narrows as the square root of the samples; odds over an allowed set are how a forecaster states a prediction.

## Density colours the rock (#175)

- **Echoes carry two-way time and RMS sound speed**; `Scan` works each layer's interval speed along every ray (Dix's equation), and `BoundaryFit` turns speed into density either side of each patch (Gardner's relation), with a spread floored by the rule's own scatter (0.04 g/cm3).
- **A side no sound came through is worked from the echo's contrast**, fainter.
- **True sound speed comes from the stiffness stand-in** (hardness times solid fraction, to the 0.8), so Gardner's impedance agrees with the contrast echoes already carried; the Media are unchanged (sand 1.78, sandstone 2.27, granite 2.72 g/cm3).
- **Speed errors come from their own seeded generator**, so which echoes are heard is unchanged.
- **The rock between two patches is coloured halfway from each side**; with nothing beyond, 40 m.
- **A catalogue of nine Earth desert rocks** at real densities, with tuned commonness by depth, swappable; candidates are Bayes (fit times commonness), "likeliest first", avoiding "rank".
- **Hover on the point cloud only** (the orchestrator kept it): the centre dot on a colour outlines it and shows a card of density, depth and candidates; card font 14.
- The hatched and stippled bands and the "Beyond: MUCH HARDER" words are gone; Navigation's sixth line reads "Density beyond: 2.30 g/cm3 +-0.07  92% sure".
- Real basis: Dix's equation recovers interval velocity from stacking velocities; Gardner's relation (density about 0.31 V^0.25) is the field rule for sedimentary rock.

## Locking on is an Assay (#193)

- **`ColumnFeature.recorded` is the assay's sureness**; `DiveSimulation.assay()` gives a snapshot: sureness, element lines (real weight fractions, rounded), whether the spot fires, seconds to the Tail.
- **An assay ends** read in full, out through the Tail with what was read (in a Glide too), or sold as read at the surface; each end raises `&"assay_ended"` and puts one record on the link, paying worth times sureness.
- **A part read pays at the Tail** (before, it paid nothing); letting go keeps the reading and locking on again goes on from it.
- **A part read does not identify a target** (the orchestrator decided): identification needs the full read, though a part read still pays on the targets line.
- **The Analysis Head** rides the Arm's rail 0.3 rad round from the features' face, so it never blocks sight: a red aiming dot standing in for the infrared laser, a white-violet spark three times a second (as ChemCam), a short-range light, a lamp cyan while reading and green once whole.
- Real basis: laser-induced breakdown spectroscopy (Curiosity's ChemCam) fires at a few hertz and grows surer with each shot averaged; a reading cut short is still a reading, with wider bars.

## Comms, the sixth Station (#191)

- **Comms has its own autopilot switch, call (440 Hz, three pips), violet call light and lamps** (TUNNEL SEALING; LOW POWER on Comms' own power).
- **Moved from the Bore Station to Comms**: which survey goes up first (U), stopping and starting the link (B), the tunnel-about-to-seal call, the TUNNEL SEALING lamp and the whole tunnel panel; the Bore Station's screen is the survey panel alone, with E and H.
- **Comms' status lines**: the link's mode (light or sound), the seal warning, surface control's newest three messages or that one is coming down the link, and the rescue's ETA while stranded.
- **The link keys are bound only at Comms**; the simulation does not check attendance.
- **Comms' autopilot has no rule yet** (left for #198), and its switch stays with the crew during self-destruct.
- **The ring has seven places**: Reactor, Drive, Navigation, Thermal, the empty Fabricator mount, Bore Station, Comms; seven put one overhead, so the empty mount takes it; `RING_ABOVE_HEAD_FLOOR` rose from 1.3 to 1.4.
- **A LOW POWER fault fixed**: steering's extra heat on full throttle asked up to 1.5 against 1.11 supply on any turn; the Drive's throttle is still served at priority 2, but steering's extra only from power the systems after it leave spare. Thermal pumping hard and an unsteady plasma remain a real shortage (amber).
- **Long lines on the tunnel panel shrink to fit.**
- Real basis: a ship's radio room is its own watch station; a submarine's comms officer, not the sonar watch, owns the buoy and the schedule.

## The front window and the Cockpit's seat (#181, #205)

- **Each end cap has a ring of window round the Bore**, darkening like a welding filter as a Glide's thrust builds and open at Quiet Ship over a dim blue; the aft window is black until #182.
- **Beyond the Head cap**: the chamber's tile wall, the plasma ring (its edge glowing pink-violet and Flaring, shimmering with the Wobble) and the funnel (white-hot melt round the dark Column face, cooling toward the Habitat, rushing inward in a Glide), with a light of its own so it colours the room.
- **Plasma states**: steady, flaring, worn or hot spots, lost, relit; each reachable by a debug command, `debug_relight()` the one new one (certain to light; no menu key, the numpad being full).
- **Brightness is exaggerated, and a worse plasma glows brighter** (ADR 0001: tuned for play).
- **"Flare"** names the edge bursts; "burst" is avoided.
- **The seat sits right in front of the front window** (the developer's answer to wave 2): 90 degrees round the Bore, between the Reactor and the Drive and below the Bore when level, 1.6 m out, 0.9 m from the cap, no longer at the Drive's place; it keeps every Station screen out of view level or diving.
- **The flight display sits lower and leans back 30 degrees**; the cap's lettering moved to a metal rim outside the window in its old orientation, none in the seated view, and a test checks any lettering in view reads the right way round (#205).
- **#205's "Be paid for survey" early tick** turned out to be on its deed; a test now holds it.
- **In a climb shallower than the ring's slide** (0 to 45 degrees) a Station key panel's corner can reach the Cockpit view's edge (the orchestrator accepted it as minor).
- Real basis: a welding filter darkens with the arc; a tokamak's edge-localised modes are bursts at the plasma's edge, worse as confinement degrades.

## The seams (integrator)

- **The Checklist overlay drops surface control's messages** (the orchestrator's decision, from #191's spec: the overlay keeps the Orders and steps); they are Comms'. The Tab key's words and the checklist recipe moved with them.
- **The debug menu has words for every refusal**: `not_stranded` and `gliding` added, and `store_empty` reworded to fit the relight as well as the dump.
- **The theme check lists the room's new scripts** (the Analysis Head, the end windows, the front window, the plasma look): they draw in the room, not on a screen.
- **Keys**: Comms has E, U and B; the Bore Station keeps E and H; no place binds a key twice.
- **The look-ahead's conventions** have their own file now (`docs/conventions/look-ahead.md`), `plasma-and-shift.md` being at its size.
- **A per-frame cost found and fixed**: Comms' surface messages are wider than the screen at any size, so `StationScreen._fit_status()` measured every font size down to the least each frame (0.9 ms); the fit is now worked out again only when the lines or the room change, and the Habitat's step fell from 3.0 ms back to 1.1 ms (base 0.95 ms).
- **The cost budget still fails, as it does on base 4d13648**: "the hull at its worst" 14.2 baselines and "seated at the Reactor" 13.6 against 13.0, where base gives 13.3 and under 13; Navigation's `ScanDisplay` is the largest share in both (#207). The budget was not loosened.
- **Comms' status lines shrink to the least font size**, since a message is longer than a line: the looker should judge whether they read (#191).

## For the developer

Calls kept, listed, not blocking:

- About three Quiet Ship pulses make STANDBY's guess sure; a sure guess may still show odds under 100% on a worn Head (#174).
- The density palette's hues are a first pass, for the looker to judge (#175).
- Hovering shows a card on the point cloud only, not the moving map (#175).
- A part-read assay pays worth times sureness at the Tail, and does not identify a target (#193).
- Comms' autopilot has no rule yet (#198), and the link keys do not check that the crew is at Comms in the simulation (#191).
- In a shallow climb a key panel's corner can reach the Cockpit view's edge (#181).
- The front window's plasma brightness is exaggerated, brighter as it worsens (#181).

## Notes for later tickets

- #207: the cost budget fails on base and wave; Navigation's `ScanDisplay` is the largest share, and the density fill is new work there.
- #198: Comms' autopilot rule.
- #182: what the aft window shows.
- The hover card and the Analysis Head's spot have not been seen in a picture: the screenshot tool does not capture the mouse, and the Assay's tiles await the looker.
</content>
</invoke>
