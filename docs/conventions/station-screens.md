# The Station screens

## The frame, the Theme and the colour language

- **A Station screen is a composition, not floating text.**
  Each `GimballedStation` shows a `StationScreen` (`view/station_screen.gd`): Controls and Containers in a `SubViewport`, under the one `StationTheme`, drawn on the screen's panel as a texture.
  No Station shows a `Label3D`: every reading is on the screen, and `station_screen_test.gd` fails a Station that floats text or lays a reading off its screen.
- **The frame, top to bottom:** the header strip, the body, the status lines, the footer.
  The header strip is laid out the same on every Station: its name, its autopilot's state (green AUTOPILOT, amber while AUTOPILOT OFF flashes, then white), and its Caution lamps at the right.
  The body is the Station's own instrument and takes all the room the rest leaves; a Station with none yet gives the room to its status lines.
  The status lines are the Station's readings as text, shrunk together until every line is whole (`StationScreen.fitting_font_size()`), at most `STATUS_MOST` of the room under an instrument.
  The footer is one line every Station shows alike (the time rate).
- **Putting a Station's instrument in the body** is one call in its class's `build()` (`habitat-parts.md`):
  `station.screen().set_instrument(control)` for any Control (it is made to fill the body and resized with it: lay it out by its own `size` or build it of Containers; `BoreStation.build()` is the example);
  or `station.show_display(texture, instruments)` / `show_displays(textures)` for a picture drawn in its own `SubViewport` (a 3D display, or one not yet moved onto Controls), which keeps its shape, centred in the body.
  Size such a viewport from `StationScreen.body_size(lines)`, the body's pixels over that many status lines.
  A Station should come to look its own by its instrument; the name in the header is the fallback.
