## The flat-render tool's pictures (tools/screenshot/flat.sh, #218): a
## Station's pair of panels laid flat, face on, as their viewports draw them
## (not in the room), and that beside the prototype's own picture, so the two
## designs can be compared at one size. Plain image work, tested in
## test/flat_pair_test.gd; flat.gd takes the panels' pictures from a staged
## Habitat.
class_name FlatPair
extends RefCounted

## The ground the panels lie on: the panel prototypes' page.
const GROUND := Color("06080a")
## The margin round a picture and the band between the prototype and the
## game, in the pictures' pixels.
const MARGIN_PX := 24
const BAND_PX := 32
## The band's rule, faint, so the eye reads two pictures.
const RULE := Color("24313a")


## A pair laid flat: the left panel's picture and the right's side by side,
## `gap_px` apart and their tops level, on the ground with a margin; the
## right is left out when null (a Station with one screen).
static func pair(left: Image, right: Image, gap_px: int) -> Image:
	var wide := left.get_width() + (gap_px + right.get_width() if right else 0)
	var high := maxi(left.get_height(), right.get_height() if right else 0)
	var picture := _ground(wide + 2 * MARGIN_PX, high + 2 * MARGIN_PX)
	_put(picture, left, Vector2i(MARGIN_PX, MARGIN_PX))
	if right:
		_put(picture, right, Vector2i(MARGIN_PX + left.get_width() + gap_px, MARGIN_PX))
	return picture


## The gap between a pair's panels in their pictures' pixels: the gap in the
## room (GimballedStation.PAIR_GAP) at the scale a panel `panel_px` high is
## drawn at.
static func gap_px(panel_px: int) -> int:
	return roundi(GimballedStation.PAIR_GAP / GimballedStation.pair_panel_size(0).y * panel_px)


## The prototype's picture over the game's, both as wide as the game's (the
## prototype's scaled to it), a band with a rule between them; the game's
## alone when the prototype is null.
static func side_by_side(prototype: Image, game: Image) -> Image:
	if prototype == null:
		return game
	var wide := game.get_width()
	var scaled := prototype.duplicate() as Image
	scaled.convert(Image.FORMAT_RGBA8)
	var high := roundi(float(prototype.get_height()) * wide / prototype.get_width())
	scaled.resize(wide, high, Image.INTERPOLATE_LANCZOS)
	var picture := _ground(wide, high + BAND_PX + game.get_height())
	_put(picture, scaled, Vector2i.ZERO)
	picture.fill_rect(Rect2i(MARGIN_PX, high + BAND_PX / 2, wide - 2 * MARGIN_PX, 1), RULE)
	_put(picture, game, Vector2i(0, high + BAND_PX))
	return picture


static func _ground(wide: int, high: int) -> Image:
	var picture := Image.create_empty(wide, high, false, Image.FORMAT_RGBA8)
	picture.fill(GROUND)
	return picture


static func _put(on: Image, picture: Image, at: Vector2i) -> void:
	var source := picture
	if source.get_format() != Image.FORMAT_RGBA8:
		source = picture.duplicate() as Image
		source.convert(Image.FORMAT_RGBA8)
	on.blit_rect(source, Rect2i(Vector2i.ZERO, source.get_size()), at)
