## The Bore Station's survey: the Column recorded as it passes through the
## Bore, stretch by stretch, and the features of interest found in it, the one
## the crew locked on to recorded for as long as it stays between the Head and
## the Tail with the crew alongside it: within their body's reach along the
## Bore (CrewBody, #231), riding along it with it on the Arm (#179).
##
## Observing is an assay (#193): a laser spot reads the feature through the
## glass, surer the longer it is held; nothing is ever cut out of the Column.
## The assay ends read in full, or with what was read once the feature is out
## through the Tail, and either way becomes a record of its own, worth more
## the surer it is; one read in full that came from a target identifies it. The record is only as good as the recording quality the
## simulation hands in (heat sent into the Column and Quiet Ship's shutters
## spoil it).
##
## It knows nothing of the layout or the path: the Medium at a path distance is
## asked through a Callable for that one call, and the features found are handed
## in. A completed stretch goes on to the link (SurveyLink).
##
## Owned by the simulation, which answers for it (a subsystem: see
## docs/conventions/simulation-interface.md).
class_name Survey
extends RefCounted

## Length of path the Bore Station records as one survey entry, in metres.
## Tuned for play (ADR 0001).
const _SURVEY_STRETCH_M := 10.0
## Seconds of observation the Bore Station needs to record a feature in full
## at pristine recording quality. Tuned for play (ADR 0001) so that at full
## power a feature can slip out through the Tail half recorded.
const _FEATURE_RECORD_S := 20.0
## How good the survey record is while Quiet Ship shutters the Bore
## instruments, 0 to 1. Tuned for play (ADR 0001).
const _SHUTTERED_QUALITY := 0.2

## Completed survey entries, oldest first.
var _survey: Array[SurveyStretch] = []
## The stretch being recorded now: where it began, and per-metre sums of what
## the Column held (mineral -> metres, Medium name -> metres, quality x metres).
var _stretch_start := 0.0
var _stretch_minerals := {}
var _stretch_media := {}
var _stretch_quality := 0.0
var _stretch_shuttered := false
## Features of interest the Head has found, in the order found.
var _features: Array[ColumnFeature] = []
## Layout feature templates already found, so crossing one again adds nothing.
var _found_templates := {}
## Labels of the targets the Head has cut into (each now a feature), so
## cutting one again adds nothing.
var _found_targets := {}
## Labels of the targets identified this dive, in the order their features
## were recorded in full.
var _identified_targets: Array[StringName] = []
## The id of the feature the Bore Station is observing (the crew locked on
## to it), or -1 for none.
var _observed := -1
## The ids of the features whose assay has begun and not yet ended (read in
## part, the record not made): each ends in full, or with what was read once
## its feature is out through the Tail (#193).
var _open_assays := {}
## Where along the Column the crew are, metres behind the Head, or NAN while
## nobody has said: then they keep alongside whatever they lock on to.
var _crew_behind_head := NAN
## Running total of what the recorded survey is worth (completed stretches and
## features recorded in full), so value() never scans the whole survey.
var _survey_value := 0.0
## The Media the Column has shown, by name.
var _confirmed := {}


## How well the Bore Station records the Column, 0 to 1, with the Bore
## instruments shuttered or not and this share of the Column unheated.
static func recording_quality(shuttered: bool, unheated_share: float) -> float:
	var shutter := _SHUTTERED_QUALITY if shuttered else 1.0
	return shutter * unheated_share


## Records the Column passing through the Bore between two path distances,
## closing a survey entry each time a whole stretch has been travelled, at this
## recording `quality`, shuttered or not; `medium_at(distance)` gives the
## Medium of the Column there. Returns the stretches closed, oldest first.
func record(from: float, to: float, quality: float, shuttered: bool,
		medium_at: Callable) -> Array[SurveyStretch]:
	var closed: Array[SurveyStretch] = []
	while from < to:
		var stretch_end := _stretch_start + _SURVEY_STRETCH_M
		var piece_end := minf(to, stretch_end)
		var piece := piece_end - from
		var medium: Medium = medium_at.call((from + piece_end) * 0.5)
		for mineral in medium.composition:
			_stretch_minerals[mineral] = _stretch_minerals.get(mineral, 0.0) \
					+ medium.composition[mineral] * piece
		_stretch_media[medium.name] = _stretch_media.get(medium.name, 0.0) + piece
		_stretch_quality += quality * piece
		_stretch_shuttered = _stretch_shuttered or shuttered
		from = piece_end
		if piece_end >= stretch_end:
			closed.append(_close_stretch())
	return closed


