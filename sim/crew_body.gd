## A crew member's body as it hangs in the Arm's harness along gravity (#231):
## the feet FEET_BELOW_EYES_M below the eyes, the top of the head
## HEAD_ABOVE_EYES_M above them. What the crew can observe in the Column is what
## lies along the Bore from their feet to the top of their head, or within an
## arm's reach of their eyes where that goes further (over the head, and either
## way with gravity lying across the Bore, when the body takes up none of it).
##
## Along the Bore here is one axis, its + way toward the Tail (further behind
## the Head, and +z in the Habitat); `up_along` is how much of gravity's up
## lies that way, -1 to 1 (+1 diving straight down, -1 climbing straight up).
## The simulation reads it for being alongside (Survey), the Arm for how far
## along the room a body can ride.
##
## Real basis: a geologist logs a drilled rock sample within reach of their
## own body, crouching or reaching up, and moves along the sample box to it.
class_name CrewBody
extends RefCounted

## From the eyes down to the feet, metres: a crew member about 1.8 m tall.
## The Habitat's body (CrewMember) stands its eyes this high off the floor.
const FEET_BELOW_EYES_M := 1.65
## From the eyes up to the top of the head, metres.
const HEAD_ABOVE_EYES_M := 0.15
## How far a hand reaches from the eyes, metres.
const ARM_REACH_M := 0.7


## How far the body runs along the Bore from the eyes: x toward the Head (the
## - way), y toward the Tail (the + way), metres, neither below 0.
static func extent(up_along: float) -> Vector2:
	var head := up_along * HEAD_ABOVE_EYES_M
	var feet := -up_along * FEET_BELOW_EYES_M
	return Vector2(maxf(0.0, -minf(head, feet)), maxf(0.0, maxf(head, feet)))


## How far along the Bore from the eyes the crew can observe the Column: the
## body's extent(), widened to an arm's reach where that goes further. x
## toward the Head, y toward the Tail, metres.
static func reach(up_along: float) -> Vector2:
	var body := extent(up_along)
	return Vector2(maxf(body.x, ARM_REACH_M), maxf(body.y, ARM_REACH_M))
