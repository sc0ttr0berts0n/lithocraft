## The key map: every key the crew can press, where it works and what it does.
## The one source for the Habitat's input, each Station's key panel, the key
## prompts in its readings and notices, and the F1 controls, so none of them can
## disagree with another. Stand-in keys until the Stations get their own
## widgets, levers and knobs.
class_name KeyMap
extends RefCounted

## Where a binding works when it is not at a Station.
const ANYWHERE := &"anywhere"
## Where the Cockpit's keys work: seated in it (the Drive's seat), where the
## Drive's own keys work too, but for those the Cockpit takes. Listed before
## the keys they would otherwise meet (Esc, A / D, the Drive's E).
const COCKPIT := &"cockpit"
## Where the developer's debug keys work: anywhere, but only while the numpad
## debug menu is open. Not crew controls: each runs a simulation debug command
## (DiveSimulation.debug_*) or a view toggle.
const DEBUG := &"debug"
## The mouse as a key: any mouse button pressed but the right (and the
## wheel, where something binds it).
const MOUSE := -1
## The right mouse button as a key of its own (#239): framing a panel.
const RIGHT_CLICK := -6
## The mouse's wheel as keys (#226): a notch down, up, and sideways (what
## Shift turns a wheel's notch into on a Mac). Where nothing binds them they
## press as MOUSE does, as every wheel's notch did before (find()).
const WHEEL_DOWN := -2
const WHEEL_UP := -3
const WHEEL_RIGHT := -4
const WHEEL_LEFT := -5
const _WHEELS := {
	MOUSE_BUTTON_WHEEL_DOWN: WHEEL_DOWN,
	MOUSE_BUTTON_WHEEL_UP: WHEEL_UP,
	MOUSE_BUTTON_WHEEL_RIGHT: WHEEL_RIGHT,
	MOUSE_BUTTON_WHEEL_LEFT: WHEEL_LEFT,
}

