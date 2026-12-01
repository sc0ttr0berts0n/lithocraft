# The horizon: from the First dive to a launched game

Begun with the developer on 1 December 2026, charting the route from the First dive to a game others play.
Vocabulary follows `GLOSSARY.md`.
These are the developer's ideas as raised; most are not yet designed and none is yet decided unless it says so.

## Why chart it

- The developer's words: "I'm just trying to look further out and kind of know what's on the horizon so I can start thinking about it."
- A hobby with no deadline: "I have no interest in forcing a deadline."
- How widely to release is left to the fun: to friends, free with a demo, or Early Access, following the heart rather than a plan.

## The campaign the developer has drawn up

- **The Lithocraft is the first of its kind** (first idea), refined in round 2 below: other Lithocraft exist, and the crew are the first to go into Jupiter and the Sun.
- **Earth first, then the Moon.**
  A vessel that survives pressure inside the Earth easily survives the vacuum of space.
  Real basis: a few kilometres into granite the rock presses at about 1,000 atmospheres; vacuum is a difference of one atmosphere, the other way.
  The developer sees the Moon's properties as a subset of Earth's, so the Moon could be a launch feature.
  Real basis: the Moon's crust is basalt maria and anorthosite highlands with regolith on top, rock the Earth already has, but dry, airless, at a sixth of the gravity and so a sixth of the pressure gradient.
- **Getting into space, reaching the Moon and entering it** are wanted as an eventual thing.
- **Oceans.**
  The developer wants to think about oceans on Earth, and later Europa's ocean under its ice.
- **Jupiter and its moons.**
  Every Galilean moon can be entered: Io is all magma, Europa an ocean under ice, Ganymede and Callisto "less exciting" but to be thought through.
  Real basis: Io is the most volcanically active body known, heated by tides; Europa likely holds a salty ocean under 15 to 25 km of ice; Ganymede has a layered interior and its own magnetic field; Callisto is a little-differentiated mix of ice and rock.
- **Jupiter's interior is the unknown.**
  "I don't know what's going to be in it, and I think that's going to be very exciting and beautiful to behold, because Jupiter's cloud tops are lovely."
  Real basis: below the clouds, hydrogen turns supercritical and then metallic, helium may rain out, and Juno found the core diluted rather than compact.
- **The twist: a black hole in the Sun.**
  The Lithocraft can fly into the Sun, and inside it is a black hole, after the theory that some stars could house black holes.
  Real basis: "Hawking stars" are a published idea (Bellinger and others, 2023) that a primordial black hole captured by a star could sit at its centre for billions of years.
- **The black hole is a wormhole.**
  The crew enter it and come out at a giant black hole on the other side.
- **Time dilation sends them far into the future.**
  Deep in the far black hole's gravity well, time runs slow for the crew, and they return to a changed solar system at the end of the campaign.
  Real basis: gravitational time dilation is real and grows without limit toward an event horizon.
- **What ADR 0001 says.**
  A traversable wormhole is impossible by known physics, so it needs one of the three permitted impossible things or an amendment to the ADR.
  The hull surviving the Sun's interior (about 15 million K and some 70,000 times the pressure at the Earth's centre) stretches the permitted hull material far beyond its use so far.

## Shape of play

- **A Career, saved,** on the loop of go deeper, upgrade the hull, go deeper (confirmed by the developer).
- **Scenarios as the unit of fun.**
  The developer wants to build up lots and lots of Scenarios, then chain those fun experiences into a quest line and a campaign.
- **Open world with a main quest line** is where the developer is leaning, with discovery leading the player around; story, Scenarios or sandbox is still undecided.

## Making it

- **Art.**
  The developer is a graphic designer with taste, and means to try AI-generated assets and to experiment with Blender.
- **Sound and music from audio packs**, sourced by agents.
  The developer dislikes sourcing and is "not very good with juggling a lot of options", so agents bring a short list rather than a catalogue.
- **Co-op** is an open question: the developer asked how long it can wait before it becomes too late to add.

## Round 2 (1 December 2026)