## Closes the stretch being recorded short, where the Head is at `distance`:
## the Column is melted from here on (a Glide), or the survey is sold. Null
## when nothing of it has been recorded.
func close_part(distance: float) -> SurveyStretch:
	var part := distance - _stretch_start
	return _close_stretch(part) if part > 0.0 else null


## The survey begins again at this path distance (where a Glide ended).
func begin_at(distance: float) -> void:
	_stretch_start = distance


func _close_stretch(length := _SURVEY_STRETCH_M) -> SurveyStretch:
	var composition := {}
	for mineral in _stretch_minerals:
		composition[mineral] = _stretch_minerals[mineral] / length
	var main_medium: StringName = &""
	for medium_name in _stretch_media:
		if main_medium == &"" or _stretch_media[medium_name] > _stretch_media[main_medium]:
			main_medium = medium_name
	var stretch := SurveyStretch.new(_stretch_start, length,
			_stretch_quality / length, composition, main_medium, _stretch_shuttered)
	_survey.append(stretch)
	_confirmed[main_medium] = true
	_survey_value += stretch.value()
	_stretch_start += length
	_stretch_minerals = {}
	_stretch_media = {}
	_stretch_quality = 0.0
	_stretch_shuttered = false
	return stretch


## Whether this layout feature template has been found already.
func has_found(template: ColumnFeature) -> bool:
	return _found_templates.has(template)


## This layout feature template is passed without being found: melted with the
## Column by a Glide, never seen.
func pass_unseen(template: ColumnFeature) -> void:
	_found_templates[template] = true


## Adds a feature found from this layout template, placed at path distance `at`.
func find(template: ColumnFeature, at: float) -> void:
	_found_templates[template] = true
	var feature := template.copy()
	_add(feature, at)


## Whether the target of this label has been cut into already.
func has_found_target(label: StringName) -> bool:
	return _found_targets.has(label)


## Adds the feature cutting into the target of this label made, placed at path
## distance `at`.
func find_target(label: StringName, feature: ColumnFeature, at: float) -> void:
	_found_targets[label] = true
	feature.target = label
	_add(feature, at)


func _add(feature: ColumnFeature, at: float) -> void:
	feature.id = _features.size()
	feature.at = at
	_features.append(feature)


## Records the observed feature for as much of this step as it spends between
## the Head and the Tail alongside the crew (set_crew_behind_head()): `dt`
## seconds over which the Head, at `distance` as the step began, travelled
## `travelled` metres, the Tail `vessel_length` behind it, at this recording
## `quality`, gravity's up `up_along` along the Bore toward the Tail (as
## CrewBody has it); `in_column(feature)` says whether a feature is in the
## Column now.
## The slower the vessel, the longer it stays; the crew riding along with it
## keep it alongside. Returns the feature if it was recorded in full in this
## step, else null.
func observe(dt: float, travelled: float, distance: float, quality: float, vessel_length: float,
		up_along: float, in_column: Callable) -> ColumnFeature:
	if _observed < 0:
		return null
	var feature := _features[_observed]
	var behind_before := distance - feature.at
	var behind_after := behind_before + travelled
	# Where along the Column it can be observed from: between the Head and the
	# Tail, and within the crew's reach.
	var nearest := 0.0
	var furthest := vessel_length
	if not is_nan(_crew_behind_head):
		var reach := CrewBody.reach(up_along)
		nearest = maxf(nearest, _crew_behind_head - reach.x)
		furthest = minf(furthest, _crew_behind_head + reach.y)
	var seconds_inside := 0.0
	if travelled <= 0.0:
		var seen: bool = in_column.call(feature) and behind_before >= nearest and behind_before <= furthest
		seconds_inside = dt if seen else 0.0
	else:
		var inside := minf(behind_after, furthest) - maxf(behind_before, nearest)
		seconds_inside = maxf(inside, 0.0) / travelled * dt
	var was_recorded := feature.is_recorded()
	feature.recorded = minf(1.0, feature.recorded + seconds_inside * quality / _FEATURE_RECORD_S)
	var done := feature if feature.is_recorded() and not was_recorded else null
	if done != null:
		_open_assays.erase(feature.id)
	elif feature.recorded > 0.0 and not feature.is_recorded():
		_open_assays[feature.id] = true
	if behind_after > vessel_length:
		_observed = -1
	return done


