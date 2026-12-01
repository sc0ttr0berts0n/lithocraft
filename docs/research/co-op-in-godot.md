# Co-op in Godot 4 with a simulation that has no scene nodes

Research for issue #257: how two crew on two machines could share one Lithocraft, given the seam in `docs/conventions/simulation-interface.md`.
Gathered 1 December 2026 against Godot 4 stable docs and the games' own pages; claims from community or host pages are marked as such.

## The answer in short

Relay commands, not state: every machine runs the same `DiveSimulation`, and the host orders the crew's commands by step and sends them to all.
The host also checksums the state, and on a mismatch sends a save to resync, as Factorio does.
That save is the same format the Career needs, so building it once serves resync, late joining and the Career's save.
For the throwaway prototype, skip the resync: two identical builds on the same OS, commands relayed through one node, and a checksum that only reports drift.

## What Godot 4 gives

- The high-level API runs over a `MultiplayerPeer`: ENet by default, with WebRTC and WebSocket peers as well; the web export lacks some higher-level features ([high-level multiplayer](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html)).
- RPCs must be on Node-derived classes, and the sending and receiving node must share a NodePath (same page).
- RPC modes: `authority` (the default) or `any_peer` ("useful for transferring user input"); `call_local` runs the call on the caller too, "useful when the server is also a player"; transfer is `reliable`, `unreliable` or `unreliable_ordered`, on numbered channels (same page).
- "RPCs will not serialize Objects or Callables" (same page); only Variants such as numbers, strings, StringNames, vectors, arrays and dictionaries go over.
- `MultiplayerSynchronizer` replicates node properties named in a `SceneReplicationConfig`, relative to `root_path`, from the authority to the other peers; "Synchronization is not supported for Object type properties, like Resource" ([MultiplayerSynchronizer](https://docs.godotengine.org/en/stable/classes/class_multiplayersynchronizer.html)).
- GDScript `float` is a 64-bit double, but `Vector3` is 32-bit unless the engine is built with `precision=double` ([float](https://docs.godotengine.org/en/stable/classes/class_float.html)).
- `RandomNumberGenerator` is PCG; one seed gives "the same sequence of random numbers every run", and its `state` can be saved and restored; nothing is promised across platforms ([random numbers](https://docs.godotengine.org/en/stable/tutorials/math/random_number_generation.html)).

So the simulation, a tree of `RefCounted` objects with private vars and query methods, cannot be put under a `MultiplayerSynchronizer` or sent by RPC as it is.
Either a node carries commands to a simulation on every machine (lockstep), or a node carries a flattened copy of its state (state sync).

## The two approaches compared

### Authoritative host, state sync

The host alone steps the simulation; clients send commands and draw what the host sends back.
What it asks of the simulation: nothing about determinism, but every query a view reads must reach the client.
Here that is 45 view files calling `sim.<query>()` directly, among them big state such as the scan's point cloud, the survey and the remembered path.
A client would need a stand-in class answering every one of those queries from snapshots, plus events forwarded as dictionaries (they already are plain dictionaries, so that part is easy).
The Checklist's conditions are Callables over the live simulation (`sim/scenario.gd`), so they could only run on the host anyway.
Cost: a large mirror to write and keep in step with every new query, and bandwidth for state the crew mostly only read.

### Deterministic lockstep

Every machine steps its own simulation; only commands travel, each stamped with the step it takes effect on.
This is Factorio's model: "all players' games need to simulate every single tick of the game identically", and a desync makes the client download the server's map and state ([Factorio wiki: Desynchronization](https://wiki.factorio.com/Desynchronization)).
It suits a simulation like this one: a large state, few and slow commands, and every view untouched, because each machine has a whole `DiveSimulation` to read.
What it asks of the simulation:
- **Fixed steps.** `advance(delta)` is called from `_physics_process`, so `delta` is the fixed physics tick, but the step count must be driven by the host's tick, never a machine's frame rate or hitches.
- **Floats.** Same build, same OS, same CPU family is the safe case; across compilers, platforms or transcendental functions, results differ ([Gaffer on Games, floating point determinism](https://gafferongames.com/post/floating_point_determinism/)), and `sim/` calls `sin`, `cos`, `exp`, `pow`, `atan2` or `log` about 62 times.
  Mixed Windows and Mac crews will drift eventually; the checksum and resync are what make that safe.
- **Random numbers.** Already seeded and owned by the simulation (`_relight_random` seed 29, `_GLIDE_PUSH_SEED`, `_IDLE_GUESS_SEED`, the layout's rng); their `state` must go into the save, and nothing in `sim/` may use the global `randf()`.
- **Events.** Each machine raises its own identical events, so each view consumes its own, as `habitat.gd` does now; nothing to send.
- **Inputs fed every frame from the view** must become commands too (below), or each machine's simulation hears a different crew.

## Time rate and pausing in real co-op games

- **Space Engineers:** one simulation speed on the server, shared by all; it drops below 1.0 under load and players see rubber-banding (community [Space Engineers wiki, Multiplayer](https://spaceengineerswiki.com/Multiplayer), not official).
- **Kerbal multiplayer mods** let each player warp alone into their own "subspace": a time offset from the server, `{subspace id, player time minus server time}`, with others caught up to it before they can interact ([Luna Multiplayer wiki: Timewarp](https://github.com/LunaMultiplayer/LunaMultiplayer/wiki/Timewarp); [DarkMultiPlayer README](https://github.com/godarklight/DarkMultiPlayer/blob/master/README.md) offers "subspace style (and master controlled warp)").
  Revert and quickload are limited under LMP ([LMP wiki](https://github.com/LunaMultiplayer/LunaMultiplayer/wiki)).
  Subspaces work only because KSP's vessels are separate; two crew in one Lithocraft share one clock, so subspaces do not apply.
- **Stationeers:** a dedicated server can pause itself while nobody is connected (`AutoPauseServer`; [host guide](https://www.gamehostbros.com/guides/games/stationeers/pause-when-empty), not official).
- **Factorio:** multiplayer pause is a separate system from the single-player one and does not use its hotkey ([Factorio forum](https://forums.factorio.com/viewtopic.php?p=659621)).
- **Barotrauma:** server and client are separate code (`BarotraumaServer`, `BarotraumaClient`, `BarotraumaShared`; [contributing guide](https://github.com/FakeFishGames/Barotrauma/blob/master/CONTRIBUTING.md)); hosts report that single-player saves cannot be loaded on a multiplayer server ([host guide](https://www.gamehostbros.com/guides/games/barotrauma/upload-save), not official).
  I found no first-party statement on its pause.

The pattern: one shared clock, an Esc menu that does not stop time in multiplayer, and pausing as a host's or a vote's act.
For the Lithocraft: each crew member asks a time rate, and the simulation runs the lowest asked, so nobody is fast-forwarded through their own Station's trouble.
A warning that returns the rate to 1 already does so for everyone, since there is one `StationCalls`.

## What a save must allow so a solo Career is not cornered

- **Solo is co-op with one crew.** One format, so a solo Career can be hosted for a friend later; Barotrauma's split of single-player and multiplayer saves is the corner to avoid.
- **The vessel and the crew are separate.** The save holds the Lithocraft, the world and the money once, and a list of crew (where each is, which Station, on the Arm or not), never a single crew member.
- **Everything the step reads.** Every subsystem's state, the step count, each generator's `state`, events not yet taken, the Checklist's progress; a save loaded must step on exactly as the original would, since it doubles as the resync snapshot and the late-join payload.
- **Plain data.** Dictionaries and arrays of Variants, written by `var_to_bytes()` or JSON; never `var_to_bytes_with_objects()`, which can carry code; Scenario Callables are stored by Scenario id, not as Callables.
- **A version number,** so later fields can be filled in for old saves.
- **Per-player settings stay out:** `PlayerSettings` (`user://settings.cfg`) stays on each machine.
- **Who owns the money** (shared or each crew's) is a design question; the save should hold the wallet on the vessel and leave room for per-crew records.

## Concrete changes in this codebase

1. **`set_attended(station, bool)`** is written every frame by one view (`habitat.gd`, `_physics_process`), so two views would overwrite each other; it becomes `set_attended(crew, station, bool)`, sent as a command, with `attended(station)` true if any crew is there.
2. **`set_crew_behind_head(metres)` and `set_observed_feature(id)`** hold one crew's place and one observed feature in `Survey`; both need a crew id.
3. **`ThermalStation.hold()`** (self-destruct's hold) and the Drive's `attended()` checks need to know which crew acts; only the Cockpit's occupant may nudge, since the Cockpit is the only seat.
4. **`set_time_rate(rate)`** in `StationCalls` keeps one rate; it becomes one ask per crew, run at the lowest.
5. **The settings menu pauses the dive** by returning early from `_physics_process` (`view/habitat.gd`); in co-op Esc must not stop the simulation, and pausing becomes a command the host grants.
6. **`habitat.gd` owns the simulation** (`_sim = scenario.start()`) and calls `advance(delta)` itself; a relay node must own the step instead, stepping only when the host's tick and its commands have arrived.
7. **Every Station view calls commands on `sim` directly** (`sim.set_course()`, `sim.shift()`, `sim.pulse()` and about 40 more across `view/`); each call goes through the relay, which sends method name and Variant arguments to the host.
8. **The Arm** (`view/arm.gd`, `view/arm_riding.gd`) carries one crew member on one rail; a second crew needs a second Arm or a rule for sharing one, which is a design question for the design record.
   The Arm lives only in the view, so the other crew member's body and Arm must reach the other machine, as cosmetic state sent unreliably.
9. **`read_orders()`** raises `orders_read` from whoever opens the Checklist first; harmless as a shared event, but the Checklist's steps assume one crew doing them.
10. **Debug commands** (`debug_*`, found by reflection) become host-only.
11. **`_KEPT_BETWEEN_DIVES`** keeps `_attended` as "where the crew is"; with a crew list that moves to per-crew state.
12. **A checksum query** hashing a few values (`distance()`, `depth()`, the dive's time) reports drift.

## Recommendation for the throwaway two-view prototype

- Two copies of the same export, on the same OS, over ENet on a LAN; the host is a player (`call_local`).
- One `NetRelay` node at the same path in both scenes, owning the `DiveSimulation` in place of `habitat.gd`.
- Views call `relay.send(&"set_course", [heading, pitch])` instead of `sim.set_course()`; the relay RPCs it to the host (`any_peer`, `reliable`), the host stamps it with step n + 2 and broadcasts it; every machine calls it by `callv()` at that step.
- The host broadcasts its tick each physics frame; a client steps only up to the last tick it has, so it waits rather than runs ahead.
- Attendance, the crew's place along the Bore and the time-rate ask go through the same relay, with a crew id.
- Each machine draws the other crew member as a capsule from unreliable position updates.
- Every second the host sends its checksum; a mismatch is shown on screen, not repaired.
- The questions it answers: does a shared time rate feel fair, how two crew split the Stations and the one Arm, and does drift appear within a dive.
- Not built: resync, late join, saves, mixed OSes.
