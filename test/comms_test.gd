# Comms (#191): the seventh Station, the link split off the Bore Station, and
# its pair of panels (#198, the ribbon the developer picked): strips on the
# left (TRANSMISSION, QUEUE, LINK, MESSAGES; RESCUE and STORE while
# stranded), the selected one close up on the right. Read from the
# simulation and from the Habitat's panels.
extends GdUnitTestSuite

const Habitat := preload("res://view/habitat.gd")


## Test values only: porous rock over rock dense enough to seal the tunnel.
func _sealing() -> DiveSimulation:
	var porous := Medium.new(&"porous", 1.0, 3.0, 0.3, 300.0, 1.0, {&"quartz": 1.0}, 0.5)
	var dense := Medium.new(&"dense", 4.0, 3.0, 0.01, 300.0, 1.0, {&"feldspar": 1.0}, 0.5)
	var sim := DiveSimulation.new(MediumLayout.layered([[0.0, porous], [30.0, dense]]))
	sim.set_power(0.5)
	return sim


## Comms' view logic and its strips reading `sim`, off any Station.
func _strips(sim: DiveSimulation) -> CommsStrips:
	var comms := CommsStation.new()
	comms.sim = sim
	var strips: CommsStrips = auto_free(CommsStrips.new())
	strips.sim = sim
	strips.comms = comms
	return strips


## Comms' right panel reading `sim` with `strip` selected, at the right
## panel's size inside its frame, in the tree and laid out.
func _detail(sim: DiveSimulation, strip: StringName) -> CommsDetail:
	var comms := CommsStation.new()
	comms.sim = sim
	comms.selected_strip = strip
	var detail: CommsDetail = auto_free(CommsDetail.new())
	detail.sim = sim
	detail.comms = comms
	detail.theme = StationTheme.pair_theme()
	detail.size = Vector2(GimballedStation.PAIR_RIGHT_PX) - 2.0 * Vector2(StationTheme.PAIR_MARGIN, StationTheme.PAIR_MARGIN)
	add_child(detail)
	await DiveTestKit.laid_out(self)
	detail.refresh()
	await DiveTestKit.laid_out(self)
	return detail


## A dive whose surface control sends `text` as it begins, arrived.
func _with_message(text: String) -> DiveSimulation:
	var scenario := Scenario.new()
	scenario.layout = MediumLayout.uniform(DiveTestKit.rock())
	scenario.messages = [Scenario.Message.new(text, Scenario.always())]
	var sim := scenario.start()
	sim.set_power(0.5)
	var t := 0.0
	while sim.surface_messages().is_empty() and t < 600.0:
		sim.advance(0.5)
		t += 0.5
	assert_array(sim.surface_messages()).contains([text])
	return sim


func _comms(habitat: Node3D) -> CommsStation:
	for view: StationView in habitat.get(&"_views"):
		if view is CommsStation:
			return view
	return null


## A Habitat seated at Comms, stepped long enough for its panels to fold out.
func _seated_at_comms() -> Node3D:
	var habitat := DiveTestKit.staged_habitat(self)
	habitat.simulation().set_power(0.5)
	habitat.seat_at(DiveSimulation.STATION_COMMS)
	for i in 180:
		habitat._physics_process(1.0 / 60.0)
	await DiveTestKit.laid_out(self)
	return habitat


## Looks onto the reading of Comms named `reading` and clicks.
func _click(habitat: Node3D, reading: StringName) -> bool:
	var comms := DiveTestKit.station(habitat, "Comms")
	var index := -1
	for i in comms.face().readings.size():
		if comms.instrument(i) == reading:
			index = i
	assert_int(index).override_failure_message("Comms has no %s" % reading).is_greater_equal(0)
	habitat.look_onto(comms.reading_point(index))
	return habitat.press_under_dot()


func test_comms_is_a_station_with_its_own_place_and_call_and_no_autopilot() -> void:
	assert_array(DiveSimulation.STATIONS).contains([DiveSimulation.STATION_COMMS])
	assert_int(DiveTestKit.station_place("Comms")).is_not_equal(-1)
	var calls := {}
	for station in Habitat.STATIONS:
		if station[2] != &"":
			calls["%s/%s" % [station[3], station[4]]] = station[0]
	# No two Stations' calls sound alike.
	assert_int(calls.size()).is_equal(DiveSimulation.STATIONS.size())

	var sim := DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock()))
	sim.set_autopilot(DiveSimulation.STATION_COMMS, true)
	assert_bool(sim.autopilot(DiveSimulation.STATION_COMMS)).is_false()


