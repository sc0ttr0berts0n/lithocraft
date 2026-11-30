# Scenarios and their start states (ticket #35): each Scenario sets the
# simulation's starting state through its commands, and its Orders and
# Checklist tick as the First dive's do. The Shift drill starts under way a
# short way above a Boundary; Stranded in the granite starts stranded and
# sealed in, the clock running. Tested at the simulation's interface. Assert
# relationships, never tuned constants (ADR 0001).
extends GdUnitTestSuite


# --- Every Scenario ------------------------------------------------------

func test_the_start_menu_has_five_scenarios_the_first_dive_first_and_the_glide_drill_next() -> void:
	var all := Scenario.all()
	assert_int(all.size()).is_equal(5)
	assert_str(all[0].title).is_equal(Scenario.first_dive().title)
	# The Glide drill early, as a tutorial: before the other drills.
	assert_array(all.map(func(s: Scenario) -> String: return s.title)).is_equal([
			Scenario.first_dive().title, Scenario.glide_drill().title, Scenario.shift_drill().title,
			Scenario.prospecting_drill().title, Scenario.stranded_in_the_granite().title])
	var titles := []
	for scenario in all:
		assert_str(scenario.title).is_not_empty()
		assert_str(scenario.summary).is_not_empty()
		assert_bool(scenario.title in titles).is_false()
		titles.append(scenario.title)


func test_every_scenario_has_orders_and_a_checklist_of_distinct_steps() -> void:
	for scenario in Scenario.all():
		assert_array(scenario.orders).is_not_empty()
		assert_array(scenario.phases).is_not_empty()
		var ids := []
		for phase in scenario.phases:
			assert_array(phase.steps).is_not_empty()
			for step in phase.steps:
				assert_bool(step.station == &"" or step.station in DiveSimulation.STATIONS).is_true()
				assert_str(step.text).is_not_empty()
				assert_bool(step.id in ids).override_failure_message("%s: %s twice" % [scenario.title, step.id]).is_false()
				ids.append(step.id)


func test_every_pretune_step_names_both_of_the_reactors_tuning_controls() -> void:
	var pretunes := 0
	for scenario in Scenario.all():
		for phase in scenario.phases:
			for step in phase.steps:
				if not String(step.id).begins_with("pretune_standby"):
					continue
				pretunes += 1
				assert_array([step.action, step.also]).override_failure_message(
						"%s: %s names %s and %s" % [scenario.title, step.id, step.action, step.also]
				).contains_exactly_in_any_order([&"tune_frequency", &"tune_amplitude"])
	assert_int(pretunes).is_greater(3)


func test_the_first_dive_asks_for_a_scan_before_each_pretune_and_for_active_tuned_after_each_shift() -> void:
	var scenario := Scenario.first_dive()
	var shifts := 0
	var spin_ups := 0
	for phase in scenario.phases:
		for i in phase.steps.size():
			if phase.steps[i].action != &"shift":
				continue
			if phase.steps[i].id == &"spin_up":
				# Out of a Glide: STANDBY tuned at idle before the Shift that
				# spins the Head up, ACTIVE tuned after it.
				spin_ups += 1
				assert_str(phase.steps[i - 1].id).is_equal(&"tune_standby_idle")
				assert_str(phase.steps[i + 1].id).is_equal(&"tune_active_idle")
				continue
			shifts += 1
			# Pulse until the scan shows the Boundary, pretune, Shift, tune ACTIVE.
			assert_str(phase.steps[i - 2].action).override_failure_message("no pulse step before the pretune of %s" % phase.steps[i].id).is_equal(&"pulse")
			assert_str(phase.steps[i - 2].station).is_equal(DiveSimulation.STATION_NAVIGATION)
			assert_str(String(phase.steps[i - 1].id)).starts_with("pretune_standby")
			var after: Scenario.Step = phase.steps[i + 1]
			assert_str(String(after.id)).starts_with("tune_active")
			assert_str(after.station).is_equal(DiveSimulation.STATION_REACTOR)
			assert_array([after.action, after.also]).contains_exactly_in_any_order([&"tune_frequency", &"tune_amplitude"])
	# One Shift for each Boundary the Orders take the dive down through, and
	# one for the Boundary above the one the Glide home stops short of: the
	# Glide crosses the rest with no Shift.
	var down := scenario.layout.boundary_depths().filter(func(depth: float) -> bool: return depth <= scenario.orders[0].target_depth).size()
	assert_int(shifts).is_equal(down + 1)
	assert_int(spin_ups).is_equal(1)


