## One point in Navigation's point cloud: where an echo of a pulse seemed to
## come from, and how sure the scan is of it. Plain data; the simulation makes
## these, views read them.
class_name ScanPoint
extends RefCounted

## Where the echo seemed to come from, in metres in the world frame
## (DiveSimulation.head_position()): origin where the dive began, +Y up, so a
## point at depth d has y = -d. Uncertain points are scattered off the true
## echo, more so the less confident they are.
var position: Vector3
## How sure the scan is of the point, 0 (a guess) to 1 (certain). Falls with
## range and with the vessel's own noise when the pulse was sent.
var confidence: float
## Distance from the Head to the echo when the pulse was sent, in metres.
var range: float
## Which sounding found it: 0 for the dive's first pulse of the Beam,
## counting up; -1 for surface control's survey, which no pulse of the
## vessel's found; a Sweep's points -2 for the dive's first Sweep, counting
## down. Points of one sounding never replace each other.
var pulse: int
## When its echo returned, in seconds of the dive (DiveSimulation.dive_time()).
## Its age is DiveSimulation.point_age().
var returned_at: float
## True for a point of surface control's survey, in the scan as the dive
## began (DiveSimulation.start_surveyed()); false for the vessel's own echoes.
var surveyed := false
## What the echo's strength and polarity say of the rock either side of the
## surface it came from: the contrast in acoustic impedance across it, -1 to
## 1, of the rock below against the rock above, positive when the rock below
## is harder and denser (less porous), negative when softer and more porous.
## As heard, so wrong by an error that shrinks as the point is surer
## (Echoes.contrast_heard()); never a rock's name, which sound cannot know.
## NAN for an echo that says nothing of it.
var contrast := NAN
## How long the echo took, there and back, seconds, and the root-mean-square
## speed of its sound on the way, m/s, as heard (from its moveout across the
## ring's array): off the truth by a share that grows with the point's doubt.
## NAN for an echo that says nothing of them (surface control's survey).
var echo_time := NAN
var rms_speed := NAN
## The speed of sound through the rock the echo came through on its last
## stretch, between this surface and the nearer echo heard along the same ray
## (or the Head, for the first), m/s: the Dix interval velocity of the two
## (RockSound.dix()); and how far it may be out, as a share of itself. NAN
## when the echoes cannot give one. That rock is above the surface when the
## sound came down onto it (`from_above`), below when it came up.
var interval_speed := NAN
var interval_error := NAN
var from_above := true


func _init(p_position: Vector3, p_confidence: float, p_range: float, p_pulse: int,
		p_returned_at: float, p_surveyed := false, p_contrast := NAN) -> void:
	position = p_position
	confidence = p_confidence
	range = p_range
	pulse = p_pulse
	returned_at = p_returned_at
	surveyed = p_surveyed
	contrast = p_contrast
