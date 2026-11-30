# The simulation's interface and its subsystems

## The simulation's interface

`DiveSimulation.new(layout)`, then: commands in, `advance(dt)`, state and events out.
The shape is in the class's header comment; copy it.

- **Commands** are one method per Station command (`set_power()`, `set_course()`, `shift()`, `pulse()` ...).
  They clamp, and take effect on the next step.
  A Station's command that needs the crew present checks `attended()` (as the Drive's `nudge_pitch()` does); one that self-destruct takes off the crew starts with the one guard `if _off_the_crew(): return`.
- **State** is read-only query methods; no public vars.
  Values like `speed()` and `slip()` are recomputed each step, so read them after `advance`.
- **Events**: `take_events() -> Array[Dictionary]`, each `{type = &"...", ...fields}`.
  Raise one by appending to `_events`, and list it in `take_events()`'s doc comment, which is the catalogue.
  In the view, `habitat.gd` is the one consumer (each frame after `advance`); anything else that wants events gets them from the Habitat.
- **Time**: `advance(dt)` runs `dt * time_rate()` seconds, split into steps; per-step work lives in `_step(dt)`.
  A warning that sounds anew returns the rate to 1 and drops the rest of that advance; a feature of interest does not (`stations-and-autopilots.md`).
  `advance` does nothing while `surfaced()` or `dead()`.
  While `stranded()` it runs `_step_stranded(dt)` instead: nothing moves and the Head is dark, but a relight is tried, heat soaks into the hull (`Heat.soak()`) while Thermal's pumps cool it on the store, the link sends on the store, the hull may fail, and the rescue may arrive; anything else that runs with the Head dark goes there.
  Stranded, the time rate may be raised even though the Reactor's warning sounds.
- **Tuned constants** are private `const _NAME` with a comment citing ADR 0001.
  Tests never reference them; a test that needs a size reads it through a query (`stretch.length`, `minimum_turn_radius()`, `vessel_length()`).
  The vessel's length is the one public exception, `DiveSimulation.VESSEL_LENGTH_M` (#212), since the view's room is built from it: view constants derive from it (`Habitat.LENGTH` is derived, not a tuning) and never repeat its number.
- **Per-step cost**: per-step code must not scan the whole survey; a long dive has thousands of stretches.
- **No extraction**: a test fails any `DiveSimulation` method whose name contains extract, sample, cut, collect or remove (substrings, so `execute` fails too).
  The Bore Station observes and records; nothing leaves the Column.

### Frames and units

- Habitat frame = the Habitat node's axes: `TOWARD_HEAD` is -Z (Head end cap at z = -1.2), `TOWARD_UNDERSIDE` is -Y.
  `felt_acceleration()` is in this frame.
- World frame: origin at dive start, +Y up, so `depth() == -head_position().y`.
  Heading 0 is along -Z, 90 along +X.
  Pitch +90 is the Head straight down, -90 straight up.
- Path distance (`distance()`, metres along the path since the dive began) is what survey stretches, features and the Column are positioned in, not depth.
  The path is 3D; map a path distance to the world with `_place_at_distance()` / `_medium_at_distance()`, which read the remembered path (`_remember_path()`, whole world places, not depths).
