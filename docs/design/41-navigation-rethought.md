# Navigation rethought (30 November 2026)

A grill with the developer on their play test of 30 November 2026 (design 39), from their notes on Navigation and on reading the panels.
Vocabulary follows `GLOSSARY.md`.

What the developer met: panels seen at a shallow angle from the Arm ("like when you put your head against the TV"), and Navigation "just awful to use": narrow slits of interface off in a corner, little of a very visual Station spent on its picture.
The fact behind the slits: the prototype drew each panel wide, but in the Habitat the left panel is 624 by 480 pixels and the right close-up 496 by 480, nearly square, so the scope's close-up shrank to a slit.

## Round 1

- **A click frames a panel** (right click, round 2): a click on a panel turns and moves the eye until that panel fills the screen square-on, a contain fit with about a 5% margin, centred, one panel of a pair at a time.
  While framed the mouse moves the centre dot across the panel rather than turning the head, so the panel is worked as a flat screen.
  Built first, as a ticket of its own, before Navigation's prototype.
- **Navigation leaves the strip pattern**: as the Drive has the Cockpit, Navigation's main interface is one big scope taking as much of the Station as it can, its controls docked round its edges, as an airliner's navigation display or a ship's chart table is the console.
  The prototype finds its shape.
- **The Beam is set and fired on the scope**: its cone drawn on the plan and the section, widened and swung there, PULSE beside them, so a pulse is fired where its echoes land; the separate aim disc and the cone in section go.
- **The developer's idea: a basic sensing of the rock ahead that runs by itself, leaving the pulse more for prospecting.**
  The pulse was designed to pair with the Reactor's guess, but there may be a better way to guess the rock ahead; the developer is thinking on it and is open to ideas, not for building now.
- **The vessel sits back from the centre, opposite its nose**, so most of the plan and the section lies ahead; one key toggles back to today's centred view, as an Airbus navigation display has ARC and ROSE. "Yes for now."
- **The zoom gains 250 m**: 100 m, 250 m, 500 m, 2 km and 10 km across; C zooms out a step, Shift+C in.
- **Navigation shows the speed and the time to the next Boundary and to the Glide's end; the throttle stays the Drive's.**
  The developer "spent a lot of time anxious, wondering if I was going to hit the Boundary" while analysing.
- **The next pulse by itself is a tick on the projected path**, with the metres and seconds to it beside the speed.
- **The developer: too much "LLM yapping" on the panels.** An airliner's displays are terse, not long descriptive text; there is a place to cull it (round 2: brevity, not abbreviations).
- **A Glide plot is never pending** (the developer): a Glide does not happen when EXEC is pressed, so it needs no EXEC; it is plotted at Navigation and committed to at the Drive. Only the Course pends under the Drive's autopilot.
  The developer could not start a Glide they had plotted, likely the pending plot never sent with EXEC.
- **A simplification pass**: the new Navigation is prototyped from a blank page round the one big scope; every feature it has today must earn its place there, and whatever is cut is recorded with why.

## Round 2

