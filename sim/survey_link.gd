## The survey data aboard, its sending up the link to the surface, and its
## payment: what is waiting aboard and in what order it goes up, what has
## reached the surface and been paid for (across every dive), and what each
## dive came to once the Lithocraft is home.
##
## Each record (a stretch, or a record of a feature) goes up as one
## transmission, all or nothing: it is paid for only once all of it is up. A
## pause (Quiet Ship) holds what has gone; a cut link (stopped, or the light
## up the tunnel lost to the seal) loses every transmission part-way up, which
## must then go again from its start.
## Whatever is still aboard when the Lithocraft reaches the surface is sold
## there; whatever is aboard when the crew dies is lost.
##
## How fast the link carries is the tunnel's (Tunnel); it is handed the metres
## to send each step. It knows nothing of the path or the layout.
##
## Owned by the simulation, which answers for it (a subsystem: see
## docs/conventions/simulation-interface.md). Unlike the others it is kept
## from dive to dive, since what was paid is kept: begin_dive() starts a dive's
## part afresh.
class_name SurveyLink
extends RefCounted

## The sorts the crew can ask of the queue (sort()), each done once: the
## queue then holds that order, new records joining at its foot.
const OLDEST_FIRST := &"oldest_first"
const NEWEST_FIRST := &"newest_first"
const MOST_VALUABLE_FIRST := &"most_valuable_first"

## What the link draws while sending, in the units of set_power(). Counted
## only once the plasma is lost, when it runs on the emergency store. Real
## basis: a sound source strong enough to carry through rock takes power.
## Tuned for play (ADR 0001): the store sends a few stretches, or pays for a
## relight or two, not both.
const _LINK_DRAW := 0.05

## Survey stretches whose data has reached the surface, in the order they
## arrived, and what was paid for them all, across every dive.
var _uploaded: Array[SurveyStretch] = []
var _paid := 0.0
## Completed stretches still aboard, in the crew's order (the first goes up
## first), and the one the link is sending now (null when it must be chosen
## again). The order changes only when the crew moves a record or sorts; each
## new record joins at the foot.
var _waiting: Array[SurveyStretch] = []
var _sending: SurveyStretch = null
## Stretch -> how many records were kept before it, this dive: the order they
## were recorded in, for sorting oldest or newest first.
var _kept_at := {}
var _kept := 0
## Stretch -> metres of it that have already reached the surface: the
## transmission in flight, and any a move or a sort set aside part-way up.
var _sent := {}
## The sort the crew last asked for.
var _last_sort := OLDEST_FIRST
## Whether the link sends the survey aboard up.
var _uploading := true
## Whether the link holds its transmissions where they are (Quiet Ship).
var _paused := false
## Where this dive's entries begin in _uploaded, and what had been paid before
## it began: so the payment on surfacing covers this dive alone.
var _dive_uploaded_from := 0
var _paid_before_dive := 0.0
## What this dive's survey has been paid as it reached the surface up the link.
var _paid_by_link := 0.0


## A new dive: nothing aboard, the link sending in the order recorded, and
## this dive's pay counted from here. What was paid and what reached the
## surface stay.
func begin_dive() -> void:
	_waiting = []
	_sending = null
	_kept_at = {}
	_kept = 0
	_sent = {}
	_last_sort = OLDEST_FIRST
	_uploading = true
	_paused = false
	_paid_by_link = 0.0
	_dive_uploaded_from = _uploaded.size()
	_paid_before_dive = _paid


## A completed stretch, or a feature's record, joins the data waiting
## aboard, at the foot of the queue: what is waiting keeps its order.
func keep(stretch: SurveyStretch) -> void:
	_waiting.append(stretch)
	_kept_at[stretch] = _kept
	_kept += 1


static func is_sort(rule: StringName) -> bool:
	return rule in [OLDEST_FIRST, NEWEST_FIRST, MOST_VALUABLE_FIRST]


