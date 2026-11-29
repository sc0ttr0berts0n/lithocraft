## The Bore Station's reading of the feature the crew locked on to, as it
## stands: an analysis head on the Arm's rail fires a laser spot at it through
## the glass, and the flash of each shot is read as element lines that build
## into a reading over the time it is held, until the feature reaches the
## Tail (#193). Plain data, a snapshot; DiveSimulation.assay() makes one,
## views read it.
##
## It reads and takes nothing out: the spot only lights the rock's surface.
## Real basis: laser-induced breakdown spectroscopy, as Curiosity's ChemCam
## reads rock from metres away; each shot's spectrum adds to the last, so the
## lines stand further out of the noise the longer it is held.
class_name Assay
extends RefCounted

## The id of the feature being read (ColumnFeature.id) and its kind.
var feature_id: int
var kind: StringName
## How sure the reading is, 0 (nothing read) to 1 (read in full): the
## feature's ColumnFeature.recorded.
var sureness: float
## Element symbol -> how strong its line stands so far, 0 to its share of the
## feature (ColumnFeature.elements()), which it reaches once read in full.
var lines: Dictionary
## Whether the crew are alongside it, so the spot is firing now.
var alongside: bool
## Seconds until the feature reaches the Tail at the speed now, when the
## reading ends with what was read; INF while the vessel is halted.
var seconds_to_tail: float


func _init(feature: ColumnFeature, p_alongside: bool, p_seconds_to_tail: float) -> void:
	feature_id = feature.id
	kind = feature.kind
	sureness = feature.recorded
	alongside = p_alongside
	seconds_to_tail = p_seconds_to_tail
	lines = {}
	var elements := feature.elements()
	for element in elements:
		lines[element] = elements[element] * sureness


## The elements read, the strongest line first.
func strongest_first() -> Array[StringName]:
	var order: Array[StringName] = []
	order.assign(lines.keys())
	order.sort_custom(func(a: StringName, b: StringName) -> bool: return lines[a] > lines[b])
	return order
