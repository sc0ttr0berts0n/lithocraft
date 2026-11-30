# Wave 3 of spec #168, as built

Wave 3 (29 November 2026) built #178 (the transmission), #177 (Quiet Ship's two-second shed), #179 (observing from the Arm), #172 (a Glide's reach is its heat) and #170 (the Shift's on-time span) side by side.
Vocabulary follows `GLOSSARY.md`.

## The developer's answers to wave 2

Given in chat on 29 November 2026, to `28-wave-2-as-built.md`'s "For the developer":

- **Navigation's status line countdown**: the developer did not follow the question, so the orchestrator decided yes, one wording everywhere; to be built in wave 4 with #201.
- **The Drive's power priority**: 2, built this wave in #177.
- **Roll**: the vessel should roll in any attitude, held upright to gravity by default; a new ticket, #204 ("The Lithocraft rolls, held upright to gravity by default").
- **W pitches down**: yes, as built.
- **The Cockpit's seat**: right in front of the front window, with a good view of it; to be done with #181 in wave 4.
- **Pitch, yaw and roll** are the developer's terms for the Cockpit's turns (said in chat): `GLOSSARY.md` has "Pitch, yaw, roll", yaw a turn in heading; "yaw" is avoided only as a name for the Lean, so `convention_test.gd` lists it as qualified, not checked, and the per-file allowances for `cockpit.gd`, `habitat.gd` and `key_map.gd` are gone.

## The transmission (#178)

- **Each survey record goes up the link as one transmission, paid only once all of it is up.** A cut link loses what was sent of the record in flight; the record stays aboard and goes again from its start.
- **A cut is stopping the link (B) or the tunnel sealing**, which ends the light up it; anything that ends that light calls `_link.lose_transmission()`.
- **A priority change or a new record sets the one in flight aside with its progress kept** (a hold, not a cut).
- **The pause** holds the transmission where it is, losing nothing. While stranded the link runs on the emergency store and is never paused.
- The Bore Station's tunnel panel gains a transmission line ("Sending X of Y m  R m/s  T to go", "Held ... loses nothing" in cyan, "No transmission: ..."); the link line says "PAUSED, Quiet Ship"; the sealing warning adds "Last chance for a fast transmission".
- Real basis: a packetised link pays out only a message received whole; a lost carrier loses the partial message, and a sender that holds its buffer loses nothing by pausing.

## Quiet Ship's shed (#177)

- **A new subsystem, `PowerShed`**, steps the lowest priority kept on from 5 down to 1 over about two seconds while Quiet Ship is set (the Fabricator, the lights, the Bore Station's shutters, Comms), and back in reverse when it ends; each step raises `&"power_stepped"` and plays a step sound. A priority nobody holds is skipped silently.
- **The Drive has power priority 2** (the developer's answer to wave 2), served last within it. Switched off at priority 1 it asks nothing, so Quiet Ship halts the vessel about two seconds in.
- **Planned low power**: Quiet Ship, its restore, the idle after a Glide and the Head spinning back up, while the Reactor still gives what the Habitat needs (`habitat_power_need()`: the switched-on systems' asks with Thermal's base draw alone).
  Thermal or Navigation starved under it only report; below the need they warn. The plan ends when the Head is back to full and every priority restored, with no tuned time limit.
- **Blue is the sixth colour** (`StationTheme.PLANNED`): LOW POWER lamps (the Drive, Thermal, Navigation, and new on the Bore Station) light blue when planned, amber otherwise; the Habitat's lamps and ambient fade to a dim blue as its lights are shed.
- `shuttered()` is the Bore Station switched off, about 1.3 s into the shed.
- Real basis: load shedding on a ship or aircraft bus drops loads in a fixed order, least essential first, in steps so each change settles.

## The seam between #177 and #178 (integrator)

- **The transmission is paused exactly while Quiet Ship's shed has switched Comms off** (`transmission_paused()` reads `power_switched_on(PowerBudget.COMMS)`), so the pause follows the shed's order and Comms' power priority, one source of truth; the stranded exception stays.
- Tested as relationships in `transmission_test.gd`: paused never while Comms is on and always while it is off, and Comms given a later-shed priority is held sooner.

## Observing from the Arm (#179)

- **No key observes**: with the mouse captured, a click on a feature in the Column from the Arm locks on, and the Arm rides along with it as it slides through the Bore. Clicking it again lets go; another feature switches; the bare Column does nothing; Space, W / S, and A / D back to a Station also let go.
- **The simulation observes only while the crew is alongside** (within 1.0 m); headless, with no place told, it keeps observing whatever is locked.
- **Facing the Column, held A / D ride the Arm round it, W / S along it**, W toward the end gravity makes up, keeping its sense while gravity lies across; the eyes keep 1.4 m from the rail's ends, so about 4.6 to 10.8 m behind the Head is rideable (overtaken by #231: the whole rail's run, design 40).
- **Riding counts as being at the Bore Station**, which gains H, the Drive halt: the throttle to nothing and the Drive's autopilot off, ignored in a Glide, so a crew member alone can stop to look.
- **Keys (integrator)**: A / D and W / S at the Arm do not meet the Cockpit's: seated, the Arm never rides and the Cockpit's W / S / A / D steer; a W pressed in the Cockpit no longer lets go of a feature locked on. The Bore Station's H meets no other Bore Station key (the Drive's H is another place).
- Real basis: a geologist logs core by eye at arm's length and walks the core box with it; nothing is logged from across the room.

