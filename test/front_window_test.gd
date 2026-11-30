# The windows fore and aft and the front window's view (#181): a ring of window
# in each end cap; the plasma as a live gauge (steady in the Band, flaring more and
# brighter out of it, hot spots for the Head's wear, a flash and dark when
# lost, a pink flash on a relight); the funnel's melt cooling once the Head
# stops cutting; the windows darkening in a Glide and open at Quiet Ship; and
# the room's light following the plasma, the melt and Quiet Ship.
# Read through PlasmaLook, EndWindow and FrontWindow, never pixels.
# Relationships, never tuned values.
extends GdUnitTestSuite

const Habitat := preload("res://view/habitat.gd")
const STEP := 1.0 / 60.0


## A dive under way in plain rock at full power, ACTIVE cancelling the Wobble,
## with a look stepped through it.
func _under_way(look: PlasmaLook, seconds := 20.0) -> DiveSimulation:
	var sim := DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock()))
	sim.set_power(1.0)
	DiveTestKit.cancel_wobble(sim)
	_run(sim, look, seconds)
	return sim


func _run(sim: DiveSimulation, look: PlasmaLook, seconds: float, step := 0.1) -> void:
	for i in int(seconds / step):
		sim.advance(step)
		look.step(sim)


## ACTIVE's amplitude set `bands` Bands of Residual wide of the Wobble.
func _out_by(sim: DiveSimulation, bands: float) -> void:
	DiveTestKit.tune(sim, DiveSimulation.CHANNEL_ACTIVE,
			DiveTestKit.wobble(sim) + Vector2(0.0, bands * sim.band()))
	sim.advance(0.05)


func _staged(seconds: float, commands: Array) -> Node3D:
	var args := ["--look", "cockpit", "--time", str(seconds), "--out", "unused.png"]
	for command: String in commands:
		args.append_array(["--do", command])
	return DiveTestKit.staged_shot(self, args)


func _brightness(c: Color) -> float:
	return maxf(c.r, maxf(c.g, c.b))


# --- The windows -------------------------------------------------------------

func test_both_end_caps_have_a_ring_of_window_round_the_bore() -> void:
	var habitat := DiveTestKit.staged_habitat(self)
	var windows: Array[EndWindow] = habitat.end_windows()

	assert_int(windows.size()).is_equal(2)
	assert_float(windows[0].position.z).is_equal_approx(-Habitat.LENGTH / 2.0, 1e-4)
	assert_float(windows[1].position.z).is_equal_approx(Habitat.LENGTH / 2.0, 1e-4)
	for window in windows:
		assert_float(window.inner_radius()).is_greater(Habitat.BORE_RADIUS)
		assert_float(window.outer_radius()).is_less(Habitat.OUTER_RADIUS)
		# Wide: most of the way from the Bore to the wall.
		assert_float(window.outer_radius() - window.inner_radius()).is_greater(
				(Habitat.OUTER_RADIUS - Habitat.BORE_RADIUS) / 2.0)


func test_in_a_glide_the_windows_darken_and_clear_again_after() -> void:
	var crawling := _staged(5.0, ["0 set_power 0.5"])
	var gliding := _staged(5.0, ["1 plot_glide 400", "1 start_glide"])
	var after := _staged(12.0, ["1 plot_glide 150", "1 start_glide"])

	assert_float(EndWindow.filter(crawling.simulation())).is_equal(0.0)
	assert_float(EndWindow.filter(gliding.simulation())).is_greater(0.0)
	assert_float(EndWindow.passes(gliding.simulation())).is_less(EndWindow.passes(crawling.simulation()))
	assert_float(EndWindow.filter(after.simulation())).is_equal(0.0)


func test_at_quiet_ship_the_windows_stay_open() -> void:
	var quiet := _staged(30.0, ["0 set_power 1", "20 set_quiet_ship true"])

	assert_bool(quiet.simulation().quiet_ship()).is_true()
	assert_float(EndWindow.filter(quiet.simulation())).is_equal(0.0)


# --- The plasma ------------------------------------------------------------

func test_with_the_residual_in_the_band_the_plasma_glows_steady_without_flares() -> void:
	var look := PlasmaLook.new()
	var sim := _under_way(look)

	assert_bool(sim.out_of_band()).is_false()
	assert_str(look.state(sim)).is_equal(PlasmaLook.STEADY)
	assert_float(look.glow(sim)).is_greater(0.0)
	assert_float(PlasmaLook.flares(sim)).is_equal(0.0)