## Public commands of DiveSimulation that are not the crew stating an
## intention, each with why. Every other public command is sent by
## _state_every_intention(), which finds them by reflection, so a new crew
## command is tried against every early trigger without being listed anywhere.
const NOT_AN_INTENTION := {
	&"advance": "the time step: the one thing that makes the dive do anything",
	&"new_dive": "starts another dive, and only once this one has ended",
	&"set_scenario": "puts a Scenario on the simulation and starts its Checklist afresh",
	&"start_below": "Scenario start: places the Head as the dive begins; not a crew command",
	&"start_dark": "Scenario start: loses the plasma as the dive begins; not a crew command",
	&"start_surveyed": "Scenario start: puts surface control's survey in the scan as the dive begins; not a crew command",
}


## What to send a command whose arguments cannot be made up from their types
## alone, or that is worth stating more than one way: each entry one call's
## arguments.
static func _intention_arguments(sim: DiveSimulation) -> Dictionary:
	var every_station := DiveSimulation.STATIONS.map(func(station: StringName) -> Array: return [station, true])
	return {
		&"set_attended": every_station,
		&"set_autopilot": every_station,
		&"set_course": [[0.0, 90.0], [0.0, 0.0], [0.0, -90.0]],
		# The Reactor's selector and its two controls, on ACTIVE and on STANDBY.
		&"select_channel": [[DiveSimulation.CHANNEL_ACTIVE], [DiveSimulation.CHANNEL_STANDBY]],
		&"tune_frequency": [[sim.wobble_frequency() * 1.5]],
		&"tune_amplitude": [[sim.wobble_amplitude() * 0.5]],
		&"sort_upload_queue": [[DiveSimulation.UPLOAD_MOST_VALUABLE_FIRST]],
		&"set_beam_width": [[DiveSimulation.BEAM_NARROW], [DiveSimulation.BEAM_WIDE]],
		&"set_power_priority": [[&"fabricator", 1]],
		# Navigation's COURSE TO TARGET (#197) is a set_course() aimed at a target
		# (target_test.gd); sent at a label no Orders name, so it changes nothing
		# and set_course's Courses above stand as the intentions' last.
		&"course_to_target": [[&"no such target"]],
		# The Beam's cone dragged on Navigation's scope (#246).
		&"aim_beam_toward": [[Vector3.DOWN]],
	}


## The simulation's public commands: its methods that return nothing (the
## debug commands return why they refused, so they are not among them), in
## the order the script declares them.
static func _public_commands() -> Array[StringName]:
	var commands: Array[StringName] = []
	for method in (DiveSimulation as Script).get_script_method_list():
		if not String(method.name).begins_with("_") and method["return"].type == TYPE_NIL:
			commands.append(StringName(method.name))
	return commands


## Every command by which the crew states what it intends, sent to this dive:
## every public command but NOT_AN_INTENTION, the crew at every Station first
## so none is ignored for want of them. None by itself moves the Lithocraft;
## only a time step does. Returns the commands sent: one whose arguments could
## not be made up is not sent, and wants an entry in _intention_arguments().
static func _state_every_intention(sim: DiveSimulation) -> Array[StringName]:
	var arguments := _intention_arguments(sim)
	var sent: Array[StringName] = []
	# Hand-flying, so a Course is plotted, not left pending for EXEC (#195).
	sim.set_autopilot(DiveSimulation.STATION_DRIVE, false)
	for method in (DiveSimulation as Script).get_script_method_list():
		var command := StringName(method.name)
		if not command in _public_commands() or NOT_AN_INTENTION.has(command):
			continue
		var calls: Array = arguments.get(command, [(method.args as Array).map(_made_up)])
		if calls.any(func(call: Array) -> bool: return null in call):
			continue
		if command != &"set_attended":
			for call: Array in arguments[&"set_attended"]:
				sim.callv(&"set_attended", call)
		for call: Array in calls:
			sim.callv(command, call)
		sent.append(command)
	# The autopilots once more, last: other commands disengaged some.
	for call: Array in arguments[&"set_autopilot"]:
		sim.callv(&"set_autopilot", call)
	return sent


## An argument made up from its type alone, or null when it cannot be.
static func _made_up(argument: Dictionary) -> Variant:
	match argument.type:
		TYPE_FLOAT: return 1.0
		TYPE_INT: return 0
		TYPE_BOOL: return true
	return null


func test_every_public_command_is_an_intention_or_listed_as_not_one() -> void:
	# The intention list is derived (ticket #80): a new command is sent by
	# _state_every_intention() unless NOT_AN_INTENTION says why not.
	var commands := _public_commands()
	var sent := _state_every_intention(Scenario.first_dive().start())

	assert_array(commands).contains(NOT_AN_INTENTION.keys())
	assert_array(sent + NOT_AN_INTENTION.keys()).override_failure_message(
			"A public command is neither sent as an intention nor in NOT_AN_INTENTION; give it arguments in _intention_arguments()"
			).contains_exactly_in_any_order(commands)
	# Some it must find, the Reactor's among them; never a debug command.
	assert_array(sent).contains([&"set_course", &"nudge_pitch", &"pulse", &"read_orders",
			&"select_channel", &"tune_frequency", &"tune_amplitude", &"shift", &"relight", &"set_autopilot"])
	assert_array(sent.filter(func(command: StringName) -> bool: return command.begins_with("debug_"))).is_empty()