## A Glide's reach is its heat (#172)

- **The reach is how far the Head runs before the jet's heat reaches its limit**: a Head heat store in `Heat`, heat per second the jet's power times its soak share less the cooling; about 5 km in sandstone, 2.5 in granite, 12.5 in sand, further at a better cooling grade. Still 20 m below the surface on a climb.
- **The cooling grade** (1 to 3, kept between dives; `fit_cooling()`), a model with no key yet: grades of 0.32, 0.48 and 0.64 heat per second give about 5, 6 and 7.5 km in sandstone; the Head cools in about five minutes.
- **At the limit the jet is cut**, like a drop out, wearing nothing; end reason `&"heat_limit"`.
- **The old scan reach is `glide_scan_shows()`**: M plots as far as the scan shows held to the heat reach, or all the heat allows with no scan on the line; M again clears. A Glide stopping past what the scan showed hands STANDBY a guess no surer than 0.25.
- The plot's cap is worked out at full output in the rock round the Head, so it errs short. Refusals `head_too_hot` and `near_the_surface` replace `no_range`.
- Navigation's line shows the heat reach and the scan's extent, PAST SCAN beyond it, and draws the reach as a cap line; Thermal's gauge gains a Head heat bar (CLIMBING, COOLING, GLIDE REACH).
- Real basis: a melt probe's run is bounded by how fast its heat can be carried off, not by its fuel; ablation-cooled nozzles are rated in seconds of burn.

## The Shift's on-time span (#170)

- **The window is the physical rule, not a timer**: the plasma has a confinement time (`confinement_time()`, about a quarter second of dive time, shorter as the Head wears, half left at worn through). While ACTIVE's Residual has been out of the Band for less than that, nothing wears, grinds, shudders or unsteadies.
- **A Shift within it of the crossing, either side, is on time**: one just before the crossing (the crossing step included) is judged in the Medium entered and ticks that Medium's Shift step; a possibly-early Shift is judged when the Head crosses or the time runs out. `&"shift_result"` carries `on_time`. A pending Shift is dropped silently if a Glide starts or the plasma is lost.
- **The Reactor's countdown track is logarithmic toward NOW** (10 s at the middle), with a green span the confinement time either side of the Boundary marker.
- **Decided by the orchestrator**: OUT OF BAND stays immediate. It warns before harm; the confinement time is when the crew can still act.
- Real basis: a tokamak plasma's energy confinement time is how long its stored heat outlasts a loss of balance; within it nothing is lost.

## For the developer

Gameplay calls the orchestrator kept, listed, not blocking:

- Stopping the link (B) is a cut that loses the transmission in flight (#178).
- The Drive at priority 2 means heavy use dims the lights and sheds the Bore Station before throttling the Drive (#177); at full power in the First dive the Bore Station's LOW POWER is lit amber (seen in the integrator's picture of the tunnel about to seal).
- The Arm's observing window is about 4.6 to 10.8 m behind the Head (#179; overtaken by #231, design 40).
- The cooling grades (0.32 / 0.48 / 0.64 heat per second) and a Head that cools in about five minutes (#172); the hull's grade is not built into the reach.
- `fit_cooling` has no key or screen, a model only (#172), as `set_power_priority` and `fit_pulse_module` before it.

## Notes for later tickets

- #174: pulsing at idle does not sharpen the unsure guess a Glide past its scan leaves (#172, given to #174 by the orchestrator).
- #201: Navigation's status line countdown in the Beam strip's wording.
- #181 places the Cockpit's seat in front of the front window.
- #204: the Lithocraft rolls, held upright to gravity by default.
