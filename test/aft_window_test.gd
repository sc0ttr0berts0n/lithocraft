# The aft window (#182): the Tail melts the Column as it leaves and the
# spinner winds the melt onto the tunnel wall as a spiral bead, orange at the
# Tail fading to dark glass behind, so no Column remains behind the Tail; dense
# rock fills the tunnel with the melt instead; in a Glide no bead is laid and
# the jet leaves the Tail with shock diamonds.
# Read through AftLook and AftWindow, never pixels. Relationships, never
# tuned values.
extends GdUnitTestSuite

const Habitat := preload("res://view/habitat.gd")
const STEP := 0.1


## A dive under way at full power in rock of this porosity (glass-lined
## behind above the seal porosity, sealed below), ACTIVE cancelling the
## Wobble, with a look stepped through it.
func _under_way(look: AftLook, seconds: float, porosity := 0.3) -> DiveSimulation:
	var sim := DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock(2.0, 2.0, porosity)))
	sim.set_power(1.0)
	DiveTestKit.cancel_wobble(sim)
	_run(sim, look, seconds)
	return sim


func _run(sim: DiveSimulation, look: AftLook, seconds: float) -> void:
	for i in int(seconds / STEP):
		sim.advance(STEP)
		look.step(sim)


## Long enough under way that the Tail has left tunnel behind it.
func _past_the_tail(sim: DiveSimulation) -> bool:
	return AftLook.tail_at(sim) > AftLook.SEEN_M / 2.0


func _staged(seconds: float, commands: Array) -> Node3D:
	var args := ["--look", "crew", "--time", str(seconds), "--out", "unused.png"]
	for command: String in commands:
		args.append_array(["--do", command])
	return DiveTestKit.staged_shot(self, args)


func _brightness(c: Color) -> float:
	return maxf(c.r, maxf(c.g, c.b))


# --- The Column ends at the Tail ---------------------------------------------

func test_no_column_remains_behind_the_tail() -> void:
	var crawling := _staged(10.0, ["0 set_power 1"])
	var window: AftWindow = crawling.aft_window()

	# The Column's end shows in the Tail's chamber, melting, and nothing of it
	# reaches past the spinner into the tunnel.
	assert_bool(window.column_shown()).is_true()
	assert_bool(window.column_behind_tail()).is_false()
	assert_bool(AftLook.column_leaving(crawling.simulation())).is_true()


func test_the_rooms_tail_end_cap_is_the_simulations_tail_and_the_melt_begins_there() -> void:
	var crawling := _staged(10.0, ["0 set_power 1"])
	var sim: DiveSimulation = crawling.simulation()
	var tail_cap_z := Habitat.LENGTH / 2.0

	# One Tail: the room's end cap stands where the simulation's Tail is, the
	# Column in the Bore runs to it, and the Column's melt begins there.
	assert_float(Habitat.behind_head_at(tail_cap_z)).is_equal_approx(sim.vessel_length(), 0.001)
	assert_float(Habitat.column_z(sim.vessel_length())).is_equal_approx(tail_cap_z, 0.001)
	assert_float(crawling.aft_window().melt_begins_z()).is_equal_approx(tail_cap_z, 0.001)


func test_in_a_glide_there_is_no_column_at_the_tail_and_the_jet_shows() -> void:
	var gliding := _staged(5.0, ["1 plot_glide 400", "1 start_glide"])
	var crawling := _staged(5.0, ["0 set_power 1"])

	assert_bool(gliding.aft_window().column_shown()).is_false()
	assert_bool(gliding.aft_window().jet_shown()).is_true()
	assert_bool(crawling.aft_window().jet_shown()).is_false()


# --- The spinner and the bead ------------------------------------------------

func test_the_spinner_turns_as_the_tail_advances_and_stops_when_it_stops() -> void:
	var look := AftLook.new()
	var sim := _under_way(look, 10.0)
	var before := AftLook.spinner_turns(sim)
	var tail_before := AftLook.tail_at(sim)
	_run(sim, look, 0.1)
	var moved := AftLook.tail_at(sim) - tail_before

	assert_float(moved).is_greater(0.0)
	# One turn for each bead's width the Tail advances, so each turn lies
	# against the last.
	assert_float(fposmod(AftLook.spinner_turns(sim) - before, 1.0)).is_equal_approx(
			fposmod(moved / AftLook.BEAD_M, 1.0), 1e-3)

	sim.set_power(0.0)
	_run(sim, look, 10.0)
	var stopped := AftLook.spinner_turns(sim)
	_run(sim, look, 2.0)

	assert_float(sim.speed()).is_equal(0.0)
	assert_float(AftLook.spinner_turns(sim)).is_equal(stopped)