func test_no_phase_begins_early_on_what_the_crew_only_intends() -> void:
	# Lists every early trigger of every Scenario (ticket #59). Each is tried
	# against the crew's intentions alone, the dive not yet run: a trigger
	# must be something the simulation reports the dive doing.
	var triggers := {}
	for scenario in Scenario.all():
		var sim := scenario.start()
		sim.take_events()
		_state_every_intention(sim)
		var intentions := sim.take_events()
		assert_array(DiveTestKit.types(intentions)).contains([&"course_plotted", &"orders_read"])
		var titles := []
		for phase in scenario.phases:
			if not phase.begins_when.is_valid():
				continue
			titles.append(phase.title)
			assert_bool(phase.begins_when.call(sim, intentions)) \
				.override_failure_message("%s: \"%s\" begins on an intention, not on what the Lithocraft does" % [scenario.title, phase.title]) \
				.is_false()
		triggers[scenario.title] = titles
	# A new early trigger is added here, and so read against the rule.
	assert_dict(triggers).is_equal({
		"First dive": ["Sand", "The first Boundary", "Sandstone", "Granite", "Target A", "Turn and climb",
				"Out of the Glide", "Into the sand", "Surface"],
		"Glide drill": ["Out of the Glide"],
		"Shift drill": [],
		"Prospecting drill": ["Crawl through"],
		"Stranded in the granite": ["Still dark", "Relit", "Home"],
	})


func test_no_step_ticks_on_what_the_crew_only_intends_but_one_that_asks_for_a_setting() -> void:
	# Every step of every Scenario tried against the crew's intentions alone,
	# the dive not yet run (#128). A step that asks for a setting by name (read
	# the orders, plot the Course, engage an autopilot, pretune standby) ticks
	# on the setting the simulation then holds; every step that asks the
	# Lithocraft to do something (pulse, halt, sweep, glide, come out at idle,
	# spin up, cross a Boundary) ticks only on its doing it.
	# A step that already holds as the Scenario begins (its scan already shows
	# a Boundary, the Head already tuned for the rock) is not ticked by an
	# intention, so only the steps the intentions turned true are listed.
	var turned := {}
	for scenario in Scenario.all():
		var sim := scenario.start()
		sim.take_events()
		var before := []
		for phase in scenario.phases:
			for step in phase.steps:
				if step.done_when.call(sim, []):
					before.append(step.id)
		_state_every_intention(sim)
		var intentions := sim.take_events()
		var ids := []
		for phase in scenario.phases:
			for step in phase.steps:
				if step.done_when.call(sim, intentions) and not before.has(step.id):
					ids.append(step.id)
		turned[scenario.title] = ids
	# A step added here asks for a setting by name, and so is read against the rule.
	# The orders read, an autopilot engaged, a Course plotted, Quiet Ship set
	# with the vessel already at rest (a halt at the surface is honest), the
	# link and cooling set: each is the setting the step names, held.
	assert_dict(turned).is_equal({
		"First dive": [&"read_orders", &"reactor_autopilot", &"thermal_autopilot", &"plot_course", &"drive_autopilot",
				&"quiet_sweep", &"plot_climb", &"quiet_glide_scan"],
		"Glide drill": [&"read_orders"],
		"Prospecting drill": [&"read_orders", &"plot", &"drive_autopilot"],
		"Shift drill": [&"read_orders"],
		"Stranded in the granite": [&"read_orders", &"link", &"cool", &"thermal_autopilot", &"plot_climb", &"drive_autopilot"],
	})


