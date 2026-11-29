## One patch of an Inferred Boundary: a rectangle of surface fitted to the points
## of Navigation's point cloud that seem to lie on it. Plain data; BoundaryFit
## makes these, views read them.
class_name BoundaryPatch
extends RefCounted

## The middle of the patch, in metres in the world frame (as
## ScanPoint.position): origin where the dive began, +Y up.
var centre: Vector3
## Which way the surface faces: a unit vector, never pointing down.
var normal: Vector3
## The ground it covers, metres: its extent along x and along z, the span of
## the points it was fitted to.
var size: Vector2
## How many points it was fitted to.
var support: int
## How sure the fit is that a Boundary lies here, 0 to 1: higher the more
## points support it and the more confident they are.
var confidence: float
## When its points returned, on average, in seconds of the dive
## (ScanPoint.returned_at), so it fades with them. The simulation's
## patch_age() reads its age.
var returned_at: float
## The scan's estimate of the rock below the surface against the rock above
## it (ScanPoint.contrast): its points' contrasts, weighted by their
## confidence, so as sure as the patch and wrong as they are. Positive: the
## rock below is harder and denser; negative: softer and more porous. NAN
## when none of its points says. beyond() reads it from one side.
var contrast := NAN
## The scan's estimate of the density of the rock just above and just below
## the surface, g/cm3 (#175): from the speed of sound through it, worked out
## from its points' echo times (ScanPoint.interval_speed), by Gardner's rule
## (RockSound.density_of()), their mean weighted by confidence. A side no
## point's sound came through is worked out instead from the other side and
## the contrast (RockSound.density_beyond()), and is not `sounded`. NAN for a
## side neither gives.
var density_above := NAN
var density_below := NAN
## How far each side's estimate may be out, g/cm3 (one standard deviation):
## narrower the more and the surer the points that sounded it.
var density_spread_above := NAN
var density_spread_below := NAN
## Whether sound came through that side to this surface, so its estimate is
## the rock's own speed, not worked out across the surface.
var sounded_above := false
var sounded_below := false
## How far the next patch of the same cell of ground lies above and below,
## metres (INF for none): the rock between them is the one layer, so a view
## colours it from each side halfway.
var gap_above := INF
var gap_below := INF


func _init(p_centre: Vector3, p_normal: Vector3, p_size: Vector2, p_support: int,
		p_confidence: float, p_returned_at: float, p_contrast := NAN) -> void:
	centre = p_centre
	normal = p_normal
	size = p_size
	support = p_support
	confidence = p_confidence
	returned_at = p_returned_at
	contrast = p_contrast


## The estimate of the rock beyond the surface from `place` (the world frame)
## against the rock on that side: contrast as it is from above, turned about
## from below. NAN when the patch carries none.
func beyond(place: Vector3) -> float:
	var above := normal.dot(place - centre) >= 0.0
	return contrast if above else -contrast


## The estimate of the rock's density on one side of the surface (`above`
## or below): Vector2(density g/cm3, spread g/cm3), NAN in both for none.
func density_on(above: bool) -> Vector2:
	if above:
		return Vector2(density_above, density_spread_above)
	return Vector2(density_below, density_spread_below)


## How high the surface lies over this place across the ground (x, z), in
## the world frame's y: on the fitted plane, however far past the patch.
func height_at(x: float, z: float) -> float:
	return centre.y + _rise(Vector2(x - centre.x, z - centre.z))


## The patch's four corners on its surface, in the world frame, going round:
## the rectangle of ground it covers, lifted onto the fitted plane.
func corners() -> Array[Vector3]:
	var half := size * 0.5
	var found: Array[Vector3] = []
	for offset in [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), half,
			Vector2(-half.x, half.y)]:
		found.append(centre + Vector3(offset.x, _rise(offset), offset.y))
	return found


## How far the surface rises above the centre's height at this offset across
## the ground (x, z), in metres.
func _rise(offset: Vector2) -> float:
	return -(normal.x * offset.x + normal.z * offset.y) / normal.y
