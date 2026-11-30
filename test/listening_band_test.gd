# Listening's look on the scope (ListeningBand, #243): a soft band where the
# Boundary heard may lie, narrowing as the vessel closes. Relationships only.
extends GdUnitTestSuite


## What listening hears of a level Boundary `metres` below a Head diving
## straight down, cutting as hard as it can through rock that carries sound
## well.
func _heard(metres: float) -> Listening.Heard:
	var listening := Listening.new()
	listening.hear(1.0, 0.9, Vector3.ZERO, Vector3.DOWN, metres, Vector3.UP, 0.3, 7)
	return listening.heard()


## The section's place: onward to the right, depth down.
func _section(offset: Vector3) -> Vector2:
	return ScanDisplay.section_place(offset, 0.0)


func _height(shape: PackedVector2Array) -> float:
	var top := INF
	var bottom := -INF
	for at in shape:
		top = minf(top, at.y)
		bottom = maxf(bottom, at.y)
	return bottom - top


func test_nothing_heard_draws_nothing() -> void:
	var nothing := Listening.new().heard()

	assert_array(ListeningBand.layers(nothing, Vector3.ZERO, _section)).is_empty()


func test_the_band_narrows_as_the_vessel_closes() -> void:
	var far := ListeningBand.layers(_heard(120.0), Vector3.ZERO, _section)
	var near := ListeningBand.layers(_heard(30.0), Vector3.ZERO, _section)

	assert_array(far).is_not_empty()
	assert_array(near).is_not_empty()
	assert_float(_height(near[0])).is_less(_height(far[0]))


func test_the_band_is_softest_at_its_edges() -> void:
	var layers := ListeningBand.layers(_heard(80.0), Vector3.ZERO, _section)

	assert_int(layers.size()).is_greater(1)
	for i in range(1, layers.size()):
		assert_float(_height(layers[i])).is_less(_height(layers[i - 1]))


func test_the_band_lies_where_the_boundary_is_heard() -> void:
	var heard := _heard(80.0)
	var outer := ListeningBand.layers(heard, Vector3.ZERO, _section)[0]

	assert_bool(Geometry2D.is_point_in_polygon(_section(heard.place), outer)).is_true()
	assert_bool(Geometry2D.is_point_in_polygon(_section(Vector3.ZERO), outer)).is_false()
