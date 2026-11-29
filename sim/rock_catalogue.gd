## The rocks a density could be, as a handbook of the ground gives them
## (#175): for each rock of an Earth desert's ground, how dense it runs and
## how common it is with depth. Given the scan's estimate of a density and
## where, likeliest() says which rocks it could be and how likely each is, so
## the crew can prospect by colour: "could be sandstone, worth a look".
##
## It is surface knowledge, not the scan's: it knows nothing of the layout,
## only what rocks there are and where they tend to lie. The scan never names
## a rock; this orders the names a density allows. Static, no state.
## Real basis: Bayes' rule, a prior of what is common at a depth times the
## likelihood of the density measured; densities as handbooks of applied
## geophysics give them (Telford and others).
class_name RockCatalogue
extends RefCounted

## Each rock: [name, mean density g/cm3, its spread g/cm3 (one standard
## deviation), how common it is near the surface, how common deep down, the
## depth in metres about which it goes from one to the other, and how gradually,
## metres]. Densities are real rocks'; how common each is at a depth is tuned
## for play (ADR 0001): loose sand lies shallow and compacts to sandstone
## deeper, and the granite basement lies under the sediments.
const _ROCKS := [
	[&"sand", 1.85, 0.15, 1.0, 0.02, 120.0, 40.0],
	[&"gravel", 2.0, 0.15, 0.4, 0.02, 80.0, 30.0],
	[&"clay", 2.1, 0.15, 0.4, 0.1, 250.0, 100.0],
	[&"rock salt", 2.17, 0.05, 0.05, 0.2, 400.0, 150.0],
	[&"sandstone", 2.3, 0.12, 0.2, 1.0, 60.0, 30.0],
	[&"shale", 2.45, 0.12, 0.2, 0.7, 120.0, 60.0],
	[&"limestone", 2.6, 0.1, 0.1, 0.4, 150.0, 80.0],
	[&"granite", 2.68, 0.06, 0.02, 1.2, 450.0, 120.0],
	[&"basalt", 2.95, 0.1, 0.05, 0.1, 300.0, 200.0],
]
## The fewest candidates likeliest() lists, and the most: past the first few,
## it lists only rocks of at least this share.
const _LEAST_LISTED := 2
const _MOST_LISTED := 4
const _LEAST_SHARE := 0.05


## The rocks a density of `density` g/cm3, as sure as `spread` g/cm3 (one
## standard deviation), at `depth` metres could be, likeliest first: each
## {name, share}, the share the chance it is that rock among those listed
## and the rest (summing to at most 1). The likeliest few, never fewer than
## two; empty for no density.
static func likeliest(density: float, spread: float, depth: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if is_nan(density):
		return found
	var measured := 0.0 if is_nan(spread) else spread * spread
	var total := 0.0
	for rock: Array in _ROCKS:
		var sigma2: float = rock[2] * rock[2] + measured
		var off: float = density - rock[1]
		var likelihood := exp(-0.5 * off * off / sigma2) / sqrt(sigma2)
		var chance := likelihood * _common_at(rock, maxf(depth, 0.0))
		total += chance
		found.append({name = rock[0], share = chance})
	if total <= 0.0:
		return [] as Array[Dictionary]
	for candidate in found:
		candidate.share /= total
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.share > b.share)
	var listed: Array[Dictionary] = []
	for candidate in found:
		if listed.size() >= _MOST_LISTED:
			break
		if listed.size() >= _LEAST_LISTED and candidate.share < _LEAST_SHARE:
			break
		listed.append(candidate)
	return listed


## Every rock the catalogue knows, by name.
static func names() -> Array[StringName]:
	var all: Array[StringName] = []
	for rock: Array in _ROCKS:
		all.append(rock[0])
	return all


## How common a rock is at this depth, metres: from its near-surface figure
## to its deep one about its turning depth, smoothly.
static func _common_at(rock: Array, depth: float) -> float:
	var deep := 1.0 / (1.0 + exp(-(depth - rock[5]) / rock[6]))
	return lerpf(rock[3], rock[4], deep)
