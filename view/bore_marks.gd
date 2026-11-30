## The Bore Station's panels' own state (#199): which of its three strips is
## selected, the click mode on the zoomed Column (MARK A, MARK B or none), and
## marks A and B, the ends of a core sample the crew plan to cut. Plain data
## with its rules; the simulation has no coring yet, so the marks are the
## panels' own until it does, and plan nothing it acts on (CORE SAMPLE PLAN is
## NOT FITTED).
##
## A mark is kept as a distance along the path (as ColumnFeature.at), so it
## rides down the Bore with the Column it was put on, and is gone once that
## passes the Tail. B is held within the bracket of A: the longest core sample
## is a third of the Column inside the vessel.
class_name BoreMarks
extends RefCounted

## The strips, top to bottom on the left panel.
const COLUMN := 0
const ASSAY := 1
const CHAMBERS := 2
const STRIPS: Array[String] = ["COLUMN", "ASSAY", "CHAMBERS"]
## The click modes on the zoomed Column.
const MODE_NONE := &""
const MODE_A := &"a"
const MODE_B := &"b"

## The strip selected, whose close-up the right panel shows.
var strip := COLUMN
## What a click on the zoomed Column does: MODE_A or MODE_B places that mark,
## MODE_NONE nothing.
var mode := MODE_NONE
## Where marks A and B are, distances along the path (metres from the start
## of the dive, as ColumnFeature.at), or NAN for none.
var a := NAN
var b := NAN


## The longest core sample: a third of the Column inside the vessel.
static func bracket_m() -> float:
	return DiveSimulation.VESSEL_LENGTH_M / 3.0


func pick_strip(index: int) -> void:
	strip = clampi(index, 0, STRIPS.size() - 1)


## MARK A or MARK B (`which`, MODE_A or MODE_B) as the click mode, or none
## again if it was already.
func toggle_mode(which: StringName) -> void:
	mode = MODE_NONE if mode == which else which


## A click on the zoomed Column `behind_head` metres behind the Head: in a
## click mode, places that mark there and moves on (A to B, B to none), as
## the prototype does. Refused (false, nothing changes) with no mode, off the
## Column inside the vessel, or where none is (a Glide melted it). B further
## from A than the bracket is held at the bracket's end; A put further from B
## than the bracket clears B.
func place(sim: DiveSimulation, behind_head: float) -> bool:
	if mode == MODE_NONE or not on_column(sim, behind_head):
		return false
	var at := sim.distance() - behind_head
	if mode == MODE_A:
		a = at
		if not is_nan(b) and absf(b - a) > bracket_m():
			b = NAN
		mode = MODE_B
	else:
		if not is_nan(a) and absf(at - a) > bracket_m():
			at = a + signf(at - a) * bracket_m()
		b = at
		mode = MODE_NONE
	return true


## Whether there is Column to mark `behind_head` metres behind the Head.
static func on_column(sim: DiveSimulation, behind_head: float) -> bool:
	return behind_head >= 0.0 and behind_head <= DiveSimulation.VESSEL_LENGTH_M \
			and not sim.column_absent(behind_head)


## Each step: a mark whose Column has passed out through the Tail (or a Glide
## melted) is gone.
func forget_gone(sim: DiveSimulation) -> void:
	if not is_nan(a) and not on_column(sim, sim.distance() - a):
		a = NAN
	if not is_nan(b) and not on_column(sim, sim.distance() - b):
		b = NAN


## How far behind the Head a mark is now, or NAN for none.
static func behind(sim: DiveSimulation, mark: float) -> float:
	return NAN if is_nan(mark) else sim.distance() - mark


## The planned core sample's length, 0 until both marks are placed.
func length() -> float:
	return 0.0 if is_nan(a) or is_nan(b) else absf(a - b)
