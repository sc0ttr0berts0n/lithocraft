# Lithocraft

A hard-science-fiction simulation game about operating a ring-shaped vessel that travels through rock, atmosphere and space.

## Language

**Lithocraft**:
The player's vessel: a ring-shaped craft that advances through a Medium while a Column passes through its Bore.
_Avoid_: Ship, drill, borer, worm

**Bore**:
The glass-walled passage along the Lithocraft's central axis.
_Avoid_: Core, tube, cylinder, window

**Head**:
The forward section of the Lithocraft: the tokamak ring that cuts into the Medium.
_Avoid_: Drill, bit, nose, cutter

**Habitat**:
The walkable middle section of the Lithocraft where the crew works at stations.
_Avoid_: Bridge, cabin, deck

**Tail**:
The aft section of the Lithocraft, where melt and exhaust leave.
_Avoid_: Stern, nozzle, engine

**Bead**:
The Tail's glass lining of the tunnel wall: the Column melted as it leaves the Tail and wound onto the wall by the Tail's spinner as a glowing spiral, orange cooling to dark glass, so no Column remains behind the Tail.
_Avoid_: Lining tube, spiral weld

**Medium**:
Whatever the Lithocraft is currently travelling through, such as sand, rock, atmosphere or vacuum.
_Avoid_: Terrain, environment, material

**Column**:
The uncut Medium that slides through the Bore as the Lithocraft advances.
_Avoid_: Core, sample, plug

**Core sample**:
A length of the Column cut off at the Tail and kept in a chamber of the revolver round the Bore; always said in full, since a core alone is a planet's or the plasma's.
_Avoid_: Slab, plug
The Bore Station's CORE SAMPLE PLAN (not fitted yet) is said in full the same way.

**Feedstock**:
A store of a single element, sorted out of the Medium by the Head and used to make parts.
_Avoid_: Ore, resource, ink, cargo

**Boundary**:
The surface where one Medium gives way to another: generally flat but gently wavy, so where the Lithocraft's path crosses it decides the depth it is met at.
_Avoid_: Transition, interface, layer change

**Inferred Boundary**:
A Boundary as Navigation's scan suggests it: surfaces fitted to the point cloud alone, each patch as sure as the points that support it.
_Avoid_: Terrain mesh, real Boundary (for what the scan shows)

**Density palette**:
The one set of colours Navigation's views fill the rock between Inferred Boundaries with, by the density the scan estimates there, with its key as a strip at the top right of the SCOPE's plan.
_Avoid_: Heat map

**Shift**:
The change of Counter-wave the crew makes as the Lithocraft crosses a Boundary and the Wobble changes.
_Avoid_: Gear change, transition, retune

**Shift dial**:
The Reactor's two channels of tuning, like an airliner radio's: ACTIVE holds the plasma now, STANDBY holds a Counter-wave prepared for the Medium ahead, and the Shift swaps them.
_Avoid_: Dial (alone), selector, preset

**Shift lights**:
The Reactor's row of lights that take the Boundary countdown's place for its last seconds: they fill toward the middle as the Boundary nears, all green inside the confinement time either side of it, an amber flash for a Shift missed.
_Avoid_: Shift timer, rev lights

**Active**:
The Shift dial's channel whose tuning holds the plasma now.
_Avoid_: Current, live, primary

**Standby**:
The Shift dial's staged channel, pretuned for the Medium ahead and changing nothing until the Shift swaps it in.
_Avoid_: Next, preset, queued

