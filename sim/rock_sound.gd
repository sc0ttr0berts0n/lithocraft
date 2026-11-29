## How fast sound goes through rock, and what that says of how dense the rock
## is: the physics the scan's density estimate stands on (#175). Static
## functions, no state.
##
## The layout side asks speed_of() for the true speed through a Medium, so
## an echo carries how long it took (MediumLayout.echoes_along()). The scan
## side works back from the echoes alone: each layer's sound speed from the
## reflection times (dix(), the Dix interval velocity), density from sound
## speed (density_of(), Gardner's rule), and the rock beyond a Boundary from
## the echo's contrast (density_beyond()). Real basis: reflection seismology,
## which finds a layer's speed from the moveout of its echoes across an array
## (the Lithocraft's ring is one) and its density from that speed.
class_name RockSound
extends RefCounted

## Gardner's rule (Gardner, Gardner and Gregory, 1974): density in g/cm3 is
## 0.31 times the P-wave speed in m/s to the quarter power. Real constants,
## not tuned; the rule fits sedimentary rock best and crystalline rock well
## enough.
const _GARDNER_FACTOR := 0.31
const _GARDNER_POWER := 0.25
## How far Gardner's rule itself may be out for any one rock, g/cm3: rocks of
## one speed differ this much in density, and no pulse narrows it. Real
## basis: the rule's scatter about the rocks it was fitted to. Tuned for play
## (ADR 0001), within it.
const _GARDNER_SCATTER := 0.04
## The speed through rock of stiffness 1 (hardness times solid fraction, the
## stand-in for acoustic impedance that MediumLayout.contrast_between()
## uses), metres a second. Tuned for play (ADR 0001): the first dive's sand
## about 1100 m/s, its sandstone about 2900, its granite about 5900, as
## real ones run.
const _SPEED_AT_UNIT_M_S := 1650.0
## How speed grows with that stiffness: as its 0.8th power, so that the
## impedance Gardner's rule gives (density times speed, as speed to the 1.25th)
## goes as the stiffness itself. Then an echo's contrast and the speeds either
## side agree on how much the rock changes. Not tuned: it follows from
## Gardner's exponent.
const _SPEED_POWER := 1.0 / (1.0 + _GARDNER_POWER)


## The true speed of sound through a Medium, metres a second: faster the
## harder and less porous it is. The layout side's: the scan never asks it.
static func speed_of(medium: Medium) -> float:
	return speed_for_stiffness(medium.hardness * (1.0 - medium.porosity))


## The speed through rock of this stiffness (hardness times solid fraction;
## a target's body has one of its own), metres a second.
static func speed_for_stiffness(stiffness: float) -> float:
	return _SPEED_AT_UNIT_M_S * pow(maxf(stiffness, 0.001), _SPEED_POWER)


## The density of rock that carries sound this fast (m/s), g/cm3, by
## Gardner's rule. NAN for no speed.
static func density_of(speed: float) -> float:
	if is_nan(speed) or speed <= 0.0:
		return NAN
	return _GARDNER_FACTOR * pow(speed, _GARDNER_POWER)


## How far a density from Gardner's rule may be out however well the speed
## is known, g/cm3 (one standard deviation).
static func rule_scatter() -> float:
	return _GARDNER_SCATTER


## The speed of sound that Gardner's rule gives for rock of this density
## (g/cm3): density_of() turned about.
static func speed_for_density(density: float) -> float:
	return pow(density / _GARDNER_FACTOR, 1.0 / _GARDNER_POWER)


## The Dix interval velocity (Dix, 1955): the speed of sound through the layer
## between two echoes heard along one ray, from each echo's two-way time
## (seconds) and the root-mean-square speed of the sound on its way there
## (m/s), the nearer echo first. The nearer may be the ray's start (time 0),
## when this is the speed of the layer the ray began in. NAN where the
## figures cannot be one layer's (the farther no later, or a speed that would
## be imaginary: noisy speeds over a thin layer can give one).
static func dix(near_rms: float, near_time: float, far_rms: float, far_time: float) -> float:
	var interval := far_time - near_time
	if is_nan(far_rms) or is_nan(far_time) or interval <= 0.0:
		return NAN
	var squared := (far_rms * far_rms * far_time - near_rms * near_rms * near_time) / interval
	return sqrt(squared) if squared > 0.0 else NAN


## How far a Dix interval velocity (dix()) may be out, as a share of itself,
## when each root-mean-square speed is out by this share of itself (`near_error`,
## `far_error`; independent errors, to first order). A thin layer under a deep
## echo magnifies the errors, as the real formula does.
static func dix_error(near_rms: float, near_time: float, far_rms: float, far_time: float,
		near_error: float, far_error: float) -> float:
	var interval := far_time - near_time
	var speed := dix(near_rms, near_time, far_rms, far_time)
	if is_nan(speed):
		return NAN
	var far := 2.0 * far_rms * far_rms * far_time * far_error
	var near := 2.0 * near_rms * near_rms * near_time * near_error
	return 0.5 * sqrt(far * far + near * near) / interval / (speed * speed)


## The density of the rock beyond a Boundary, g/cm3, from the density before
## it and the contrast in acoustic impedance across it (the rock beyond
## against the rock before, -1 to 1, as an echo carries it): the impedance
## goes up by (1 + contrast) / (1 - contrast), and by Gardner's rule density
## goes as impedance to the 0.2th power. NAN when either is unknown.
static func density_beyond(density_before: float, contrast: float) -> float:
	if is_nan(density_before) or is_nan(contrast):
		return NAN
	var step := clampf(contrast, -0.99, 0.99)
	return density_before * pow((1.0 + step) / (1.0 - step), _GARDNER_POWER / (1.0 + _GARDNER_POWER))
