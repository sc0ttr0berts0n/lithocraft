## What the aft window shows of the Tail, from the simulation's state and its
## dive time alone, so a staged moment repeats (#182): the Column's end
## melting as it leaves, the spinner winding the melt onto the tunnel wall as
## a spiral bead and the bead cooling behind it, and in a Glide the jet
## leaving the Tail with its shock diamonds.
##
## What it is. The Tail melts the Column as it leaves and presses the melt
## into the tunnel wall's lining, so no Column remains behind the Tail: a
## spinner turning round the Bore lays it as a bead, like a glue gun's or a
## weld's, each turn joining the last as the vessel advances. So its turning
## is pinned to how far the Tail has come (one turn for each bead's width of
## advance), never integrated, and it stops when the vessel stops. The bead is
## laid at about 1500 K, orange, and cools toward the rock's heat; below
## about 800 K (the Draper point) glass gives no light it can be seen by, so
## behind the Tail it falls from orange to dark glass. In dense rock the melt
## has nowhere to go and fills the tunnel (DiveSimulation.TUNNEL_SEALED): the
## window shows the glowing melt filling it close behind. A Glide's jet leaves the Tail
## supersonic: its shock diamonds stand along it, a cell apart of about 1.3
## jet widths times sqrt(M^2 - 1) (Prandtl's estimate), wider and brighter
## the harder it thrusts.
##
## Brighter and bigger than real, its relationships kept (ADR 0001).
##
## Plain view logic: the AftWindow steps it after each advance() and draws
## what it says; tests read it with a simulation and no scene.
class_name AftLook
extends RefCounted

## The melt the bead is laid at, and the rock it cools toward, kelvin; below
## GLOW_K nothing is seen of its heat.
const LAY_K := 1500.0
const ROCK_K := 400.0
const GLOW_K := 800.0
## Seconds for the bead (and the Column's end, once it stops leaving) to lose
## about two thirds of its heat above the rock's. Tuned for play: at a crawl
## of a metre a second, about eight metres of bead glow behind the Tail.
const BEAD_COOL_S := 8.0
## The bead's width along the tunnel: the spinner turns once for each of
## these the Tail advances, so each turn lies against the last.
const BEAD_M := 0.35
## How far behind the Tail the window shows the tunnel, and at how many
## places the bead's heat and the wall are worked out (closer together near
## the Tail, where the bead is hottest: the place i of n is SEEN_M * (i /
## (n - 1))^2 behind it).
const SEEN_M := 24.0
const PLACES := 16
## How far apart the Tail's past places are noted, metres.
const NOTE_M := 0.05
## The jet: its width where it leaves the Tail (the Bore's), its Mach number
## at full thrust, and Prandtl's constant for the shock cells' spacing.
const JET_WIDTH_M := 1.6
const JET_FULL_MACH := 3.0
const SHOCK_CELL_K := 1.3
## The jet's heat at full thrust, kelvin: vapour, hotter than the melt.
const JET_K := 2600.0

## The Tail's past: the dive time it reached each noted place, the place (path
## distance), and whether it was laying bead there. Oldest first.
var _noted_at := PackedFloat64Array()
var _noted_tail := PackedFloat64Array()
var _noted_laying: Array[bool] = []
var _seen := false
var _was_leaving := false
## The dive time the Column last stopped leaving through the Tail; INF while it
## leaves, -INF if it never did (or before the look first saw it).
var _stopped_at := -INF


## Notes where the Tail is now and whether the Column is leaving through it.
## Called once a step, after advance().
func step(sim: DiveSimulation) -> void:
	var now := sim.dive_time()
	var tail := tail_at(sim)
	var leaving := column_leaving(sim)
	if _seen and _was_leaving and not leaving:
		_stopped_at = now
	if leaving:
		_stopped_at = INF
	_seen = true
	_was_leaving = leaving
	if _noted_tail.is_empty() or tail >= _noted_tail[_noted_tail.size() - 1] + NOTE_M:
		_noted_at.append(now)
		_noted_tail.append(tail)
		_noted_laying.append(leaving)
	# Forget what is further behind than the window shows.
	var keep_from := 0
	while keep_from < _noted_tail.size() - 2 and _noted_tail[keep_from + 1] < tail - SEEN_M:
		keep_from += 1
	if keep_from > 64:
		_noted_at = _noted_at.slice(keep_from)
		_noted_tail = _noted_tail.slice(keep_from)
		_noted_laying = _noted_laying.slice(keep_from)


## The Tail's place now, path distance: where the tunnel behind begins.
static func tail_at(sim: DiveSimulation) -> float:
	return sim.distance() - sim.vessel_length()