**Spread** (of STANDBY's guess):
How far either way of its middle the scan's guess of the Wobble ahead may lie: it narrows as the scan grows sure, never below what the scan resolves, and the truth is always inside it; the Reactor draws it as a fuzzy trace.
_Avoid_: Error bar, tolerance

**Odds** (in the Band):
The chance that STANDBY's Residual stays inside the Band, counted over every Wobble the spread allows; the Reactor shows it as "PREDICTED n% IN".
_Avoid_: Probability

**Wobble**:
The wave the Medium puts on the Head's plasma, different in every Medium.
_Avoid_: Noise, vibration, signal, rock wave

**Counter-wave**:
The wave the crew tunes at the Reactor to cancel the Wobble.
_Avoid_: Tuning (for the wave itself), inverse, anti-wave, match

**Residual**:
What is left of the Wobble once the Counter-wave is summed with it; a flat line when the cancelling is perfect.
_Avoid_: Leftover, error, resultant, match

**Band**:
How much Residual the Head can bear without wearing; it narrows as the Head wears or runs hot.
_Avoid_: Window, tolerance, margin

**Flare**:
A sudden brightening at the plasma's edge, seen through the front window, more often the worse the plasma holds.
_Avoid_: Burst

**Confinement time**:
The plasma's energy confinement time: how long its stored heat rides out a Residual outside the Band before the Head wears or grinds, shorter as the Head wears; a Shift within it of the Head's crossing a Boundary, either side, is on time.
_Avoid_: Shift window, grace period

**Quiet Ship**:
The state in which the Lithocraft halts and idles its Head so Navigation can take a clean scan.
_Avoid_: Silent running, scan mode

**Planned low power**:
Low power the crew chose and the vessel can bear: Quiet Ship, its restore, or the Head held at idle or spinning back up, while the Reactor still gives what the Habitat needs; a Station starved under it reports in blue rather than warns.
_Avoid_: Power save, brownout

**Power priority**:
A system's place in the order the Reactor's output is shared, 1 kept longest to 5 shed first; a shortage, or Quiet Ship, sheds the lowest first, and the Drive takes only what the systems leave.
_Avoid_: Power tier, load class, rank

**Noise floor**:
The vessel's own noise as Navigation hears it, the sum of everything that runs: the moving Head loudest, then the Reactor and each system by what it draws; every pulse is heard against it.
_Avoid_: Background noise, self-noise level

**Pulse module grade**:
How good Navigation's pulse module is, 1 to 3; each grade lowers the margin over the Noise floor an echo needs to be heard clearly, and it is kept between dives.
_Avoid_: Sonar level, scanner tier, transducer rank

**Transducer heat**:
How hot Navigation's transducer is from its pulses, bleeding off by itself; past its mark every echo is heard less clearly, and at the top every pulse is refused until it cools.
_Avoid_: Sonar temperature, overheat meter

**Course**:
The heading and pitch Navigation plots for the Lithocraft to follow; the Drive steers toward it.
_Avoid_: Route, waypoint, path, heading (for the plotted target)

**Nudge**:
One small fixed step by which the Cockpit moves the pitch or heading the Drive steers for off the Course; the only way the Drive leaves the Course, and the Cockpit's alone since the Drive's pair (#195).
In a Glide, a far smaller step of the way the Glide runs, held until nudged back, to keep it on its Line.
_Avoid_: Override preset, trim, adjustment

**Lean**:
The compass heading the Drive tilts toward when a pitch Nudge takes it off straight up or down, where a compass heading means nothing; while vertical, heading Nudges turn it and nothing else.
_Avoid_: Bias, yaw (for the Lean)

**Pitch, yaw, roll**:
The Cockpit's turns of the Lithocraft: W / S pitch, A / D yaw (in the world's pitch and heading, the seat kept gravity-up), Q / E roll about its own Bore (a Roll Nudge); yaw is a turn in heading, not the Lean.
_Avoid_: Elevator, rudder, aileron

**Roll Nudge**:
One small fixed step of the Lithocraft's roll about its Bore, the Cockpit's Q / E; the first leaves Held upright, and the vessel then holds its roll in any attitude. Straight up or down outside a Glide it turns the Lean too, and the vessel rolls with it.
_Avoid_: Twist

**Held upright**:
The roll's default: the vessel's top kept to gravity's up (straight up or down, facing the Lean), rolling there at a limited rate; the Drive's B, or engaging its autopilot, puts it back after a Roll Nudge.
_Avoid_: Auto-level, self-righting

**Pending set**:
The Course dialled while the Drive's autopilot is engaged, held until EXEC makes it live; disengaging the autopilot drops it. A Glide plot never pends: it acts at once, autopilot on or off (#240).
_Avoid_: Draft

**EXEC**:
The control, at the Drive and on Navigation's SCOPE, and its Caution lamp lit while a pending set waits, that makes the pending set live, as a flight management computer's EXEC key does.
_Avoid_: Activate

**Deviation**:
How far what the Drive steers for is off the Course, in pitch and in heading; nothing while the Drive follows the Course.
_Avoid_: Error, offset, drift, override (for the amount)

**Projected path**:
Where the Lithocraft goes from here if nothing changes: through its turn toward what the Drive steers for, then straight on; Navigation draws it.
_Avoid_: Trend, trajectory, prediction, flight plan (a dive plan of legs is a later idea)

**Crawl**:
The Lithocraft's ordinary way through rock: grippers clamp the tunnel wall and the Head cuts a ring, leaving the Column to slide through the Bore.
_Avoid_: Worm drive (outside the design record), drilling, normal mode

**Glide**:
The Lithocraft's fast way through rock, in full the Vapor Glide: the Head melts the whole face and the melt jets through the Bore as thrust, with no Column, no Wobble and no scan while it lasts.
_Avoid_: Fast travel, boost, jet mode, warp (which is travel between planets)

**Line** (of a Glide):
The straight way a Glide was started along; pushed off it, the Lithocraft wears its Head and hull against the melt sheath's wall, more the further off.
_Avoid_: Centreline

**Drop out**:
To end a Glide before its plotted length: the jet dies and the Lithocraft halts, as at the end, with the Head at idle until a Shift spins it up; the jet's heat reaching its limit cuts it the same way.
_Avoid_: Abort, brake, exit the Glide

**Cooling grade**:
How good Thermal's pumps are at drawing a Glide's heat out of the Head, 1 to 3; the better it is, the further a Glide runs before the jet's heat reaches its limit, and it is kept between dives.
_Avoid_: Cooler level, heat sink tier

**Beam**:
Navigation's scan of the way ahead: a cone of sound pulses, reaching further the narrower it is set.
_Avoid_: Forward scanner, ping, sonar, radar

**Listening**:
Navigation's sense of the rock ahead from the echoes of the Head's own cutting: always on while the Head cuts, it hears the next Boundary from about 150 m, blurry at first and sharper as the vessel nears it, and firms STANDBY's guess a little; at idle, in Quiet Ship and in a Glide it hears nothing.
_Avoid_: Passive sonar, ambient sensors, auto-scan

**Spot shot**:
The Reactor's own pulse, aimed by itself where the projected path crosses the next Inferred Boundary, at the narrowest width that takes in where the crossing may lie; it heats the transducer as any pulse does and leaves Navigation's Beam as it was.
_Avoid_: Reactor ping, targeted pulse

**Sweep**:
Navigation's prospecting scan: a narrow beam wound in a spiral from the edge of the Beam's cone out to square across the vessel, spaced for equal area (a golden-angle spiral), so rock off the axis gets as many echoes as rock ahead and nothing behind is seen, its points arriving as it goes; a train of pulses, each heating the transducer.
_Avoid_: General scanner, all-round, ultrasound (for the tool), radar

**Target**:
A place the Orders send the Lithocraft to: an anomaly surface control's survey has seen and cannot identify.
_Avoid_: Waypoint, point of interest, objective, feature of interest (which is a thing seen in the Column)

**Emergency store**:
The one store of energy the Lithocraft falls back on once the Head's plasma is lost; the link, a relight and cooling all draw on it.
_Avoid_: Battery, backup, reserve

**Transmission**:
One survey record going up the link, paid for only once all of it is up; a pause (Quiet Ship's shed of Comms) holds it where it is, and a cut link (stopped, or the tunnel sealing) loses what was sent of it.
_Avoid_: Packet, burst
On Comms' panels a transmission is drawn as a ribbon of pieces; the order records go up in is the queue, always the crew's order: the head goes next, a new record joins at the foot, and a sort (most valuable, newest or oldest first) orders it once, never again by itself. There is no standing upload priority.

**Relight**:
Striking the Head's lost plasma again with a large pulse from the emergency store.
_Avoid_: Restart, reboot, reignite

**Stranding clock**:
The time until heat soaking in from the melt and rock round a stranded Lithocraft, its Head dark, fails the hull.
_Avoid_: Timer, countdown, air left

**Rescue**:
The way home from a stranding: rescuers run down the open tunnel behind and cut through its sealed length to bring the crew and everything aboard to the surface. Its time races the stranding clock.
_Avoid_: Recovery, evacuation, retrieval

**Arm**:
The chain-arm that rides a rail around and along the Bore, catches a crew member by their harness and carries them between Stations whatever "down" is.
Held facing the Column, the crew observe whatever lies within their reach: along the Bore from their feet to over their head as gravity hangs them, at least an arm's reach either side of their eyes; the Arm rides the rail's whole run, short of each end only by the body hanging that way.
_Avoid_: Crane, grabber, lift, tether

**Scenario**:
A dive chosen from the start menu, with its own starting state, Orders and Checklist: the First dive, or a drill such as the Shift drill.
_Avoid_: Level, mission, tutorial

**Orders**:
What surface control asks of a Scenario's dive, set out as goals, each achieved or not yet.
_Avoid_: Objectives, quests, briefing

**Checklist**:
A Scenario's ordered steps, grouped in phases, each ticked off when the simulation sees it done.
_Avoid_: Tutorial, hints, to-do list

**Surface control**:
The people at the surface who send the Orders and messages down the link.
_Avoid_: Mission control, HQ, dispatcher

**Autopilot**:
A Station's own safe but mediocre control of its system, engaged by a switch and disengaged by any crew command that changes that Station's setting. Every Station has one but Comms, whose link runs with nobody there.
_Avoid_: AI, auto mode, unattended

**Master acknowledge**:
The one key, anywhere, that silences every Station call now sounding; the call lights stay lit, and a call sounds again only if its reason changes or it grows more urgent.
_Avoid_: Mute, dismiss, snooze

**Caution lamp**:
A labelled lamp on a Station's screen, lit while one cause is pulling its system down.
_Avoid_: Flag, warning (for a caution), bulb, indicator

## Stations

**Station**:
A place on the ring round the Habitat's wall where a crew member controls one of the Lithocraft's systems; the ring slides to whichever end of the Habitat is the floor.
_Avoid_: Console, panel, terminal, seat

**Pair of panels**:
A Station's controls as two panels folding out from the Habitat ring while the crew is at it: readings and controls on the left, the selected detail on the right, each control clicked from the Arm or pressed by the key printed on it; every Station is one since wave 7, Navigation's since #246 one wide panel round its Scope.
A pair's left panel is mostly strips, each picked to show its close-up on the right; a guarded control's cover is raised, never lifted (the Arm's word).
_Avoid_: Dashboard, console

**Reactor**:
The Station that controls the Head's plasma and the power it supplies.

**Drive**:
The Station that controls how the Lithocraft pushes itself through the Medium, and steers it along the Course.
_Avoid_: Helm, engine

**Cockpit**:
The Drive's seat, the only one aboard: it always faces the Head, and in it the crew steers with full hands.
_Avoid_: Chair, helm

**Thermal**:
The Station that controls where the Lithocraft's heat is sent.
_Avoid_: Cooling

**Navigation**:
The Station that senses the Medium ahead and plots the Course.
_Avoid_: Sonar, radar, helm

**Scope**:
Navigation's one picture of its scan, the whole of its wide panel (#246): the plan, north up, beside the section along the Course (or the 3D view in the section's place), zoomed from 100 m to 10 km, in ARC (the vessel set back, most of it ahead) or ROSE (centred); zoomed out it is the dive's map, and the Course is dialled and sent with EXEC under it.
Its panel words: NEXT BOUNDARY, NEXT PULSE and GLIDE ENDS in its readouts row; the expected crossing, where the path is expected to meet the next Boundary, drawn with its doubt; OFF HEADING, how far the picked Target lies off the heading.
_Avoid_: Radar screen

**Assay**:
The Bore Station's reading of a spot on the Column through the glass: a laser's flash read as element lines, begun by locking on from the Arm and surer the longer it reads; it ends read in full, out through the Tail, or sold at the surface, and pays as sure as it got; the least of what the Bore Station can do.
_Avoid_: Spot scan, spot sample

**Bore Station**:
The Station that faces the Column wherever the crew rides the Arm along the Bore: it analyses the Column through the glass and takes core samples.
_Avoid_: Column Station, lab

**Comms**:
The Station that runs the link to the surface: the transmission of survey records in the queue's order, the link's mode and surface control's messages. It has no autopilot.
_Avoid_: Link Station, radio room

**Fabricator**:
The Station that makes parts from Feedstock.
_Avoid_: Printer, workshop, crafting
