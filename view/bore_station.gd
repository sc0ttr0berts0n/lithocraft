## The Bore Station's view logic (StationView): its pair of panels (#199, the
## prototype's Ride along), its keys and clicks, and its Drive halt.
## Observing itself is from the Arm, a click on a feature in the Column
## (ArmRiding, #179): the panels only show where the Arm is locked on.
##
## The Bore Station is wherever the crew face the Column from the Arm: while
## they ride it, its pair is held beside them, folded out of the Arm's
## carriage on their right (GimballedStation.hold()); otherwise it hangs at
## its place in the ring like any Station's.
class_name BoreStation
extends StationView

## Where the pair is held while the crew ride the Arm, from their held eyes
## (Arm.held_eye()): turned this far to their right from straight at the
## Column, radians, and this much further off than a seated crew member's
## screen, metres, so the pair stands clear of the Column and the Arm's
## carriage and both its panels are in view with a turn of the head.
const RIDING_TURN := 1.3
const RIDING_FURTHER_M := 0.2

## The Drive, whose copy of its throttle follows the Drive halt.
var drive: DriveStation
## How far behind the Head a place along the Bore is (Habitat.behind_head_at()).
var behind_head_at: Callable
## The Arm, beside whose carriage the pair is held while the crew ride it.
var arm: Arm
## Locking on and riding: where the Assay's spot is (ArmRiding.spot_z).
var riding: ArmRiding

## The panels' own state: the strip selected, the click mode, marks A and B.
var marks := BoreMarks.new()
var _panel: BorePanel
var _detail: BoreDetail


func paired() -> bool:
	return true


## The Bore Station's pair of panels (#199): on the left, in the body of its
## screen, the strips COLUMN, ASSAY and CHAMBERS (BorePanel); on the right
## the selected strip's close-up and its controls (BoreDetail).
func build(_room: Node3D) -> void:
	_panel = BorePanel.new()
	_detail = BoreDetail.new()
	for side: Control in [_panel, _detail]:
		side.set(&"sim", sim)
		side.set(&"marks", marks)
		side.set(&"spot_behind_head", spot_behind_head)
	_panel.detail = _detail
	station.screen().set_instrument(_panel)
	station.right_panel().set_instrument(_detail)


## Its panels open while the crew can work it, and held beside them while
## they ride the Arm.
func show(at: bool) -> void:
	station.set_open(at)
	if arm != null and arm.riding():
		var held := riding_hold(arm.held_eye())
		station.hold(held.origin, held.basis)
	elif station.is_held():
		station.let_go()


## Where the pair's cradle is held for eyes held at `eye` on the Arm (Habitat
## frame): as a seated crew member's screen is from their eyes, but turned
## RIDING_TURN to their right of straight at the Column (facing_column()) and
## RIDING_FURTHER_M further off, the pair's middle on that line.
static func riding_hold(eye: Transform3D) -> Transform3D:
	var turned := facing_column(eye) * Basis(Vector3.UP, -RIDING_TURN)
	var cradle := turned * Basis(Vector3.UP, PI)
	var pair := GimballedStation.pair_bounds()
	var pivot := eye.origin - cradle * GimballedStation.POSE_EYE \
			- turned.z * RIDING_FURTHER_M - turned.x * pair.get_center().x
	return Transform3D(cradle, pivot)


## Eyes held at `eye` turned square at the Column, up still theirs: -z
## toward the Bore's axis, y up. The harness holds the body as it was at a
## Station (facing out); riding, the crew turn in it to the Column.
static func facing_column(eye: Transform3D) -> Basis:
	var up := eye.basis.y.normalized()
	var toward := Vector3(-eye.origin.x, -eye.origin.y, 0.0)
	toward -= up * toward.dot(up)
	if toward.length() < 0.01:
		toward = -eye.basis.z
	var forward := toward.normalized()
	return Basis(forward.cross(up).normalized(), up, -forward).orthonormalized()


## Where the Assay's spot is now, metres behind the Head, or NAN: the Arm's
## lock, as ArmRiding works it out each step.
func spot_behind_head() -> float:
	if riding == null or is_nan(riding.spot_z) or not behind_head_at.is_valid():
		return NAN
	return behind_head_at.call(riding.spot_z)


func panel() -> BorePanel:
	return _panel


func detail() -> BoreDetail:
	return _detail


## The Drive halt, to stop and look. The Drive's throttle is the simulation's
## now, so the Drive's copy follows it.
func _key_drive_halt(_index: int) -> void:
	sim.halt_drive()
	if drive:
		drive.follow_power()


func _key_autopilot_bore(_index: int) -> void:
	_switch_autopilot()


## MARK A (0) or MARK B (1) as the click mode on the zoomed Column, or none.
func _key_mark(index: int) -> void:
	marks.toggle_mode(BoreMarks.MODE_A if index == 0 else BoreMarks.MODE_B)
	_refresh()


## A click on slice `index` of the zoomed Column (BoreDetail.slice_metres()):
## in a click mode, places that mark there.
func _key_mark_column(index: int) -> void:
	marks.place(sim, _detail.slice_metres(index))
	_refresh()


## A click on a strip of the left panel selects it.
func _key_pick_bore_strip(index: int) -> void:
	marks.pick_strip(index)
	_refresh()


func _refresh() -> void:
	if _panel:
		_panel.refresh()
