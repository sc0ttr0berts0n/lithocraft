# Wave 7, as built

Wave 7 (30 November 2026) built the Stations' panels of spec #187 side by side: #196 (Thermal), #198 (Comms), #199 (the Bore Station), #194 (the Reactor's additions) and #195 (the Drive).
Every Station but Navigation is now a pair: strips on the left, the selected strip's close-up on the right.
Vocabulary follows `GLOSSARY.md`; the conventions are in `docs/conventions/screen-*.md`.

## Thermal (#196)

- **Strips**: HULL, SPLIT, GLIDE HEAT (while the Head holds any Glide heat, climbing or cooling), STRANDING and EMERGENCY STORE, with self-destruct's guarded switch under them.
- **SPLIT's close-up** draws the heat as it flows: the Head at the top, the Column's branch as wide as the real division (not the setting; "SET n%" shows when they differ), the hull's share either side, survey value dripping off the Column's branch as `column_record_lost()`; with the hull's settling temperature.
- **Kept from the old gauge**: kelvin (the simulation's unit, not the prototype's °C), and HULL's close-up as the scale with its trend arrow, not the prototype's history chart.
- **The guard**: the cover is clicked (or K raises it), then the switch held; the cover-up is view state. "Raise the cover", since "lift" is the Arm's.
- Real basis: a guarded switch is an aircraft's flip-up cover over a fire handle or a fuel cutoff.

## Comms (#198)

- **Strips**: TRANSMISSION, QUEUE, LINK, MESSAGES, and RESCUE and STORE while stranded. "Packet" is avoided: a ribbon of pieces.
- **The queue is the crew's to order**: Y / H or a drag move the selected record; moving one makes the queue the crew's order (new records join at the foot) and disengages Comms' autopilot; U still cycles the three priorities.
- **LINK** shows metres to the seal (O(1) through `Tunnel.seal_in()`), in metres and m/s, not the prototype's MB.
- Comms' lamps are unchanged (the prototype's SOUND and LINK OFF were not added); its status lines are gone.

## The Bore Station (#199)

- **Strips**: COLUMN, ASSAY, CHAMBERS (greyed, NOT FITTED). COLUMN's close-up is an overview over a 5 m zoom following the Assay's spot, with MARK A [Q] / MARK B [R] and CORE SAMPLE PLAN NOT FITTED.
- **Marks are view state** until coring: a distance along the path each, dropped past the Tail, B within a third of the vessel's length; allowed though the plan is not fitted.
- **Riding the Arm**, the pair folds out beside the crew, about 75° to their right (design 26, "fold out of the Arm's carriage on the right"), its desk and bob with it; the ring place keeps the empty yoke.
- **Lamps (integrator, from the prototype)**: ARM LOCKED while locked on; NEAR THE TAIL while the locked feature is in the last sixth of the Bore (the prototype's last 5 m of 30); CORING and REFILLING wait for coring.

## The Reactor's additions (#194)

- **PULSE in STANDBY's lane**, beside the transducer's heat bar (the developer's later checkbox), firing the spot shot; the right panel's SPOT SHOT button is gone.
- **Arrows tune**: Left / Right frequency, Down / Up amplitude (were N / M, J / K); a held control repeats like its held key (0.5 s, then every 0.08 s).
- **Two tabs on the left panel**, SHIFT DIAL and POWER (U or a click): POWER holds the power lines and each Station's request and draw; the right panel ignores the tab.
- **On the store**, the right panel is the store close up: what is left, how long it lasts, the relight mark, each Station's draw (self-destruct's dump counted in Thermal's).
- Not built: the prototype's SPOT SHOT diagram (filed as a ticket); the POWER tab's right panel is still the selected lane until priorities.

## The Drive (#195)

- **The glance**: speed with a throttle mark, Elite's nav compass (the Course's dot filled ahead, hollow behind, turning with the roll), depth, steering effort, the Glide; AUTOPILOT, EXEC, BACK TO THE COURSE, INTO THE COCKPIT and a caption on the pending set. The flight display is the Cockpit's alone.
- **Nudges are the Cockpit's only** (design 26): the Drive lost Z / X, J / L and N / M; B stays as UPRIGHT on the Course close-up.
- **The pending set**: with the Drive's autopilot on, a new Course or Glide plot pends until EXEC (X) makes it live, Course first; any disengage drops it. The EXEC lamp lights while one waits; the Drive keeps SLIPPING and LOW POWER, not the prototype's OFF COURSE and GLIDE.
- **Power and steering effort no longer disengage the Drive's autopilot**, nor does BACK TO THE COURSE.
- Real basis: a flight management computer's modified route shows dashed until the pilot presses EXEC.

## The integrator's seams

- One store-draw query, `store_draw(station)`, answers Thermal's and the Reactor's panels (#196's `emergency_store_draws()` folded in; `DRAW_SELF_DESTRUCT` names the dump).
- One slim bar, `StationTheme.draw_bar()`, for every pair (was the Reactor's and Thermal's each).
- Strip picks named alike: `thermal_strip`, `comms_strip`, `bore_strip`, `drive_strip`.
- Keys: no place binds one twice; Y / H mean steering effort at the Drive and the queue at Comms.

## For the developer

- **The First dive asks for EXEC** after plotting the climb and the Glide, since its Drive autopilot is on from the start (kept; on the final list).
- **Comms' autopilot still has no rule** (on the final list).
- The Bore pair beside the crew on the right while riding (kept, design 26).
- Marks A and B are view state until coring exists.
- Close-ups other than each Station's default cannot yet be pictured: the screenshot tool cannot click a strip (#222).