## One line per binding, in the order the F1 controls and each Station's panel
## show them:
## - `where`: ANYWHERE, COCKPIT (seated in it), DEBUG (only while the debug
##   menu is open), or the
##   simulation's name for the Station the crew must be at (the Habitat
##   checks `_at`, so handlers need not).
## - `keys`: physical keycodes (or MOUSE); the handler is told which by index.
## - `does`: what the keys do, shown beside their prompts. Several keys share
##   one line, "/" between what each does.
## - `action`: the Habitat runs `_key_<action>(index)` on a press.
## - `held` (optional, default false): not run on a press; whoever needs it
##   reads `KeyMap.held(action)` each frame. A key that acts on its press and
##   also while held (K, self-destruct) is a press binding whose handler
##   starts the hold, and reads `KeyMap.held(action)` for the release.
## A key may be bound in several places (B widens the Beam at Navigation
## and stops the link at Comms); a press runs the first binding, in this order, that applies
## where the crew stands.
const BINDINGS: Array[Dictionary] = [
	{where = ANYWHERE, keys = [MOUSE], does = "capture the mouse; then press a control at your Station, or lock on to / let go of a feature", action = &"click"},
	{where = ANYWHERE, keys = [RIGHT_CLICK], does = "frame the panel under the dot, the mouse moving the dot on it / let go", action = &"frame"},
	# The Cockpit: steering is one habit, W/S pitch, A/D yaw, Q/E roll.
	{where = COCKPIT, keys = [KEY_F], does = "out of the Cockpit, to the Arm", action = &"leave_cockpit"},
	{where = COCKPIT, keys = [KEY_W, KEY_S], does = "pitch down / up (a Glide: finely)", action = &"cockpit_pitch"},
	{where = COCKPIT, keys = [KEY_A, KEY_D], does = "yaw left / right (a Glide: finely)", action = &"cockpit_yaw"},
	{where = COCKPIT, keys = [KEY_Q, KEY_E], does = "roll left / right (straight up or down: the lean too)", action = &"cockpit_roll"},
	{where = COCKPIT, keys = [KEY_R], does = "Drive autopilot on / off", action = &"autopilot_cockpit"},
	{where = ANYWHERE, keys = [KEY_ESCAPE], does = "settings: pauses the dive and lets go of the mouse; again to resume", action = &"settings_menu"},
	{where = ANYWHERE, keys = [KEY_W, KEY_A, KEY_S, KEY_D], does = "walk", action = &"walk", held = true},
	{where = ANYWHERE, keys = [KEY_SPACE], does = "call the Arm / let go", action = &"arm"},
	{where = ANYWHERE, keys = [KEY_A, KEY_D], does = "carried: next Station left / right", action = &"next_station"},
	# Held by the Arm and facing the Column (#179): the Arm round it and along
	# it, up toward the Head or the Tail as gravity has it.
	{where = ANYWHERE, keys = [KEY_A, KEY_D], does = "held by the Arm, facing the Column: round it left / right", action = &"arm_round", held = true},
	{where = ANYWHERE, keys = [KEY_W, KEY_S], does = "held by the Arm, facing the Column: along it up / down", action = &"arm_along", held = true},
	{where = ANYWHERE, keys = [KEY_PERIOD], does = "time x4 (an unacknowledged warning holds it at x1, but stranded or self-destructing)", action = &"time_faster"},
	{where = ANYWHERE, keys = [KEY_COMMA], does = "time normal", action = &"time_normal"},
	{where = ANYWHERE, keys = [KEY_SLASH], does = "acknowledge every call sounding (its light stays lit)", action = &"acknowledge_calls"},
	{where = ANYWHERE, keys = [KEY_ENTER, KEY_KP_ENTER], does = "dive over: back to the start menu", action = &"new_dive"},
	{where = ANYWHERE, keys = [KEY_F1], does = "these controls", action = &"toggle_controls"},
	{where = ANYWHERE, keys = [KEY_TAB], does = "the checklist: orders and next step", action = &"toggle_checklist"},
	{where = ANYWHERE, keys = [KEY_F3], does = "debug overlay", action = &"toggle_debug"},
	{where = ANYWHERE, keys = [KEY_KP_SUBTRACT], does = "debug menu", action = &"debug_menu"},
	{where = ANYWHERE, keys = [KEY_F4], does = "debug: Navigation's next scan view", action = &"scan_view"},
	# E at every Station: its autopilot's switch (DiveSimulation.set_autopilot()).
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_E], does = "autopilot on / off", action = &"autopilot_navigation"},
	# Navigation's pair (#197): PLOT's dials, coarse on letters and fine on the
	# arrows (the Reactor's tuning line's habit), the scope's zoom and 3D view,
	# COURSE TO TARGET and its own EXEC (the prototype's Enter is the start
	# menu's, so Backspace beside it); PROSPECT's Sweep and Targets.
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_U], does = "the scope ARC / ROSE", action = &"scope_arc"},
	# The dials turn by the wheel too, as a flight simulator's knobs (#226):
	# over a dial a notch is the fine step, with Shift (or sideways) the coarse.
	{where = DiveSimulation.STATION_NAVIGATION, keys = [WHEEL_DOWN, WHEEL_UP, WHEEL_RIGHT, WHEEL_LEFT],
			does = "over a dial: turn it a fine step (Shift: a coarse step)", action = &"dial_wheel"},
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_Z, KEY_X], does = "Course pitch -/+15 deg", action = &"plot_pitch_step"},
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_J, KEY_L], does = "Course heading -/+15 deg", action = &"plot_heading_step"},
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_UP, KEY_DOWN], does = "Course pitch -/+1 deg (up climbs)", action = &"plot_pitch_fine"},
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_LEFT, KEY_RIGHT], does = "Course heading -/+1 deg", action = &"plot_heading_fine"},
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_T], does = "COURSE TO TARGET: aim the Course at the picked Target", action = &"course_to_target"},
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_Y], does = "the next Target", action = &"next_target"},
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_BACKSPACE], does = "EXEC: the pending Course made live", action = &"exec_navigation"},
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_C, KEY_C | KEY_MASK_SHIFT], does = "the scope zoom out / in", action = &"scope_zoom"},
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_G], does = "the scope's 3D view / plan and section", action = &"scope_3d"},
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_P], does = "pulse", action = &"pulse"},
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_Q], does = "Quiet Ship", action = &"quiet_ship"},
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_B], does = "Beam width: WID, MID, NAR in turn", action = &"beam_width"},
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_O], does = "Beam pulses by itself on / off", action = &"beam_pulsing"},
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_MINUS, KEY_EQUAL], does = "Glide plot -/+50 m, no further than the heat allows", action = &"plot_glide_step"},
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_M], does = "Glide plot: all the scan shows (or the heat allows) / clear", action = &"plot_glide_all"},
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_V], does = "Sweep: start / stop", action = &"sweep"},
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_BRACKETLEFT, KEY_BRACKETRIGHT], does = "Sweep range shorter / longer", action = &"sweep_range"},
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_F, KEY_H], does = "beam roll left / right", action = &"beam_aim_across"},
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_K, KEY_I], does = "beam pitch down / up", action = &"beam_aim_up"},
	{where = DiveSimulation.STATION_NAVIGATION, keys = [KEY_R], does = "AHEAD", action = &"beam_aim_ahead"},
	{where = DiveSimulation.STATION_DRIVE, keys = [KEY_E], does = "autopilot on / off", action = &"autopilot_drive"},
	{where = DiveSimulation.STATION_DRIVE, keys = [KEY_F], does = "into the Cockpit", action = &"enter_cockpit"},
	{where = DiveSimulation.STATION_DRIVE, keys = [KEY_T, KEY_G], does = "throttle +/-10%", action = &"power_step"},
	{where = DiveSimulation.STATION_DRIVE, keys = [KEY_Y, KEY_H], does = "steering effort +/-10%", action = &"effort_step"},
	# The Drive's panel is the glance (#195): no Nudge is worked from it; the
	# Cockpit's W/S, A/D and Q/E nudge.
	{where = DiveSimulation.STATION_DRIVE, keys = [KEY_X], does = "EXEC: make the autopilot's pending Course live", action = &"exec_drive"},
	{where = DiveSimulation.STATION_DRIVE, keys = [KEY_O], does = "back to the Course", action = &"end_override"},
	{where = DiveSimulation.STATION_DRIVE, keys = [KEY_B], does = "roll back upright", action = &"hold_upright"},
	{where = DiveSimulation.STATION_DRIVE, keys = [KEY_V], does = "Glide: start the plotted one / drop out", action = &"glide"},
	{where = DiveSimulation.STATION_BORE, keys = [KEY_E], does = "autopilot on / off", action = &"autopilot_bore"},
	{where = DiveSimulation.STATION_BORE, keys = [KEY_H], does = "Drive halt: stop to look", action = &"drive_halt"},
	{where = DiveSimulation.STATION_BORE, keys = [KEY_Q, KEY_R], does = "click mode on the zoomed Column: MARK A / MARK B", action = &"mark"},
	{where = DiveSimulation.STATION_COMMS, keys = [KEY_U], does = "sort the queue once: most valuable, newest or oldest first", action = &"sort_queue"},
	{where = DiveSimulation.STATION_COMMS, keys = [KEY_B], does = "stop / start the link", action = &"link"},
	{where = DiveSimulation.STATION_COMMS, keys = [KEY_Y, KEY_H], does = "the selected record up / down the queue", action = &"queue_move"},
	{where = DiveSimulation.STATION_COMMS, keys = [KEY_N], does = "read the oldest unread message", action = &"read_message"},
	{where = DiveSimulation.STATION_THERMAL, keys = [KEY_E], does = "autopilot on / off", action = &"autopilot_thermal"},
	{where = DiveSimulation.STATION_THERMAL, keys = [KEY_C, KEY_V], does = "heat out / into the Column", action = &"heat_split"},
	{where = DiveSimulation.STATION_THERMAL, keys = [KEY_K], does = "hold: self-destruct; again: cancel", action = &"self_destruct"},
	{where = DiveSimulation.STATION_REACTOR, keys = [KEY_E], does = "autopilot on / off", action = &"autopilot_reactor"},
	{where = DiveSimulation.STATION_REACTOR, keys = [KEY_C], does = "tune STANDBY / ACTIVE", action = &"select_channel"},
	# FREQ and AMP on one control line, on the arrow keys (#194).
	{where = DiveSimulation.STATION_REACTOR, keys = [KEY_LEFT, KEY_RIGHT], does = "Counter-wave frequency down / up", action = &"tune_frequency"},
	{where = DiveSimulation.STATION_REACTOR, keys = [KEY_DOWN, KEY_UP], does = "Counter-wave amplitude down / up", action = &"tune_amplitude"},
	{where = DiveSimulation.STATION_REACTOR, keys = [KEY_R], does = "swap STANDBY in: the Shift", action = &"shift"},
	{where = DiveSimulation.STATION_REACTOR, keys = [KEY_I], does = "stranded: relight the Head", action = &"relight"},
	{where = DiveSimulation.STATION_REACTOR, keys = [KEY_P], does = "spot shot: pulse at where the path crosses the next Boundary", action = &"spot_shot"},
	{where = DiveSimulation.STATION_REACTOR, keys = [KEY_U], does = "the left panel's other tab: SHIFT DIAL / POWER", action = &"reactor_tab"},
	# The numpad debug menu, laid out as the numpad: one key each, so the
	# menu can write what each does beside it.
	{where = DEBUG, keys = [KEY_KP_DIVIDE], does = "debug overlay (F3)", action = &"debug_overlay"},
	{where = DEBUG, keys = [KEY_KP_MULTIPLY], does = "surface now", action = &"debug_surface"},
	{where = DEBUG, keys = [KEY_KP_ADD], does = "skip 5 minutes", action = &"debug_skip"},
	{where = DEBUG, keys = [KEY_KP_7], does = "hull wear +10%", action = &"debug_hull_wear_up"},
	{where = DEBUG, keys = [KEY_KP_4], does = "hull wear -10%", action = &"debug_hull_wear_down"},
	{where = DEBUG, keys = [KEY_KP_1], does = "hull to the brink", action = &"debug_hull_brink"},
	{where = DEBUG, keys = [KEY_KP_8], does = "Head wear +10%", action = &"debug_head_wear_up"},
	{where = DEBUG, keys = [KEY_KP_5], does = "Head wear -10%", action = &"debug_head_wear_down"},
	{where = DEBUG, keys = [KEY_KP_2], does = "detune ACTIVE now", action = &"debug_detune"},
	{where = DEBUG, keys = [KEY_KP_9], does = "to the next Boundary", action = &"debug_next_boundary"},
	{where = DEBUG, keys = [KEY_KP_6], does = "strand now", action = &"debug_strand"},
	{where = DEBUG, keys = [KEY_KP_3], does = "lose the plasma", action = &"debug_lose_plasma"},
	{where = DEBUG, keys = [KEY_KP_0], does = "refill the emergency store", action = &"debug_refill_store"},
	{where = DEBUG, keys = [KEY_KP_PERIOD], does = "self-destruct now", action = &"debug_self_destruct"},
]

