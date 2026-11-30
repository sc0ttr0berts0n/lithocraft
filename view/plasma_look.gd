## What the front window shows of the Head, from the simulation's state and
## its dive time alone, so a staged moment repeats (#181): the plasma's glow,
## its flares and the hot spots on the wall tiles, the flash of a lost plasma
## and of a relight, and how hot the funnel's melt is.
##
## What it is. A tokamak's plasma is too hot in its middle to give off visible
## light: what glows is its cooler edge, where neutral hydrogen meets it and
## shines in its Balmer lines, H-alpha red and H-beta and H-gamma blue-violet,
## which the eye sees together as pink-violet; where the edge touches the wall
## the tiles glow too. A plasma held badly sheds its edge in flares that flick
## onto the wall (edge-localised modes); wall tiles worn by those burn as hot
## spots; a plasma lost all at once dumps its heat in a white flash (a
## disruption) and is dark; a relight breaks the gas down in a pink flash that
## fills the chamber before the plasma settles into its ring.
## The funnel: the Head's rim cuts a ring of rock to melt, pumped outward, at
## about 2200 K, white-hot; the Column's skin, grazed by the rim, is hottest at
## the face and cools along its first metres. Once the Head stops cutting the
## melt cools, dimming as the fourth power of its temperature (BoreMelt's
## colours, Stefan-Boltzmann).
##
## Brighter and bigger than real, its relationships kept (ADR 0001): a worse
## plasma always glows brighter and flares harder.
##
## Plain view logic: the FrontWindow steps it after each advance() and draws
## what it says; tests read it with a simulation and no scene.
class_name PlasmaLook
extends RefCounted

## The plasma edge's colour: hydrogen's red and blue-violet Balmer lines
## together. The lost plasma's flash, whiter; the relight's, pinker.
const EDGE_COLOUR := Color(1.0, 0.34, 0.86)
const LOST_FLASH_COLOUR := Color(0.92, 0.88, 1.0)
const RELIGHT_COLOUR := Color(1.0, 0.42, 0.74)
## The edge's glow with the Head at idle (Quiet Ship, after a Glide), as a
## share of its glow with the Head running: the plasma burns on, far cooler.
## Its hydrogen light comes from where neutral gas meets the edge, which
## thins as the heating falls, so it dims much faster than the power: at idle
## it colours the room far less than the dim blue lamps (#214, design 25).
const IDLE_GLOW := 0.08
## How much brighter the edge is at full flares than steady.
const FLARE_BRIGHT := 1.2
## The Residual, in Bands, at which the flares are at their fullest; just out
## of the Band they are already this share of it, so the first flare shows.
const FLARES_FULL_AT := 3.0
const FLARES_LEAST := 0.25
## Seconds for a lost plasma's flash, and for a relight's, to fade to about a
## third; how long after a relight the plasma takes to reach its glow.
const LOST_FLASH_S := 0.5
const RELIGHT_FLASH_S := 1.2
const RELIGHT_SETTLE_S := 2.5
## How long after a relight state() still says it was relit.
const RELIT_FOR_S := 4.0
## The funnel's melt, kelvin: white-hot where the rim cuts, and the rock it
## cools toward once the Head stops cutting; seconds for it to lose about two
## thirds of its heat above the rock's.
const MELT_K := 2200.0
const ROCK_K := 400.0
const MELT_COOL_S := 20.0

## The plasma's states, as state() names them.
const STEADY := &"steady"
const FLARING := &"flaring"
const LOST := &"lost"
const RELIT := &"relit"

var _seen := false
var _was_lost := false
var _was_cutting := false
## The dive time the plasma was seen lost (its flash), relit, and the Head
## stopped cutting; -INF for never (or before the look first saw it).
var _lost_at := -INF
var _relit_at := -INF
var _stopped_at := -INF


## Notes what changed since the last step: the plasma lost or relit, the Head
## stopping or starting to cut. Called once a step, after advance(). What the
## look first sees is taken as long so: a dive that starts dark has no flash.
func step(sim: DiveSimulation) -> void:
	var now := sim.dive_time()
	var lost := sim.plasma_lost()
	var cutting := cutting(sim)
	if _seen:
		if lost and not _was_lost:
			_lost_at = now
		elif _was_lost and not lost:
			_relit_at = now
		if _was_cutting and not cutting:
			_stopped_at = now
	_seen = true
	_was_lost = lost
	_was_cutting = cutting
	if cutting:
		_stopped_at = INF