## What each step's text must say of what it waits for (#171), in lower case:
## the deed it ticks on, or the setting it names. A step missing here fails
## by name; a new step adds its words.
const _STEP_WORDS := {
	&"read_orders": ["read the orders"],
	&"reactor_autopilot": ["autopilot"],
	&"thermal_autopilot": ["autopilot"],
	&"drive_autopilot": ["autopilot"],
	&"plot_course": ["plot the course"],
	&"plot_climb": ["plot the course: climb"],
	&"plot": ["plot the course"],
	&"plot_glide": ["plot", "glide"],
	&"quiet_off": ["quiet ship off"],
	&"quiet_off_target": ["quiet ship off"],
	&"quiet_off_glide": ["quiet ship off"],
	&"pretune_standby": ["pretune standby"],
	&"pretune_standby_granite": ["pretune standby"],
	&"pretune_standby_sand": ["pretune standby"],
	&"pretune_standby_sandstone": ["pretune standby"],
	&"tune_standby_idle": ["tune standby"],
	&"link": ["up the link"],
	&"cool": ["cool the hull"],
	# The deeds: each says what the Lithocraft must do for the step to tick.
	&"beam_pulsing": ["pulses by itself", "covered"],
	&"quiet_scan": ["pulse", "quiet ship"],
	&"observe": ["observe"],
	&"observe_sandstone": ["observe"],
	&"observe_granite": ["observe"],
	&"observe_target": ["observe target a"],
	&"pulse_boundary": ["pulse until navigation shows the boundary ahead"],
	&"pulse_boundary_granite": ["pulse until navigation shows the boundary ahead"],
	&"pulse_boundary_sand": ["pulse until navigation shows the boundary ahead"],
	&"pulse_sandstone": ["pulse", "boundary above"],
	&"pulse_sand": ["pulse", "boundary above"],
	&"shift": ["shift as the head crosses"],
	&"shift_granite": ["shift into"],
	&"shift_sand": ["shift into"],
	&"shift_sandstone": ["shift into"],
	&"tune_active": ["residual is inside the band"],
	&"tune_active_granite": ["residual is inside the band"],
	&"tune_active_sand": ["residual is inside the band"],
	&"tune_active_idle": ["residual is inside the band"],
	&"upload": ["up the link"],
	&"quiet_sweep": ["halt"],
	&"sweep_target": ["sweep", "finishes", "region narrow"],
	&"in_column": ["passes into the column"],
	&"identified": ["record it in full"],
	&"climbing": ["ticks", "rises"],
	&"narrow_beam": ["narrow", "pulse at narrow width"],
	&"straight_on": ["straight onto the climb"],
	&"quiet_glide_scan": ["halt"],
	&"pulse_way_home": ["pulse until navigation shows the glide home"],
	&"start_glide": ["glide"],
	&"hold_glide": ["to its end"],
	&"spin_up": ["crawl begins"],
	&"paid": ["paid"],
	&"narrow": ["region narrows"],
	&"aim": ["aim", "pulse again"],
	&"relight": ["relight"],
	&"climbed": ["to the surface"],
	&"rescued": ["rescue"],
}


func test_every_step_names_the_deed_or_the_setting_it_waits_for() -> void:
	# #171: the play test stalled at a step whose deed it never named.
	for scenario in Scenario.all():
		for phase in scenario.phases:
			for step in phase.steps:
				var where := "%s, %s" % [scenario.title, step.id]
				assert_bool(_STEP_WORDS.has(step.id)).override_failure_message(
						"%s: no words in _STEP_WORDS for what it waits for" % where).is_true()
				for words: String in _STEP_WORDS.get(step.id, []):
					assert_str(step.text.to_lower()).override_failure_message(
							"%s: \"%s\" does not say \"%s\"" % [where, step.text, words]).contains(words)


func test_the_beam_s_own_pulsing_step_names_the_ground_it_waits_to_cover() -> void:
	# The deed is a pulse the Beam sends by itself once the vessel has covered
	# its ground: the step says how much, so the crew halted at it knows why.
	var step := _first_dive_step(&"beam_pulsing")
	assert_str(step.text).contains("%d m" % roundi(Beam.pulse_every()))


func test_the_narrow_beam_step_also_names_the_pulse_it_waits_for() -> void:
	var step := _first_dive_step(&"narrow_beam")
	assert_str(step.also).is_equal(&"pulse")


func test_no_command_ticks_a_step_by_hand() -> void:
	# #171: steps tick on deeds and settings only. No command names the
	# Checklist or a step, and the Checklist's own methods beside tend() only
	# read it.
	var by_hand := _public_commands().filter(func(command: StringName) -> bool:
		return "checklist" in command or "tick" in command or "skip_step" in command or "check_off" in command)
	assert_array(by_hand).is_empty()
	for method in (Checklist as Script).get_script_method_list():
		var name: String = method.name
		if name.begins_with("_") or name == "tend":
			continue
		assert_int(method.return.type).override_failure_message(
				"Checklist.%s() returns nothing: a command that changes the Checklist" % name).is_not_equal(TYPE_NIL)


func _first_dive_step(id: StringName) -> Scenario.Step:
	for phase in Scenario.first_dive().phases:
		for step in phase.steps:
			if step.id == id:
				return step
	return null


func test_every_scenario_opens_with_its_orders_from_surface_control() -> void:
	for scenario in Scenario.all():
		var sim := scenario.start()
		assert_bool(DiveTestKit.fly_until(sim, func(s: DiveSimulation) -> bool: return not s.surface_messages().is_empty(), 600.0, 0.5)).is_true()


