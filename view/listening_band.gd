## Listening's look on a scan view (#243): a soft band where the Boundary
## listening hears may lie, thickest in its middle and fading to its edges,
## as wide across the Boundary as its shape is heard and as deep along the
## Head's line as where it lies is in doubt, so it narrows as the vessel
## closes. No outline and no points, so it never reads as a pulse's echoes or
## an Inferred Boundary's patch, and no words.
## Plain: drawn through any view's `place` (a place's offset from the Head to
## its place on the pane, metres, as ScanDisplay's views give it), so any
## scope can draw it.
class_name ListeningBand
extends RefCounted

const COLOUR := StationTheme.NOW_COLOUR
## How opaque each of the band's layers is; they lie one inside the next, so
## its middle is LAYERS times as strong.
const LAYER_ALPHA := 0.05
const LAYERS := 5
## How far across the Boundary the innermost layer reaches, as a share of the
## outermost's: the band fades to its ends too.
const INNER_EXTENT := 0.5


## The band's layers on the pane, outermost first, each a closed polygon:
## the heard surface, thickened by its doubt, `heard` (Listening.Heard) as `place` draws
## it from `head` (the Head's place in the world), its middle layers the
## thinner. Empty when nothing is heard.
static func layers(heard: Listening.Heard, head: Vector3, place: Callable) -> Array[PackedVector2Array]:
	var shapes: Array[PackedVector2Array] = []
	if heard == null or not heard.hears():
		return shapes
	var across := heard.normal.cross(heard.along)
	if across.length_squared() < 1e-6:
		across = heard.normal.cross(Vector3.RIGHT if absf(heard.normal.x) < 0.9 else Vector3.FORWARD)
	across = across.normalized()
	var other := heard.normal.cross(across).normalized()
	var middle := heard.place - head
	for layer in LAYERS:
		var share := 1.0 - float(layer) / float(LAYERS)
		var extent := heard.extent * lerpf(INNER_EXTENT, 1.0, share)
		var deep := heard.along * heard.doubt * share
		var corners := PackedVector2Array()
		for a: float in [-1.0, 1.0]:
			for b: float in [-1.0, 1.0]:
				for c: float in [-1.0, 1.0]:
					corners.append(place.call(middle + (across * a + other * b) * extent + deep * c))
		var hull := Geometry2D.convex_hull(corners)
		if hull.size() >= 4:  # Closed: three corners and the first again.
			hull.resize(hull.size() - 1)
			shapes.append(hull)
	return shapes


## Draws the band (layers()) on `canvas`.
static func draw(canvas: CanvasItem, heard: Listening.Heard, head: Vector3, place: Callable) -> void:
	var colour := StationTheme.faded(COLOUR, LAYER_ALPHA)
	for shape in layers(heard, head, place):
		canvas.draw_colored_polygon(shape, colour)