## Whether the Column is leaving through the Tail now: the vessel under way,
## not in a Glide, with Column at the Tail (after a Glide it is missing there
## until the Column cut since reaches it).
static func column_leaving(sim: DiveSimulation) -> bool:
	return sim.speed() > 0.0 and not sim.gliding() and not sim.column_absent(sim.vessel_length())


## Whether any Column stands at the Tail now, leaving or not.
static func column_at_tail(sim: DiveSimulation) -> bool:
	return not sim.gliding() and not sim.column_absent(sim.vessel_length())


## How far round the Bore the spinner is now, in turns (0 to 1): one turn for
## each BEAD_M the Tail has advanced, pinned to its place, never integrated.
static func spinner_turns(sim: DiveSimulation) -> float:
	return fposmod(tail_at(sim) / BEAD_M, 1.0)


## The place i of PLACES, metres behind the Tail.
static func place_behind(i: int) -> float:
	return SEEN_M * pow(float(i) / (PLACES - 1), 2.0)


## The bead's heat this far behind the Tail now, kelvin: LAY_K as it is laid,
## cooling from the dive time the Tail left that place; the rock's where
## nothing was laid (a Glide's stretch, or before the look first saw it).
func bead_kelvin(sim: DiveSimulation, behind_tail: float) -> float:
	var place := tail_at(sim) - behind_tail
	var i := _noted_tail.bsearch(place)
	if i >= _noted_tail.size():
		i = _noted_tail.size() - 1
	if i < 0 or _noted_tail.is_empty() or _noted_tail[0] > place + NOTE_M or not _noted_laying[i]:
		return ROCK_K
	var age := maxf(sim.dive_time() - _noted_at[i], 0.0)
	return ROCK_K + (LAY_K - ROCK_K) * exp(-age / BEAD_COOL_S)


## The Column's end in the Tail now, kelvin: melting while it leaves, cooling
## once it stops; the rock's if it never left.
func column_end_kelvin(sim: DiveSimulation) -> float:
	if _stopped_at == INF:
		return LAY_K
	if _stopped_at == -INF:
		return ROCK_K
	return ROCK_K + (LAY_K - ROCK_K) * exp(-maxf(sim.dive_time() - _stopped_at, 0.0) / BEAD_COOL_S)


## How brightly melt at this heat glows, 1 at LAY_K: the fourth power of its
## temperature, and nothing seen below GLOW_K.
static func glow(kelvin: float) -> float:
	return pow(kelvin / LAY_K, 4.0) * smoothstep(GLOW_K - 100.0, GLOW_K + 100.0, kelvin)


## The light of melt at this heat, colour with brightness folded in.
static func light(kelvin: float) -> Color:
	return BoreMelt.colour(kelvin) * glow(kelvin)


## The tunnel's wall at each of the PLACES behind the Tail now (TunnelLook's
## pieces): TUNNEL_GLASS, TUNNEL_ROUGH, TUNNEL_SEALED, or &"" where the Tail
## has not yet left any tunnel.
static func walls(sim: DiveSimulation, tunnel: TunnelLook) -> Array[StringName]:
	var pieces := tunnel.pieces(sim)
	var tail := tail_at(sim)
	var out: Array[StringName] = []
	for i in PLACES:
		out.append(TunnelLook.wall_at(pieces, tail - place_behind(i)))
	return out


## How far behind the Tail the melt fills the tunnel (the nearest sealed
## place), or INF where it is open as far as the window shows.
static func fill_behind(walls_now: Array[StringName]) -> float:
	for i in walls_now.size():
		if walls_now[i] == DiveSimulation.TUNNEL_SEALED:
			return place_behind(i)
	return INF


## The jet's Mach number now: 1 (sonic) as it starts, JET_FULL_MACH at full
## thrust; 0 with no jet.
static func mach(sim: DiveSimulation) -> float:
	var thrust := sim.glide_thrust() if sim.gliding() else 0.0
	if thrust <= 0.0:
		return 0.0
	return lerpf(1.0, JET_FULL_MACH, clampf(thrust, 0.0, 1.0))


## Metres between the jet's shock diamonds now (Prandtl): wider the faster
## the jet; 0 with no jet or none yet supersonic.
static func shock_cell_m(sim: DiveSimulation) -> float:
	var m := mach(sim)
	if m <= 1.0:
		return 0.0
	return SHOCK_CELL_K * JET_WIDTH_M * sqrt(m * m - 1.0)


## The jet's light now, colour with brightness folded in: hot vapour,
## brighter with the thrust; dark outside a Glide.
static func jet_light(sim: DiveSimulation) -> Color:
	var thrust := sim.glide_thrust() if sim.gliding() else 0.0
	if thrust <= 0.0:
		return Color.BLACK
	return BoreMelt.colour(lerpf(LAY_K, JET_K, thrust)) * (1.0 + 3.0 * thrust)
