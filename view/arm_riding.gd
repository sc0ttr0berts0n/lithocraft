## Observing from the Arm (#179), owned by the Habitat: locking on to a
## feature in the Column with a click, riding the Arm round the Column and
## along it, the Arm riding along with the feature locked on to, and the ring
## on the Bore glass that marks it. Its keys (Space, and A / D carried) are
## the Arm's.
class_name ArmRiding
extends RefCounted

## Locked on, the crew's eyes ride this far down the Bore from the feature
## (#214), metres, looking up at it: the carriage rides the rail at their eye
## height and the chain hangs from it down to their harness, so level with
## the feature the two hid its middle and the Assay's spot. Well within the
## simulation's reach for being alongside.
const EYES_BELOW_M := 0.3

var sim: DiveSimulation
var arm: Arm
var crew: CrewMember
## The strip that draws the Column in the Bore, which names the feature
## under the centre dot and turns every feature to the Bore Station.
var column_strip: ColumnStrip
## A ring on the Bore glass that rides along with the feature being observed.
var feature_ring: MeshInstance3D
## The Bore Station's gimbal: the side of the Column its features are turned to.
var bore_station: GimballedStation
## The Column's radius inside the Bore glass and the Habitat's length along
## the Bore (Habitat.COLUMN_RADIUS, Habitat.LENGTH).
var column_radius := 0.0
var length := 0.0
## Habitat.column_z() and Habitat.behind_head_at(): where along the Bore the
## Column that far behind the Head is, and the other way round.
var column_z: Callable
var behind_head_at: Callable
## Where along the Bore (z) the feature locked on to is this frame, or NAN
## (worked out once a frame in ride()).
var locked_z := NAN
## Where along the Bore (z) the Assay's spot goes on the feature locked on to,
## or NAN: up the feature from its middle by as much as the crew's eyes fall
## short of EYES_BELOW_M under it (the rail's run stops them low in the room),
## so they still look up past the carriage and the chain at it; never past
## AnalysisHead.SPOT_INSIDE of the way to the feature's end.
var spot_z := NAN
## Which way along the Bore is up (+1 toward +z), as gravity last had it
## clearly enough to tell: kept while gravity is square across the Bore.
var _up_along := 1.0


## A click from the Arm on the Column (#179): on a feature in it, locks on to
## it, and the Arm rides along the Bore with it; on the one locked on to, lets
## go of it; anywhere else, nothing. Only while the Arm holds the crew, out of
## the Cockpit.
func lock_on_under_dot() -> void:
	if not arm.is_holding() or arm.seating():
		return
	var id := _feature_under_dot()
	if id >= 0:
		sim.set_observed_feature(-1 if id == sim.observed_feature() else id)


## The feature in the Column under the centre dot, or -1: where the look meets
## the Column, round it and along it, as the Bore's strip draws it.
func _feature_under_dot() -> int:
	var view := crew.view()
	var direction := -view.basis.z
	var along := Pointing.into_bore(view.origin, direction, column_radius)
	if is_inf(along):
		return -1
	var hit := view.origin + direction * along
	if absf(hit.z) > length / 2.0:
		return -1
	return column_strip.feature_under(fposmod(atan2(hit.y, hit.x) / TAU, 1.0), behind_head_at.call(hit.z))


## Whether the crew member looks at the Column: the centre dot lies on it.
func facing_column() -> bool:
	var view := crew.view()
	return not is_inf(Pointing.into_bore(view.origin, -view.basis.z, column_radius))


## Each step, held by the Arm (#179): facing the Column, A and D ride it
## round the Bore and W and S along it, up as gravity has it (a ride along
## lets go of the feature locked on to), and it rides along with the feature
## locked on to, the eyes EYES_BELOW_M down from it.
func ride(up: Vector3) -> void:
	var round_way := 0
	var along := 0
	# In the Cockpit (or on the way to it) W/S/A/D steer the vessel instead.
	if facing_column() and not arm.seating():
		var round_keys := KeyMap.held(&"arm_round")
		var along_keys := KeyMap.held(&"arm_along")
		round_way = int(round_keys[1]) - int(round_keys[0])
		along = int(along_keys[0]) - int(along_keys[1])
	if along != 0 and arm.is_holding():
		sim.set_observed_feature(-1)
	arm.ride(round_way, along, up, crew.view().basis)
	var locked := _locked_on()
	locked_z = NAN if locked == null else column_z.call(sim.distance() - locked.at)
	if absf(up.z) > Arm.SQUARE_ACROSS:
		_up_along = signf(up.z)
	arm.follow(locked_z - _up_along * EYES_BELOW_M)
	spot_z = locked_z
	if locked != null:
		var short := EYES_BELOW_M - (locked_z - arm.rail_z()) * _up_along
		spot_z += _up_along * clampf(short, 0.0, AnalysisHead.SPOT_INSIDE * locked.size_m / 2.0)


## The feature locked on to, or null for none in the Column.
func _locked_on() -> ColumnFeature:
	var locked := sim.observed_feature()
	for feature in sim.features_in_column():
		if feature.id == locked:
			return feature
	return null


## Each step: every feature turned to the Bore Station, and the ring kept on
## the observed feature while it is in the Habitat's stretch of the Bore.
func place_feature_ring() -> void:
	var station := bore_station.position
	column_strip.features_face = fposmod(atan2(station.y, station.x) / TAU, 1.0)
	feature_ring.visible = false
	var observed := sim.observed_feature()
	if observed < 0:
		return
	for feature in sim.features_in_column():
		if feature.id != observed:
			continue
		var z: float = column_z.call(sim.distance() - feature.at)
		if absf(z) > length / 2.0:
			return
		feature_ring.position.z = z
		(feature_ring.material_override as StandardMaterial3D).albedo_color = (
				FeatureLook.RECORDED_COLOUR if feature.is_recorded() else FeatureLook.OBSERVING_COLOUR)
		feature_ring.visible = true


## Space: call the Arm or let go; letting go lets go of a feature locked on
## to, which the crew can no longer ride along with.
func _key_arm(_index: int) -> void:
	if arm.is_holding():
		sim.set_observed_feature(-1)
	arm.press()


## A or D, carried: on to the next Station that side, leaving any feature
## locked on to. Facing the Column, they ride the Arm round it instead
## (ride()).
func _key_next_station(index: int) -> void:
	if arm.is_holding() and facing_column() and not arm.seating():
		return
	if arm.riding():
		sim.set_observed_feature(-1)
	arm.shift(roundi(StationView.minus_plus(index)))
