## The player's own settings, kept between runs in a file of the user's
## (PATH, Godot's user:// folder), never in the project: for now the mouse's
## sensitivity (#173, the play test's finding 20), set on the start menu and
## read by the Habitat as a dive starts. A missing or unreadable file gives
## the defaults. Each call takes the file's path, so a test keeps its own.
class_name PlayerSettings
extends RefCounted

const PATH := "user://settings.cfg"
## The mouse's sensitivity, a multiple of the look's own
## (CrewMember.MOUSE_SENSITIVITY): its least, its most, as it starts, and the
## start menu's step.
const SENSITIVITY_LEAST := 0.2
const SENSITIVITY_MOST := 2.0
const SENSITIVITY_DEFAULT := 1.0
const SENSITIVITY_STEP := 0.05

const _SECTION := "mouse"
const _SENSITIVITY := "sensitivity"


## The mouse's sensitivity as kept, within its least and most.
static func mouse_sensitivity(path := PATH) -> float:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return SENSITIVITY_DEFAULT
	var kept: Variant = file.get_value(_SECTION, _SENSITIVITY, SENSITIVITY_DEFAULT)
	if not (kept is float or kept is int):
		return SENSITIVITY_DEFAULT
	return clampf(float(kept), SENSITIVITY_LEAST, SENSITIVITY_MOST)


## Keeps the mouse's sensitivity, held within its least and most, beside
## any other setting in the file; gives what was kept.
static func set_mouse_sensitivity(sensitivity: float, path := PATH) -> float:
	var kept := clampf(sensitivity, SENSITIVITY_LEAST, SENSITIVITY_MOST)
	var file := ConfigFile.new()
	file.load(path)
	file.set_value(_SECTION, _SENSITIVITY, kept)
	file.save(path)
	return kept