- **Decided: the map's destination is the Horizon,** an ordered run of milestones from the First dive to the campaign's end, each with its make-or-break questions surfaced and the next one clear enough to spec.
- **Warp is an Alcubierre drive** (developer's idea).
  The magnetism the Head generates is the hand-wave for warping space-time in front of and behind the vessel.
  Like Elite's mass lock, it cannot be used near mass, which is why it never works underground: "I wish we could use the Alcubierre drive under the Earth, but I know that it just is too hand-wavy."
  Real basis: the Alcubierre metric (1994) is a valid solution of general relativity that contracts space ahead and expands it behind, but it needs negative energy density, which no known matter has.
- **Travel between bodies is warp, not time acceleration:** "same mechanic, just presented differently."
- **The wormhole is only for the one tremendous, possibly intergalactic leap** at the Sun.
- **The story's spine (decided).**
  Other Lithocraft have reached the moons of Jupiter, but none has gone into Jupiter.
  The crew are selected to be the first; succeeding makes them notable, and they are selected for the Sun mission, again the first.
  Through the Sun's black hole they arrive at another black hole in another system, out of touch, working on their own knowledge to find a way home, and by the time they do it is too late: time has run on enormously.
- **The changed solar system** the developer pictures: Mars terraformed, the Earth a dry desert, the Moon in pieces.
  To be discovered while making the game; not yet.
- **Where the Horizon ends (decided):** at the return, and possibly at the jump into the Sun's wormhole, held there as a cliffhanger like the end of Half-Life 2: Episode Two.
- **A comet to visit** (developer's idea), with properties distinct from every other body.
  Real basis: a comet nucleus is a porous rubble of ice and dust at about half the density of water, with gravity around a hundred-thousandth of Earth's, jets of gas where sunlight warms it, and a slow tumble (Rosetta at 67P).
- **Water is a Medium (decided),** first met in Earth's oceans in the Earth Career, as practice for Europa.
- **Procedural generation in Godot** is to be explored; the developer has seen convincing procedural oceans made from very little data.
- **Scenarios are the unit of play (decided):** the Career is the frame, and whether it is open world, story or sandbox waits until enough Scenarios exist.
- **The ascent and landing.**
  Direct ascent, possibly as a Glide; then a retro burn to slow and land, and begin descending.
  The developer's tricky point: thrust must reverse when slow, the Head facing down and thrusting lightly, unlike the way it thrusts shoving through the Column.
- **A co-op prototype (decided)** comes before the Career's save and time-rate decisions, since those are hardest to retrofit for two crew.
- **Agents bring at most three options with a pick (decided as a framework),** to be applied with more discretion when the time comes; a Blender trial is an early task.

## Round 3 (1 December 2026)

- **Decided: one impossible thing covers warp and the wormhole,** the Head's negative-energy field; ADR 0001 is amended to say so.
- **Decided: the milestones, in order:** the First dive finished (outside the map); a co-op prototype; the Earth Career (save, money, dive sites and Orders, hull grades, deeper rock, hazards, oceans); the ascent and the Moon; the comet, as the first deep-space trip; Jupiter's moons; into Jupiter; the Sun and the jump, where the Horizon ends.
- **Decided: every milestone ends on a build friends could play,** so a release is always one decision away.
- **Decided: hull grades, fuel and deep materials arrive with the Earth Career;** the Fabricator and repairs by hand arrive when distance from home makes them matter, from Jupiter's moons, and above all after the jump, where there is no one to buy from.
- **Decided: the player is a silent first-person crew member;** the story is told through the Orders, surface control and the agency that selects the crew.
- **Decided: how the Lithocraft arrives at a body is the Moon milestone's question,** with its options recorded: reversed flow through the Bore, a flip, a light Head-forward thrust, braking in the rock (real basis: lunar penetrator probes designed to strike at about 300 m/s), a Glide started just before the surface, or a turn and burn; the developer likes that it echoes the Glide.
- **Decided: art, audio and procedural generation are early investigations** that block no milestone's design.
- **Decided: the map starts where the First dive ends** and leaves the in-flight Navigation work alone.

## Seeing through what is opaque

- **The developer's question:** can the Head's fields tune light so the crew can see through what is opaque, like magma or the Sun's plasma?
- **Mostly real, without warp.**
  A plasma reflects waves below a cutoff frequency that rises with density, so sweeping the frequency sounds it layer by layer (real basis: microwave reflectometry on tokamaks).
  In a strong magnetic field, whistler and helicon waves cross plasma far denser than light can, so a stronger field sees through denser plasma.
  Silicate melt is partly transparent in the infrared, and shear waves die in liquid, so a silent shear echo says magma ahead (real basis: the S-wave shadow that showed the Earth's outer core is molten).
- **The honest limit:** deep in the Sun's core light scatters at every wavelength (Thomson scattering), so the core stays dark; only neutrinos come straight out.
- **A tuned window (developer's idea):** with the glass of the Head's window, the crew tune what they see so they can see out through plasma or melt, and it is something they must keep up with, drifting out of tune as the medium changes, like the Counter-wave.

## Corrections from research (1 December 2026)

- **Io is not all magma.**
  Juno's measurement of how much Io flexes rules out a shallow global magma ocean (Park and others, Nature 2025); its mantle is a mostly solid sponge of rock and melt, with magma where it erupts.
  See `docs/research/other-bodies-as-media.md`.
- **The Hawking-star paper rates its own idea unlikely.**
  Bellinger and others (2023) find that a black hole of up to about a millionth of a solar mass, a third of the Earth's mass and a few millimetres across, fits what is seen of the Sun, but a companion paper judges a black hole in the Sun improbable.
  It stays permitted as a published possibility, which suits a twist: the crew find what was thought unlikely.
