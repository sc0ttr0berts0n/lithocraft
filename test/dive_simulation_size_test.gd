# The simulation's main class is held to its size (ticket #164): it keeps the
# interface and delegates, and new work lands in a subsystem class of its own
# (docs/conventions/simulation-interface.md, "Subsystems"). Not a tuned
# constant of the game: a limit on the code, set a little above where #164
# left the file (3,619 lines, from 4,641). Raise it only with a reason, and
# move a subsystem out rather than raise it far.
extends GdUnitTestSuite

const _MOST_LINES := 3700


func test_the_simulation_s_main_class_stays_within_its_size() -> void:
	var lines := FileAccess.get_file_as_string("res://sim/dive_simulation.gd").split("\n").size()
	assert_int(lines).is_greater(1000)  # The file was read.
	assert_int(lines).override_failure_message(
			"sim/dive_simulation.gd has %d lines, past %d: put the new work in a subsystem class (docs/conventions/simulation-interface.md)"
			% [lines, _MOST_LINES]).is_less_equal(_MOST_LINES)
