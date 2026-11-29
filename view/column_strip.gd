## The Column sliding through the Bore, drawn as a vertical strip: the Head end
## at the bottom, the Tail end at the top. Diving, fresh Column enters at the
## bottom and slides up toward the Tail.
##
## Every grain is pinned to its place along the path (DiveSimulation.distance()
## minus how far behind the Head it is), so the strip scrolls at exactly the
## simulation's speed() and a Boundary is seen to pass.
##
## Used twice: as the overlay readout, and inside a SubViewport as the texture
## of the Column in the Habitat's Bore (see habitat.gd), where the strip's
## width wraps round the Column and its height is the Bore's length.
##
## In the Bore it scrolls smoothly (#173, the play test's flicker): it draws on
## whole pixels only (snap_to_pixels), so every grain is drawn the same pixels
## each frame as it moves, and the part of a pixel left over is given to the
## Column's shader as shift(), which slides the texture by it; and it shows
## the Column between the simulation's last two steps (stepped(), interpolate),
## so it moves every frame on a screen that draws more often than the
## simulation steps.
class_name ColumnStrip
extends Control

## Of all the grains a band could hold, the share of its area they cover
## in solid rock. Porosity thins them out.
const GRAIN_COVER := 1.05
## How far off a feature's drawing a pick still finds it, metres: an aim from
## across the Habitat need not be exact.
const PICK_MARGIN_M := 0.08

## Scale of the Column on the strip.
@export var pixels_per_metre := 40.0
## Height of one band of grains along the path, in metres.
@export var cell_m := 0.25
## Size of one drawn grain, in metres (across, along the path).
@export var grain_m := Vector2(0.175, 0.125)
## How far behind the Head the strip's bottom edge is, in metres. 0 for a view
## from the Head; the Habitat sits some way back along the vessel.
@export var behind_head_m := 0.0
## Ruler, end labels and frame: on for the overlay readout, off in the Bore.
@export var show_readout := true
## Where round the Column every feature's middle lies, 0..1 of the strip's
## width, for a strip wrapped round the Column: the Habitat turns them to the
## Bore Station. -1 on a flat strip, where each keeps a place of its own.
@export var features_face := -1.0
## Draw on whole pixels and leave the rest of a pixel to the Column's shader
## (shift()): on in the Bore, off on the flat overlay strip.
@export var snap_to_pixels := false
## Show the Column between the simulation's last two steps, by how far the
## game is to its next step (get_physics_interpolation_fraction()). Only
## while the game runs its own physics steps: a tool or test that steps the
## Habitat by hand leaves it off, so what is drawn is the simulation's now.
var interpolate := false
## The material whose `shift` uniform carries shift() each frame, or null.
var shifted: ShaderMaterial

var sim: DiveSimulation

var _rng := RandomNumberGenerator.new()
## The grains of each band in view, built once and drawn each frame as one
## mesh (band index -> {medium, points, colours, indices}, in the band's own
## pixels): a band keeps its grains for as long as it is in the strip. What
## they were built for is in _built_for; a change of size or scale drops them.
var _bands := {}
var _built_for := []
## The simulation's distance() at its step before last and at its last
## (stepped()), NAN until it has stepped twice.
var _before_m := NAN
var _now_m := NAN


func _ready() -> void:
	clip_contents = true


func _process(_delta: float) -> void:
	queue_redraw()


## The simulation has stepped: the Habitat calls this after each advance().
func stepped() -> void:
	_before_m = _now_m
	_now_m = sim.distance()


## How far along the path the Column is shown now, metres: the simulation's
## distance(), or between its last two steps while interpolating.
func shown_distance() -> float:
	var now := sim.distance()
	if not interpolate or is_nan(_before_m) or _now_m != now:
		return now
	return lerpf(_before_m, _now_m, Engine.get_physics_interpolation_fraction())


## Path position of the strip's bottom edge as seen, metres.
func _seen_bottom_m() -> float:
	return shown_distance() - behind_head_m


