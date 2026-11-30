## Where the words go on Navigation's scan display (#151): each label is put
## at the first of its candidate places that lies wholly inside its area and
## clear of every label put before it and of every marker blocked out, or
## left out when none is clear. Clear means off the scan's own marks too
## (avoid(): its points and Boundaries, #173), unless the label must show (a
## title, the scope's range) and no place off them is clear. A pane places
## its labels in the order they matter (its title first, then its range, the rock's names, its other
## scale words, the targets' names), so a lesser label gives way to a greater and no two ever
## overlap. Each is drawn on a faint backdrop, so the points never hide it.
## Plain: knows nothing of the simulation or the views.
class_name ScanLabels
extends RefCounted

## Clear room kept round every label and marker, pixels.
const PAD_PX := 1.0
## How opaque a label's backdrop is.
const BACKDROP_ALPHA := 0.7
## A label's box, as shares of its font size: from its baseline up to the
## top of a capital, and in all down to the foot of a descender (the letters, not
## the font's line spacing, so lines a font size apart do not overlap).
const CAP_SHARE := 0.76
const LINE_SHARE := 1.0
## The scan's marks labels keep off are kept as a grid of cells this many
## pixels square, each set when a mark lies in it, so a label's places are
## checked against thousands of points cheaply: a row of cells is bits in
## words of CELLS_A_WORD, so a box tests a word at a time.
const DATA_CELL_PX := 4.0
const CELLS_A_WORD := 32

var _within: Rect2
var _font_size: int
## The face the labels are written in: the fallback font, or a pair's
## (StationTheme.font(), #197).
var font: Font = ThemeDB.fallback_font
var _boxes: Array[Rect2] = []
var _texts := PackedStringArray()
var _colours: Array[Color] = []
var _sizes: Array[int] = []
var _markers: Array[Rect2] = []
var _over_data: Array[bool] = []
var _data := PackedInt64Array()
var _words := 0
var _columns := 0
var _rows := 0
var _data_radius := 0.0


## Labels inside `within` (the area's own pixels), written this size
## unless a label is given its own.
func _init(within: Rect2, font_size: int) -> void:
	_within = within
	_font_size = font_size


## How wide a label is, pixels.
func width(text: String, font_size := 0) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			font_size if font_size > 0 else _font_size).x


## The box a label covers written with its baseline starting at `at`.
func box_at(at: Vector2, text: String, font_size := 0) -> Rect2:
	var points := font_size if font_size > 0 else _font_size
	return Rect2(at.x, at.y - points * CAP_SHARE, width(text, points), points * LINE_SHARE)


## Keeps every label off this rectangle (a marker: the vessel, the aim).
func block(rect: Rect2) -> void:
	_markers.append(rect)


## Keeps every label off the scan's own marks at these places (the area's
## pixels: its points, its Boundaries), each `radius` pixels round, unless it
## must show and nowhere off them is clear (place()'s `must`).
func avoid(places: PackedVector2Array, radius: float) -> void:
	if _data.is_empty():
		_columns = maxi(ceili(_within.size.x / DATA_CELL_PX), 1)
		_rows = maxi(ceili(_within.size.y / DATA_CELL_PX), 1)
		_words = ceili(float(_columns) / CELLS_A_WORD)
		_data.resize(_words * _rows)
	_data_radius = maxf(_data_radius, radius)
	# A cell a mark: a label's box is grown by the radius as it is checked.
	# Plain arithmetic, no calls: a full cloud is thousands of marks a redraw.
	var left := _within.position.x
	var top := _within.position.y
	var per_px := 1.0 / DATA_CELL_PX
	for at in places:
		var column := floori((at.x - left) * per_px)
		var row := floori((at.y - top) * per_px)
		if column >= 0 and row >= 0 and column < _columns and row < _rows:
			var word := row * _words + column / CELLS_A_WORD
			_data[word] = _data[word] | (1 << (column % CELLS_A_WORD))


