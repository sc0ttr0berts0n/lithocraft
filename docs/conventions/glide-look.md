# The Glide seen, heard and felt

Ticket #127: the Bore carries a river of melt in a Glide, its light floods the Habitat, the jet roars and shakes the crew, and the tunnel behind is drawn by its wall.
The choices and their reasons are in the design record, "The Glide seen, heard and felt (#127)" (`docs/design-record.md` names the file).
The simulation's side is `glide.md`; this file is the view's.

## The melt in the Bore

- `BoreMelt` (`view/bore_melt.gd`) is a node of the Habitat (`Habitat.bore_melt()`), stepped by `_physics_process` after `advance()`: it reads `gliding()`, `glide_thrust()`, `column_absent()` and `dive_time()` and nothing else, so a staged shot repeats.
- The melt is drawn on the Column's own surface, never on a second mesh: the Column strip's SubViewport is transparent (`transparent_bg`), `ColumnStrip` leaves every band where `column_absent()` is true undrawn, and that surface's shader (`BoreMelt.material()`) paints melt wherever the strip is clear.
  So the melt replaces the Column exactly where the simulation has none, band by band, and the Column coming back in at the Head end after a Glide pushes it out toward the Tail with nothing more done.
- Its temperature is the one number behind the look (`BoreMelt.temperature()`): with the thrust while a Glide runs, then cooling toward a crust from the dive time the Glide ended, which `step()` notes when `gliding()` turns false.
  Colour is a hot body's at that temperature (`BoreMelt.colour()`), brightness its fourth power (`radiance()`).
- Motion is never integrated: the patterns' travel is the dive time times a fixed rate, frozen at the dive time the Glide ended, and the jet's streaks fade in over the slow lumps with the thrust.
- Light: `BoreMelt.LIGHTS` omni lights on the Bore's axis, one per quarter of its length, each lit only while `column_absent()` at its place, with the melt's colour and an energy by `radiance()`; the room's ambient light leans to the melt's colour, and the `Environment`'s glow is on only while a melt light is lit.
  The glow's threshold is above the screens' white, so only the melt blooms; a new emissive thing brighter than 1 would bloom too.

## The roar and the shake

- `JetRoar` (`view/jet_roar.gd`), a looping `AudioStreamGenerator` beside `SlipSound`, reads only `glide_thrust()` while `gliding()`: band-passed noise whose peak (`peak_hz()`) and loudness (`loudness_db()`) rise with the thrust, a low rumble and a faint whine under it; silent at thrust 0, so the idle after a Glide is quiet.
  It draws noise from a generator of its own, never the global one, and plays nothing when the audio driver is `Dummy` (`running-and-testing.md`, Gotchas).
- The crew's shake adds `Habitat.GLIDE_SHAKE_M` times the thrust to the one `_crew.shake()` sum.

## The tunnel behind

- `TunnelLook` (`view/tunnel_look.gd`) is how every view draws the tunnel: glass a plain white line, rough the same white beaded, sealed the legend's grey, all Theme colours, named "glass", "rough" and "sealed" where a view names them.
- A view keeps a `TunnelLook` and asks it for `pieces(sim)`: it reads `tunnel_walls()` again only when `tunnel_wall_count()` changes and runs the newest piece on to the Tail; ahead of the Tail is the vessel, not tunnel (`wall_at()` gives `&""`).
- The Bore Station's tunnel panel draws a strip along its graph's foot behind the Tail, each stretch named where it fits.
  Navigation's moving map drew it too, until #197 dropped the map; the SCOPE's track behind (`remembered_track()`) is one dim line, no wall.
  A new view of the tunnel uses `TunnelLook` the same way.

## Keys, screens and tests

- No key was added: the Glide's keys are #123's (`key-map.md`).
- The Bore Station's screen says "No Column in the Bore: melted by the Glide" while gliding or while the Column is missing level with the Bore Station.
- `tools/screenshot/recipes/glide.txt` is the evidence; it has no climbing tile until a Scenario can plot a Glide up (#128).
- `test/glide_look_test.gd` stages Glides as the screenshot tool does and reads `BoreMelt`, `JetRoar` and `TunnelLook`, never pixels.
- The cost budget's Glide condition covers the melt, the lights and the roar; `glide_thrust()` is O(1).

**The Column on whole pixels (#173).**
The Column in the Bore is drawn on whole pixels (`ColumnStrip.snap_to_pixels`), its `shift()` passed to `BoreMelt`'s shader, which samples four taps over each pixel's footprint, and it is interpolated between physics steps: so the grain does not flicker as it scrolls (#173).
The Habitat calls `_column_strip.stepped()` after each `advance()`, and interpolation is on only while `is_physics_processing()`, so shots and tests (stepped by hand) stay exact.
Anything placed along the Column from the strip uses `ColumnStrip.shown_distance()` and `feature_box()`, never `sim.distance()`, since the strip shown is interpolated and snapped.

## The aft window (#182)

- `AftLook` (`view/aft_look.gd`) is plain view logic over existing queries plus a short history of where the Tail has been, no new simulation state; `AftWindow` (`view/aft_window.gd`) draws the Tail's chamber beyond the Tail cap from it, built after the front window and stepped after `advance()` (`Habitat.aft_window()`).
- No Column remains behind the Tail: the view shows it melted there, the Column ending at the Tail cap and the melt's slump beginning there (`AftWindow.melt_begins_z()`, #212: no rock stub beyond the cap); `column_at()` past the Tail is unchanged.
- The tunnel and bead are drawn from the Tail chamber's mouth (cap + `CHAMBER_M`) while the simulation makes the tunnel at the cap, so walls and seals show 0.9 m deeper than the simulation's (accepted, design 35).
- Don't integrate the spinner's turning or the melt's flow: both are pinned to `AftLook.tail_at()` (one turn per bead width), so they stop when the vessel stops.
- The bead's heat comes from AftLook's notes of when the Tail passed each place, kept within `SEEN_M`; it cools with `BEAD_COOL_S` and gives no light below the Draper point.
- After a Glide the bead starts again once the Column cut since reaches the Tail (`column_absent(vessel_length())`); a Glide's rough wall has none, and dense rock (sealed) shows a glowing melt wall close behind.
- The aft window reads the tunnel through its own `TunnelLook`; `AftWindow.room_light()` is cut by `EndWindow.passes()`, as the front window's is.
- Its shaders are inline constants, as `FrontWindow`'s; `aft_window.gd` and `aft_look.gd` are on `station_theme_test.gd`'s list of scripts that draw on no screen.
- Words: the Tail has a spinner (it lays the bead), never a nozzle; the jet leaves the Tail; a sealed tunnel's melt is a fill.
- `tools/screenshot/recipes/aft.txt` is the evidence; `test/aft_window_test.gd` reads `AftLook`, never pixels.