func test_the_further_out_of_the_band_the_more_it_flares_and_the_brighter_the_plasma() -> void:
	var steady_look := PlasmaLook.new()
	var steady := _under_way(steady_look)
	var out_look := PlasmaLook.new()
	var out := _under_way(out_look)
	_out_by(out, 1.5)
	var far_look := PlasmaLook.new()
	var far := _under_way(far_look)
	_out_by(far, 4.0)

	assert_str(out_look.state(out)).is_equal(PlasmaLook.FLARING)
	assert_float(PlasmaLook.flares(out)).is_greater(PlasmaLook.flares(steady))
	assert_float(PlasmaLook.flares(far)).is_greater(PlasmaLook.flares(out))
	assert_float(out_look.glow(out)).is_greater(steady_look.glow(steady))
	assert_float(far_look.glow(far)).is_greater(out_look.glow(out))


func test_the_wobble_shimmers_the_edge_and_nothing_does_in_a_glide() -> void:
	var look := PlasmaLook.new()
	var sim := _under_way(look)
	var crawling := PlasmaLook.shimmer(sim)
	var gliding: DiveSimulation = _staged(5.0, ["1 plot_glide 400", "1 start_glide"]).simulation()

	assert_float(crawling.y).is_greater(0.0)
	assert_float(PlasmaLook.shimmer(gliding).y).is_equal(0.0)


func test_head_wear_leaves_hot_spots_on_the_wall() -> void:
	var fresh := _under_way(PlasmaLook.new())
	var worn := _under_way(PlasmaLook.new())
	worn.set_power(0.0)
	DiveTestKit.wear_head_gently(worn, 0.3)

	assert_float(PlasmaLook.hot_spots(fresh)).is_equal(0.0)
	assert_float(PlasmaLook.hot_spots(worn)).is_greater(PlasmaLook.hot_spots(fresh))


func test_a_lost_plasma_flashes_then_goes_dark() -> void:
	var look := PlasmaLook.new()
	var sim := DiveTestKit.heating(0.5, 1.0)
	_run(sim, look, 5.0)
	var lit := look.plasma_light(sim)
	DiveTestKit.strand(sim)
	look.step(sim)
	var flash := look.plasma_light(sim)
	_run(sim, look, 5.0)

	assert_bool(sim.plasma_lost()).is_true()
	assert_str(look.state(sim)).is_equal(PlasmaLook.LOST)
	assert_float(_brightness(flash)).is_greater(_brightness(lit))
	assert_float(look.glow(sim)).is_equal(0.0)
	assert_float(_brightness(look.plasma_light(sim))).is_less(_brightness(lit) / 10.0)


func test_a_dive_that_starts_dark_has_no_flash() -> void:
	var look := PlasmaLook.new()
	var sim := Scenario.first_dive().start()
	sim.start_dark(0.3)
	look.step(sim)

	assert_bool(sim.plasma_lost()).is_true()
	assert_float(look.lost_flash(sim)).is_equal(0.0)


func test_a_relight_is_a_pink_flash_and_the_plasma_settles_into_its_glow() -> void:
	var look := PlasmaLook.new()
	# Started dark, sealed in deep in the granite, on a Head barely worn.
	var layout := Scenario.first_dive().layout
	var sim := DiveSimulation.new(layout)
	sim.start_below(layout.boundary_depths()[1] + 50.0)
	sim.start_dark(0.05)
	_run(sim, look, 5.0)
	assert_bool(sim.stranded()).is_true()
	sim.relight()
	DiveTestKit.run_until(sim, &"relight_result", 1.0, [], 0.05)
	look.step(sim)
	var flash := look.relight_flash(sim)
	var rising := look.glow(sim)
	_run(sim, look, 10.0)

	assert_bool(sim.plasma_lost()).is_false()
	assert_float(flash).is_greater(0.5)
	var pink := look.plasma_light(sim)
	assert_float(look.relight_flash(sim)).is_less(flash / 10.0)
	assert_float(look.glow(sim)).is_greater(rising)
	assert_float(pink.r).is_greater(pink.g)
	assert_float(pink.b).is_greater(pink.g)


# --- The funnel --------------------------------------------------------------

func test_the_funnel_is_hottest_while_the_head_cuts_and_cools_once_it_stops() -> void:
	var look := PlasmaLook.new()
	var sim := _under_way(look)
	var cutting := look.melt_kelvin(sim)
	sim.set_quiet_ship(true)
	_run(sim, look, 10.0)
	var cooling := look.melt_kelvin(sim)
	_run(sim, look, 30.0)

	assert_bool(PlasmaLook.cutting(sim)).is_false()
	assert_float(cooling).is_less(cutting)
	assert_float(look.melt_kelvin(sim)).is_less(cooling)
	assert_float(look.melt_radiance(sim)).is_less(1.0)