## Short names for keys where Godot's own is long or a word for a symbol.
const _NAMES := {
	KEY_PERIOD: ".",
	KEY_COMMA: ",",
	KEY_MINUS: "-",
	KEY_EQUAL: "=",
	KEY_SLASH: "/",
	KEY_ESCAPE: "Esc",
	KEY_KP_ENTER: "Enter",
	MOUSE: "Click",
	RIGHT_CLICK: "Right click",
	WHEEL_DOWN: "Wheel down",
	WHEEL_UP: "Wheel up",
	WHEEL_RIGHT: "Wheel right",
	WHEEL_LEFT: "Wheel left",
	KEY_KP_ADD: "Num +",
	KEY_KP_SUBTRACT: "Num -",
	KEY_KP_MULTIPLY: "Num *",
	KEY_KP_DIVIDE: "Num /",
	KEY_KP_PERIOD: "Num .",
	KEY_NUMLOCK: "Num Lock",
	KEY_BRACKETLEFT: "[",
	KEY_BRACKETRIGHT: "]",
}


## Every binding, each with every field (`held` filled in).
static func bindings() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for binding in BINDINGS:
		var full := binding.duplicate()
		full.held = binding.get(&"held", false)
		all.append(full)
	return all


## The bindings that work at one place (ANYWHERE or a Station), in order.
static func bindings_at(where: StringName) -> Array[Dictionary]:
	var here: Array[Dictionary] = []
	for b in bindings():
		if b.where == where:
			here.append(b)
	return here