func test_every_scenario_begins_with_surface_controls_survey_in_the_scan() -> void:
	# Every Scenario so far is on the First dive's ground, which surface control
	# surveyed: each begins with the survey's points and its Inferred Boundaries.
	for scenario in Scenario.all():
		var sim := scenario.start()
		var surveyed := sim.points().filter(func(p: ScanPoint) -> bool: return p.surveyed)
		assert_int(surveyed.size()).override_failure_message("%s begins unsurveyed" % scenario.title).is_greater(0)
		assert_int(sim.inferred_boundaries().size()).override_failure_message("%s infers nothing" % scenario.title).is_greater(0)


# --- The Scenario start commands ------------------------------------------

func test_starting_below_puts_the_head_that_deep_in_its_own_medium_tuned_to_it() -> void:
	var layout := Scenario.first_dive().layout
	var deep := layout.boundary_depths()[0] + 10.0
	var sim := DiveSimulation.new(layout)
	sim.start_below(deep)
	assert_float(sim.depth()).is_equal_approx(deep, 0.01)
	assert_str(sim.medium().name).is_equal(layout.medium_at(deep).name)
	# Cut with the Residual inside the Band all the way: it is flat now, and
	# the Head is as fresh as at the surface.
	assert_bool(sim.out_of_band()).is_false()
	assert_float(sim.head_wear()).is_equal(0.0)
	assert_float(sim.plasma_stability()).is_equal(DiveSimulation.new(layout).plasma_stability())
	# The hull at the rock's temperature: no warmer than the rock round it.
	assert_float(sim.vessel_temperature()).is_less_equal(sim.surroundings_temperature() + 0.01)


func test_starting_below_records_the_column_cut_and_keeps_it_aboard() -> void:
	var layout := Scenario.first_dive().layout
	var sim := DiveSimulation.new(layout)
	sim.start_below(layout.boundary_depths()[0] + 10.0)
	assert_array(sim.unsold_survey()).is_not_empty()
	assert_array(sim.uploaded_survey()).is_empty()
	assert_float(sim.distance()).is_greater(0.0)


func test_starting_below_dense_rock_leaves_the_tunnel_sealed_behind() -> void:
	var layout := Scenario.first_dive().layout
	var granite_top := layout.boundary_depths()[1]
	var shallow := DiveSimulation.new(layout)
	shallow.start_below(granite_top - 10.0)
	assert_bool(shallow.tunnel_sealed()).is_false()
	var deep := DiveSimulation.new(layout)
	deep.start_below(granite_top + 3.0 * deep.vessel_length())
	assert_bool(deep.tunnel_sealed()).is_true()


func test_starting_below_raises_none_of_the_descents_events() -> void:
	var layout := Scenario.first_dive().layout
	var sim := DiveSimulation.new(layout)
	sim.start_below(layout.boundary_depths()[1] + 50.0)
	assert_array(sim.take_events()).is_empty()


func test_the_start_commands_are_ignored_once_the_dive_has_begun() -> void:
	var layout := Scenario.first_dive().layout
	var sim := DiveSimulation.new(layout)
	sim.advance(1.0)
	sim.start_below(layout.boundary_depths()[1] + 50.0)
	assert_float(sim.depth()).is_less(1.0)
	sim.start_dark(0.5)
	assert_bool(sim.plasma_lost()).is_false()


func test_starting_dark_sealed_in_strands_the_lithocraft_with_the_head_worn() -> void:
	var layout := Scenario.first_dive().layout
	var sim := DiveSimulation.new(layout)
	sim.start_below(layout.boundary_depths()[1] + 50.0)
	sim.start_dark(0.5)
	assert_bool(sim.plasma_lost()).is_true()
	assert_bool(sim.stranded()).is_true()
	assert_float(sim.head_wear()).is_greater(0.0)
	assert_array(DiveTestKit.types(sim.take_events())).contains([&"plasma_lost", &"stranded"])


func test_starting_dark_with_the_tunnel_open_brings_the_lithocraft_home() -> void:
	var layout := Scenario.first_dive().layout
	var sim := DiveSimulation.new(layout)
	sim.start_below(layout.boundary_depths()[0] + 10.0)
	sim.start_dark(0.5)
	assert_bool(sim.stranded()).is_false()
	assert_bool(sim.surfaced()).is_true()


func test_a_worn_head_started_dark_is_harder_to_relight_than_a_fresh_one() -> void:
	var layout := Scenario.first_dive().layout
	var fresh := DiveSimulation.new(layout)
	fresh.start_below(layout.boundary_depths()[1] + 50.0)
	fresh.start_dark(0.0)
	var worn := DiveSimulation.new(layout)
	worn.start_below(layout.boundary_depths()[1] + 50.0)
	worn.start_dark(0.8)
	assert_float(worn.relight_chance()).is_less(fresh.relight_chance())


# --- The Shift drill -------------------------------------------------------