func test_before_the_head_cuts_the_funnel_is_cold() -> void:
	var look := PlasmaLook.new()
	var sim := Scenario.first_dive().start()
	sim.advance(0.1)
	look.step(sim)

	assert_float(look.melt_kelvin(sim)).is_less(PlasmaLook.MELT_K / 2.0)


# --- The room's light -------------------------------------------------------

func test_the_window_lights_the_room_violet_while_the_head_cuts() -> void:
	var habitat := _staged(20.0, ["0 set_power 1", "0 set_autopilot reactor true"])
	var light: Color = habitat.front_window().room_light()

	assert_float(_brightness(light)).is_greater(0.0)
	# Pink-violet: red and blue over green.
	assert_float(light.b).is_greater(light.g)


func test_the_room_light_follows_the_plasma_the_melt_and_quiet_ship() -> void:
	var crawling := _staged(20.0, ["0 set_power 1", "0 set_autopilot reactor true"])
	var quiet := _staged(60.0, ["0 set_power 1", "0 set_autopilot reactor true", "20 set_quiet_ship true"])
	var gliding := _staged(5.0, ["1 plot_glide 400", "1 start_glide"])
	var worse := _staged(20.0, ["0 set_power 1", "0 set_attended reactor true", "0 select_channel active",
			"0 tune_amplitude 3"])

	var crawl_light: Color = crawling.front_window().room_light()
	var quiet_light: Color = quiet.front_window().room_light()
	var glide_light: Color = gliding.front_window().room_light()
	assert_float(_brightness(quiet_light)).is_less(_brightness(crawl_light))
	assert_float(_brightness(glide_light)).is_less(_brightness(crawl_light))
	assert_bool(worse.simulation().out_of_band()).is_true()
	assert_float(_brightness(worse.front_window().room_light())).is_greater(_brightness(crawl_light))
	# At Quiet Ship the lamps are at their minimum, the window open.
	assert_float(HabitatLights.lit_share(quiet.simulation())).is_less(HabitatLights.lit_share(crawling.simulation()))
	assert_float(EndWindow.filter(quiet.simulation())).is_equal(0.0)


func test_a_staged_moment_through_the_window_repeats() -> void:
	var commands := ["0 set_power 1", "10 set_attended reactor true", "10 select_channel active", "10 tune_amplitude 3"]
	var one: Node3D = _staged(15.0, commands)
	var two: Node3D = _staged(15.0, commands)

	assert_that(one.front_window().room_light()).is_equal(two.front_window().room_light())
	assert_float(one.front_window().look().melt_kelvin(one.simulation())).is_equal(
			two.front_window().look().melt_kelvin(two.simulation()))


# The room at Quiet Ship (#214, design 25): the window open, the lamps at their
# dim blue, and the plasma at idle colouring the room far less than under way:
# its light through the window under the dim lamps', and all the room's light
# together blue. Under way the plasma's pink-violet and the white lamps make
# it redder than blue.
func test_at_quiet_ship_the_room_reads_dim_blue_and_under_way_it_does_not() -> void:
	var quiet := _staged(60.0, ["0 set_power 1", "0 set_autopilot reactor true", "20 set_quiet_ship true"])
	var crawling := _staged(20.0, ["0 set_power 1", "0 set_autopilot reactor true"])
	assert_float(EndWindow.filter(quiet.simulation())).is_equal(0.0)

	var lamps := Color(0.0, 0.0, 0.0)
	for lamp in quiet.room_lights()._lamps:
		lamps += lamp.light_color * lamp.light_energy
	var plasma := _lit_by(quiet.front_window())
	assert_float(_brightness(plasma)).is_less(_brightness(lamps))
	var quiet_light := _lit_by(quiet)
	assert_float(quiet_light.b).is_greater(quiet_light.r)
	assert_float(quiet_light.b).is_greater(quiet_light.g)
	var crawl_light := _lit_by(crawling)
	assert_float(crawl_light.r).is_greater(crawl_light.b)
	assert_float(_brightness(plasma)).is_less(_brightness(_lit_by(crawling.front_window())) / 5.0)


# Every light under a node now, each its colour times its energy, summed.
func _lit_by(node: Node) -> Color:
	var total := Color(0.0, 0.0, 0.0)
	for light: OmniLight3D in node.find_children("*", "OmniLight3D", true, false):
		if light.visible:
			total += Color(light.light_color.r, light.light_color.g, light.light_color.b) * light.light_energy
	return total
