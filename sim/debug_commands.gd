## The debug commands: the developer's shortcuts for testing a dive by hand
## (the view's numpad debug menu), and the one setting of the view they hold,
## which candidate view of the scan Navigation's display draws.
##
## Not crew controls: no Station works them, they ignore attendance and
## self-destruct's hold on the Stations, and each reaches the state it names
## at once rather than on the next step. Every one is a DiveSimulation method
## named debug_* that returns why it could not act, or &"" when it did, so the
## menu can say so: &"dive_over" once the dive is over (surfaced() or dead(),
## for every one of them), &"plasma_lost", &"stranded", &"tail_at_surface",
## &"self_destructing", &"store_empty", &"level", &"no_boundary_ahead",
## &"gliding", &"not_stranded". See docs/conventions/debug-commands.md.
##
## The simulation keeps the commands themselves (the interface's debug_*
## methods), which act on its other subsystems; this holds their settings and
## rules. It knows nothing of the dive: whatever a rule needs is passed in.
##
## Owned by the simulation, which answers for it (a subsystem: see
## docs/conventions/simulation-interface.md).
class_name DebugCommands
extends RefCounted

## The hull's wear at the brink of failure, all but worn through. Not tuned
## for play: a debug setting.
const _BRINK_WEAR := 0.98
## How far past a Boundary debug_next_boundary() leaves the Head, in metres of
## depth, the share of straight down the Head must point for it to jump (less
## is near level, where no Boundary lies ahead), and the pieces it moves in.
const _PAST_BOUNDARY_M := 0.5
const _LEAST_DESCENT := 0.05
const _TRAVEL_PIECE_M := 1.0
## The luck debug_relight() strikes the plasma with: the surest roll, below
## any chance a Head not worn through has.
const SURE_ROLL := 0.0

## Which of the scan's candidate views Navigation's display draws, by index:
## a setting of the view, nothing of the dive.
var _scan_view := 0


## The hull's wear brought to the brink of failure, from `wear`: all but worn
## through, so it still holds while it bears its heat, and the first heat it
## cannot bear (or a stranding's soak) fails it within moments.
static func brink(wear: float) -> float:
	return maxf(wear, _BRINK_WEAR)


## True when the Head, pointing `descent` of straight down (the share, -1 to
## 1), travels too near level for a Boundary to lie ahead to jump to.
static func level(descent: float) -> bool:
	return absf(descent) < _LEAST_DESCENT


## How far along its line the Head jumps to come out just past where its line
## meets the next Boundary, `meets` metres ahead, pointing `descent` of
## straight down.
static func past_boundary(meets: float, descent: float) -> float:
	return meets + _PAST_BOUNDARY_M / absf(descent)


## The pieces the jump moves the Head in, metres.
static func travel_piece() -> float:
	return _TRAVEL_PIECE_M


## The index of the candidate view of the scan drawn now.
func scan_view() -> int:
	return _scan_view


## The next of `count` candidate views, round again after the last.
func next_scan_view(count: int) -> void:
	_scan_view = (_scan_view + 1) % count