func test_surface_controls_newest_message_shows_on_its_strip() -> void:
	var sim := Scenario.first_dive().start()
	sim.read_orders()
	sim.set_power(0.5)
	assert_bool(DiveTestKit.fly_until(sim, func(s: DiveSimulation) -> bool:
		return not s.surface_messages().is_empty(), 1200.0, 0.5)).is_true()

	var strips := _strips(sim)
	assert_str(strips.content(CommsStation.MESSAGES).text[0]).is_equal(sim.surface_messages().back())
	assert_str(strips.content(CommsStation.MESSAGES).sub[0]).contains("new")


func test_the_link_strip_shows_light_and_the_seal_coming_then_sound() -> void:
	var sim := _sealing()
	var strips := _strips(sim)
	DiveTestKit.run(sim, 5.0)
	assert_str(strips.content(CommsStation.LINK).sub[0]).is_equal("LIGHT")

	DiveTestKit.run_until(sim, &"boundary_crossed")
	DiveTestKit.cancel_wobble(sim)  # The Reactor's crew sees to the new Wobble.
	sim.advance(0.1)
	# Warned before it changes: the light still up, the metres to the seal.
	var warned := strips.content(CommsStation.LINK)
	assert_str(warned.sub[0]).is_equal("LIGHT")
	assert_str(warned.unit[0]).contains("to the seal")
	assert_str(warned.big[1]).is_equal(StationTheme.CAUTION)

	DiveTestKit.run_until(sim, &"tunnel_sealed")
	sim.advance(0.1)
	assert_str(strips.content(CommsStation.LINK).sub[0]).is_equal("SOUND")


func test_rescue_and_the_store_are_strips_only_while_stranded() -> void:
	var under_way := DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock()))
	assert_array(CommsStation.shown_strips(under_way)).not_contains([CommsStation.RESCUE])

	var sim := Scenario.stranded_in_the_granite().start()
	sim.advance(0.5)
	assert_bool(sim.stranded()).is_true()
	assert_array(CommsStation.shown_strips(sim)).contains([CommsStation.RESCUE, CommsStation.STORE])
	var strips := _strips(sim)
	assert_str(strips.content(CommsStation.RESCUE).big[0]).is_equal(DiveNotices.duration(sim.rescue_time()))


func test_comms_opens_as_a_pair_of_strips_and_a_close_up() -> void:
	var habitat := await _seated_at_comms()
	var station := DiveTestKit.station(habitat, "Comms")
	assert_object(station.right_panel()).is_not_null()
	assert_object(station.key_list()).is_null()
	assert_float(station.folded().x).is_less(0.05)

	var strips: CommsStrips = station.screen().root().find_children("*", "CommsStrips", true, false)[0]
	var left := "\n".join(strips.texts())
	for name in ["TRANSMISSION", "QUEUE", "LINK", "MESSAGES"]:
		assert_str(left).contains(name)
	assert_str(left).not_contains("RESCUE")
	var detail: CommsDetail = station.right_panel().instrument()
	assert_str("\n".join(detail.texts())).contains("TRANSMISSION")
	# Every key is on a control: LINK STOP / START [B]; Comms has no autopilot (#229).
	var keys := detail.buttons().filter(func(b: PanelButton) -> bool: return b.is_visible_in_tree()) \
			.map(func(b: PanelButton) -> String: return b.key_text())
	assert_array(keys).contains([KeyMap.label(&"link")])
	assert_str("\n".join(detail.texts())).not_contains("AUTOPILOT")


func test_clicking_a_strip_selects_it_for_the_close_up() -> void:
	var habitat := await _seated_at_comms()
	var comms := _comms(habitat)
	assert_bool(_click(habitat, &"pick_link")).is_true()
	assert_str(comms.selected_strip).is_equal(CommsStation.LINK)
	habitat._physics_process(1.0 / 60.0)
	await DiveTestKit.laid_out(self)
	var detail: CommsDetail = DiveTestKit.station(habitat, "Comms").right_panel().instrument()
	assert_str("\n".join(detail.texts())).contains("THE LINK")


func test_the_transmission_close_up_says_what_has_gone_and_the_rate() -> void:
	var dense := Medium.new(&"dense", 1.0, 0.5, 0.0, 300.0, 1.0, {&"quartz": 1.0}, 0.5)
	var sim := DiveSimulation.new(MediumLayout.uniform(dense))
	sim.set_power(0.5)
	DiveTestKit.run(sim, 300.0)
	while sim.transmission_sent() <= 0.0:
		sim.advance(1.0)
	var detail := await _detail(sim, CommsStation.TRANSMISSION)
	var figures := detail.figures()
	assert_str(figures[0][0]).is_equal("%d%%" % floori(sim.transmission_sent() / sim.transmission().length * 100.0))
	assert_str(figures[1][0]).is_equal("%.2f" % sim.link_rate())
	assert_str(figures[1][2]).contains("to go")