func test_the_shift_drill_starts_in_the_sand_a_short_way_above_the_sandstone() -> void:
	var scenario := Scenario.shift_drill()
	var sim := scenario.start()
	var boundary := scenario.layout.boundary_depths()[0]
	assert_str(sim.medium().name).is_equal(scenario.layout.medium_at(0.0).name)
	assert_float(sim.depth()).is_greater(0.0)
	assert_float(sim.depth()).is_less(boundary)
	# Nearer the Boundary than the surface.
	assert_float(boundary - sim.depth()).is_less(sim.depth())
	assert_bool(sim.plasma_lost()).is_false()
	assert_bool(sim.out_of_band()).is_false()


func test_the_shift_drill_leaves_the_crew_only_the_reactor() -> void:
	var scenario := Scenario.shift_drill()
	var sim := scenario.start()
	assert_bool(sim.autopilot(DiveSimulation.STATION_DRIVE)).is_true()
	assert_bool(sim.autopilot(DiveSimulation.STATION_THERMAL)).is_true()
	# The Shift is the crew's to make, not the Reactor's autopilot's.
	assert_bool(sim.autopilot(DiveSimulation.STATION_REACTOR)).is_false()
	for phase in scenario.phases:
		for step in phase.steps:
			assert_bool(step.station in [&"", DiveSimulation.STATION_REACTOR]).is_true()


func test_the_shift_drill_is_under_way_and_reaches_the_boundary_with_no_crew_command() -> void:
	var sim := Scenario.shift_drill().start()
	var before := sim.depth()
	assert_dict(DiveTestKit.run_until(sim, &"boundary_approaching", 600.0, [], 0.5)).is_not_empty()
	assert_float(sim.depth()).is_greater(before)
	assert_dict(DiveTestKit.run_until(sim, &"boundary_crossed", 600.0, [], 0.5)).is_not_empty()


func test_the_shift_drills_checklist_and_orders_tick_as_the_shift_is_made() -> void:
	var scenario := Scenario.shift_drill()
	var below := scenario.layout.medium_at(scenario.layout.boundary_depths()[0] + 0.01)
	var below_wobble := DiveTestKit.wobble_in(below)
	var sim := scenario.start()
	sim.read_orders()
	sim.advance(0.1)
	assert_str(DiveTestKit.step_state(sim, &"read_orders")).is_equal(DiveSimulation.STEP_DONE)
	assert_str(DiveTestKit.next_step_id(sim)).is_equal(&"pretune_standby")
	assert_dict(DiveTestKit.run_until(sim, &"boundary_approaching", 600.0, [], 0.5)).is_not_empty()
	assert_str(DiveTestKit.step_state(sim, &"pretune_standby")).is_equal(DiveSimulation.STEP_PENDING)
	# The drill began with a pulse: there is a guess to pretune against.
	# It is of the rock below, off the truth as a poor scan's is, and nearer
	# it than no guess at all would be: STANDBY as it began, tuned for the
	# rock the Head is in.
	var guess := sim.wobble_ahead_frequency()
	assert_bool(is_nan(guess)).is_false()
	assert_float(absf(guess - below_wobble.x)).is_less(absf(sim.wobble_frequency() - below_wobble.x))
	DiveTestKit.tune(sim, DiveSimulation.CHANNEL_STANDBY, DiveTestKit.wobble_ahead(sim))
	sim.advance(0.1)
	assert_str(DiveTestKit.step_state(sim, &"pretune_standby")).is_equal(DiveSimulation.STEP_DONE)
	assert_dict(DiveTestKit.run_until(sim, &"boundary_crossed", 600.0, [], 0.1)).is_not_empty()
	assert_bool(DiveTestKit.achieved(sim, &"clean_shift")).is_false()
	sim.shift()
	sim.advance(0.1)
	assert_str(DiveTestKit.step_state(sim, &"shift")).is_equal(DiveSimulation.STEP_DONE)
	assert_bool(DiveTestKit.achieved(sim, &"clean_shift")).is_true()


func test_a_shift_drill_shift_that_leaves_the_residual_outside_the_band_is_not_clean() -> void:
	var scenario := Scenario.shift_drill()
	var sim := scenario.start()
	sim.read_orders()
	DiveTestKit.tune(sim, DiveSimulation.CHANNEL_STANDBY, DiveTestKit.wobble_in(scenario.layout.medium_at(scenario.layout.boundary_depths()[0] + 0.01)))
	DiveTestKit.run_until(sim, &"boundary_crossed", 600.0, [], 0.5)
	# STANDBY was pretuned, but the Shift is made with it well wide of the Wobble.
	DiveTestKit.shift_to(sim, DiveTestKit.wobble(sim) * Vector2(1.5, 1.0))
	sim.advance(0.1)
	assert_str(DiveTestKit.step_state(sim, &"shift")).is_equal(DiveSimulation.STEP_DONE)
	assert_bool(DiveTestKit.achieved(sim, &"clean_shift")).is_false()
	# The Shift let the Reactor's autopilot go, so the Checklist asks the crew
	# to tune ACTIVE until the Residual is inside the Band.
	assert_str(DiveTestKit.next_step_id(sim)).is_equal(&"tune_active")
	sim.advance(1.0)
	assert_str(DiveTestKit.step_state(sim, &"tune_active")).is_equal(DiveSimulation.STEP_PENDING)
	DiveTestKit.cancel_wobble(sim)
	sim.advance(0.1)
	assert_str(DiveTestKit.step_state(sim, &"tune_active")).is_equal(DiveSimulation.STEP_DONE)
	# Tuning ACTIVE afterwards does not make the Shift a clean one.
	assert_bool(DiveTestKit.achieved(sim, &"clean_shift")).is_false()


