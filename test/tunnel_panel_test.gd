# The Bore Station's tunnel panel: its porosity trend's axes are labelled
# (#173, the play test's finding 16), read from where the panel lays its words
# (TunnelPanel.axis_labels()), never from its pixels.
extends GdUnitTestSuite


## A panel of the Bore Station's size and zoom, reading a dive under way.
func _panel(px: Vector2, zoom: float) -> TunnelPanel:
	var sim := DiveSimulation.new(MediumLayout.uniform(DiveTestKit.rock(1.0)))
	var panel: TunnelPanel = auto_free(TunnelPanel.new())
	panel.sim = sim
	panel.zoom = zoom
	panel.size = px
	return panel


func _texts(labels: Array) -> Array:
	return labels.map(func(label: Dictionary) -> String: return label.text)


func test_the_trend_names_both_its_axes_and_their_units() -> void:
	var panel := _panel(Vector2(400.0, 330.0), 1.7)
	var texts := " ".join(_texts(panel.axis_labels()))

	assert_str(texts).contains("porosity")
	assert_str(texts).contains("%")
	assert_str(texts).contains("behind the Head")
	assert_str(texts).contains(" m")


func test_the_porosity_scale_runs_up_the_graph_and_the_distance_along_its_foot() -> void:
	var panel := _panel(Vector2(400.0, 330.0), 1.7)
	var graph := panel.graph_rect()
	var by_text := {}
	for label: Dictionary in panel.axis_labels():
		by_text[label.text] = label
	var top: Rect2 = by_text["%d%%" % roundi(TunnelPanel.GRAPH_TOP_POROSITY * 100.0)].box
	var foot: Rect2 = by_text["0%"].box

	# The higher porosity higher up, both left of the graph; its name runs up it.
	assert_float(top.get_center().y).is_less(foot.get_center().y)
	assert_float(top.end.x).is_less_equal(graph.position.x)
	assert_bool(by_text["porosity"].up).is_true()
	assert_float(by_text["porosity"].box.end.x).is_less_equal(graph.position.x)
	# The metres under the graph, the Head's at its left (on a panel this wide).
	assert_float(by_text["0 m"].box.position.y).is_greater_equal(graph.end.y)
	assert_float(by_text["0 m"].box.position.x).is_equal_approx(graph.position.x, 0.5)


func test_the_axes_words_lie_on_the_panel_off_the_graph_and_clear_of_each_other() -> void:
	for shape: Array in [[Vector2(400.0, 330.0), 1.7], [Vector2(300.0, 260.0), 1.0], [Vector2(240.0, 300.0), 1.7],
			[Vector2(800.0, 120.0), 1.7]]:
		var panel := _panel(shape[0], shape[1])
		var graph := panel.graph_rect()
		var labels := panel.axis_labels()
		var where := "at %s, zoom %s" % shape
		for i in labels.size():
			var box: Rect2 = labels[i].box
			assert_bool(Rect2(Vector2.ZERO, panel.size).encloses(box)) \
					.override_failure_message("%s off the panel %s" % [labels[i].text, where]).is_true()
			assert_bool(box.intersects(graph)) \
					.override_failure_message("%s over the graph %s" % [labels[i].text, where]).is_false()
			for j in range(i + 1, labels.size()):
				assert_bool(box.intersects(labels[j].box)) \
						.override_failure_message("%s over %s %s" % [labels[i].text, labels[j].text, where]).is_false()


# The transmission (#178): data to send, sent and the rate, as a speed test
# shows them; and what the tunnel about to seal means for the link.

## Test values only: dense rock that seals the tunnel at once, so the slow link
## has a transmission part-way up.
func _sealed_panel() -> TunnelPanel:
	var hornfels := Medium.new(&"hornfels", 1.0, 0.5, 0.0, 300.0, 1.0, {&"quartz": 1.0}, 0.5)
	var sim := DiveSimulation.new(MediumLayout.uniform(hornfels))
	sim.set_power(0.5)
	DiveTestKit.run(sim, 300.0)
	sim.set_power(0.0)
	while sim.transmission() == null or sim.transmission_sent() <= 0.0:
		sim.advance(1.0)
	var panel: TunnelPanel = auto_free(TunnelPanel.new())
	panel.sim = sim
	return panel


