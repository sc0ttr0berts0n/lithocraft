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
	for shape: Array in [[Vector2(400.0, 330.0), 1.7], [Vector2(300.0, 260.0), 1.0], [Vector2(240.0, 300.0), 1.7]]:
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
