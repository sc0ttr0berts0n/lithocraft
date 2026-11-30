# The Habitat split (#216)

#216 (spec #168, 29 November 2026) split the view's main file, `view/habitat.gd`, the view's counterpart of #164's split of the simulation; one agent built it alone, one move a commit.
Vocabulary follows `GLOSSARY.md`; how the parts fit is in `docs/conventions/habitat-parts.md`.

## Why

- `habitat.gd` was 2,082 lines and every ticket of waves 3 to 5 edited it: keys, Station places, the Arm and lock-on, windows, lights, the Reactor's panels, Comms' lines, status lines and clicks.
  The five Station panel tickets (#194 to #199) were next, each adding its Station's build, keys and clicks to it, so each would have collided with every other.

## What was decided (the orchestrator's brief)

- **The Habitat stays the room's root and conductor**: it owns the simulation, runs the step and holds the crew's place (the crew member, the Arm, the Cockpit, `_at()`).
- **One class per Station** (`StationView` and its six subclasses, `view/<name>_station.gd`), holding the Station's build, status lines, settings and the handlers of its keys and clicks, so a Station's panel ticket edits only its own class and the shared panel classes.
- **The other bodies that stand on their own** each became a class: `ArmRiding` (locking on and riding), `CentreDot` (the dot and click dispatch), `HabitatRoom` (the walls, the Bore, the windows and the lamps), `DiveNotices` (the notice and the end of a dive), and the debug menu's handlers on `DebugPanel`.
- **No limit on lines**: each class is judged by whether it makes sense and stays extensible, as `simulation-interface.md` judges the simulation's.
- **No behaviour or picture change**, checked by the whole suite and both smoke checks after each move and by every recipe's screenshot sheet before (on `dev` at f75e9f9) and after.

## The agent's choices

- **Keys are found by name**: `Habitat.run_key()` calls `_key_<action>(index)` on the first handler that has it, so the key map's dispatch, a `PanelButton`'s command and every handler's name are unchanged; `key_map_test.gd` now holds that each handler sits on its place's class and that no action is handled twice.
- **The Cockpit's keys are the Drive's class's**, since the Cockpit is a place inside the Drive (`KeyMap.COCKPIT`), so #195 owns them with the Drive's panels.
- **A Station's class is a plain `RefCounted`**, handed the simulation, its gimbal and what else it works with (the Drive: the Arm, the Cockpit, the notice; the Bore Station: the Drive, for its halt) by `Habitat._build_view()`; the classes are found through `STATIONS`' sixth column, a `preload`, since GDScript takes no `class_name` in a constant.
- **Shared status-line words live on `StationView`** (`course_line()`, `power_line()`, `glide_refusal_words()` and the like), so two screens that say the same thing say it one way.
- **The Habitat keeps its public calls** (`under_dot()`, `press_under_dot()`, `lock_on_under_dot()`, `column_strip()`, the windows), so the screenshot tool and the cost probe did not change; tests that read moved constants or line builders read them from their new class.
- **The order of nodes and of the step is kept**; a Station's supply dimming now goes with its own status lines, a reorder among independent nodes that no picture shows.

## What it came to

- `habitat.gd` went from 2,082 lines to under 800; the Stations' classes run from about 70 (Bore Station, Comms) to about 220 (Navigation) lines.
- **The sheets are not byte-repeatable on the developer's Mac**: two runs of every recipe on the old code (f75e9f9) differed in up to about 2,000 scattered pixels by up to 66 levels in 255 (column, glide, checklist, the Stations), while `aft`, `cockpit`, `drive` and `habitat` repeated exactly.
  Against that, the split's sheets matched: `cockpit` and `drive` byte for byte, `aft` and `habitat` byte for byte with one of the two old runs, and every other within the old code's own run-to-run difference; the ticket's byte-identical check was met as far as the tool allows.

## Process (agreed with the developer for the waves, `docs/agents/waves.md`)

- Every test and tool run goes under a time limit, and a run past its limit is a hang to find, never one to wait on.
- Implementers run the `convention` and `station_theme` suites at hand-back: wave 5's and this split's moves both broke them in files the implementer did not think of (an avoided word in a moved comment, a new file's colours).
- The next wave's implementers start from the integrator's branch once its whole suite passes locally, while the integrator finishes the paperwork, CI and the merge; a late CI failure is fixed forward.

## For the developer

- Nothing to rule on; the split changes no play.