# --- Stranded in the granite ---------------------------------------------------

func test_stranded_in_the_granite_starts_stranded_and_sealed_in_with_the_clock_running() -> void:
	var scenario := Scenario.stranded_in_the_granite()
	var sim := scenario.start()
	var granite := scenario.layout.medium_at(scenario.layout.boundary_depths()[1] + 0.01)
	assert_str(sim.medium().name).is_equal(granite.name)
	assert_bool(sim.plasma_lost()).is_true()
	assert_bool(sim.stranded()).is_true()
	assert_bool(sim.tunnel_sealed()).is_true()
	assert_bool(sim.dead()).is_false()
	# The clock runs against a rescue on its way.
	var clock := sim.stranding_clock()
	assert_float(clock).is_less(INF)
	assert_float(sim.rescue_time()).is_greater(0.0)
	assert_float(sim.rescue_time()).is_less(INF)
	DiveTestKit.run(sim, 60.0)
	assert_float(sim.stranding_clock()).is_less(clock)
	# Survey aboard for the link to send on the store.
	assert_array(sim.unsold_survey()).is_not_empty()


func test_stranded_in_the_granite_starts_with_a_relight_less_sure_than_on_a_fresh_head() -> void:
	var scenario := Scenario.stranded_in_the_granite()
	var sim := scenario.start()
	var fresh := DiveSimulation.new(scenario.layout)
	fresh.start_below(sim.depth())
	fresh.start_dark(0.0)
	assert_float(sim.relight_chance()).is_less(fresh.relight_chance())


## Ends a dive of Stranded in the granite so another can begin: stranded, the
## rescue comes or the hull fails; relit and under way, the crew holds
## self-destruct at Thermal until the hull fails.
func _end_dive(sim: DiveSimulation) -> void:
	if not sim.stranded():
		sim.set_attended(DiveSimulation.STATION_THERMAL, true)
		sim.hold_self_destruct(true)
		for i in int(sim.self_destruct_hold_length()) + 1:
			sim.advance(1.0)
		sim.hold_self_destruct(false)
	assert_bool(DiveTestKit.fly_until(sim, func(s: DiveSimulation) -> bool: return s.surfaced() or s.dead(), 20000.0)).is_true()


## Stranded in the granite after the orders are read and a first relight
## tried that lit the Head (`lit`) or did not. The Head's luck runs on from
## dive to dive, so it dives again (the rescue left to come, or not) until the
## first relight goes that way. The relight's luck has a fixed seed, so the
## same dives come every run.
func _first_relight(lit: bool) -> DiveSimulation:
	var sim := Scenario.stranded_in_the_granite().start()
	for dive in 30:
		sim.read_orders()
		sim.advance(0.1)
		sim.relight()
		sim.advance(0.1)
		if sim.stranded() != lit:
			return sim
		_end_dive(sim)
		sim.new_dive()
	fail("no first relight %s in thirty dives" % ("lit" if lit else "failed"))
	return sim


func test_the_stranded_checklist_asks_for_a_relight_after_the_orders() -> void:
	var sim := Scenario.stranded_in_the_granite().start()
	sim.read_orders()
	sim.advance(0.1)
	assert_str(DiveTestKit.step_state(sim, &"read_orders")).is_equal(DiveSimulation.STEP_DONE)
	assert_str(DiveTestKit.next_step_id(sim)).is_equal(&"relight")


