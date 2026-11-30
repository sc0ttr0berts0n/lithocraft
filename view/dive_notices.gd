## The centre notice, the one line of screen-space text the crew reads
## (story 52), and what it says as the dive's events come: a stranding, a
## relight, self-destruct started or cancelled, and the end of a dive, whose
## lurch settles to still before the outcome shows. Owned by the Habitat,
## which hands it each event as the simulation raises it.
class_name DiveNotices
extends RefCounted

## How long a passing notice stays on screen, in seconds.
const NOTICE_S := 8.0

var sim: DiveSimulation
## The notice: where the dive stands (a stranding, a death, the breakdown of
## what a dive was paid) or a passing word.
var _notice: Label
## Seconds left showing a passing notice; 0 while the notice stays until
## replaced, or none shows.
var _notice_left := 0.0
## The end of a dive: the lurch that settles to still, then the outcome
## sentence over the breakdown, held in _outcome_lines until the view is still.
var _outcome_screen := OutcomeScreen.new()
var _outcome_lines: Array = []


## A plain notice in the middle of the screen, hidden until needed, on
## `overlay`. The border is the Reactor's hue (`border`), an object's in the
## room, not a reading's.
func build(overlay: Node, border: Color) -> void:
	_notice = Label.new()
	_notice.set_anchors_preset(Control.PRESET_CENTER)
	_notice.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_notice.grow_vertical = Control.GROW_DIRECTION_BOTH
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice.add_theme_font_size_override(&"font_size", 26)
	_notice.add_theme_color_override(&"font_color", Color("ffd0b0"))
	var backing := StyleBoxFlat.new()
	backing.bg_color = Color(0.08, 0.02, 0.0, 0.85)
	backing.border_color = border
	backing.set_border_width_all(2)
	backing.set_content_margin_all(24)
	_notice.add_theme_stylebox_override(&"normal", backing)
	_notice.visible = false
	overlay.add_child(_notice)


## Shows the centre notice; for `seconds` if above 0, else until replaced.
func show(lines: Array, seconds: float) -> void:
	_notice.text = "\n".join(lines)
	_notice.visible = true
	_notice_left = seconds


## Whether a notice shows now, and what it says.
func showing() -> bool:
	return _notice.visible


func text() -> String:
	return _notice.text


## Each step: a passing notice goes once its time is up.
func fade(delta: float) -> void:
	if _notice_left <= 0.0:
		return
	_notice_left -= delta
	if _notice_left <= 0.0:
		_notice.visible = false


## Once the dive is over, each step: the end lurch's shake (metres), settling
## to exactly 0, and the outcome once it is still.
func ending_shake(delta: float) -> float:
	var shake := _outcome_screen.step(delta)
	if _outcome_screen.still() and not _outcome_lines.is_empty():
		show(_outcome_lines, 0.0)
		_outcome_lines = []
	return shake


## Whether the end lurch is still settling, before the outcome shows.
func settling() -> bool:
	return _outcome_screen.settling()


## The plasma is lost and the tunnel sealed: stranded, on the emergency
## store, a rescue on its way. Tell the crew where, the race between the
## rescue and the stranding clock, what is aboard, and what the store can buy:
## a relight at the Reactor, cooling at Thermal, or the link sending the
## survey up as insurance.
func stranded(event: Dictionary) -> void:
	show([
		"STRANDED  at %.0f m" % event.depth,
		"The plasma is lost and the tunnel behind is sealed: on the emergency store.",
		"Rescue in %s.  Hull lasts %s as the rock's heat soaks in." % [
			duration(event.rescue_time), duration(event.clock)],
		"Survey aboard: %d stretches, worth %.0f: home with the rescue, lost if the hull fails" % [
			event.aboard_stretches, event.aboard],
		"",
		"%s at the Reactor: relight the Head (chance %d%%, costs %d%% of the store)" % [
			KeyMap.label(&"relight"), roundi(sim.relight_chance() * 100.0),
			roundi(sim.relight_store_share() * 100.0)],
		"%s at Thermal: run the pumps on the store to cool the hull" % KeyMap.label(&"heat_split", 1),
		"%s at Comms: stop or start the link, which runs on the store" % KeyMap.label(&"link"),
		_stranded_self_destruct_line(),
		"%s wait faster" % KeyMap.label(&"time_faster"),
	], 0.0)


## The STRANDED notice's word on self-destruct: one running carries on as
## the store dumped into the hull, else how to give up that way.
func _stranded_self_destruct_line() -> String:
	if sim.self_destructing():
		return "SELF-DESTRUCT runs on: the store is dumping into the hull.  %s at Thermal to cancel" % (
				KeyMap.label(&"self_destruct"))
	return "Hold %s at Thermal %.0f s: self-destruct, dumping the store into the hull" % [
			KeyMap.label(&"self_destruct"), sim.self_destruct_hold_length()]


## A relight's outcome: lit, the dive goes on; failed or refused, the crew
## are still stranded, with what is left in the store.
func relight_result(event: Dictionary) -> void:
	var left := roundi(event.store / sim.emergency_store_capacity() * 100.0)
	match event.outcome:
		&"lit":
			show(["RELIT  The Head's plasma holds again",
					"Store left %d%%. Power up at the Drive %s." % [left, KeyMap.label(&"power_step", 0)]], NOTICE_S)
		&"failed":
			show(["RELIGHT FAILED  the pulse is spent", "Store left %d%%" % left,
					"%s try again, or wait for the rescue" % KeyMap.label(&"relight")], 0.0)
		&"refused":
			show(["RELIGHT REFUSED  the store cannot pay the pulse",
					"Store left %d%%" % left, "Wait for the rescue"], 0.0)


