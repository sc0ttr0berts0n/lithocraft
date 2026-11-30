# The Habitat's parts

How the view's main file is split (#216, the view's counterpart of #164), and which file a ticket edits.

- **`habitat.gd` is the room's root and conductor**: it owns the `DiveSimulation` and runs the step (`_physics_process`: attendance, `advance()`, events, then each part in a fixed order).
  It holds the crew's place (the crew member, the Arm, the Cockpit, `_at()`, `_wheres()`), the ring's layout (`STATIONS`, `ring_z()`, `pivot()`), the Station headers (`_show_calls()`), the F1 controls, the checklist and the key dispatch.
  Everything else that stands on its own is a class it owns, handed what it works with before it builds.
- **One class per Station**, each a `StationView` (`view/station_view.gd`): `ReactorStation`, `DriveStation` (and the Cockpit's keys, a place inside the Drive), `NavigationStation`, `ThermalStation`, `BoreStation`, `CommsStation`, in `view/<name>_station.gd`.
  Each holds its Station's build (`build(room)`: its instrument on the screen, a picture's viewport added under the Habitat), its status lines and whatever else it shows each step (`show(at)`), whether it is a pair of panels (`paired()`), its constants and copies of its settings, and the handlers of its keys and clicks.
  `STATIONS`' sixth column is the class (a `preload`, since a `class_name` is no constant), so the Habitat makes one per Station in use and steps them in ring order.
  What every Station shares is on `StationView`: `minus_plus()`, `bar()`, `course_line()`, `power_line()`, `death_headline()`, `glide_refusal_words()`, `PANEL_ZOOM`, `_switch_autopilot()`.
- **A Station's ticket** (#194 to #199) edits its own `*_station.gd`, plus the shared panel classes (`StationPanel`, `PanelButton`, `GimballedStation`, `StationView`) and the files it owns; becoming a pair is `paired()` returning true in its class.
  It touches `habitat.gd` only to hand its class something new from the room, in `_build_view()`.
- **The other parts:** `ArmRiding` (`view/arm_riding.gd`: locking on, riding the Arm along the Column, the feature ring; `observing-from-the-arm.md`) and `CentreDot` (`view/centre_dot.gd`: the dot, `under()`, a click's dispatch, `press()`).
  `HabitatRoom` (`view/habitat_room.gd`: the walls, the Bore and its Column, the end caps' windows, the lamps and the melt, stepped by `step()`), `DiveNotices` (the centre notice and the end of a dive) and `DebugPanel` (the debug menu and its keys' handlers).
  The Habitat keeps thin public calls for tools and tests (`under_dot()`, `press_under_dot()`, `lock_on_under_dot()`, `column_strip()`, `front_window()` and the like), each handing on to its part.
- **Key dispatch:** a press runs `Habitat.run_key(action, index)`, which calls `_key_<action>(index)` on the first of its handlers that has it (the Habitat, `ArmRiding`, `CentreDot`, `DebugPanel`, then each Station's class); a `PanelButton`'s command runs through the same call, so a key and its control cannot differ.
  `key_map_test.gd` holds that each binding's handler is on its place's class (a Station's key on its `StationView`, the Cockpit's on `DriveStation`, every other on the Habitat or a class in `Habitat.ROOM_KEY_HANDLERS`) and that no action is handled twice; a new part with keys goes in that list.
- **Moving logic out must not move a picture:** a part adds its nodes under the Habitat in the order the Habitat did, and the step keeps its order (anything drawing from the global generator, the crew's shake, stays where it was), so the screenshot sheets match before and after, to within what two runs of the same code differ by (`running-and-testing.md`).
- A new part that writes a colour and draws nothing on a Station screen is listed in `station_theme_test.gd`'s `NOT_ON_A_SCREEN`; a word it uses in another sense goes in `convention_test.gd`'s `OTHER_SENSES` under its own path.
