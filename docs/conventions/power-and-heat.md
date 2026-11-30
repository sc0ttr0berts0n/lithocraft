# Power and heat

**A new power-drawing system.**
Since #176 every system has a **power priority**, 1 (kept longest) to 5 (shed first), and `PowerBudget.share()` serves the systems in priority order (within one, in `SYSTEMS` order), each given all it asks while power lasts; the Drive (`PowerBudget.DRIVE`, not in `SYSTEMS`) has a priority too, default 2 (#177), and is served last within it, from what the systems of its priority and above leave.
Add the system to `PowerBudget.SYSTEMS`, `_DEFAULT_PRIORITIES` (the design's default), its draw (`_STEADY_DRAWS`, or a request worked out in `share()` as Navigation's and Thermal's are) and its loudness to `NoiseFloor._LOUDNESS`; `power_drawn()`, heat (`Heat.step()` makes heat from it) and the noise floor follow.
Shedding goes through `share(..., powered_to)`: a system of a priority past `powered_to` is switched off, asking and drawing nothing; one shed by a real shortage keeps its ask, so `power_supplied_to(system)` is 0.
`_share_power()` passes `_shed.powered_to()`: `PowerShed` (`sim/power_shed.gd`, #177) steps it from 5 down to 1 over about two seconds while Quiet Ship is set and back in reverse, raising `&"power_stepped"` at each step; a priority nobody holds (`PowerBudget.occupied_priorities()`) is skipped silently.
`PowerBudget.habitat_need()` is the switched-on systems' asks with only Thermal's base draw; `planned_low_power()` is `PowerShed.planned()` while the Reactor gives at least that, and a Station starved under it reports (`call_warns` false) in blue, not amber.
The link's pause is Comms switched off by the shed (`transmission_paused()` reads `power_switched_on(PowerBudget.COMMS)`), so it follows the shed's order and Comms' priority; stranded, the link is never paused (wave 3).
Starvation is `power_supplied_to(system) < 1` (or `<station>_supplied() < 1`); decide what a starved system does.
Priorities reset each dive (`set_power_priority(system, p)`; the Reactor stays 1).

**The noise floor** (`sim/noise_floor.gd`, `NoiseFloor`): the vessel's own noise, the Head's hum, grip waves and jet (`_HEAD_HUM`, `_DRIVE_NOISE`, moved here from `DiveSimulation`), the Reactor's idle hum and each system's draw times its loudness.
`noise_floor()` is that sum and is what every pulse is heard against; `noise()` keeps its old meaning, the moving Head's part alone (0 at idle).
`Scan` is handed the heard noise, `Echoes.heard_noise(noise_floor, grade)`, and a pulse's clarity is `Echoes.clarity(strength, heard)` (`echo_clarity(strength)`); each pulse module grade (1 to 3, `fit_pulse_module(grade)`, kept between dives in `_KEPT_BETWEEN_DIVES`) lowers the margin a pulse needs, and grade 1 hears exactly as before #176.
#192's transducer heat raises that margin in `Echoes.heard_noise()`.
Its screen shows `StationView.power_line(sim, request, draw)` (the Drive's flight display draws the same from `PowerLine.percent()` and `PowerLine.starved()`): `PowerLine` reads set point against actual as shares of `reactor_full_output()` (the Reactor screen uses the same scale), with "starved" only when the actual as shown is below the set point.

**Reactor output.**
`reactor_output()` scales with `Plasma.stability()`; anything that unsteadies the plasma lowers that (in `Plasma.tend()`), and it flows through the budget with no other change.

**Heat** (`sim/heat.gd`, `Heat`): heat made, the split into the Column and outward, hull temperature, hull wear (creep), the heat warning, how much of the Column's record survives the heat.
`Heat.step()` runs once a step from `_step()` after the power is shared, with the depth.
Creep is the one wear rule: none at or below the rated temperature (`hull_damage_temperature()`), above it the overheat times a stress that grows with depth; `hull_integrity()` is `1 - vessel_wear()`, `hull_creep_rate()` the wear per second, `hull_taking_damage()` whether it is wearing now (false once the dive has stopped:
dead or surfaced, since the last creep rate would otherwise freeze; true while stranded, when heat soaking in creeps it), and `hull_stress()` the depth stress (1 at the surface) that multiplies creep.
The hull settles toward the surrounding rock's temperature plus what it sheds, so hot rock heats it at any power.
`hull_warming_rate()` is which way the hull's temperature is going, in kelvin per second over the last step (0 once the dive has stopped); `DiveSimulation` works it out from `vessel_temperature()` either side of `Heat.step()` or `Heat.soak()`, so `Heat` has no query for it.
`Heat.failed()` (wear at 1) is read by `Stranding.check()`.
With the Head dark, `Heat.soak()` replaces `step()`: the hull settles toward `soak_temperature()` (the surroundings plus the heat of the melt round the vessel), less what the pumps carry into the Column at the cooling share, and creeps by the same rule.
`time_to_fail()` is the stranding clock worked out from that same model: the wear by any time is exact (`_soaked_wear()`: the hull's exponential settling with the creep rule summed over it, cooled while the store lasts, then not), and the time that wear reaches failure is found by bisection up to `_LONGEST_CLOCK_S` (a search limit, not tuned;
longer reads as INF), so the clock and the death it predicts agree; change the soak or creep rule and the clock follows.
New heat and hull behaviour goes here.
The Thermal Station's setting (`_heat_split`) and its autopilot's rule stay on `DiveSimulation`, which hands the split in; while stranded the split is how hard the pumps run on the store (set to 0 at the stranding, since the pumps stop with the Head; Thermal's autopilot does not raise it).

**The Drive's steering share** (#191): `PowerBudget._serve_drive()` serves the Drive's throttle at priority 2, but its steering's extra only from power the switched-on systems after it leave spare, so turning at full throttle no longer lights LOW POWER.
`drive_supply()` is the most the Drive could draw at its throttle however hard it steered.