func test_quiet_ship_holds_the_transmission_and_the_strip_says_so() -> void:
	var habitat := DiveTestKit.staged_shot(self, ["--look", "Comms", "--time", "20", "--out", "unused.png",
			"--do", "0 set_power 0.5", "--do", "10 pulse", "--do", "15 set_quiet_ship true"])
	await DiveTestKit.laid_out(self)
	var sim: DiveSimulation = habitat.simulation()
	assert_bool(sim.transmission_paused()).is_true()
	if sim.transmission() != null:
		assert_str(_strips(sim).content(CommsStation.TRANSMISSION).right[0]).contains("HELD")
	assert_str(CommsStrips.rate_words(sim)).contains("HELD")


func test_dragging_a_record_in_the_queue_changes_what_goes_up_first() -> void:
	var dense := Medium.new(&"dense", 1.0, 0.5, 0.0, 300.0, 1.0, {&"quartz": 1.0}, 0.5)
	var sim := DiveSimulation.new(MediumLayout.uniform(dense))
	sim.set_power(0.5)
	DiveTestKit.run(sim, 300.0)
	sim.set_power(0.0)
	var before := sim.upload_queue()
	assert_int(before.size()).is_greater(2)
	var comms := CommsStation.new()
	comms.sim = sim

	# Picked up from the third row, carried over the first, let go.
	comms._key_queue_row(2)
	comms.follow_drag(true, 1)
	assert_int(comms.drop_place).is_equal(1)
	comms.follow_drag(true, 0)
	comms.follow_drag(false, 0)

	assert_object(sim.upload_queue()[0]).is_same(before[2])
	assert_object(sim.transmission()).is_same(before[2])
	assert_object(comms.held_record).is_null()
	# The record dragged stays selected, and the MOVE keys move it.
	comms._key_queue_move(1)
	assert_object(sim.upload_queue()[1]).is_same(before[2])


func test_a_record_let_go_off_the_queue_stays_where_it_was() -> void:
	var dense := Medium.new(&"dense", 1.0, 0.5, 0.0, 300.0, 1.0, {&"quartz": 1.0}, 0.5)
	var sim := DiveSimulation.new(MediumLayout.uniform(dense))
	sim.set_power(0.5)
	DiveTestKit.run(sim, 300.0)
	var before := sim.upload_queue()
	var comms := CommsStation.new()
	comms.sim = sim
	comms._key_queue_row(1)
	comms.follow_drag(false, -1)
	assert_array(sim.upload_queue()).is_equal(before)


func test_the_queue_close_up_lists_every_record_in_the_order_they_go_up() -> void:
	var dense := Medium.new(&"dense", 1.0, 0.5, 0.0, 300.0, 1.0, {&"quartz": 1.0}, 0.5)
	var sim := DiveSimulation.new(MediumLayout.uniform(dense))
	sim.set_power(0.5)
	DiveTestKit.run(sim, 300.0)
	sim.set_power(0.0)
	var detail := await _detail(sim, CommsStation.QUEUE)
	var rows := detail.queue_rows()
	var queue := sim.upload_queue()
	assert_int(rows.size()).is_equal(mini(queue.size(), CommsDetail.QUEUE_ROWS_MOST))
	for i in rows.size():
		assert_object(rows[i].record).is_same(queue[i])
		if i > 0:
			assert_float(rows[i].rect.position.y).is_greater(rows[i - 1].rect.position.y)
		assert_bool(Rect2(Vector2.ZERO, detail.size).encloses(rows[i].rect)).is_true()


## #229: U sorts the queue once, going round the sorts, and the SORT button
## names the sort it does next.
func test_the_sort_key_sorts_the_queue_once_and_names_the_next_sort() -> void:
	var dense := Medium.new(&"dense", 1.0, 0.5, 0.0, 300.0, 1.0, {&"quartz": 1.0}, 0.5)
	var sim := DiveSimulation.new(MediumLayout.uniform(dense))
	sim.set_power(0.5)
	DiveTestKit.run(sim, 300.0)
	sim.set_power(0.0)
	var comms := CommsStation.new()
	comms.sim = sim
	var seen := {}
	for i in CommsStation.SORTS.size():
		var rule := CommsStation.next_sort(sim)
		comms._key_sort_queue(0)
		assert_str(String(sim.last_upload_sort())).is_equal(String(rule))
		seen[rule] = true
		if rule == DiveSimulation.UPLOAD_MOST_VALUABLE_FIRST:
			var queue := sim.upload_queue()
			for j in queue.size() - 1:
				assert_float(queue[j].value()).is_greater_equal(queue[j + 1].value())
	assert_int(seen.size()).is_equal(CommsStation.SORTS.size())

	var detail := await _detail(sim, CommsStation.QUEUE)
	var next_name: String = TunnelPanel.PRIORITY_NAMES[CommsStation.next_sort(sim)]
	assert_str("\n".join(detail.texts())).contains("SORT: %s" % next_name.to_upper())