## How far the strip is drawn below where it is seen, pixels (0 to 1): the
## part of a pixel the shader adds back (shift()); 0 unless snap_to_pixels.
func _snap_px() -> float:
	if not snap_to_pixels:
		return 0.0
	var px := _seen_bottom_m() * pixels_per_metre
	return px - floorf(px)


## Path position of the strip's bottom edge as drawn, metres: where it is
## seen, or the whole pixel under it when snapped (shift() makes up the rest).
func drawn_bottom_m() -> float:
	return _seen_bottom_m() - _snap_px() / pixels_per_metre


## How far up the strip the Column's shader moves the texture as it samples
## it, a share of the strip's height (v runs down it): the part of a pixel
## the strip, drawn on whole pixels, is behind where the Column is.
func shift() -> float:
	return _snap_px() / maxf(size.y, 1.0)


func _draw() -> void:
	if sim == null:
		return
	var width := size.x
	var height := size.y
	# Path position of the strip's bottom edge as drawn: on a whole pixel
	# when snapped, the rest given to the shader.
	var snap := _snap_px()
	var bottom_at := drawn_bottom_m()
	if shifted != null:
		shifted.set_shader_parameter(&"shift", shift())
	var visible_m := height / pixels_per_metre
	var cell_px := cell_m * pixels_per_metre
	# Bands are indexed by their fixed position along the path so they move
	# with the Column rather than with the screen.
	var first := floori((bottom_at - visible_m) / cell_m)
	var last := floori(bottom_at / cell_m)
	var built_for := [width, pixels_per_metre, cell_m, grain_m]
	if built_for != _built_for:
		_built_for = built_for
		_bands.clear()
	for k: int in _bands.keys():
		if k < first or k > last:
			_bands.erase(k)
	for k in range(first, last + 1):
		var along := k * cell_m
		var bottom := height - (bottom_at - along) * pixels_per_metre
		var rect := Rect2(0.0, bottom - cell_px, width, cell_px)
		if sim.column_absent(sim.distance() - along - cell_m * 0.5):
			continue  # A Glide melted the Column here: nothing to draw.
		var medium := sim.column_at(sim.distance() - along - cell_m * 0.5)
		draw_rect(rect, ColumnLook.matrix_colour(medium))
		_draw_grains(k, rect, medium)
		draw_set_transform(Vector2.ZERO)
	_draw_features(bottom_at, visible_m, snap)
	if show_readout:
		_draw_ruler(bottom_at, height)
		var font := get_theme_default_font()
		draw_string(font, Vector2(6.0, 16.0), "TAIL", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
		draw_string(font, Vector2(6.0, height - 6.0), "HEAD", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.7, 0.85, 1.0, 0.6), false, 2.0)


## Grains in one band: same places and minerals every frame for that band,
## drawn as one mesh moved to where the band is now. Leaves the draw transform
## at the band.
func _draw_grains(k: int, rect: Rect2, medium: Medium) -> void:
	var band: Dictionary = _bands.get(k, {})
	if band.is_empty() or band.medium != medium:
		band = _grains(k, rect.size, medium)
		_bands[k] = band
	if (band.indices as PackedInt32Array).is_empty():
		return
	draw_set_transform(rect.position)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), band.indices, band.points, band.colours)


## The grains of band k of this Medium, in a band this size in pixels: each a
## rectangle of two triangles, later ones over earlier.
func _grains(k: int, band_px: Vector2, medium: Medium) -> Dictionary:
	_rng.seed = hash(k)
	var grain_px := grain_m * pixels_per_metre
	var count := roundi(GRAIN_COVER * (1.0 - medium.porosity) * band_px.x * band_px.y / (grain_px.x * grain_px.y))
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	for i in count:
		var at := Vector2(_rng.randf() * band_px.x, _rng.randf() * band_px.y)
		var roll := _rng.randf()
		var colour: Color
		# A share of the speckle equal to the porosity is open pore.
		if _rng.randf() < medium.porosity:
			colour = ColumnLook.PORE_COLOUR
		else:
			colour = ColumnLook.mineral_colour(ColumnLook.grain_mineral(medium.composition, roll))
		var corner := points.size()
		points.append_array([at, at + Vector2(grain_px.x, 0.0), at + grain_px, at + Vector2(0.0, grain_px.y)])
		colours.append_array([colour, colour, colour, colour])
		indices.append_array([corner, corner + 1, corner + 2, corner, corner + 2, corner + 3])
	return {medium = medium, points = points, colours = colours, indices = indices}