## The binding for an action, or {} if there is none.
static func binding(action: StringName) -> Dictionary:
	for b in bindings():
		if b.action == action:
			return b
	return {}


## Every place with keys, ANYWHERE first, in the order they first appear,
## but the Cockpit, which comes after the Drive it belongs to (its keys are
## listed early only so they come first where they meet others).
static func places() -> Array[StringName]:
	var found: Array[StringName] = []
	for b in BINDINGS:
		if not found.has(b.where) and b.where != COCKPIT:
			found.append(b.where)
	found.insert(found.find(DiveSimulation.STATION_DRIVE) + 1, COCKPIT)
	return found


## What a press of `code` runs where the crew stands (`wheres`: ANYWHERE and
## the Stations they are at): `{action, index}`, or {} when nothing. A
## wheel's notch nothing binds there presses as MOUSE; a Shift-held key
## nothing binds with Shift there presses as the key alone.
static func find(code: int, wheres: Array) -> Dictionary:
	for b in bindings():
		if b.held or not wheres.has(b.where):
			continue
		var index: int = b.keys.find(code)
		if index >= 0:
			return {action = b.action, index = index}
	if code in _WHEELS.values():
		return find(MOUSE, wheres)
	if code > 0 and code & KEY_MASK_SHIFT:
		return find(code & ~KEY_MASK_SHIFT, wheres)
	return {}