## Sorts the queue once by `rule` (one of the sorts), and it holds that order
## from then on. The one in flight is set aside keeping its progress, as a
## move does. Anything else is ignored.
func sort(rule: StringName) -> void:
	if not is_sort(rule):
		return
	_last_sort = rule
	_waiting.sort_custom(_before.bind(rule))
	_sending = null


## Whether `a` goes before `b` under `rule`; most valuable first keeps the
## oldest first among equals, so the sort is the same whatever the order it
## began from.
func _before(a: SurveyStretch, b: SurveyStretch, rule: StringName) -> bool:
	match rule:
		NEWEST_FIRST:
			return _kept_at[a] > _kept_at[b]
		MOST_VALUABLE_FIRST:
			if a.value() != b.value():
				return a.value() > b.value()
	return _kept_at[a] < _kept_at[b]


## The records aboard in the order the link sends them, the one going up
## first: the crew's order. A copy.
func queue() -> Array[SurveyStretch]:
	return _waiting.duplicate()


## Moves the record at place `from` in the queue() to place `to` (each
## clamped into the queue). The one in flight is set aside keeping its
## progress, as a sort does. Nothing with nothing aboard, or a record put
## back where it was.
func move(from: int, to: int) -> void:
	var last := _waiting.size() - 1
	if last < 0 or clampi(from, 0, last) == clampi(to, 0, last):
		return
	var record: SurveyStretch = _waiting.pop_at(clampi(from, 0, last))
	_waiting.insert(clampi(to, 0, last), record)
	_sending = null


## Starts or stops the link. Stopping it cuts it: lose_transmission().
func set_uploading(on: bool) -> void:
	_uploading = on
	if not on:
		lose_transmission()


## Holds the link's transmissions where they are, or lets them go on: nothing
## is sent while paused, and nothing already sent is lost.
func set_paused(on: bool) -> void:
	_paused = on


## The link is cut: whatever was part-way up never arrives whole, so every
## transmission in flight is lost and its record must go again from its start.
## The records stay aboard; nothing is paid for them.
func lose_transmission() -> void:
	_sent.clear()
	_sending = null


## Sends up to `metres` of survey data up the link, a stretch at a time in
## the queue's order, and pays for each stretch as the last of it reaches the
## surface. Nothing while paused.
func send(metres: float) -> void:
	if _paused:
		return
	while metres > 0.0:
		if _sending == null:
			_sending = _next_to_send()
			if _sending == null:
				return  # Nothing waiting aboard.
		var stretch := _sending
		var sent: float = _sent.get(stretch, 0.0)
		var piece := minf(metres, stretch.length - sent)
		metres -= piece
		sent += piece
		if sent >= stretch.length:
			_sent.erase(stretch)
			_waiting.erase(stretch)
			_kept_at.erase(stretch)
			_sending = null
			_uploaded.append(stretch)
			_paid += stretch.value()
			_paid_by_link += stretch.value()
		else:
			_sent[stretch] = sent


## The waiting stretch at the head of the queue, or null if all of the
## survey is up.
func _next_to_send() -> SurveyStretch:
	return null if _waiting.is_empty() else _waiting[0]


## Sells everything still aboard at the surface and returns what it was paid.
func sell_aboard() -> float:
	var carried := 0.0
	for stretch in _waiting:
		carried += stretch.value()
		_uploaded.append(stretch)
	_paid += carried
	_waiting.clear()
	_kept_at.clear()
	_sent.clear()
	_sending = null
	return carried


## Everything still aboard is lost, never having reached the surface.
func lose_aboard() -> void:
	_waiting.clear()
	_kept_at.clear()
	_sent.clear()
	_sending = null


## What the link draws from the emergency store per second while stranded,
## sending at `rate`: its draw while it has survey aboard to send, else 0.
func draw(rate: float) -> float:
	if _waiting.is_empty() or rate <= 0.0:
		return 0.0
	return _LINK_DRAW


## The survey data aboard, in the order recorded. A copy.
func aboard() -> Array[SurveyStretch]:
	var recorded := _waiting.duplicate()
	recorded.sort_custom(_before.bind(OLDEST_FIRST))
	return recorded


