## A feature of interest in the Column: something worth a close look as it
## passes through the Bore, such as a fossil or a mineral vein. Plain data.
##
## Placed in a MediumLayout as a template (kind, size, worth). When the Head
## cuts past it the simulation hands out copies that also say where it lies
## along the path and how much of it the Bore Station has recorded. Features
## are observed and recorded, never cut out: the Column keeps them and they
## leave through the Tail.
class_name ColumnFeature
extends RefCounted

## Each kind's elements by weight, the ones a laser spot's lines show
## strongly, rounded from real compositions (not tuned): lightning-fused
## quartz sand; quartz that replaced a tree, stained with iron; iron oxide
## cement round sand grains; near pure quartz; feldspar, quartz, mica and
## garnet; and the first slice's target, granite clasts cemented by hematite
## with a little copper sulphide.
const _ELEMENTS := {
	&"fulgurite": {&"O": 0.53, &"Si": 0.44, &"Al": 0.02, &"Fe": 0.01},
	&"petrified_wood": {&"O": 0.53, &"Si": 0.45, &"Fe": 0.015, &"C": 0.005},
	&"iron_concretions": {&"Fe": 0.45, &"O": 0.38, &"Si": 0.15, &"Al": 0.02},
	&"quartz_vein": {&"O": 0.533, &"Si": 0.465, &"Al": 0.002},
	&"pegmatite": {&"O": 0.48, &"Si": 0.33, &"Al": 0.09, &"K": 0.06, &"Na": 0.02, &"Fe": 0.02},
	&"hematite_breccia": {&"Fe": 0.35, &"O": 0.40, &"Si": 0.18, &"Al": 0.04, &"Cu": 0.02, &"S": 0.01},
}
## The elements of the average continental crust, for a kind with none listed.
const _CRUSTAL_SILICATE := {
	&"O": 0.47, &"Si": 0.28, &"Al": 0.08, &"Fe": 0.05, &"Ca": 0.04, &"Na": 0.03, &"K": 0.03, &"Mg": 0.02,
}

## What it is, e.g. &"petrified_wood". Views pick its look from this.
var kind: StringName
## Its length along the path, in metres.
var size_m: float
## What a full record of it adds to the survey's value. Tuned for play
## (ADR 0001); only its ordering between kinds needs to mean anything.
var worth: float

## Set by the simulation once the Head has found it; -1 in a template.
var id := -1
## Distance along the path, in metres from the start of the dive, where it lies.
var at := 0.0
## How much of it the Bore Station has recorded, 0 (none) to 1 (all of it):
## how sure its assay is (Assay.sureness).
var recorded := 0.0
## The label of the target it is (TargetBody.label), once the Head has cut
## into a target's body: what the Orders sent the dive to find. &"" for a
## feature that is no target.
var target: StringName = &""


func _init(p_kind: StringName, p_size_m: float, p_worth: float) -> void:
	kind = p_kind
	size_m = p_size_m
	worth = p_worth


## True once the Bore Station has recorded all of it.
func is_recorded() -> bool:
	return recorded >= 1.0


## What it is made of, as an assay reads it (Assay): element symbol -> share
## by weight, together all of it. A kind with none of its own reads as a
## common crustal silicate.
func elements() -> Dictionary:
	return _ELEMENTS.get(kind, _CRUSTAL_SILICATE)

## A copy, so what the simulation hands out can't change its record.
func copy() -> ColumnFeature:
	var c := ColumnFeature.new(kind, size_m, worth)
	c.id = id
	c.at = at
	c.recorded = recorded
	c.target = target
	return c


# --- Features of the first dive -------------------------------------------

## Glass tube fused in sand by a lightning strike.
static func fulgurite() -> ColumnFeature:
	return ColumnFeature.new(&"fulgurite", 0.6, 40.0)


## A fossil tree trunk turned to quartz in the dune sandstone.
static func petrified_wood() -> ColumnFeature:
	return ColumnFeature.new(&"petrified_wood", 0.8, 80.0)


## A cluster of iron oxide marbles grown in the sandstone's pores.
static func iron_concretions() -> ColumnFeature:
	return ColumnFeature.new(&"iron_concretions", 0.4, 50.0)


## A sheet of white quartz cutting across the granite.
static func quartz_vein() -> ColumnFeature:
	return ColumnFeature.new(&"quartz_vein", 0.15, 60.0)


## A pocket of giant crystals in the granite, with garnet.
static func pegmatite() -> ColumnFeature:
	return ColumnFeature.new(&"pegmatite", 0.5, 120.0)
