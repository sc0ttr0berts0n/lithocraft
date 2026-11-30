## The flat-render tool's main loop, run by tools/screenshot/flat.sh (use
## that: it places the window and checks the result). Stages the shot its
## arguments ask for, as the screenshot tool does (ShotPlan), seated at the
## Station named by --look, then saves that Station's panels flat: the pair
## side by side as their viewports draw them, under the prototype's picture
## if --prototype names one (FlatPair). Quits 0 with "FLAT OK" printed, 1
## with the reason.
extends SceneTree

## Rendered frames between staging and the picture: as the screenshot tool's.
const SETTLE_FRAMES := 8


func _initialize() -> void:
	var asked := _read(OS.get_cmdline_user_args())
	if not asked.error.is_empty():
		_fail(asked.error)
		return
	var plan: ShotPlan = asked.plan
	var prototype: Image = asked.prototype
	var out: String = asked.out
	var look: String = asked.look

	seed(0)
	var habitat := plan.make_habitat()
	root.add_child(habitat)
	if not habitat.is_node_ready():
		await habitat.ready
	var why := plan.stage(habitat)
	if not why.is_empty():
		_fail(why)
		return
	var station := _station(habitat, look)
	if station == null:
		_fail("no Station called '%s' to lay flat" % look)
		return
	for frame in SETTLE_FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	var left := station.screen().get_texture().get_image()
	var right := station.right_panel().get_texture().get_image() if station.right_panel() else null
	if left == null or left.is_empty():
		_fail("nothing was drawn (run windowed, not --headless)")
		return
	var game := FlatPair.pair(left, right, FlatPair.gap_px(left.get_height()))
	var picture := FlatPair.side_by_side(prototype, game)
	picture.convert(Image.FORMAT_RGB8)
	var saved := picture.save_png(out)
	if saved != OK:
		_fail("could not write %s (%s)" % [out, error_string(saved)])
		return
	print("FLAT OK  %s  %d x %d" % [look, picture.get_width(), picture.get_height()])
	quit(0)


## The arguments: {plan, prototype (an Image or null), out, look, error}.
func _read(arguments: PackedStringArray) -> Dictionary:
	var asked := {plan = null, prototype = null, out = "", look = "", error = ""}
	var prototype_path := ""
	var passed := PackedStringArray()
	var i := 0
	while i < arguments.size():
		var flag := arguments[i]
		if flag in ["--out", "--prototype"] and i + 1 < arguments.size():
			if flag == "--out":
				asked.out = arguments[i + 1]
			else:
				prototype_path = arguments[i + 1]
			i += 2
			continue
		if flag == "--look" and i + 1 < arguments.size():
			asked.look = arguments[i + 1]
		passed.append(flag)
		i += 1
	if (asked.out as String).is_empty():
		asked.error = "--out is needed: where the PNG goes"
		return asked
	passed.append_array(["--out", asked.out])
	asked.plan = ShotPlan.parse(passed)
	asked.error = (asked.plan as ShotPlan).error
	if asked.error.is_empty() and not prototype_path.is_empty():
		asked.prototype = Image.load_from_file(prototype_path)
		if asked.prototype == null or (asked.prototype as Image).is_empty():
			asked.error = "no picture at %s" % prototype_path
	return asked


func _station(habitat: Node, station_name: String) -> GimballedStation:
	for child in habitat.get_children():
		if child is GimballedStation and (child as GimballedStation).station_name == station_name:
			return child
	return null


func _fail(why: String) -> void:
	printerr("FLAT FAILED  %s" % why)
	quit(1)