## The key code a fresh press in this event is, MOUSE for a mouse button, a
## WHEEL_ code for a wheel's notch, or KEY_NONE for anything else (a release,
## an echo, motion). A key pressed with Shift held carries KEY_MASK_SHIFT
## (Shift+C, #246), named "Shift+C" by name_of().
static func code_of(event: InputEvent) -> int:
	if event is InputEventMouseButton and event.pressed:
		var button := (event as InputEventMouseButton).button_index
		return RIGHT_CLICK if button == MOUSE_BUTTON_RIGHT else _WHEELS.get(button, MOUSE)
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		var shift := key.shift_pressed and key.physical_keycode != KEY_SHIFT
		return key.physical_keycode | (KEY_MASK_SHIFT if shift else 0)
	return KEY_NONE


## Whether each of a held binding's keys is down now, in its key order.
static func held(action: StringName) -> Array[bool]:
	var down: Array[bool] = []
	for code in binding(action).keys:
		down.append(Input.is_physical_key_pressed(code))
	return down


## A key's short name as written in text: "T", "Enter", ".", "Num 7".
static func name_of(code: int) -> String:
	if code >= KEY_KP_0 and code <= KEY_KP_9:
		return "Num %d" % (code - KEY_KP_0)
	# The fallback is built only for a code with no name of its own: a mouse
	# code (negative) handed to OS.get_keycode_string() logs a Unicode error.
	return _NAMES[code] if _NAMES.has(code) else OS.get_keycode_string(code)


## An action's keys for a reading or notice: "[N/M]"; with `index`, only
## that one of them: "[N]".
static func label(action: StringName, index := -1) -> String:
	var keys: Array = binding(action).keys
	if index >= 0:
		keys = [keys[index]]
	var names := PackedStringArray()
	for code in keys:
		if not names.has(name_of(code)):
			names.append(name_of(code))
	return "[%s]" % "/".join(names)
