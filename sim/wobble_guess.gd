## The scan's guess of the Wobble in the rock beyond the Boundary ahead:
## what STANDBY's lane previews. A sum of sines: the true Wobble, placed off
## the truth in frequency and amplitude by an error, and spurious sines beside
## it. Both the error and the spurious sines shrink as the Inferred Boundary
## ahead is better resolved, until the true sine stands out. With no scan of
## the Boundary there is no true component: spurious sines only.
##
## Real basis: every signal is a sum of sines (Fourier); an echo carries the
## contrast between the rock either side of a Boundary, so its returns say
## something of the rock beyond; seismic surveys stack repeated shots, which
## reinforces the coherent echo while incoherent ones cancel, so more and
## cleaner returns sharpen the estimate.
##
## The guess is a spread, not a figure (#174): its true component is the
## middle of the Wobbles it allows, spread() either way, which narrows as the
## confidence rises, down to what the scan can resolve at best; the truth
## always lies inside it. Against the Counter-wave STANDBY holds, those Wobbles
## give odds that the Residual stays in the Band (odds_in_band()).
## Real basis: a spectral estimate from noisy data is a peak with a spread
## that narrows as data comes in, never below the resolution its record allows.
##
## Plain data, made by of(); the look-ahead (LookAhead) holds one and the
## simulation answers for it.
## Which way a Boundary's guess errs, and its spurious sines, are fixed by
## the Boundary (`boundary_seed`), so a guess only ever sharpens or blurs
## with its confidence and never jitters.
class_name WobbleGuess
extends RefCounted

## The most the guess's true component can be off the truth, with next to no
## confidence: in frequency as a share of the true frequency, and in
## amplitude. It is at least half this, one way or the other, so a poor scan
## always misleads somewhat. Tuned for play (ADR 0001): a Counter-wave
## prepared flat against a poor guess leaves a Residual well outside a fresh
## Head's Band, against a well-resolved one a Residual inside it.
const _FREQUENCY_ERROR := 0.25
const _AMPLITUDE_ERROR := 0.25
## The spurious sines: how many, the frequencies they are found between (in
## hertz, about the span of the Media's Wobbles) and the amplitudes, with no
## confidence at all. Tuned for play (ADR 0001): unscanned, they are about as
## big as a Wobble between them.
const _SPURIOUS := 3
const _SPURIOUS_HZ_LOW := 0.5
const _SPURIOUS_HZ_HIGH := 2.6
const _SPURIOUS_AMPLITUDE_LOW := 0.2
const _SPURIOUS_AMPLITUDE_HIGH := 0.4
## The narrowest the spread gets, however sure the guess: in frequency as a
## share of the true component's, and in amplitude. Tuned for play (ADR 0001):
## wider than a press of the Reactor's tuning keys, so the guess and not the
## controls limits how well STANDBY can be tuned, and narrow enough that a
## Counter-wave on a sure guess's middle keeps a fresh Head inside its Band
## against every Wobble it allows.
const _FREQUENCY_RESOLUTION := 0.03
const _AMPLITUDE_RESOLUTION := 0.03
## How sure a guess must be to be called sure. Tuned for play (ADR 0001): a
## few pulses at Quiet Ship, never one pulse under way.
const _SURE := 0.8
## The Wobbles the odds are counted over: a grid this many a side across the
## spread, each as likely as another.
const _ODDS_GRID := 9
## The Wobbles drawn for the spread: a grid this many a side across it,
## corners (the furthest the truth can be) and middle among them, so the
## Reactor's panels draw the spread as many fine lines (#218); each is a wave
## the Reactor's screen draws every frame.
const _DRAWN_SIDE := 5

## The true component as the scan places it: Vector2(frequency in hertz,
## amplitude), off the truth by the guess's error. NAN in both parts when
## there is none.
var wobble := Vector2(NAN, NAN)
## The spurious sines, each Vector3(frequency in hertz, amplitude, phase in
## radians).
var spurious: Array[Vector3] = []
## How sure the guess is, 0 (no scan: spurious sines only) to 1.
var confidence := 0.0
## The spread either way of the true component: Vector2(share of its
## frequency, amplitude).
var _spread_share := Vector2.ZERO