## Features of interest pinned to their place along the path, so they slide
## past with the Column, with the Bore Station's marks round them. Features
## still in the Column outside the vessel are drawn too: the Column keeps them.
## `snap` is how far below where it is seen the strip is drawn, pixels.
func _draw_features(bottom_at: float, visible_m: float, snap: float) -> void:
	var observed := sim.observed_feature()
	for feature in sim.found_features():
		if sim.column_absent(sim.distance() - feature.at):
			continue
		var reach := feature.size_m * 2.0
		if feature.at < bottom_at - visible_m - reach or feature.at > bottom_at + reach:
			continue
		var box := feature_box(feature)
		box.position.y += snap
		# A box hanging over an edge of a wrapped strip carries on at the other
		# edge: the two are one line round the Column.
		var shifts := [0.0]
		if box.position.x < 0.0:
			shifts.append(size.x)
		if box.end.x > size.x:
			shifts.append(-size.x)
		for shift in shifts:
			draw_set_transform(Vector2(shift, 0.0))
			FeatureLook.draw(self, feature, box, pixels_per_metre)
			FeatureLook.draw_marks(self, feature, box, feature.id == observed)
		draw_set_transform(Vector2.ZERO)


## The rectangle a feature is seen in now, in the strip's own pixels (drawn
## up to a pixel lower when snapped, which shift() makes good): its middle on
## the row of the place the simulation gives it along the path
## (ColumnFeature.at), turned to features_face round the Column.
func feature_box(feature: ColumnFeature) -> Rect2:
	var behind_bottom := _seen_bottom_m() - feature.at
	return FeatureLook.bounds(feature, size.x, size.y - behind_bottom * pixels_per_metre,
			pixels_per_metre, features_face)


## The feature in the Column drawn at this place on a strip wrapped round it
## (#179, found from the Arm and clicked to lock on): `round_share` of the way
## round (0..1 of the strip's width) and `behind_head` metres behind the Head,
## with PICK_MARGIN_M to spare all round its drawing. Its id, the nearest if
## two are near, or -1 for none.
func feature_under(round_share: float, behind_head: float) -> int:
	var margin := PICK_MARGIN_M * pixels_per_metre
	var at := Vector2(fposmod(round_share, 1.0) * size.x,
			size.y - (behind_head - behind_head_m) * pixels_per_metre)
	var best := -1
	var nearest := INF
	for feature in sim.features_in_column():
		var box := feature_box(feature).grow(margin)
		for shift in [0.0, size.x, -size.x]:
			var there := at + Vector2(shift, 0.0)
			if box.has_point(there) and there.distance_to(box.get_center()) < nearest:
				nearest = there.distance_to(box.get_center())
				best = feature.id
	return best


## Ticks every metre along the path, moving with the Column.
func _draw_ruler(bottom_at: float, height: float) -> void:
	var font := get_theme_default_font()
	var metre := floori(bottom_at)
	while (bottom_at - metre) * pixels_per_metre < height:
		var y := height - (bottom_at - metre) * pixels_per_metre
		var long := metre % 5 == 0
		draw_line(Vector2(size.x - (14.0 if long else 7.0), y), Vector2(size.x, y), Color.WHITE, 1.0)
		if long:
			draw_string(font, Vector2(size.x - 50.0, y - 2.0), "%d m" % metre,
					HORIZONTAL_ALIGNMENT_RIGHT, 34.0, 11, Color.WHITE)
		metre -= 1