## The scan's marks as avoid() has kept them, for use_grid() in a set of
## labels laid out again over the same marks.
func grid() -> Dictionary:
	return {data = _data, words = _words, columns = _columns, rows = _rows, radius = _data_radius}


## Keeps every label off the marks of a grid() of the same area.
func use_grid(kept: Dictionary) -> void:
	_data = kept.data
	_words = kept.words
	_columns = kept.columns
	_rows = kept.rows
	_data_radius = kept.radius


## True when a box lies over any of the scan's marks avoid() was given.
func over_data(box: Rect2) -> bool:
	if _data.is_empty():
		return false
	var from := _cell(box.position - Vector2.ONE * _data_radius)
	var to := _cell(box.end + Vector2.ONE * _data_radius)
	var first := maxi(from.x, 0)
	var last := mini(to.x, _columns - 1)
	if first > last:
		return false
	for row in range(maxi(from.y, 0), mini(to.y, _rows - 1) + 1):
		for word in range(first / CELLS_A_WORD, last / CELLS_A_WORD + 1):
			var low := maxi(first - word * CELLS_A_WORD, 0)
			var high := mini(last - word * CELLS_A_WORD, CELLS_A_WORD - 1)
			var mask := ((1 << (high - low + 1)) - 1) << low
			if _data[row * _words + word] & mask != 0:
				return true
	return false


func _cell(at: Vector2) -> Vector2i:
	return Vector2i(((at - _within.position) / DATA_CELL_PX).floor())


## Puts a label at the first of `candidates` (each where its baseline
## starts) that is inside the area, clear and off the scan's marks; true when
## one was. A label that `must` show (a title, a scale the pane cannot lose)
## goes, when no place is off the marks, at the first that is otherwise clear.
func place(text: String, candidates: Array, colour: Color, font_size := 0, must := false) -> bool:
	for at: Vector2 in candidates:
		var box := box_at(at, text, font_size)
		if clear(box) and not over_data(box):
			_keep(box, text, colour, font_size, false)
			return true
	if must:
		for at: Vector2 in candidates:
			var box := box_at(at, text, font_size)
			if clear(box):
				_keep(box, text, colour, font_size, true)
				return true
	return false


func _keep(box: Rect2, text: String, colour: Color, font_size: int, over: bool) -> void:
	_boxes.append(box)
	_texts.append(text)
	_colours.append(colour)
	_sizes.append(font_size if font_size > 0 else _font_size)
	_over_data.append(over)


## True when a label's box lies wholly inside the area, off every marker and
## every label already placed.
func clear(box: Rect2) -> bool:
	if not _within.encloses(box):
		return false
	var padded := box.grow(PAD_PX)
	for other in _boxes:
		if padded.intersects(other):
			return false
	for marker in _markers:
		if padded.intersects(marker):
			return false
	return true


## The boxes of the labels placed, in the order placed.
func boxes() -> Array[Rect2]:
	return _boxes.duplicate()


## The labels placed, in the same order as boxes().
func texts() -> PackedStringArray:
	return _texts.duplicate()


## Whether each label placed lies over the scan's marks (a must, with
## nowhere else clear), in the same order as boxes().
func over_scan() -> Array[bool]:
	return _over_data.duplicate()


## The markers labels are kept off.
func markers() -> Array[Rect2]:
	return _markers.duplicate()


## Draws every label placed, each on its backdrop.
func draw(canvas: CanvasItem) -> void:
	var backdrop := StationTheme.faded(StationTheme.SCREEN_COLOUR, BACKDROP_ALPHA)
	for i in _boxes.size():
		canvas.draw_rect(_boxes[i].grow(PAD_PX), backdrop)
		canvas.draw_string(font, _boxes[i].position + Vector2(0.0, _sizes[i] * CAP_SHARE), _texts[i],
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, _sizes[i], _colours[i])