func test_the_transmission_shows_what_is_sent_of_all_there_is_to_send_and_the_rate() -> void:
	var panel := _sealed_panel()
	var sim := panel.sim
	var words: String = panel.transmission_line()[0]

	assert_str(words).contains("%.1f of %.1f m" % [sim.transmission_sent(), sim.transmission().length])
	assert_str(words).contains("%.2f m/s" % sim.link_rate())
	assert_str(words).contains(TunnelPanel.time_to_go(
			(sim.transmission().length - sim.transmission_sent()) / sim.link_rate()))


func test_a_paused_transmission_says_it_is_held_and_a_stopped_link_has_none() -> void:
	var panel := _sealed_panel()
	var sim := panel.sim
	sim.set_quiet_ship(true)
	# Held once Quiet Ship's shed reaches Comms.
	while not sim.transmission_paused() and sim.dive_time() < 10000.0:
		sim.advance(0.05)
	assert_str(panel.transmission_line()[0]).contains("Held")
	assert_str(panel.link_line()).contains("PAUSED")

	sim.set_quiet_ship(false)
	sim.set_uploading(false)
	assert_str(panel.transmission_line()[0]).contains("No transmission")


func test_the_time_to_go_counts_in_larger_units_the_longer_it_is() -> void:
	assert_str(TunnelPanel.time_to_go(30.0)).ends_with(" s")
	assert_str(TunnelPanel.time_to_go(600.0)).ends_with(" min")
	assert_str(TunnelPanel.time_to_go(36000.0)).ends_with(" h")


func test_the_tunnel_about_to_seal_is_the_last_chance_for_a_fast_transmission() -> void:
	var pumice := Medium.new(&"pumice", 1.0, 0.5, 0.9, 300.0, 1.0, {&"quartz": 1.0}, 0.5)
	var hornfels := Medium.new(&"hornfels", 1.0, 0.5, 0.0, 300.0, 1.0, {&"quartz": 1.0}, 0.5)
	var sim := DiveSimulation.new(MediumLayout.layered([[0.0, pumice], [100.0, hornfels]]))
	sim.set_power(0.5)
	assert_array(TunnelPanel.seal_warning(sim)).is_empty()
	while sim.distance() < 100.0 + sim.vessel_length() / 2.0:
		sim.advance(1.0)
	assert_bool(sim.tunnel_sealed()).is_false()

	var words := " ".join(TunnelPanel.seal_warning(sim).map(func(line: Array) -> String: return line[0]))
	assert_str(words).contains("TUNNEL SEALS")
	assert_str(words.to_lower()).contains("last chance for a fast transmission")


func test_no_line_over_the_trend_covers_the_graph_or_its_words() -> void:
	# #201, the looker's case: "Tail in dense rock ... will seal" lay on the
	# graph's 50%, Head and Tail. The Head and Tail are written inside the
	# graph's top, so a line clear of the graph is clear of them too.
	# The last two are Comms' under few status lines and under many (wrapped
	# messages): a short panel draws smaller, never over itself.
	for shape: Array in [[Vector2(400.0, 330.0), 1.7], [Vector2(300.0, 260.0), 1.0], [Vector2(800.0, 260.0), 1.7],
			[Vector2(800.0, 190.0), 1.7], [Vector2(800.0, 120.0), 1.7]]:
		var panel := _panel(shape[0], shape[1])
		var font := panel.get_theme_default_font()
		assert_float(panel.graph_rect().size.y).is_greater(1.0)
		assert_float(panel.graph_rect().end.y).is_less_equal(panel.size.y)
		var graph := panel.graph_rect()
		var where := "at %s, zoom %s" % shape
		for line: Dictionary in panel.header_lines():
			var foot: float = line.at.y + font.get_descent(line.points)
			assert_float(foot).override_failure_message("'%s' lies on the graph %s" % [line.text, where]) \
					.is_less_equal(graph.position.y)
			for label: Dictionary in panel.axis_labels():
				var box: Rect2 = label.box
				assert_float(foot).override_failure_message("'%s' lies on %s %s" % [line.text, label.text, where]) \
						.is_less_equal(box.position.y)
