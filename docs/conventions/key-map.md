# Key map

Stand-in keys until the Stations get their own widgets, levers and knobs.
`KeyMap.BINDINGS` (`view/key_map.gd`) is the one source: the Habitat's input, walking (`crew_member.gd` reads `KeyMap.held(&"walk")`), each Station's key panel, every key hint in a reading or notice and the F1 controls all read it, so none can disagree with what a key does.
Never write a key's name into text by hand: use `KeyMap.label(action)` ("[N/M]") or `KeyMap.label(action, index)` ("[N]").

**Adding a key is one line** in `BINDINGS`: `{where = <ANYWHERE or DiveSimulation.STATION_...>, keys = [KEY_...], does = "what it does", action = &"name"}`, plus its handler `func _key_<action>(index: int)` in the class of its place (a Station's in its `StationView`, `habitat-parts.md`; `index` is which of the keys was pressed; `StationView.minus_plus(index)` reads a "-/+" pair).
The panel, F1 and the dispatch follow with no other change.
`key_map_test.gd` fails if the handler is missing or is on another place's class, if two press bindings share a key at one place, or if a Station key would be shadowed where it is shown.

- **Where**: a Station binding runs only while `_at` that Station; ANYWHERE always.
  A key may be bound at several places (Y / H set the steering effort at the Drive and move a record in the queue at Comms); a press runs the first binding, in list order, that applies where the crew stands.
  List order is also the order on the panel and in F1.
- **Held keys** (`held = true`): not run on a press; read each frame with `KeyMap.held(action)` (one bool per key).
  Use it for walking.
  A key that acts on its press and while held (K, self-destruct: press to start the hold or cancel, release to stop) is a press binding whose handler starts the hold; `_physics_process` reads `KeyMap.held(action)` for the release.
- **Repeating keys** (#173): a press binding whose action is in `habitat.gd::REPEATING` also runs on the keyboard's own repeat while held (OS key echo, no timer of ours); today only the Reactor's tuning keys (`tune_frequency`, `tune_amplitude`, on the arrows since #194). Every other key ignores echoes.
  The same actions repeat while their control on a pair of panels is held under the centre dot (`HoldRepeat`, `CentreDot.repeat_held()`, 0.5 s then every 0.08 s, #194).
- **Prompts**: `KeyPrompt.texture(code)` finds `assets/prompts/keyboard/<Name>_Key_Light.png` by Godot's key name (exceptions in `KeyPrompt._FILE_NAMES`); a key with no picture is drawn as the blank key with `KeyPrompt.glyph(code)` on it, so a new key shows even before its picture is copied in.
  To give it its own, copy the light image from Xelu's pack (https://thoseawesomeguys.com/prompts/, CC0) into that folder.
  Keys that look the same (Enter, keypad Enter) are drawn once (`KeyPrompt.distinct`).
- **The wheel** (#226): `KeyMap.code_of()` gives a wheel's notch its own code (`WHEEL_DOWN`, `WHEEL_UP`, `WHEEL_RIGHT`, `WHEEL_LEFT`; a Mac turns Shift and the wheel into the sideways notches), bound as any key; where nothing binds it, `find()` takes it as `MOUSE`, a click, as every notch was before.
  Navigation binds it (`dial_wheel`), acting only with the centre dot over a dial; a binding of mouse codes needs no control of its own on the panels.
- **The Cockpit** (`KeyMap.COCKPIT`, #180) is a place inside the Drive: seated, `_wheres()` is [ANYWHERE, COCKPIT, DRIVE], so its bindings sit early in `BINDINGS` to come first over A / D and the Drive's E and F, and `places()` moves it after the Drive in F1.
  No key is bound twice at one place; the Cockpit's F, E and A / D shadow the Drive's and Anywhere's on purpose while seated, which is why the Drive's autopilot moves to R there.
  The Beam's aim keys kept their action names (`beam_aim_across`, `beam_aim_up`; Scenario steps name them) and changed only their text, "beam roll" and "beam pitch".
- **Held keys that share a press key** (#179): A / D are both `next_station` (a press) and `arm_round` (held), W / S both `walk` and `arm_along`; facing the Column while held, `_key_next_station` does nothing and `ArmRiding.ride()` reads the held keys, so each key does one thing in each state. Seated (`Arm.seating()`) neither rides: the Cockpit's W / S / A / D steer.
- **A new place**: give its bindings a new `where`; F1 lists every place in `KeyMap.places()` with its title from `habitat.gd::_build_controls` (except `KeyMap.DEBUG`), and the dispatch runs them once `_wheres()` includes it.
- **The debug menu** is the place `KeyMap.DEBUG`: its keys run only while the menu shows (`_wheres()` adds it then), and numpad minus (an ANYWHERE binding, `debug_menu`) opens and closes it.
  Each debug binding has one key, so the menu can write its `does` beside it; `DebugPanel.LAYOUT` places each numpad key (`key`, `at`, `span`; Num Lock, which does nothing, is left out), and a key with no debug binding shows what it does anywhere, or is dimmed.
  Its handlers pass what `DiveSimulation.debug_*` returns to `DebugPanel.report()`, so a refusal shows on the status line (or, for the overlay, toggle the view); they are not crew controls and F1 does not list them.
  A new debug key: a binding with `where = DEBUG` on a free numpad key, its `_key_debug_<name>` handler in `DebugPanel`, and its `debug_*` command with a test (see `debug-commands.md`).
  The numpad's own prompts: the main keys' pictures for digits, + - and *; Xelu's "Slash" is a backslash, so `/` and `.` are blank keys with glyphs; the tall + and Enter use the pack's `_Tall_` pictures (`KeyPrompt.texture(code, true)`).

| Where | Keys |
|---|---|
| Anywhere | WASD walk; mouse look (a click captures; once captured, a click presses the control under the centre dot at a pair of panels, #184, else from the Arm a click on a feature in the Column locks on, on it again lets go, #179); Space calls the Arm / lets go; A / D while held: next Station left / right; Esc the settings menu (#230, `habitat-parts.md`), again to resume |
| Anywhere, held by the Arm facing the Column (#179) | held A / D ride the Arm round the Column, held W / S along it (W toward the end gravity makes up); riding counts as being at the Bore Station. Not in the Cockpit, where W / S / A / D steer |
| Anywhere | Right click frames a panel / lets go (#239) |
| Anywhere | Tab the checklist (orders and next step; surface control's messages are on Comms, #191) |
| Anywhere | `.` time rate x4 (held at x1 by an unacknowledged warning, but stranded or self-destructing), `,` normal; `/` the master acknowledge, lights stay lit; Enter / keypad Enter: back to the start menu (ignored unless surfaced or dead, and while the end lurch settles); F1 controls; F3 debug overlay; F4 debug: Navigation's next scan view (the three candidates of the point cloud) |
| Navigation (#197) | U the left panel's tab, PLOT / PROSPECT. SCOPE's dials: Z / X pitch -/+15 deg, J / L heading -/+15 deg; Up / Down pitch +/-1 deg (Up climbs), Left / Right heading -/+1 deg; the wheel over a dial a fine step, Shift a coarse one (#226, no presets); T COURSE TO TARGET; Backspace EXEC, Navigation's own; C the scope's next zoom; G its 3D view |
| Navigation | P a pulse by hand; Q Quiet Ship; B / N the Beam wider / narrower; O the Beam pulses by itself, on / off; F / H the Beam's aim roll left / right, K / I pitch down / up, 15 deg a press, R dead ahead. The Glide: - / = its plot -/+50 m; M all the scan shows (held to the heat reach), again clears it (#172) |
| Navigation | PROSPECT: V the Sweep, start / cut short; [ / ] its range shorter / longer (100, 200, 300 m); Y the next Target. Keyless clicks: `plot_click` on the scope, `scope_orbit` dragging the 3D view, `dial_drag` dragging a dial (#226). (No key for the rock ahead: a reading, #122.) |
| Drive | T / G power +/-10%; Y / H steering effort +/-10%; X EXEC: the autopilot's pending Course and Glide plot made live (#195); O returns to the Course; B back upright (`hold_upright()`). Nudges are the Cockpit's only (#195, design 26): Z / X, J / L and N / M no longer nudge or roll at the Drive. No key anywhere sets a pitch outright since #226; 1 / 2 / 3 are free |
| Drive | V starts the plotted Glide, or drops out of a running one; F into the Cockpit (#180) |
| Cockpit (seated, #180) | F out of the Cockpit, to the Arm (#230: Esc is the settings menu); W / S pitch down / up, A / D yaw left / right (the Drive's own nudges); Q / E roll left / right in any attitude (`nudge_roll()`, #204; straight up or down outside a Glide: the lean too); R the Drive's autopilot on / off (E rolls there). Every other Drive key still works seated |
| Cockpit | In a Glide (#126) the Cockpit's W / S and A / D nudge the Glide itself, far more finely: shallower / steeper and left / right on the ball's own axes, vertical or not (no lean), one `glide_nudge_degrees()` a press, held until nudged back; what the Drive steers for is untouched. The Drive's autopilot holds the line loosely |
| Bore Station | H Drive halt: the throttle to nothing and the Drive's autopilot off, to stop and look (ignored in a Glide, #179). Observing is by clicking a feature from the Arm, no key (F no longer observes). Q / R the zoomed Column's click mode: MARK A / MARK B (#199; marks are the panels' own state until coring) |
| Comms (#191) | U sorts the queue once (`sort_queue`, #229): each press the next of most valuable, newest, oldest first; B stop / start the link (stopping cuts the transmission in flight, #178); Y / H the selected record up / down the queue (#198); N read the oldest unread message. Comms has no autopilot and no E (#229). Bound only at Comms; the simulation does not check attendance |
| Thermal | C / V heat split outward / into the Column, 10% a press; stranded, how hard the pumps cool the hull on the store. Hold K three seconds: self-destruct (the view sends `hold_self_destruct()` each frame while K is held, the simulation counts the hold); K while it runs cancels it. |
| Thermal (#196) | K also raises the guarded switch's cover; on the panel the cover is clicked first, then the switch held |
| Reactor | C selects which channel the tuning keys tune, STANDBY or ACTIVE; Left / Right that Counter-wave's frequency down / up 2%; Down / Up its amplitude down / up 0.02 (#194); R swaps STANDBY and ACTIVE: the Shift (again: swaps back, another Shift); I relight the Head from the emergency store (stranded only; its own key so a Shift pressed as the plasma goes cannot spend the store) |
| Reactor | P the spot shot, PULSE in STANDBY's lane: a pulse aimed by itself where the path crosses the next Boundary, Navigation's Beam untouched (#192); U the left panel's other tab, SHIFT DIAL / POWER (#194). Every Reactor key is also its control on the pair of panels, clicked (#184) |
| Every Station but Comms | E: that Station's autopilot on / off (any setting key there switches it off, with the disconnect tone and AUTOPILOT OFF flashing on the screen) |
| Anywhere | numpad - opens and closes the debug menu |
| Debug menu (open) | numpad: / overlay (as F3), * surface now, + skip 5 min; 7 / 4 hull wear +/-10%, 1 hull to the brink; 8 / 5 Head wear +/-10%, 2 detune ACTIVE now; 9 to the next Boundary (past where the Head's line meets it), 6 strand now, 3 lose the plasma; 0 refill the emergency store; . self-destruct now. Numpad Enter keeps its anywhere meaning (back to the start menu) |

The table is a summary for planning; `BINDINGS` is the truth.
Check both before binding a key.

The First dive's reworked Checklist and the Glide drill (#128) added no key: their steps name existing actions (`beam_pulsing`, `beam_width`, `sweep`, `plot_glide_all`, `plot_glide_step`, `glide`, `autopilot_drive`, `shift`, the tuning keys); since #195 the First dive's plotting steps also ask for `exec_drive`, and holding a Glide names `cockpit_pitch` / `cockpit_yaw`.

Click-only commands on the pairs (keyless PanelButtons, wave 7): `thermal_strip`, `self_destruct_cover`, `comms_strip`, `queue_row`, `message_pick`, `bore_strip`, `mark_column`, `drive_strip`.