## The hull failed and the crew died: the dive is over. Under the outcome
## sentence, the breakdown: the unsold survey lost, what was paid and kept,
## and the rebuy (shown, not charged while there is no balance to take it
## from). `shake_m` is the crew's shake as it ended.
func hull_failed(event: Dictionary, shake_m: float) -> void:
	_end_dive([
		"Unsold survey lost: %d stretches, worth %.0f" % [event.lost_stretches, event.lost],
		"Paid for this dive: %.0f   Paid in all: %.0f" % [event.amount, event.total_paid],
		"Rebuy: %.0f  (charged %.0f: no balance yet)" % [event.rebuy, event.rebuy_charged],
		"",
		"%s back to the start menu" % KeyMap.label(&"new_dive"),
	], shake_m)


## The dive has ended: the view lurches from its shake now (`shake_m`) and
## settles to still, then shows the outcome sentence (DiveSimulation.outcome())
## above the `breakdown`. Whatever notice was up goes as the lurch begins.
func _end_dive(breakdown: Array, shake_m: float) -> void:
	_outcome_lines = [OutcomeScreen.sentence(sim.outcome()), ""] + breakdown
	_outcome_screen.start(shake_m)
	_notice.visible = false
	_notice_left = 0.0


## Self-destruct has started: under way the Stations are taken off the crew
## and every bit of heat goes outward; stranded, the store goes into the hull.
## Either way a cancel puts the crew's settings back.
func self_destruct_started(event: Dictionary) -> void:
	show([
		"SELF-DESTRUCT",
		"The emergency store is dumping into the hull as heat." if event.stranded
			else "Reactor to full, all heat outward. The Stations are off the crew.",
		"%s at Thermal to cancel and put your settings back.  %s wait faster" % [
			KeyMap.label(&"self_destruct"), KeyMap.label(&"time_faster")],
	], NOTICE_S)


## Self-destruct cancelled: the Stations are the crew's again, set as they
## were just before it started; only the wear done (and the store spent) stay.
func self_destruct_cancelled(event: Dictionary) -> void:
	show([
		"SELF-DESTRUCT CANCELLED",
		"The Stations are yours again, set as before it began. Pumps on store %d%%." % roundi(
				sim.heat_split() * 100.0) if event.stranded
			else "The Stations are yours again, set as before it began: Drive %d%%, heat %d%% to the Column." % [
				roundi(sim.power() * 100.0), roundi(sim.heat_split() * 100.0)],
		"The store it spent stays spent, and the wear it did stays." if event.stranded
			else "The wear it did stays.",
	], NOTICE_S)


## However the Lithocraft reached the surface (surfaced, rescued, or brought
## home through the open tunnel) and the survey sold: under the outcome
## sentence, what this dive was paid and why, the repairs to its hull and Head
## and any rescue taken out, until the crew starts another dive. `shake_m` is
## the crew's shake as it ended.
func paid(event: Dictionary, shake_m: float) -> void:
	var lines := ["The survey is sold."]
	lines.append_array([
		"Paid for this dive: %.0f" % event.amount,
		"  up the link under way %.0f, carried home %.0f" % [event.by_link, event.carried_home],
		"  hull repair -%.0f, Head repair -%.0f" % [event.hull_repair, event.head_repair],
	])
	if event.rescue > 0.0:
		lines.append("  rescue -%.0f" % event.rescue)
	if event.covered > 0.0:
		lines.append("  the rest, %.0f beyond what the dive earned, is on us" % event.covered)
	lines.append("Column recorded %.0f m in %d stretches, quality %d%%" % [
			event.metres, event.stretches, roundi(event.mean_quality * 100.0)])
	if event.lost_to_quality >= 0.5:
		lines.append("  heat and shuttering cost %.0f of pristine records" % event.lost_to_quality)
	if event.features > 0:
		lines.append("Features recorded: %d, worth %.0f" % [event.features, event.feature_worth])
	if not event.targets.is_empty():
		lines.append("Targets identified: %s, worth %.0f" % [", ".join(event.targets.map(
				func(label: StringName) -> String: return String(label))), event.target_worth])
	var by_medium: Dictionary = event.by_medium
	var media := PackedStringArray()
	for medium in by_medium:
		media.append("%s %.0f" % [String(medium).capitalize(), by_medium[medium]])
	lines.append("By rock: " + "  ".join(media))
	lines.append("Paid in all: %.0f" % event.total_paid)
	lines.append("")
	lines.append("%s back to the start menu" % KeyMap.label(&"new_dive"))
	_end_dive(lines, shake_m)


## Seconds as h:mm:ss or m:ss; for ever as "holds". The notice's way of
## writing a time, which Thermal's and Comms' status lines share.
static func duration(seconds: float) -> String:
	if is_inf(seconds):
		return "holds"
	var s := roundi(seconds)
	if s >= 3600:
		return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	return "%d:%02d" % [s / 60, s % 60]