- **Right click frames, so the left click keeps its fast access** (the developer, overtaking round 1's left click): a left click presses the control under the centre dot as it does now, framed or not.
  While framed the dot stays inside the panel; a Station's keys work framed or not; riding the Arm away lets go.
- **Sensing ahead by listening to the Head is the lead candidate** for the developer's sensing that runs by itself; parked in "Not yet designed", nothing built now.
  The Head's cutting noise is the source: its echoes off the next Boundary give a blurry, short sense of it, always on while cutting and at no transducer heat; Quiet Ship silences it and gives the pulse its clean echo.
  Real basis: seismic while drilling, which uses the drill bit's own noise as the seismic source.
- **Navigation is one screen, 16:9, about as wide as the pair today**, so framed it fills the monitor; the prototype is drawn at that shape. "We'll try that."
- **No tabs: prospecting is on the same scope**, Targets as marks on the plan and the section and the Sweep fired from it as the Beam is; whether the look down the path survives is the prototype's.
- **Brevity, not abbreviations** (the developer: "a bunch of yapping in abbreviation" would be as bad): what is wanted is concise words, well considered; the agents' urge to over-explain is the fault.
- **The time to the next Boundary is shown on the scope, not made the largest figure**, and none of the Reactor's countdown features come with it.
- **The Reactor's shift lights take over about 5 s before the Boundary, not 10** (the developer: at 10 it "just doesn't feel dramatic enough"); the warning that drops the time rate stays at 30 s, for the crew who has not done their homework and must tune fast.
- **EXEC stays for the Course only**, on the scope beside the dials and on the Drive's panel.
- **The order tickets are built in is the agent's**, once the understanding is shared (the developer).
- **The prototype**: a throwaway browser page on branch `prototype/navigation`, made-up data, a crude debug panel for situations, variants where viable and fun, viewable framed and as seen from the Arm; built once this grill closes.

## Round 3

- **Right click toggles framing**: a second right click lets go, as riding the Arm away does; nothing frames itself, Navigation included.
- **The Sweep stays a spiral, spaced for equal area** (a golden-angle spiral), so rock off the axis gets as many echoes as rock ahead; dead ahead is the Beam's job, and Targets are prospected off the axis.
  Real basis: a spiral scan is a radar's search pattern over a cone, one motion with no turnarounds; the golden angle gives the most even known spread of points over a hemisphere.
  Rejected: raster (wasted corners, turnarounds), a fan swept by the vessel's motion (the Lithocraft crawls too slowly).
- **A panel never carries a sentence; beyond that, words are a matter of taste, not a rule** (the developer): no "a word or two" limit, since writing down when to say something "is really to explain a lot about design and communication".
  A phase culls every Station's extra words and shows the developer screenshots to review.
- **The explainer is cut** (#33, closed as not planned): nothing on a panel defers its explanation to pointing.

## Round 4

- **Listening is built, not parked** (the developer, overtaking round 2's parking): an ambient sensing that happens by itself, so even with the Beam set wrong, the crew gets a better and better picture of a Boundary as the vessel nears it, over perhaps the nearest 200 m (the developer's guess, grilled below).
- **Listening first hears a Boundary about 150 m ahead** in rock that carries sound well, less in rock that does not, scaled as the Beam's reach is; blurry at first (perhaps 20 m either way on where it lies), sharpening to a few metres by about 30 m.
  At full Crawl (2 m/s) 150 m is about 75 s, well before the 30 s warning; about an eighth of the Beam's reach, so pulsing stays the way to see far.
  Real basis: seismic while drilling hears hundreds of metres ahead with surface arrays; a lone Head hearing its own echo is far weaker, the echo fading out and back.
- **Listening firms STANDBY's guess a little, more as the vessel closes**: it hears where the Boundary lies, its shape just ahead, and whether the next rock is harder or softer; a crew that never pulses reaches the 30 s warning with a rough guess, and a pulse still firms it far more.
- **The harder the Head cuts, the better it hears**: the Head's cutting is listening's source, so at idle, in Quiet Ship and in a Glide it hears nothing; listening works while cutting, pulses best while quiet.
- **Listening has a look of its own** on the scope, a signature for that kind of reading; the crew need not be told its source in words (the developer).
- **Listening** is the term; avoid passive sonar, ambient sensors, auto-scan.
- **The Beam's pulsing by itself stays for now**; the developer expects it relegated to prospecting, and the pulse hammered on the approach for a tighter look at the Boundary.
- **Listening is a ticket now**, simulation first and drawn on today's scope, so it is felt before the new Navigation; the prototype draws it too.

## Tickets

- Spec #238, Navigation rethought: #239 right click framing, #240 a Glide plot never pending, #241 the shift lights at 5 s, #242 the equal-area Sweep, #243 Listening, #244 the wording cull, #245 Navigation's prototype (the developer's pick), #246 Navigation as one scope, blocked by #245.

## The pick

- **The developer picked the prototype as built** ("this looks good to implement"), on branch `prototype/navigation` at 591686c: `prototype/navigation/index.html` and its README, which lists the screen, the keys, the 3D view and the cuts with why. #246 builds it.
- **Everything shown stays**, by the developer's word: the echo dust, bearings in tens, NEXT BOUNDARY reading "—" until Listening or an echo has found the Boundary, no click-to-plot, the look down the path cut, the reworked 3D view in the section's place.
- **The Beam's width is one control on one line**, WID / MID / NAR with the current lit, cycled by a click or B; N is freed.
- **The violet line is the Glide plot**, unchanged: a line along the path for its length, an end bar and a flag.
- **The expected crossing is drawn**: a bow-tie where the path meets the next Boundary, its brackets the unsureness (wide on Listening alone, tight once echoes firm it), a ring on the Boundary in 3D, coloured as NEXT BOUNDARY; nothing until something has found the Boundary, or during a Glide.
- **The README's open choices are taken as built**: U toggles ARC / ROSE; the section turns to a pending Course; Listening's look as drawn. The dials keep the game's steps (letters 15°, arrows 1°), not the prototype's.
- **Keys the prototype cut are kept in the game**: F / H and K / I still aim the Beam, for keyboard players, beside dragging the cone.
