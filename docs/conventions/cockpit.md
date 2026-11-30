# The Cockpit

The Drive's seat (#180, `view/cockpit.gd`, `Cockpit`); its keys are in `key-map.md`.

- A seat right in front of the front window (#181, `habitat.gd::cockpit_eye()`: `COCKPIT_ANGLE` -90 degrees round the Bore, below it when level, `COCKPIT_RADIUS` out, 0.9 m from the Head cap), not following the Drive's place, facing the Head in every attitude and rolling only about the Bore toward the felt up (keeping its roll while down lies along the Bore).
  It keeps every Station screen out of view, level or diving (`cockpit_test.gd`); in a climb shallower than the ring's slide a key panel's corner can reach the view's edge (accepted).
  The seated look is `Cockpit.LOOK` -0.1; the Drive's `FlightDisplay` texture sits low in front of the eyes (`DISPLAY_CENTRE`, `DISPLAY_HEIGHT` 0.26), leaning back 30 degrees (`DISPLAY_LEAN`).
  The Arm holds the seat on behalf of a Station (`sit(station)`, `stand()`, `seat(..., in_seat)`, `in_seat()`; `station()` stays the Drive) and its rail follows the crew's z there, not the ring; the Habitat tells it the seat's pose each step (`set_seat`) before `step`.
  Seated, `_at()` is true for the Drive alone, false for every Station during the carry, and `_wheres()` is [ANYWHERE, COCKPIT, DRIVE]. `seat_in_cockpit()` / `in_cockpit()` are the Habitat's; and the screenshot tool's `--look cockpit` (`ShotPlan.LOOK_COCKPIT`) seats there.
  Q / E call `nudge_roll()` (#204), as the Drive's N / M do, in any attitude, the Crawl and the Glide alike; straight up or down outside a Glide that turns the Lean and the vessel rolls with it. The seat stays gravity-up: W / S / A / D steer in world pitch and heading, not the rolled vessel's own axes (a play-check for the developer, design 35).
  The roll is `VesselRoll` (`sim/vessel_roll.gd`, `_roll`): it holds the vessel's top as a world direction, carried round as the Head turns, stepped in `_step()` right after the Crawl or Glide moves the Head (`way_before`); `VesselRoll.upright_roll()` is 0 off vertical and the Lean less the bearing straight up or down.
  Held upright is its default (`held_upright()`); a roll Nudge leaves it and disengages the Drive's autopilot, and engaging the autopilot puts it back.

**The windows** (#181, #205).
Each end cap has a ring of window round the Bore (`Habitat.WINDOW_INNER` to `WINDOW_OUTER`), drawn by `EndWindow` (`view/end_window.gd`): it darkens like a welding filter as a Glide's thrust builds and is open at Quiet Ship; beyond the Tail cap the aft window shows `AftWindow` (#182, `glide-look.md`).
The cap's lettering is on a metal rim outside the window (`LETTERING_RADIUS`), none in the seated view; a test checks any lettering in view reads the right way round.
`FrontWindow` (`view/front_window.gd`) draws beyond the Head cap: the chamber's tile wall, the plasma ring (its edge glows and Flares, shimmering with the Wobble) and the funnel (white-hot melt round the dark Column face, cooling toward the Habitat, rushing inward in a Glide).
Its plasma states (steady, flaring, worn or hot spots, lost, relit) and melt heat come from `PlasmaLook` (`view/plasma_look.gd`), from the simulation's state and dive time only; it notes when the plasma was lost or relit and cutting stopped from what it sees each step, the first thing seen counting as long so.
Its brightness is exaggerated and a worse plasma glows brighter (ADR 0001).
The window's room light is its own `OmniLight` (`FrontWindow.room_light()`), cut by `EndWindow.passes()`; `HabitatLights` and `BoreMelt` are untouched; its shaders keep their constants inline.
The Habitat steps `FrontWindow.step()` and `EndWindow.step()` after `advance()`.
