# The density palette (#175, #214): its chips told apart at a glance, and a
# faint fill on the scan display still the colour of its chip. Asserts
# relationships between the chips, never the colours themselves (ADR 0001).
extends GdUnitTestSuite

## Each chip's density: the middle of its band, or past the end ones' edges.
var _densities: Array[float] = []


func before_test() -> void:
	_densities.clear()
	var edges := DensityPalette.EDGES
	_densities.append(edges[0] - 0.1)
	for i in edges.size() - 1:
		_densities.append((edges[i] + edges[i + 1]) / 2.0)
	_densities.append(edges[-1] + 0.1)


func test_each_chip_is_lighter_than_the_looser_one_before_it() -> void:
	for i in range(1, DensityPalette.chips()):
		assert_float(DensityPalette.colour(_densities[i]).ok_hsl_l) \
				.override_failure_message("chip %d is no lighter than chip %d" % [i, i - 1]) \
				.is_greater(DensityPalette.colour(_densities[i - 1]).ok_hsl_l)


func test_neighbouring_chips_are_told_apart_as_well_as_any_other_neighbours() -> void:
	# Evenly spread: no run of the strip crowds its chips together, as the
	# middle once did (tan, rose and mauve at one lightness).
	var steps: Array[float] = []
	for i in range(1, DensityPalette.chips()):
		steps.append(_oklab(DensityPalette.colour(_densities[i])).distance_to(
				_oklab(DensityPalette.colour(_densities[i - 1]))))
	var mean := 0.0
	for step in steps:
		mean += step / steps.size()
	for i in steps.size():
		assert_float(steps[i]).override_failure_message("chips %d and %d crowd together" % [i, i + 1]) \
				.is_greater(mean * 0.75)


func test_a_faint_fill_on_a_backdrop_keeps_its_chips_hue_and_is_dimmer_as_it_is_fainter() -> void:
	var backdrop := StationTheme.SCREEN_COLOUR
	for density in _densities:
		var chip := DensityPalette.colour(density)
		var sure := DensityPalette.colour(density, 0.5, backdrop)
		var unsure := DensityPalette.colour(density, 0.1, backdrop)
		for faint: Color in [sure, unsure]:
			assert_float(faint.a).is_equal(1.0)
			assert_float(absf(angle_difference(TAU * faint.ok_hsl_h, TAU * chip.ok_hsl_h))) \
					.override_failure_message("%.2f g/cm3 drifts off its chip's hue" % density).is_less(0.1)
		assert_float(sure.ok_hsl_l).is_less(chip.ok_hsl_l)
		assert_float(unsure.ok_hsl_l).is_less(sure.ok_hsl_l)
		assert_float(unsure.ok_hsl_l).is_greater(backdrop.ok_hsl_l)


func test_with_no_density_the_fill_is_clear_on_a_backdrop_too() -> void:
	assert_float(DensityPalette.colour(NAN, 0.5, StationTheme.SCREEN_COLOUR).a).is_equal(0.0)


# A colour in Oklab (lightness, green-red, blue-yellow), where distance
# follows how different two colours look.
static func _oklab(colour: Color) -> Vector3:
	var linear := colour.srgb_to_linear()
	var l := pow(0.4122214708 * linear.r + 0.5363325363 * linear.g + 0.0514459929 * linear.b, 1.0 / 3.0)
	var m := pow(0.2119034982 * linear.r + 0.6806995451 * linear.g + 0.1073969566 * linear.b, 1.0 / 3.0)
	var s := pow(0.0883024619 * linear.r + 0.2817188376 * linear.g + 0.6299787005 * linear.b, 1.0 / 3.0)
	return Vector3(0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
			1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
			0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)
