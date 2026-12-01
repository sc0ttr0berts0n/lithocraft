# The wording cull (#244): a Station's panels read as an instrument's labels
# and figures, never as sentences; Navigation's one scope (#246) too.
# Surface control's messages on Comms are their words, quoted,
# so they are left out. Each state is staged as the screenshot tool stages it.
extends GdUnitTestSuite

## Navigation's scope with a Course, pulses heard and a Glide plotted.
const SCOPE := ["--time", "85", "--do", "0 set_power 1", "--do", "0 set_steering_effort 1",
		"--do", "0 set_autopilot thermal true", "--do", "0 set_beam_pulsing true", "--do", "60 set_course 40 20",
		"--do", "75 pulse", "--do", "80 pulse", "--do", "84 pulse", "--do", "84 plot_glide 300"]
## Under way at 300 m, steadied, so the tunnel seals behind for a strand.
const UNDER_WAY := ["--do", "0 start_below 300", "--do", "0 set_power 1", "--do", "0 set_autopilot thermal true",
		"--do", "0 set_autopilot reactor true"]
## Just past the First dive's first Boundary, the Residual still outside
## the Band: the Reactor shows the Boundary crossed and the key that swaps
## STANDBY in.
const JUST_CROSSED := ["--time", "40", "--do", "0 start_below 85", "--do", "0 set_power 1",
		"--do", "0 set_autopilot thermal true"]
## Each state: [Station, the shot's arguments after --look and the Station,
## and, for a stranded one, the strip's command to press once stranded
## (DiveTestKit.strand(): no test of the game calls a debug command)].
const STATES := [
	["Reactor", ["--time", "20", "--do", "0 set_power 0.5"], []],
	["Reactor", ["--time", "1"] + UNDER_WAY, [&"reactor_tab", 0]],
	["Reactor", JUST_CROSSED, []],
	["Drive", ["--time", "30", "--do", "0 set_power 0.6", "--do", "1 set_autopilot drive true",
			"--do", "20 set_course 100 30"], []],
	["Drive", ["--time", "3", "--do", "1 plot_glide 400", "--key", "2 drive_strip 4"], []],
	["Thermal", ["--time", "30", "--do", "0 set_power 0.6", "--key", "1 thermal_strip 1"], []],
	["Thermal", ["--time", "5", "--do", "1 plot_glide 400", "--do", "1 start_glide", "--key", "2 thermal_strip 1"], []],
	["Thermal", ["--time", "5", "--do", "1 plot_glide 400", "--do", "1 start_glide", "--key", "2 thermal_strip 2"], []],
	["Thermal", ["--time", "1"] + UNDER_WAY, [&"thermal_strip", 1]],
	["Thermal", ["--time", "1"] + UNDER_WAY, [&"thermal_strip", 3]],
	["Thermal", ["--time", "1"] + UNDER_WAY, [&"thermal_strip", 4]],
	["Comms", ["--time", "2", "--key", "1 comms_strip 3"], []],
	["Comms", ["--time", "1"] + UNDER_WAY, [&"comms_strip", 4]],
	["Comms", ["--time", "1"] + UNDER_WAY, [&"comms_strip", 5]],
	["Bore Station", ["--time", "3", "--do", "0 start_below 131.5", "--do", "0 set_power 0",
			"--do", "1 set_observed_feature 1"], []],
	["Bore Station", ["--time", "3", "--do", "0 start_below 131.5", "--do", "0 set_power 0",
			"--do", "1 set_observed_feature 1", "--key", "1 bore_strip 1"], []],
	["Navigation", ["--time", "2"], []],
	["Navigation", SCOPE, []],
	["Navigation", SCOPE + ["--key", "84 scope_3d"], []],
	["Navigation", SCOPE + ["--key", "84 scope_arc"], []],
	["Navigation", ["--time", "1"] + UNDER_WAY, []],
]
## The Habitat's own step.
const STEP := 1.0 / 60.0


## Every visible Label on a Station's panels, its words as shown.
static func _words(station: GimballedStation) -> PackedStringArray:
	var words := PackedStringArray()
	for panel: Node in [station.screen(), station.right_panel()]:
		if panel == null:
			continue
		for label: Label in panel.find_children("*", "Label", true, false):
			if label.is_visible_in_tree() and not label.text.strip_edges().is_empty():
				words.append(label.text.strip_edges())
	return words


## Whether these words read as a sentence: one ended with a full stop or
## another mark that ends one, or two run together; or a how-to with no
## mark at all: a key cap followed by a clause (two words or more, "[R]
## SWAPS STANDBY IN"), or a word that tells the crew what to do with a
## control followed by what to do it to ("press R", "click to mark"). A key
## cap beside the one word or figure it names ("[.] faster", "HOLD 3 s [K]")
## is a label, as is a group's one-word name ("CLICK" over the marks).
static func _sentence(words: String) -> bool:
	var ends := RegEx.create_from_string("[A-Za-z)][.!?](\\s|$)")
	var key_clause := RegEx.create_from_string("\\[[^\\]]+\\](\\s+[A-Za-z']+){2,}")
	var how_to := RegEx.create_from_string("(?i)\\b(press|click|drag|use|tap)\\s+\\S")
	return ends.search(words) != null or key_clause.search(words) != null or how_to.search(words) != null


## Whether these words are surface control's, or the start of one of its
## messages cut short to fit.
static func _quoted(words: String, messages: Array) -> bool:
	var cut := words.trim_suffix("…")
	for message: String in messages:
		if message.begins_with(cut) or cut.contains(message):
			return true
	return false


func test_the_sentence_test_knows_a_sentence_from_a_label() -> void:
	assert_bool(_sentence("Harder cooling slows the clock and empties the store sooner.")).is_true()
	assert_bool(_sentence("No Column. Melted")).is_true()
	assert_bool(_sentence("3.5 OF 10.0 m")).is_false()
	assert_bool(_sentence("RISING 128 °C/min")).is_false()
	assert_bool(_sentence("[R] SWAPS STANDBY IN")).is_true()
	assert_bool(_sentence("Press R to swap standby")).is_true()
	assert_bool(_sentence("Time x1  [.] faster  [/] acknowledge")).is_false()
	assert_bool(_sentence("HOLD 3 s  [K]")).is_false()
	assert_bool(_sentence("SHIFT [R]")).is_false()
	assert_bool(_sentence("CLICK")).is_false()


func test_no_station_panel_carries_a_sentence() -> void:
	for state: Array in STATES:
		var arguments: Array = ["--look", state[0]] + state[1] + ["--out", "unused.png"]
		var habitat := DiveTestKit.staged_shot(self, arguments)
		var stranded: Array = state[2]
		if not stranded.is_empty():
			DiveTestKit.strand(habitat.simulation())
			assert_bool(habitat.simulation().stranded()).is_true()
			# The strips follow the strand on the Habitat's step before one is picked.
			for i in 10:
				habitat._physics_process(STEP)
			habitat.run_key(stranded[0], stranded[1])
			for i in 10:
				habitat._physics_process(STEP)
		await DiveTestKit.laid_out(self)
		var messages: Array = habitat.simulation().surface_messages()
		for words in _words(DiveTestKit.station(habitat, state[0])):
			if _quoted(words, messages):
				continue
			assert_bool(_sentence(words)).override_failure_message(
					"%s carries a sentence: \"%s\" (%s %s)" % [state[0], words, " ".join(state[1]), stranded]).is_false()
		habitat.queue_free()
