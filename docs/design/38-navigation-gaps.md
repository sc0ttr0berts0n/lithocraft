# Navigation's gaps closed (#226), as built

Wave 9 (30 November 2026) was one ticket: #226, the gaps #197's flat side-by-side showed between Navigation's pair and the signed-off prototype (design 32).
Vocabulary follows `GLOSSARY.md`; the conventions are in `docs/conventions/screen-navigation-pair.md` and `key-map.md`.

## What was built

- **The dials turn as dials** ("dials like a flight sim"): the wheel over HEADING or PITCH turns it a fine step (1 deg), with Shift a coarse one (15 deg); a click on a dial and a drag with the centre dot turn it a step each few pixels the dot moves, coarse with Shift, as the prototype's dials turn under a dragged pointer.
  Up or right turns the heading clockwise; the pitch's bug follows the dot and the wheel up toward climbing.
  Real basis: an airliner's mode control panel, its heading knob turned in detents, a push for the bigger step.
- **No DIVE / LEVEL / CLIMB**: the presets and the keys 1 / 2 / 3 are gone, as the prototype dropped them; the dials replace them.
  The First dive's plotting steps now ask for the PITCH dial ("down to straight down", "up to straight up") and show its coarse keys.
- **PULSE and QUIET SHIP on SCOPE**, under the dials beside ZOOM and 3D VIEW, as in the prototype.
- **BEAM's cone in section** beside the aim disc: side-on, the cone at its width out to its reach, the projected path, and the crossing (the spot shot's aim) ringed green when the cone covers it, amber when it misses, as the prototype's "covers / misses the crossing".
  Real basis: a sonar's beam drawn on a section is a cone of its half-power angle.
- **A calmer plan**: the survey's crosses are drawn on the plan only from 2 km across, thinned to one to a small square and fainter; nearer, the survey shows through its Boundaries' fills and the rock's colours.
  The lattice was mostly the survey's level patches' edges, each a square seen from above; on the plan a level patch keeps its faint fill and loses its edge.
- **The Orders' depth on the section** (the wave-8 integrator's note): a dashed cyan line with "ORDERS' DEPTH n m", or the words at the pane's edge with "above" or "below" when it lies off the section; it was drawn nowhere since the moving map went.

## Choices made

- The wheel is keys of its own in the key map (`WHEEL_UP` and the rest); where nothing binds it, a notch still presses as a click did, so no other Station changes.
  Shift with the wheel is read as Shift held, and also as the sideways notch a Mac turns it into.
- A drag's steps count from where it began, so dragging back returns the dial to where it was.
- The cone's section reads only the crossing the simulation already caches per step, not the Boundary's section the Reactor draws (about 3.5 ms a call, wave 8's cost budget).
- The Checklist follower dials the pitch all the way (straight down, straight up) as the old presets set it; dialling only past level made a shallow climb that never reached the Glide home.

## For the developer

- A trackpad sends many small wheel events: each is a step, so a dial spins fast on a trackpad; a mouse's notch is one step.
- No dune contours or camp on the plan zoomed out yet: built in wave 11 (#233, design 40).
