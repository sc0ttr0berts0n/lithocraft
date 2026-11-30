# The flat-render tool's pictures (#218, tools/screenshot/flat.sh): a pair laid
# flat side by side, and under its prototype's picture at the same width.
extends GdUnitTestSuite


func _plain(wide: int, high: int, colour: Color) -> Image:
	var picture := Image.create_empty(wide, high, false, Image.FORMAT_RGBA8)
	picture.fill(colour)
	return picture


func test_a_pair_lies_side_by_side_left_then_right_with_the_gap_between() -> void:
	var left := _plain(60, 40, Color.RED)
	var right := _plain(50, 40, Color.BLUE)
	var flat := FlatPair.pair(left, right, 7)

	assert_int(flat.get_width()).is_greater(left.get_width() + right.get_width() + 7)
	var row := FlatPair.MARGIN_PX + 20
	assert_that(flat.get_pixel(FlatPair.MARGIN_PX + 1, row)).is_equal(Color.RED)
	assert_that(flat.get_pixel(FlatPair.MARGIN_PX + 60 + 3, row)).is_equal(FlatPair.GROUND)
	assert_that(flat.get_pixel(FlatPair.MARGIN_PX + 67 + 1, row)).is_equal(Color.BLUE)


func test_the_gap_grows_with_the_scale_the_panels_are_drawn_at() -> void:
	assert_int(FlatPair.gap_px(960)).is_greater(FlatPair.gap_px(480))
	assert_int(FlatPair.gap_px(480)).is_greater(0)


func test_the_prototype_lies_over_the_game_scaled_to_its_width() -> void:
	var game := _plain(200, 100, Color.GREEN)
	var prototype := _plain(100, 40, Color.RED)
	var both := FlatPair.side_by_side(prototype, game)

	assert_int(both.get_width()).is_equal(game.get_width())
	assert_that(both.get_pixel(100, 40)).is_equal(Color.RED)
	assert_that(both.get_pixel(100, both.get_height() - 1)).is_equal(Color.GREEN)
	assert_int(both.get_height()).is_greater(game.get_height() + 80)


func test_with_no_prototype_the_game_stands_alone() -> void:
	var game := _plain(20, 10, Color.GREEN)
	assert_object(FlatPair.side_by_side(null, game)).is_same(game)