func test_comms_header_strip_has_no_autopilot_word() -> void:
	var habitat := await _seated_at_comms()
	var station := DiveTestKit.station(habitat, "Comms")
	assert_str(station.screen().header_text()).not_contains("AUTOPILOT")
	assert_str(DiveTestKit.station(habitat, "Thermal").screen().header_text()).contains("AUTOPILOT")


func test_any_surface_control_message_can_be_read_whole() -> void:
	# The longest kind: the Glide's cost, about 550 characters (#201).
	var long := ("Come home by a Glide: the Head melts the whole face and the vessel runs fast and straight, "
			+ "and crosses Boundaries with no Shift. It costs: no Column, so nothing surveyed or seen; "
			+ "deaf to every pulse; the Reactor's whole output; and off its line it wears the Head and hull. "
			+ "It runs as far as the Head's heat allows; past what your scan has shown, standby's guess of the rock "
			+ "it stops in is unsure. It ends halted with the Head at idle: "
			+ "tune standby for the rock round you and Shift to spin it up. Over.")
	assert_int(long.length()).is_greater(500)
	var sim := _with_message(long)
	var detail := await _detail(sim, CommsStation.MESSAGES)
	var label := detail.message_label()

	assert_str(detail.message_text()).is_equal(long)
	assert_str(label.text).is_equal(long)
	assert_bool(label.is_visible_in_tree()).is_true()
	assert_int(label.visible_characters).is_equal(-1)
	assert_int(label.max_lines_visible).is_equal(-1)
	assert_int(label.text_overrun_behavior).is_equal(TextServer.OVERRUN_NO_TRIMMING)
	# All its lines lie on the panel, over its controls.
	var whole := Rect2(label.position, Vector2(label.size.x, detail.message_height()))
	assert_bool(Rect2(Vector2.ZERO, detail.size).grow(0.5).encloses(whole)).is_true()
	assert_float(whole.end.y).is_less_equal(detail.size.y - PanelButton.HEIGHT_PX)


func test_reading_a_message_marks_it_read_and_shows_it_whole() -> void:
	var sim := _with_message("Hold your course.")
	var comms := CommsStation.new()
	comms.sim = sim
	assert_int(comms.unread()).is_equal(1)
	comms._key_read_message(0)
	assert_int(comms.unread()).is_equal(0)
	assert_int(comms.shown_message()).is_equal(0)


func test_the_link_keys_and_the_queue_keys_are_at_comms() -> void:
	var actions := KeyMap.bindings_at(DiveSimulation.STATION_COMMS).map(
			func(b: Dictionary) -> StringName: return b.action)
	assert_array(actions).contains([&"link", &"sort_queue", &"queue_move", &"read_message"])
	assert_array(actions).not_contains([&"autopilot_comms"])


# --- PAID (#223) -----------------------------------------------------------------

## A dive whose link has a record going up, and Comms' view logic reading it.
func _paying() -> Array:
	var dense := Medium.new(&"dense", 1.0, 0.5, 0.0, 300.0, 1.0, {&"quartz": 1.0}, 0.5)
	var sim := DiveSimulation.new(MediumLayout.uniform(dense))
	sim.set_power(0.5)
	var comms := CommsStation.new()
	comms.sim = sim
	return [sim, comms]


func test_a_record_paid_flashes_paid_with_its_name_then_the_flash_goes() -> void:
	var paying := _paying()
	var sim: DiveSimulation = paying[0]
	var comms: CommsStation = paying[1]
	DiveTestKit.run(sim, 300.0)
	var paid_before := sim.paid()
	var going: SurveyStretch = null
	var t := 0.0
	while comms.just_paid() == null and t < 3000.0:
		going = sim.transmission()
		sim.advance(0.1)
		comms.follow_paid()
		t += 0.1

	assert_float(sim.paid()).is_greater(paid_before)
	assert_object(comms.just_paid()).is_same(going)
	var detail := await _detail(sim, CommsStation.TRANSMISSION)
	detail.comms = comms
	detail.refresh()
	assert_str("\n".join(detail.texts())).contains("PAID · %s" % CommsStation.record_name(going))

	DiveTestKit.run(sim, CommsStation.PAID_SAID_S + 0.5)
	assert_object(comms.just_paid()).is_null()
	detail.refresh()
	assert_str("\n".join(detail.texts())).not_contains("PAID ·")


func test_nothing_flashes_paid_while_nothing_has_been_paid() -> void:
	var paying := _paying()
	var sim: DiveSimulation = paying[0]
	var comms: CommsStation = paying[1]
	for i in 200:
		sim.advance(0.5)
		comms.follow_paid()
		if sim.paid() > 0.0:
			break
		assert_object(comms.just_paid()).is_null()
