## Station calls, the master acknowledge and the time rate.
##
## Each step the simulation offers every call the state after the step makes
## (offer()), each Station keeping its most urgent, then settles them
## (settle()): a call that begins, or changes reason, is announced and
## sounds; an acknowledged one sounds again once it has grown
## _CALL_SOUNDS_AGAIN_RISE more urgent; a report that becomes a warning sounds
## again. A warning that sounds anew returns the time rate to normal, and
## while one sounds, unacknowledged, the rate cannot be raised above 1.
##
## It knows nothing of why a Station calls: what calls, and how far along its
## range, is the simulation's to say.
##
## Owned by the simulation, which answers for it (a subsystem: see
## docs/conventions/simulation-interface.md).
class_name StationCalls
extends RefCounted

## How urgently each kind of call is made, 0 to 1, by its reason: x when it
## begins, y at its worst (the hull at the damage temperature, a Station given
## nothing, the Tail about to leave the tunnel open, a feature about to leave
## through the Tail, the Residual so far outside the Band that the Head grinds
## at its roughest, the Boundary reached, a Glide hard against its sheath's
## wall). So a Residual outside the Band and a hot hull always call louder
## than a feature passing by. Losing the plasma calls as loudly as anything
## can. A Glide ending and the Head waiting at idle after one put the vessel at
## no risk, so both only report. A Glide off its line wears the Head and the
## hull, so it warns; while the Drive's autopilot holds the Glide, whose loose
## rule lets it past the slack as it holds, it only reports (#161). A Station
## starved through a planned low power (Quiet Ship, the idle after a Glide)
## only reports too, until the Reactor gives less than the Habitat needs
## (#177; the simulation says which, through offer()'s `reports`). Tuned for
## play (ADR 0001).
const _RANGES := {
	&"heat_warning": Vector2(0.5, 1.0),
	&"starved": Vector2(0.3, 0.8),
	&"tunnel_about_to_seal": Vector2(0.4, 0.9),
	&"feature_in_column": Vector2(0.2, 0.6),
	&"out_of_band": Vector2(0.6, 1.0),
	&"boundary_approaching": Vector2(0.2, 0.5),
	&"stranded": Vector2(1.0, 1.0),
	&"plasma_lost": Vector2(1.0, 1.0),
	&"glide_ending": Vector2(0.2, 0.4),
	&"head_at_idle": Vector2(0.2, 0.2),
	&"off_glide_line": Vector2(0.35, 0.7),
}
## How much more urgent an acknowledged call must grow, on the 0 to 1 scale,
## from its urgency when acknowledged before it sounds again: a quarter, so a
## call creeping along its range sounds again once at most, and one that
## worsens sharply sounds at once. Tuned for play (ADR 0001).
const _CALL_SOUNDS_AGAIN_RISE := 0.25
## The calls that only report: they never touch the time rate (every other
## call is a warning, the vessel at risk). Science does not stop the clock.
const _REPORTS := [&"feature_in_column", &"glide_ending", &"head_at_idle"]
## Seconds before the crossing, by the Boundary countdown, at which the
## Boundary call begins while STANDBY is inside the Band against the scan's
## guess: a crew already tuned needs only this long. The developer's "30
## second window" (27 November 2026); tuned for play (ADR 0001).
const _BOUNDARY_CALL_READY_S := 30.0
## The fastest the simulation may be run, as a multiple of normal. Turns take
## minutes at normal rate. Tuned for play (ADR 0001).
const _MAX_TIME_RATE := 64.0
## Longest step taken while running fast, in simulated seconds, so a fast rate
## costs a few steps a frame, not one per normal-rate frame.
const _FAST_STEP_S := 0.25

## Each calling Station's call: StringName -> [reason StringName, urgency,
## warns].
var _calls := {}
## Each acknowledged call's Station: StringName -> its urgency when the crew
## acknowledged it. A call not here sounds.
var _acknowledged := {}
## How many times normal the simulation runs, 1 or more.
var _time_rate := 1.0