func aboard_value() -> float:
	var total := 0.0
	for stretch in _waiting:
		total += stretch.value()
	return total


## How many stretches of Column are aboard, feature records aside.
func stretches_aboard() -> int:
	return _waiting.filter(
			func(s: SurveyStretch) -> bool: return not s.is_feature_record()).size()


func uploaded() -> Array[SurveyStretch]:
	return _uploaded.duplicate()


func paid() -> float:
	return _paid


func paid_this_dive() -> float:
	return _paid - _paid_before_dive


func uploading() -> bool:
	return _uploading


func paused() -> bool:
	return _paused


## The record the link is sending now, or would send next while paused: null
## with nothing aboard or the link stopped.
func transmission() -> SurveyStretch:
	if not _uploading:
		return null
	if _sending == null:
		_sending = _next_to_send()
	return _sending


## Metres of the transmission() that have reached the surface.
func transmission_sent() -> float:
	var stretch := transmission()
	return 0.0 if stretch == null else _sent.get(stretch, 0.0)


## The sort the crew last asked for (sort()); OLDEST_FIRST, the order
## recorded, until they ask.
func last_sort() -> StringName:
	return _last_sort


## What putting right a dive that reached the surface cost, each part billed
## by Stranding: the hull's wear from heat and the Head's from its Residual,
## each in proportion to the wear, and a rescue in proportion to its time.
## `covered` is the part of the bill beyond what the dive earned, which is not
## charged: a dive's pay never goes below 0 (the game models no debt).
class Repairs:
	var hull := 0.0
	var head := 0.0
	var rescue := 0.0
	var covered := 0.0

	func _init(hull_cost: float, head_cost: float, rescue_cost: float) -> void:
		hull = hull_cost
		head = head_cost
		rescue = rescue_cost

	## Everything the repairs cost together.
	func total() -> float:
		return hull + head + rescue


## Takes what these repairs cost out of what this dive earned, and returns
## them. It never takes more than the dive earned: the rest is covered, so the
## dive pays at least 0.
func pay_for(repairs: Repairs) -> Repairs:
	var charged := minf(repairs.total(), maxf(paid_this_dive(), 0.0))
	repairs.covered = repairs.total() - charged
	_paid -= charged
	return repairs


## The &"paid" event for this dive, which came home as `arrival` (that event):
## everything it was paid, by link while under way and for the survey
## `carried_home`, less the `repairs`, and why: how much Column was recorded
## and how well, what the features were worth, what each Medium paid, and
## what heat and shuttering cost against pristine records.
func payment(arrival: Dictionary, carried_home: float, repairs: Repairs) -> Dictionary:
	var by_medium := {}
	var stretches := 0
	var metres := 0.0
	var quality_metres := 0.0
	var features := 0
	var feature_worth := 0.0
	var targets: Array[StringName] = []
	var target_worth := 0.0
	var lost_to_quality := 0.0
	for i in range(_dive_uploaded_from, _uploaded.size()):
		var stretch := _uploaded[i]
		by_medium[stretch.medium_name] = by_medium.get(stretch.medium_name, 0.0) + stretch.value()
		lost_to_quality += stretch.pristine_value() - stretch.value()
		if stretch.target != &"":
			targets.append(stretch.target)
			target_worth += stretch.feature_worth
		elif stretch.is_feature_record():
			features += 1
			feature_worth += stretch.feature_worth
		else:
			stretches += 1
			metres += stretch.length
			quality_metres += stretch.quality * stretch.length
	return {type = &"paid", arrival = arrival, amount = paid_this_dive(),
			by_link = _paid_by_link, carried_home = carried_home, hull_repair = repairs.hull,
			head_repair = repairs.head, rescue = repairs.rescue, covered = repairs.covered,
			stretches = stretches,
			metres = metres,
			mean_quality = quality_metres / metres if metres > 0.0 else 0.0,
			features = features, feature_worth = feature_worth,
			targets = targets, target_worth = target_worth,
			lost_to_quality = lost_to_quality, by_medium = by_medium, total_paid = _paid}