func test_a_relight_that_fails_leads_to_the_link_cooling_and_the_rescue() -> void:
	var sim := _first_relight(false)
	assert_str(DiveTestKit.phase_title(sim)).is_equal("Still dark")
	assert_str(DiveTestKit.next_step_id(sim)).is_equal(&"link")
	sim.sort_upload_queue(DiveSimulation.UPLOAD_MOST_VALUABLE_FIRST)
	sim.advance(0.1)
	assert_str(DiveTestKit.step_state(sim, &"link")).is_equal(DiveSimulation.STEP_DONE)
	assert_str(DiveTestKit.next_step_id(sim)).is_equal(&"cool")
	sim.set_heat_split(0.5)
	sim.advance(0.1)
	assert_str(DiveTestKit.step_state(sim, &"cool")).is_equal(DiveSimulation.STEP_DONE)
	assert_str(DiveTestKit.next_step_id(sim)).is_equal(&"rescued")
	assert_bool(DiveTestKit.achieved(sim, &"home_alive")).is_false()
	assert_bool(DiveTestKit.fly_until(sim, func(s: DiveSimulation) -> bool: return s.surfaced() or s.dead(), 20000.0, 1.0)).is_true()
	assert_bool(sim.surfaced()).is_true()
	assert_str(DiveTestKit.step_state(sim, &"rescued")).is_equal(DiveSimulation.STEP_DONE)
	assert_str(DiveTestKit.step_state(sim, &"paid")).is_equal(DiveSimulation.STEP_DONE)
	assert_bool(DiveTestKit.achieved(sim, &"home_alive")).is_true()


func test_a_relight_that_lights_leads_to_the_climb_home_shifting_by_hand() -> void:
	var scenario := Scenario.stranded_in_the_granite()
	var sim := _first_relight(true)
	assert_str(DiveTestKit.step_state(sim, &"relight")).is_equal(DiveSimulation.STEP_DONE)
	assert_str(DiveTestKit.phase_title(sim)).is_equal("Relit")
	sim.set_autopilot(DiveSimulation.STATION_THERMAL, true)
	sim.advance(0.1)
	sim.set_course(0.0, -90.0)
	sim.advance(0.1)
	sim.set_autopilot(DiveSimulation.STATION_DRIVE, true)
	sim.advance(0.1)
	for id in [&"thermal_autopilot", &"plot_climb", &"drive_autopilot"]:
		assert_str(DiveTestKit.step_state(sim, id)).override_failure_message(id).is_equal(DiveSimulation.STEP_DONE)
	# The Reactor is the crew's: each Boundary up, pretune standby for the
	# Medium above and Shift as the Head crosses.
	var boundaries := scenario.layout.boundary_depths()
	for b in range(boundaries.size() - 1, -1, -1):
		var above := scenario.layout.medium_at(boundaries[b] - 0.01)
		assert_dict(DiveTestKit.run_until(sim, &"boundary_approaching", 40000.0, [], 1.0,
				func() -> void: sim.set_time_rate(sim.max_time_rate()))).is_not_empty()
		# With no scan of the Boundary above there is nothing to pretune against.
		assert_str(DiveTestKit.next_step_id(sim)).is_equal(StringName("pulse_%s" % above.name))
		DiveTestKit.quiet_scan(sim, 6)
		sim.set_time_rate(1.0)
		assert_str(DiveTestKit.step_state(sim, StringName("pulse_%s" % above.name))).is_equal(DiveSimulation.STEP_DONE)
		DiveTestKit.tune(sim, DiveSimulation.CHANNEL_STANDBY, DiveTestKit.wobble_ahead(sim))
		sim.advance(0.1)
		assert_str(DiveTestKit.step_state(sim, StringName("pretune_standby_%s" % above.name))).is_equal(DiveSimulation.STEP_DONE)
		assert_dict(DiveTestKit.run_until(sim, &"boundary_crossed", 4000.0, [], 0.1)).is_not_empty()
		sim.shift()
		sim.advance(0.1)
		assert_str(DiveTestKit.step_state(sim, StringName("shift_%s" % above.name))).is_equal(DiveSimulation.STEP_DONE)
	assert_str(DiveTestKit.next_step_id(sim)).is_equal(&"climbed")
	assert_bool(DiveTestKit.fly_until(sim, func(s: DiveSimulation) -> bool: return s.surfaced() or s.dead(), 40000.0)).is_true()
	assert_bool(sim.surfaced()).is_true()
	assert_str(DiveTestKit.step_state(sim, &"climbed")).is_equal(DiveSimulation.STEP_DONE)
	assert_str(DiveTestKit.phase_title(sim)).is_equal("Home")
	assert_str(DiveTestKit.step_state(sim, &"paid")).is_equal(DiveSimulation.STEP_DONE)
	assert_bool(DiveTestKit.achieved(sim, &"home_alive")).is_true()


func test_a_second_relight_that_lights_leaves_the_dark_for_the_climb() -> void:
	var sim := Scenario.stranded_in_the_granite().start()
	for dive in 30:
		sim.read_orders()
		sim.advance(0.1)
		sim.relight()
		sim.advance(0.1)
		if sim.stranded():
			sim.relight()
			sim.advance(0.1)
			if not sim.stranded():
				break
		_end_dive(sim)
		sim.new_dive()
	assert_bool(sim.stranded()).is_false()
	assert_str(DiveTestKit.step_state(sim, &"relight")).is_equal(DiveSimulation.STEP_MISSED)
	assert_str(DiveTestKit.phase_title(sim)).is_equal("Relit")