## Ends the assay of every feature read in part that is now out through the
## Tail, the Head at `distance`, the Tail `vessel_length` behind it: each ends
## with what was read (#193). Returns them, in the order found; each is
## returned once. Costs only the assays begun and not yet ended.
func assays_out_through_tail(distance: float, vessel_length: float) -> Array[ColumnFeature]:
	var ended: Array[ColumnFeature] = []
	for id: int in _open_assays.keys():
		if distance - _features[id].at > vessel_length:
			ended.append(_features[id])
	return _end_assays(ended)


## Ends every assay begun and not yet ended, wherever its feature is: the
## survey is sold at the surface with what was read. Returns them once.
func end_open_assays() -> Array[ColumnFeature]:
	var ended: Array[ColumnFeature] = []
	for id: int in _open_assays.keys():
		ended.append(_features[id])
	return _end_assays(ended)


func _end_assays(ended: Array[ColumnFeature]) -> Array[ColumnFeature]:
	ended.sort_custom(func(a: ColumnFeature, b: ColumnFeature) -> bool: return a.id < b.id)
	for feature in ended:
		_open_assays.erase(feature.id)
		if feature.id == _observed:
			_observed = -1
	return ended


## Where along the Column the crew are now, metres behind the Head; NAN for
## nobody saying, when they keep alongside whatever they lock on to.
func set_crew_behind_head(metres: float) -> void:
	_crew_behind_head = metres


## Whether the feature the crew locked on to lies within their reach along the
## Bore (CrewBody.reach(), from their feet to over their head), with the Head
## at `distance` and gravity's up `up_along` along the Bore toward the Tail;
## false with none locked.
func alongside(distance: float, up_along: float) -> bool:
	if _observed < 0:
		return false
	if is_nan(_crew_behind_head):
		return true
	var reach := CrewBody.reach(up_along)
	var off := distance - _features[_observed].at - _crew_behind_head
	return off >= -reach.x and off <= reach.y


## A feature's record has joined the data aboard: what it is worth counts, and
## a target's identifies it if it was read in full.
func count_record(record: SurveyStretch, feature: ColumnFeature) -> void:
	_survey_value += record.value()
	if feature.target != &"" and feature.is_recorded():
		_identified_targets.append(feature.target)


## The Bore Station observes the feature of this id, or nothing for -1.
func set_observed(id: int) -> void:
	_observed = id


func observed() -> int:
	return _observed


## The data aboard was lost, worth `value` together: it leaves the record.
func forget(lost: Array[SurveyStretch], value: float) -> void:
	var gone := {}
	for stretch in lost:
		gone[stretch] = true
	_survey_value -= value
	_survey.assign(_survey.filter(func(s: SurveyStretch) -> bool: return not gone.has(s)))


## The features found, in the order found: the record's own, for the
## simulation to read and never change.
func features() -> Array[ColumnFeature]:
	return _features


func feature_count() -> int:
	return _features.size()


func stretches() -> Array[SurveyStretch]:
	return _survey.duplicate()


func value() -> float:
	return _survey_value


func identified_targets() -> Array[StringName]:
	return _identified_targets.duplicate()


## Whether the Column has shown the Medium of this name.
func confirmed(medium_name: StringName) -> bool:
	return _confirmed.has(medium_name)