- **A screen the crew is not at draws less** (`ScreenPace`, `view/screen_pace.gd`): an instrument that redraws itself does so every frame while the crew is at its Station (`attended()`), and every `ScreenPace.UNWATCHED_S` (0.1 s, to the frame) while they are not, so a changed reading is on a watched screen the next frame and on any other within that.
  Each instrument asks `_pace.due_at(delta, sim, station)` in its `_process` and calls `_pace.hurry()` when it is resized, so a new size is drawn at once; a panel shown off any Station (the debug overlay's) names none and draws every frame.
  The Reactor's, the Drive's, the Thermal's and the Bore Station's instruments are paced; Navigation's keep their own pace (`screen-navigation.md`) and the Column is no Station's.
  A shot repeats byte for byte all the same: the simulation does not move while it is drawn, and the first frame always draws.
- **Status lines** go through `station.show_lines(lines)` every frame from its class's `show()`: each line a String (white) or `[text, meaning]`, the meaning one of `StationTheme`'s.
  `show_reading(text)` is the same with every line white.
  A line `[text, meaning, most]` wraps onto up to `most` lines, an ellipsis past them (`fitting_lines_size()`, `OVERRUN_ELLIPSIS` by number since Godot's name holds an avoided word) (Comms' status lines and `message_line()` are gone since its pair, #198).
  The status fit is as wide as the screen itself (`size.x`), since a pair's left panel is narrower than `SIZE` (#184).
- **Caution lamps** (`GLOSSARY.md`) are declared in `CautionLamps.of(sim, station)` (`view/caution_lamps.gd`): one line per lamp, its label and the simulation query that lights it.
  The Habitat hands each Station's to its header strip every frame (`show_lamps()`), so a lamp lights and clears from the simulation's state alone; a lamp keeps its place lit or not.
  The Reactor's three (HEAD WORN, HOT, OUT OF BAND) are the causes `steadiness_causes()` names, one lamp each.
  Tested in `caution_lamps_test.gd`, through the simulation.
  A lamp dict may carry `planned` (#177): lit under planned low power it shows `LAMP_PLANNED` blue, not amber; `StationScreen.planned_lamps()` lists them and `lit_lamps()` includes them. LOW POWER (Drive, Thermal, Navigation, Bore Station, Comms) is the one so far.
- **One colour language on every screen, an airliner's** (`StationTheme`, `view/station_theme.gd`): white is what is happening now, cyan what the crew has selected or aims for (the Course, a setting, a target), green engaged and working, amber a caution, red a warning (what is about to kill the crew).
  Blue (`StationTheme.PLANNED`, #177) is a low power the crew planned and the vessel can bear (`planned_low_power()`).
  Beside the six are only the screen's neutrals, which say nothing: its background, the grey of a legend (a title, a unit, a scale), the darker grey of a rule or an unlit lamp, and two backdrops for a picture of the world.
  The rock's own colours (`ColumnLook`) are a picture too, not language.
  A Station's hue (`habitat.gd::STATIONS`) is for objects in the room, its call light and its gimbal's bob, which let the crew tell across the Habitat which Station calls; never a reading, so not its screen and not its name on the checklist (`ChecklistPanel` writes in the language's colours and the legend grey).
- **The Theme is the only place a screen's colours are written.**
  Controls take them from `StationTheme.theme()` by type variation (`StationTheme.variation(meaning)` on a Label); a display that draws itself reads the constants (`StationTheme.CAUTION_COLOUR`), fainter through `StationTheme.faded()`.
  `station_theme_test.gd` fails any script in `view/` that writes a colour (`Color(...)`, `Color.NAME`), unless it is listed there as drawing nothing on a Station screen; a new screen script is checked without being listed.
- **The key list** beside each screen (`KeyList`, `view/key_list.gd`, on the crew's right) is built the same way from `show_keys(KeyMap.bindings_at(station))`: what a key does wraps, and the whole list shrinks until every row is on the panel, so it is never cut off (`station_screen_test.gd`).
- **Read from the Arm's hold.**
  The screen (`GimballedStation.SCREEN_SIZE`) and key panel are sized so both are whole in the view from the working pose at 1152x648; check a change with the sheet of every Station (`tools/screenshot/shot.sh --sheet tools/screenshot/recipes/stations.txt`).
  A Control's place is known only once its Station is in the tree and a frame has passed, so a test of `face()` adds the Station as a child and awaits two frames.
- `GimballedStation` besides: `set_supplied(share)` dims a starved screen and its key list, `set_call(urgency)` beats the Station's tone and flashes its light.
  Set `call_tone_hz` / `call_pips` before `_ready`.
  The autopilot's disconnect tone (`disengage_tone()`) is soft on purpose: no note above the Stations' call tones, no hard edge, quieter than a call (`autopilot_caption_test.gd`).

Since wave 7 every Station is a pair: Thermal (`screen-thermal.md`), the Reactor (`screen-reactor.md`), the Drive (`screen-drive.md`), Comms (`screen-comms.md`) and the Bore Station (`screen-bore.md`); Navigation's is wide since #246.

**A panel's words (#244)** are labels and figures, never a sentence, none explaining a control: `panel_wording_test.gd` fails a visible Label ending in a full stop, a key cap followed by a clause of two words or more ("[R] SWAPS STANDBY IN"), or "press", "click", "drag", "use" or "tap" followed by what to do it to, in any of its `STATES` (add a new state worth guarding there); a key cap beside the one word or figure it names is a label ("SHIFT [R]", "HOLD 3 s [K]"); surface control's messages are exempt, and overlays keep their sentences.
It reads Labels only: text a display draws itself (`draw_string`) is a reviewer's to read.
Pair close-ups have no subtitle, but the Drive's COURSE (NAV COMPASS).
Caution lamps besides LOW POWER: the Reactor's three steadiness causes, the Drive's SLIPPING and EXEC (#195), Thermal's HULL HOT, Comms' TUNNEL SEALING, the Bore Station's ARM LOCKED and NEAR THE TAIL (wave 7, the prototype's; CORING and REFILLING wait for coring).

`StationScreen._fit_status()` refits the status lines' font only when their text or room changes (`_fitted_for`): a line too long for any size measures every size, so a screen whose lines change every frame pays that each frame (wave 4).

**A pair of panels (#184).** A Station becomes a pair by its class's `paired()` returning true (the Habitat sets `GimballedStation.paired` from it before `_ready`): its left panel is its `StationScreen`, its right `right_panel().set_instrument(control)` (`StationPanel`); `set_open()`, `button_at()`, `buttons()`, `reading_point()` and `pair_corners()` serve it.
The fold steps in `follow_up(up, dt)`; its class calls `set_open()` from `show(at)` (the Reactor's opens only while the crew is at it, folded back 0.7 rad otherwise).
A pair has no key list (`show_keys()` does nothing): every key is printed on its control (`PanelButton.for_key()`), and a test holds that.
**A wide pair (#246)**: `wide()` true on a `StationView` sets `GimballedStation.wide`: one `WIDE_PX` panel as wide as a pair, hung from its hinge (`wide_bounds()`); `pair_corners(fold, true)` must stay inside the room; it hangs before its pivot (`screen-navigation-pair.md`).
A click (`&"click"`, once captured) runs `CentreDot.press()` (`Habitat.press_under_dot()`) before locking on, pressing the `PanelButton` under the centre dot at the crew's Station; a button's command is `{action, index}` (runs `Habitat.run_key()`, the same as its key) or `{select_channel}`.
A `PanelButton` names itself as a reading (`<action>`, `<action>_<index>`, `pick_<channel>`); clickables come later in tree order than the readings they lie over; a control that would do nothing is dimmed; one click is one step; a control whose action is in `Habitat.REPEATING` repeats while held under the dot (`HoldRepeat`, #194).

**The pair's look (#218)** is in shared classes: `StationTheme.pair_theme()` (its `font()`, JetBrains Mono in `assets/fonts/` with its licence, Medium for weight 600), `dress()`, `panel_box()` and the pair's neutrals beside the screen's (panel, glass, grid and button greys); `StationScreen.set_pair()` (the small header strip, the autopilot word boxed, small lamps).
`PanelButton` draws the prototype's buttons, key boxes and FREQ / AMP groups, and arrows (`for_arrow()`, #194).
**The strips and the close-up (wave 7).** A pair's left panel is strips, its right the selected strip's close-up: a strip is picked by a keyless `PanelButton` command `{action = &"<station>_strip", index}` (`thermal_strip`, `comms_strip`, `bore_strip`, `drive_strip`) run by `_key_<action>` on its `StationView`, and the selection is view state there.
The left panel is the paced screen (listed in `screen_pace_test.gd::PACED_AT`) and refreshes the right; the slim bar is `StationTheme.draw_bar()`; a lit `PanelButton` is re-placed (`set_words`) before it is sized.
A pair can be held away from its ring place (`GimballedStation.hold(pivot, cradle)`, `let_go()`, `is_held()`, the Bore Station's while riding, #199): only the cradle moves; `position`, `pose()` and the Arm's stops stay at the ring place, while `face()` and `screen_centre()` follow the cradle.
A pair's labels go through `StationTheme.dress()`; single screens keep their Theme, with the dimmer LEGEND grey.
A pair's panels are sharpened (`StationPanel.sharpen()`): laid out in their own pixels and drawn at `RENDER_SCALE` (2x) through `size_2d_override`, so a pair's Controls use pair-pixel coordinates and the viewport's `size` is twice them: read `StationPanel.layout_size()`, never `size`.
Every panel face (`GimballedStation.FACE_SHADER`, wave 6) averages a grid of taps over each screen pixel's footprint, since a viewport texture has no mipmaps: a pair's 9 px type and hairlines would shimmer below 1080p with one bilinear tap.

**Every panel ticket hands back a flat side-by-side (#218).** A ticket that builds or changes a Station's panels renders them flat under their prototype's picture and hands back that image, saying where they still differ.
The tool: `tools/screenshot/flat.sh --look <Station> --time <s> [--do ...]`, the prototype's picture from `tools/screenshot/prototypes/<station>.png` or `--prototype <png>`.