- A Boundary is a surface whose depth varies with place (`MediumLayout.with_waviness()`), so the layout is asked with a place, never a depth: `medium_at_point(place)` for the Medium there (the Head's is `_medium_here()`).
  `meets(from, to)` for where a straight piece passes through the surfaces (metres along it, which Boundary, the Medium before and after), and `next_meet(origin, direction)` for the first one a line meets, however far.
  `boundary_depths()` and `medium_at(depth)` are the mean depths, which name the layers (a Scenario's Media, a test's expectations); `boundary_depth_at(index, x, z)` is where one lies under a place.
  Anything new that asks where the rock changes (the Beam, the Sweep, the Glide's line, a target's body) asks `meets()` with its ray or path.
  `meets()` casts against a wavy Boundary of three waves by `_meet_wavy()` (#211), its samples as `boundary_depth_at()`'s; any other count falls back to plain sampling, and `test/wavy_boundary_test.gd` keeps a plain reference copy (`_plain_meets`, `_plain_echoes`): a change to how rays meet Boundaries changes both.
- Power is one budget in the units of `set_power()`, shared by power priority with the Drive served last (`PowerBudget`, `power-and-heat.md`).

## Subsystems

Heat, the plasma, stranding, the look-ahead, the ring of Stations' slide and Navigation's Beam and Sweep each live in their own plain class in `sim/`, owned by `DiveSimulation` (`_heat`, `_plasma`, `_stranding`, `_look`, `_ring`, `_beam`, `_sweep`: `Heat`, `Plasma`, `Stranding`, `LookAhead`, `RingSlide`, `Beam`, `Sweep`).
How an echo is heard, whichever tool sent it, is `Echoes` (`sim/echoes.gd`): static functions with no state, as `ProjectedPath` is.
Since #164 the rest of what was in the main class is in eight more, each owned the same way:
`PowerBudget` (`_budget`: power between Stations and the shortfall rule), `DriveSteering` (`_drive`: the Course, the override, the lean, steering effort and the nudge rules), `StationCalls` (`_calls`: Station calls, the master acknowledge, the time rate and the fast step), `Tunnel` (`_tunnel`: the walls, the seal, the seal-coming call's share, the link's capacity and light share),
`SurveyLink` (`_link`: the survey aboard, the priority and switch, sending, what was paid and uploaded, `Repairs` and the paid event), `Survey` (`_survey`: the Column's record, features, observing, worth and identified targets), `Scan` (`_scan`: the point cloud, survey soundings and target reports, pulses and Sweep batches, Inferred Boundaries and target regions) and `DebugCommands` (`_debug`).
Since #176 `NoiseFloor` (`_noise`: the vessel's own noise, the sum of what runs; `power-and-heat.md`) is another.
Since #177 `PowerShed` (`_shed`: Quiet Ship's shed and restore, `powered_to()`, whether low power is planned; `power-and-heat.md`) is another; `DiveSimulation` stays the step's conductor and the one interface, and logic that stands on its own goes in a subsystem (no line limit).
`SurveyLink` is the one subsystem kept between dives, since what was paid is kept: `_KEPT_BETWEEN_DIVES` names `_link`, and `_start_fresh()` calls `_link.begin_dive()`.
The `debug_*` commands themselves stay methods on `DiveSimulation` (tests and the view find them by reflection, and they act on the other subsystems); `DebugCommands` holds their constants, rules and the scan view's index.
Casting a ray through the rock reads the layout, so it is `MediumLayout`'s (`echoes_along()`, `boundary_seed()`, the static `contrast_between()`); `Scan` is scan side (`scan.md`) and is only handed echoes.
A new call reason needs its urgency range in `StationCalls._RANGES`.
`DiveSimulation` is the simulation's one interface and the conductor of the step: it keeps the commands, queries and events and says what happens in what order each step.
A body of state and rules that stands on its own belongs in a subsystem class of its own, reached through it.
Judge the class by whether it makes sense and stays extensible, never by its length: there is no line limit (the developer, 29 November 2026); the reviewer judges it (`review.md`).
The turning rule and the projected path are a sixth, `ProjectedPath` (`sim/projected_path.gd`): it keeps no state, so it is static functions and the simulation owns no instance; the Head's place, direction, bearing and steering stay the simulation's, handed over as a `ProjectedPath.Turning`.
They are not seams: tests never build or read them, only `DiveSimulation`'s interface.
The one exception is the look-ahead, which is also tested on patches alone (`look_ahead_test.gd`), as `BoundaryFit` is on points alone: a scan that shows a Boundary where none is cannot be made through a layout.
The rules:

- `DiveSimulation` keeps every command, query and event; a subsystem's state reaches the outside only through a `DiveSimulation` query that delegates to it.
  A new query is added to both.
- A subsystem knows nothing of the layout, the path, the Stations or the survey, and holds no reference back to the simulation (a new dive swaps it for a fresh one).
  Whatever it needs (depth, the Wobble, the surroundings' temperature, whether the Reactor's autopilot is engaged) is passed in on each call.
  Its tuned constants are its own `const _NAME`.
  Where it needs an answer that depends on its own working (the projected path asks the speed at each steering it reaches), it is passed a `Callable` for that one call and does not keep it.
- Events a subsystem raises are appended to the `events` array the simulation passes it (`Plasma.tend()`), so `take_events()`'s catalogue still lists them all.