## Whether the Head is cutting rock now: under way on a lit plasma, outside a
## Glide (which melts the whole face).
static func cutting(sim: DiveSimulation) -> bool:
	return sim.speed() > 0.0 and not sim.plasma_lost() and not sim.gliding()


## The plasma's state now: LOST, RELIT for a while after a relight, FLARING
## with the Residual out of the Band, else STEADY.
func state(sim: DiveSimulation) -> StringName:
	if sim.plasma_lost():
		return LOST
	if sim.dive_time() - _relit_at < RELIT_FOR_S:
		return RELIT
	if sim.out_of_band():
		return FLARING
	return STEADY


## How brightly the plasma's edge glows now, 1 steady with the Head running:
## dimmer at idle, brighter the harder it flares, rising from a relight, 0 lost.
func glow(sim: DiveSimulation) -> float:
	if sim.plasma_lost():
		return 0.0
	var running := lerpf(IDLE_GLOW, 1.0, clampf(sim.head_activity(), 0.0, 1.0))
	var settled := clampf((sim.dive_time() - _relit_at) / RELIGHT_SETTLE_S, 0.0, 1.0)
	return running * (1.0 + FLARE_BRIGHT * flares(sim)) * settled


## How hard the edge flares onto the wall now, 0 (steady, the Residual in the
## Band) to 1: from FLARES_LEAST just out of the Band to 1 at FLARES_FULL_AT
## Bands out.
static func flares(sim: DiveSimulation) -> float:
	if sim.plasma_lost() or not sim.out_of_band():
		return 0.0
	var out := sim.residual(DiveSimulation.CHANNEL_ACTIVE) / maxf(sim.band(), 1e-6)
	return lerpf(FLARES_LEAST, 1.0, clampf(inverse_lerp(1.0, FLARES_FULL_AT, out), 0.0, 1.0))


## How many of the wall's tiles burn as hot spots, 0 to 1: the Head's wear.
static func hot_spots(sim: DiveSimulation) -> float:
	return clampf(sim.head_wear(), 0.0, 1.0)


## The Wobble the edge shimmers with now: Vector2(how far round its wave it
## is, radians, wrapped; its amplitude). Nothing in a Glide or lost.
static func shimmer(sim: DiveSimulation) -> Vector2:
	if sim.plasma_lost():
		return Vector2.ZERO
	var turns := fmod(sim.dive_time() * sim.wobble_frequency(), 1024.0)
	return Vector2(turns * TAU, sim.wobble_amplitude())


## The lost plasma's flash now, 1 as it is lost, fading; 0 once relit.
func lost_flash(sim: DiveSimulation) -> float:
	if not sim.plasma_lost() or _lost_at == -INF:
		return 0.0
	return exp(-maxf(sim.dive_time() - _lost_at, 0.0) / LOST_FLASH_S)


## A relight's pink flash filling the chamber now, 1 as it lights, fading.
func relight_flash(sim: DiveSimulation) -> float:
	if sim.plasma_lost() or _relit_at == -INF:
		return 0.0
	return exp(-maxf(sim.dive_time() - _relit_at, 0.0) / RELIGHT_FLASH_S)


## The funnel's melt now, kelvin: MELT_K while the Head cuts, then cooling
## toward the rock's from when it stopped; the rock's if it never cut.
func melt_kelvin(sim: DiveSimulation) -> float:
	if _stopped_at == INF:
		return MELT_K
	if _stopped_at == -INF:
		return ROCK_K
	return ROCK_K + (MELT_K - ROCK_K) * exp(-maxf(sim.dive_time() - _stopped_at, 0.0) / MELT_COOL_S)


## The dive time the funnel's melt has flowed to: now while the Head cuts,
## else when it stopped (0 if it never cut), so its streaks stop moving.
func melt_flow_time(sim: DiveSimulation) -> float:
	if _stopped_at == INF:
		return sim.dive_time()
	return maxf(_stopped_at, 0.0)


## How brightly the funnel's melt radiates now, 1 at MELT_K: as the fourth
## power of its temperature.
func melt_radiance(sim: DiveSimulation) -> float:
	return pow(melt_kelvin(sim) / MELT_K, 4.0)


## The light the plasma gives now, colour with brightness folded in: its
## edge's glow, a lost plasma's flash and a relight's.
func plasma_light(sim: DiveSimulation) -> Color:
	var light := EDGE_COLOUR * glow(sim)
	light += LOST_FLASH_COLOUR * 3.0 * lost_flash(sim)
	light += RELIGHT_COLOUR * 2.0 * relight_flash(sim)
	return light