func test_the_bead_glows_at_the_tail_and_cools_to_dark_glass_behind() -> void:
	var look := AftLook.new()
	var sim := _under_way(look, 120.0)
	assert_bool(_past_the_tail(sim)).is_true()
	var at_tail := look.bead_kelvin(sim, 0.0)
	var near := look.bead_kelvin(sim, 2.0)
	var far := look.bead_kelvin(sim, AftLook.SEEN_M)

	assert_float(at_tail).is_greater(near)
	assert_float(near).is_greater(far)
	assert_float(AftLook.glow(at_tail)).is_greater(0.0)
	# Far enough behind it gives no light: dark glass.
	assert_float(AftLook.glow(far)).is_equal(0.0)


func test_stopped_the_column_end_and_the_bead_at_the_tail_cool() -> void:
	var look := AftLook.new()
	var sim := _under_way(look, 60.0)
	var end_leaving := look.column_end_kelvin(sim)
	var bead_leaving := look.bead_kelvin(sim, 0.0)
	sim.set_power(0.0)
	_run(sim, look, 30.0)

	assert_bool(AftLook.column_leaving(sim)).is_false()
	assert_float(look.column_end_kelvin(sim)).is_less(end_leaving)
	assert_float(look.bead_kelvin(sim, 0.0)).is_less(bead_leaving)


func test_in_dense_rock_the_melt_fills_the_tunnel_close_behind() -> void:
	var porous_look := AftLook.new()
	var porous := _under_way(porous_look, 120.0, 0.3)
	var dense_look := AftLook.new()
	var dense := _under_way(dense_look, 120.0, 0.05)
	assert_bool(_past_the_tail(dense)).is_true()

	assert_float(AftLook.fill_behind(AftLook.walls(porous, TunnelLook.new()))).is_equal(INF)
	assert_float(AftLook.fill_behind(AftLook.walls(dense, TunnelLook.new()))).is_less(AftLook.SEEN_M / 4.0)


# --- The Glide ---------------------------------------------------------------

func test_a_glide_lays_no_bead_and_its_jet_has_shock_diamonds_wider_the_harder_it_thrusts() -> void:
	var spinning_up: DiveSimulation = _staged(2.5, ["1 plot_glide 400", "1 start_glide"]).simulation()
	var full: DiveSimulation = _staged(5.0, ["1 plot_glide 400", "1 start_glide"]).simulation()
	var crawling: DiveSimulation = _staged(5.0, ["0 set_power 1"]).simulation()

	assert_bool(AftLook.column_leaving(full)).is_false()
	assert_float(full.glide_thrust()).is_greater(spinning_up.glide_thrust())
	assert_float(AftLook.mach(full)).is_greater(1.0)
	assert_float(AftLook.shock_cell_m(full)).is_greater(AftLook.shock_cell_m(spinning_up))
	assert_float(_brightness(AftLook.jet_light(full))).is_greater(_brightness(AftLook.jet_light(spinning_up)))
	assert_float(AftLook.shock_cell_m(crawling)).is_equal(0.0)
	assert_float(_brightness(AftLook.jet_light(crawling))).is_equal(0.0)


func test_after_a_glide_the_bead_starts_again_once_the_column_reaches_the_tail() -> void:
	var idle := _staged(12.0, ["1 plot_glide 150", "1 start_glide"])
	var crawling_on := _staged(60.0, ["1 plot_glide 150", "1 start_glide", "9 shift", "9 set_power 1"])

	# Halted at the idle, the Column melted by the Glide has not come back.
	assert_bool(AftLook.column_at_tail(idle.simulation())).is_false()
	assert_bool(idle.aft_window().column_shown()).is_false()
	# Crawled on past a vessel's length, it leaves through the Tail again,
	# with the Glide's rough wall behind.
	var sim: DiveSimulation = crawling_on.simulation()
	assert_bool(AftLook.column_leaving(sim)).is_true()
	assert_bool(AftLook.walls(sim, TunnelLook.new()).has(DiveSimulation.TUNNEL_ROUGH)).is_true()


# --- The light -----------------------------------------------------------------

func test_the_melt_lights_the_room_while_laid_and_less_once_cooled() -> void:
	var crawling := _staged(30.0, ["0 set_power 1"])
	var cooled := _staged(60.0, ["0 set_power 1", "20 set_power 0"])

	assert_float(_brightness(crawling.aft_window().room_light())).is_greater(
			_brightness(cooled.aft_window().room_light()))