## Offers this Station's call for `reason` into `offered` (StringName -> [reason,
## urgency, warns]), `share` how far along its range things have gone, 0 to 1,
## keeping the most urgent call for each Station: a warning unless its reason
## is one of _REPORTS or `reports` says this one only reports.
static func offer(offered: Dictionary, station: StringName, reason: StringName, share: float,
		reports := false) -> void:
	var call_range: Vector2 = _RANGES[reason]
	var urgency := lerpf(call_range.x, call_range.y, clampf(share, 0.0, 1.0))
	if not offered.has(station) or offered[station][1] < urgency:
		offered[station] = [reason, urgency, not (reports or reason in _REPORTS)]


## Makes the calls `offered` this step the calls now: those begun or changed
## raise &"station_call" into `events`, and a warning sounding anew returns
## the time rate to normal unless `rate_held` (self-destruct has the
## Stations).
func settle(offered: Dictionary, events: Array[Dictionary], rate_held: bool) -> void:
	for station in offered:
		var was: StringName = _calls[station][0] if _calls.has(station) else &""
		var was_warning: bool = _calls.has(station) and _calls[station][2]
		var reason: StringName = offered[station][0]
		var urgency: float = offered[station][1]
		var warns: bool = offered[station][2]
		var anew := false
		if reason != was:
			events.append({type = &"station_call", station = station,
					reason = reason, urgency = urgency})
			anew = true
		elif warns and not was_warning:
			anew = true  # A report become a warning: the Drive's autopilot let go.
		elif _acknowledged.has(station) \
				and urgency >= _acknowledged[station] + _CALL_SOUNDS_AGAIN_RISE:
			anew = true
		if anew:
			_acknowledged.erase(station)
			if warns and not rate_held:
				_time_rate = 1.0
	for station in _acknowledged.keys():
		if not offered.has(station):
			_acknowledged.erase(station)
	_calls = offered


## The master acknowledge: every call now sounding falls silent.
func acknowledge() -> void:
	for station in _calls:
		if not _acknowledged.has(station):
			_acknowledged[station] = _calls[station][1]


## No Station calls, and time runs at normal rate: the dive is over.
func silence() -> void:
	_calls = {}
	_acknowledged = {}
	_time_rate = 1.0


func urgency(station: StringName) -> float:
	return _calls[station][1] if _calls.has(station) else 0.0


func reason(station: StringName) -> StringName:
	return _calls[station][0] if _calls.has(station) else &""


func sounding(station: StringName) -> bool:
	return _calls.has(station) and not _acknowledged.has(station)


func warns(station: StringName) -> bool:
	return _calls.has(station) and _calls[station][2]


## True while any Station's warning sounds, unacknowledged.
func warning_sounds() -> bool:
	for station in _calls:
		if sounding(station) and warns(station):
			return true
	return false


## Sets the time rate, clamped to 1..max_time_rate(), and to 1 while a warning
## sounds unless `free` (stranded, or self-destruct running).
func set_time_rate(rate: float, free: bool) -> void:
	var fastest := 1.0 if warning_sounds() and not free else _MAX_TIME_RATE
	_time_rate = clampf(rate, 1.0, fastest)


## Returns the time rate to normal.
func back_to_normal() -> void:
	_time_rate = 1.0


func time_rate() -> float:
	return _time_rate


static func max_time_rate() -> float:
	return _MAX_TIME_RATE


## The longest step taken while running fast, in simulated seconds.
static func fast_step() -> float:
	return _FAST_STEP_S


## True while the Boundary call waits for a crew that is ready: STANDBY's
## predicted Residual is inside the Band (NAN, with no scan, never is) and the
## Boundary countdown is further off than _BOUNDARY_CALL_READY_S.
static func boundary_call_waits(standby_residual: float, band: float, countdown: float) -> bool:
	return standby_residual <= band and countdown > _BOUNDARY_CALL_READY_S