## The guess of the Wobble `truth` (frequency in hertz, amplitude) beyond a
## Boundary resolved with this `confidence`, 0 to 1. No confidence: no true
## component.
static func of(truth: Vector2, p_confidence: float, boundary_seed: int) -> WobbleGuess:
	var guess := WobbleGuess.new()
	guess.confidence = clampf(p_confidence, 0.0, 1.0)
	var doubt := 1.0 - guess.confidence
	var random := RandomNumberGenerator.new()
	random.seed = boundary_seed
	# The error falls off faster than the spurious sines do, so a scan worked
	# at leaves a Counter-wave prepared against it inside the Band while its
	# ripple still shows.
	var frequency_error := _error(random) * _FREQUENCY_ERROR * doubt * doubt
	var amplitude_error := _error(random) * _AMPLITUDE_ERROR * doubt * doubt
	# The most either error can be, and the least the scan resolves, is the
	# spread: the truth lies inside it. In frequency it is a share of the
	# guess's own, which errs by a share of the truth's.
	var most := _FREQUENCY_ERROR * doubt * doubt
	guess._spread_share = Vector2(most / (1.0 - most) + _FREQUENCY_RESOLUTION,
			_AMPLITUDE_ERROR * doubt * doubt + _AMPLITUDE_RESOLUTION)
	if guess.confidence > 0.0:
		guess.wobble = Vector2(truth.x * (1.0 + frequency_error),
				maxf(0.0, truth.y + amplitude_error))
	for i in _SPURIOUS:
		guess.spurious.append(Vector3(
				random.randf_range(_SPURIOUS_HZ_LOW, _SPURIOUS_HZ_HIGH),
				random.randf_range(_SPURIOUS_AMPLITUDE_LOW, _SPURIOUS_AMPLITUDE_HIGH) * doubt,
				random.randf() * TAU))
	return guess


## Which way and how far this Boundary's guess errs in frequency, of the most
## it can (-1 to -0.5 or 0.5 to 1): positive when it guesses the Wobble
## beyond higher, so the rock beyond harder, than it is. The scan's contrast
## of the rock beyond errs the same way (Echoes.contrast_heard()).
static func error_of(boundary_seed: int) -> float:
	var random := RandomNumberGenerator.new()
	random.seed = boundary_seed
	return _error(random)


## Which way and how far an error goes, of the most it can: -1 to -0.5 or 0.5
## to 1.
static func _error(random: RandomNumberGenerator) -> float:
	return random.randf_range(0.5, 1.0) * (1.0 if random.randf() < 0.5 else -1.0)


## True when the guess has a true component: the Boundary ahead is scanned.
func has_wobble() -> bool:
	return not is_nan(wobble.x)


## The spurious sines summed as a wave at `time` seconds on the plasma's
## clock.
func spurious_wave(time: float) -> float:
	var total := 0.0
	for sine in spurious:
		total += sine.y * sin(TAU * sine.x * time + sine.z)
	return total


## The spurious sines' amplitudes summed: the most they add to the guess.
func spurious_reach() -> float:
	var total := 0.0
	for sine in spurious:
		total += sine.y
	return total


## How far either way of the true component the Wobble may lie, as
## Vector2(frequency in hertz, amplitude): narrower the surer the guess, never
## narrower than the scan resolves. NAN in both parts with no true component.
func spread() -> Vector2:
	if not has_wobble():
		return Vector2(NAN, NAN)
	return Vector2(wobble.x * _spread_share.x, _spread_share.y)


## True once the guess is sure enough to say what the Residual will be.
func sure() -> bool:
	return has_wobble() and confidence >= _SURE


## The Wobble `at` shares of the spread either way of the true component
## (Vector2(frequency, amplitude), each -1 to 1).
func allowed(at: Vector2) -> Vector2:
	var reach := spread()
	return Vector2(maxf(0.0, wobble.x + reach.x * at.x), maxf(0.0, wobble.y + reach.y * at.y))


## A few of the Wobbles the guess allows, for drawing its spread: its corners
## and its middle, the true component. Empty with no true component.
func drawn() -> Array[Vector2]:
	var wobbles: Array[Vector2] = []
	if has_wobble():
		for i in _DRAWN_SIDE:
			for j in _DRAWN_SIDE:
				wobbles.append(allowed(Vector2(i, j) * 2.0 / (_DRAWN_SIDE - 1) - Vector2.ONE))
	return wobbles


## The odds, 0 to 1, that a Counter-wave `counter` (Vector2(frequency in
## hertz, amplitude)) leaves the Residual inside `band` at its fullest, every
## Wobble the guess allows as likely as another: lower the wider the spread
## and the narrower the Band. NAN with no true component.
func odds_in_band(counter: Vector2, band: float) -> float:
	if not has_wobble():
		return NAN
	var inside := 0
	for i in _ODDS_GRID:
		for j in _ODDS_GRID:
			var at := Vector2(i, j) * 2.0 / (_ODDS_GRID - 1) - Vector2.ONE
			if Plasma.residual_reach(counter, allowed(at)) <= band:
				inside += 1
	return float(inside) / (_ODDS_GRID * _ODDS_GRID)
