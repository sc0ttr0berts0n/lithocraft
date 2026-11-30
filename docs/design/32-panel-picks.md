# The Stations' panels: the developer's picks (round 6)

Continues [26-station-panels.md](26-station-panels.md).

Picked on 29 November 2026 from `prototype/station-panels` (#189); open points grilled below as they settle.

- **Comms: the Packet ribbon** (variant B), with no notes.
- **The Drive: the Elite console** (variant B): a big nav compass in the middle, throttle and depth as vertical bars beside it, steering effort and the Glide's range as bars below.
- **The Bore Station: Ride along** (variant B): an overview of the whole Column above a zoomed stretch of it that follows the spot.
- **The Reactor: PULSE in STANDBY** (variant B): no PULSE strip; the transducer heat and the spot shot sit in STANDBY's lane, so pulsing and watching the guess firm happen in one place. "Overall much improved."
- **The Bore Station has no reticle on its panels**: the spot is aimed from the Arm (click a feature, ride along, #179/#193), so the panel shows where the Arm is locked on, and marks A and B are placed by clicking the zoomed Column in a MARK A / MARK B click mode; no J/L/Z/X.
- **CORE PLAN is not a strip; the Bore Station has three: COLUMN, ASSAY, CHAMBERS.** The plan's line (A, B, the length, the chamber) and START CORING sit under the COLUMN close-up; a chamber is allocated by clicking it on CHAMBERS.
- **The Reactor tunes on one line, on the arrow keys** (the developer): `FREQ ← →  AMP ↓ ↑` as one control line under the channel button; the arrow keys replace N/M and J/K for frequency and amplitude.
- **Thermal's heat flow: the Column goes through the middle** (the developer): a riff on variant B, Heat flow, with the Head at the top and the Column's branch straight down the centre, its width the share of heat going into it; the hull's share branches either side. The survey value lost drips off the Column's branch.
- **Navigation's zoom has four fixed steps, 100 m, 500 m, 2 km and 10 km across**, cycled by one key and shared by plan and section, so they always match. The developer's look ahead: later in the game the vessel may jump between worlds, 2,000 to 10,000 km, so the steps must be able to grow.
- **The section exaggerates its vertical at the wide steps, always labelled** ("V.E. ×5"): true at 100 m, rising with the step. Real basis: geological cross-sections use vertical exaggeration so thin layers stay visible over long distances.
- **The section's slice runs along the Course's heading and turns as it turns**, with what lies within the Beam's width either side projected faintly onto it, so nearby Boundaries are not lost to the slice.
- **The developer's question behind Navigation: seeing a direction in three dimensions** ("no great way to visualise a target down and 45° away, rather than directly down").
  The answer is the directional driller's: direction is two numbers (pitch and heading), planned on a pair of views, a plan for where the path goes across and a section sliced along its heading for how deep, read together; and a look down the path to stay on it.
  Real basis: oil wells are steered to targets kilometres off and at steep angles with a plan view, a vertical section along the target's direction, and a traveling cylinder plot looking down the planned path.
- **No depth ticks on the plan**: depth is read from the section and the other depth labels round it.
- **The section prints the path's true pitch on the path**, beside the V.E. mark, so exaggeration only stretches the drawing; if in play it stops being fun, the drawing wins (rule of cool).
- **Pitch stays a signed number** (+10, −45), as today; "45 down" was the developer speaking loosely.
- **PROSPECT's zoomed Target is a look down the projected path**: the selected Target drawn where it sits off the path, with rings for distance off; a Target dead ahead sits in the bullseye.
- **PLOT has three strips: SCOPE, BEAM and GLIDE PLOT.** The moving map is the plan zoomed out, with the dive's track and the surface; MAP is dropped.
- **Navigation keeps the world-up 3D view for looking, not plotting**: dragging orbits its eye round the vessel and it springs back to its default (above the vessel's right side, a little behind, far off) when let go.

### Tried in the revised prototype (29 November 2026)

- **The Reactor's countdown is the timeline until about 10 s before the Boundary, then shift lights** (the developer): the race-car lights fill toward the crossing, light within the window and flash a miss after; before then the timeline track stays.
- **Thermal's heat flow with the Column down the middle: "looks great."**
- **Navigation: "way, way more easy to understand"**; the zoom steps, the labelled vertical exaggeration and the 3D view ("really helps me") stay as built.
- **The Course is set on dials, not typed** (the developer: "not too keen on typing"): HEADING in degrees (0 to 359) and PITCH in signed degrees, each a dial turned by Nudge-sized steps, coarse and fine, as a flight simulator's heading and altitude knobs set the autopilot's bug; click-to-plot stays beside them.
  Real basis: an airliner's mode control panel, where turning the HDG knob moves a heading bug and the aircraft turns to it.
  The developer likes how the goal line and the heading line start apart and then close up as the Drive steers onto the Course; keep both drawn.
- **COURSE TO TARGET** sets heading and pitch straight at the selected Target from where the vessel is now, one press; the dials then show what it set, for fine-tuning.
- **Coring blows the Column down the Bore** (the developer's idea, overtaking round 4's "coring takes the Drive"): the Head cross-cuts the Column free at its face, gas fed in at the Head end drives the whole Column toward the Tail like a pipeline pig, the blade at the Tail cuts at A and B as they pass, and the core sample drops into its chamber, in about 3 s, with the vessel standing still.
  Real basis: the Column is a close-fitting slug in the Bore, joined to the rock only at the Head face; pipeline pigs and pneumatic-tube capsules are driven at metres per second by gas behind them.
  The developer wanted the speed honestly "lied" in the world rather than a time skip: about 3 s, since waiting with nothing to decide is dead air.
- **What is pushed out past the Tail has no effect on the link**: the Column is far narrower than the tunnel the whole vessel bores, so light passes round it (the developer); it ends in the Tail's spiral bead on the tunnel wall, as all Column does.
- **After coring, the Bore is empty at the Head end and refills as the vessel crawls**: there is nothing there to Assay or core until new Column fills in.
- **After the core sample is cut, the gas blows the rest of the Column out past the Tail**, with a solid thunk as the last of it clears (the developer: "sounds fun"); the Bore is then empty and refills from the Head face as the vessel crawls, full after about a vessel length.
- **The developer's idea: the autopilot takes changes as a pending set, committed by one command**, as an A320's: spin the heading and pitch dials and nothing happens until the change is committed. Hand-flying stays direct. Grilled below.
- **The developer's look ahead: gases in the Column will one day matter**, when the vessel leaves for space.
- **What fills the Bore after coring follows the rock just cut, reported only** (no effect yet): groundwork for the gases the developer foresees.
- **Pending under the autopilot: the Course dials and the Glide plot**; throttle and steering effort are levers and act at once.
- **EXEC commits a pending change, with its lamp lit while one waits**; a pending Course is drawn dashed beside the live one on the plan, the section and the 3D view, and becomes live on EXEC.
  Real basis: a Boeing flight management computer shows a modified route dashed and marked MOD, and lights EXEC until it is pressed.
- **Hand-flying stays direct**: in the Cockpit with the autopilot off, W/A/S/D and the dials steer at once; pending applies only while the autopilot holds the Drive.
- **The gap after coring is named by its main gas only, from the rock just cut**: carbonates mostly CO₂; clays, shales and sandstones mostly steam; granite and basalt little gas, mostly steam ("BORE · 7 m of mostly steam · refilling"); no amounts, no doubt, no effect "for now".
- **Coring, tried: "love the coring"**; the slide pauses about 2 s at each mark while the blade cuts, so each cut is felt.
