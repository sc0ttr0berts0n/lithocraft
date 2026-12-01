## Navigation's scan display: the point cloud, drawn
## as one of three candidate views the developer flips between with a debug
## key until one is picked (DiveSimulation.scan_view(), the forward scope
## when a dive starts). Each shows the same things from the same queries: the
## vessel, the Course (dashed cyan), the projected path (solid cyan), the
## Beam's cone at its width (faint cyan, out to its reach), a running Sweep's
## progress (green: the spiral swept so far and its leading edge), the points
## (surface control's survey hollow and fainter than the vessel's own) and
## the Inferred Boundaries, with the rock between them coloured by the scan's
## estimate of its density (#175, DensityPalette, its key at the plan's top
## right: plan_key()) and surface control's names for the rocks it expects; the centre
## dot on a colour (hover()) lists the rocks that density could be, likeliest
## first at that depth (hover_lines()); a strip under the views names
## the Sweep's range and progress over the Beam's width, each on a line of
## its own (tool_labels()); Navigation's status lines give the density
## beyond the Boundary ahead (rock_label()). No word on the display overlaps
## another, a scale's mark, the vessel's marker or the aim's (ScanLabels,
## label_boxes()).
## Aimed off the vessel's axis, the Beam's cone is drawn about its aim, with
## a small diamond (_draw_aim()) along it and the aim in the Beam's label.
## Each target the Orders name is a fuzzy cyan region where the scan has it
## (_draw_targets()), denser toward its middle and named as the Orders name
## it ("TARGET A"), narrowing as the points heard from it do.
##
##   forward scope     the vessel's own vertical plane with ahead up the
##                     screen and range rings about the Head, as a
##                     forward-looking sonar's fan; a plumb line shows where
##                     down is, and a turn bends the way it does on the map;
##                     its range steps (SCOPE_RANGES_M) to keep the nearest
##                     Inferred Boundary ahead in view, only on a pulse
##   plan and section  the directional driller's pair (#197): the plan from
##                     above, north up, the vessel in its middle, over the
##                     section sliced along the Course's heading (turning as
##                     it turns), ahead to the right, depth down stretched by
##                     its vertical exaggeration (exaggeration()); what lies
##                     within the Beam's width of the slice is drawn faintly
##                     on it, nothing beyond; both span span_m across, one
##                     of ZOOM_STEPS_M, and show the dive's track behind;
##                     the plan zoomed out shows the ground above too, the
##                     dunes' crests and surface control's camp (PlanSurface)
##   world-up 3D       the cloud seen from above the vessel's right side and
##                     a little behind, deeper always lower, turning only
##                     with the compass heading, span_m across; `orbit`
##                     turns its eye from there (dragged, #197); on
##                     Navigation's one scope its place is the reworked 3D
##                     view (Scope3D, #246: scope_3d())
##
## Navigation's pair of panels (#197) shows it unframed (`framed` false: no
## caption, no tools' strip, the pair's font through `font_size`), the view
## it picks in `shown_view` (plan and section, or world-up), drawn sharp at
## the pair's own pixels (set_pixels()).
##
## Every view is a flat drawing: a place in the world goes to a place on the
## screen by one plain function of where it lies from the Head and of the
## vessel's heading (scope_place(), plan_place(), section_place(),
## world_up_place()). So no view moves on its own: it changes only as the
## vessel's heading or path does, and the points stream past at exactly the
## simulation's speed. Drawn in 2D inside this SubViewport so a Station
## screen can show it as a texture.
##
## Reads only the simulation: scan_view() and scan_views() for the candidate;
## points(), point_age() and scan_revision() for the cloud; inferred_boundaries()
## and patch_age() for the surfaces fitted to it (and BoundaryFit.ahead() of
## them for the scope's range); beam_width(), beam_half_angle() and
## beam_reach(), beam_aim() and beam_axis() for the Beam's cone;
## sweep_running(), sweep_range(),
## sweep_progress(), sweep_time_left(), sweep_from_angle(),
## sweep_reached_angle(), sweep_axis() and sweep_origin() for the Sweep;
## density_ahead(), candidate_rocks() and expected_rocks() for the rock;
## head_position(), heading()
## and heading_degrees() for the vessel; course_direction() for the Course;
## projected_path() for where this turn takes the vessel; target_regions()
## for the targets, fetched with the points.
class_name ScanDisplay
extends SubViewport

## Each candidate's name on the screen.
const TITLES := {
	DiveSimulation.SCAN_VIEW_FORWARD_SCOPE: "FORWARD SCOPE",
	DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION: "PLAN + SECTION",
	DiveSimulation.SCAN_VIEW_WORLD_UP: "WORLD-UP 3D",
}
## Confidence colours: what is heard is what is happening now, white; a
## guess is the legend's grey, on its way to it. StationTheme's colours.
const DOUBTFUL := StationTheme.LEGEND_COLOUR
const CERTAIN := StationTheme.NOW_COLOUR
## A point on the screen: a square this many pixels on a side, a guess to a
## certainty, and how opaque (before it fades with age, never below the
## least, so an old echo still shows where it was).
const POINT_PX := Vector2(3.0, 6.0)
const POINT_ALPHA := Vector2(0.7, 1.0)
const POINT_LEAST_ALPHA := 0.3
## A point of surface control's survey (ScanPoint.surveyed): a small open
## cross of the legend's grey, this many pixels across and this opaque,
## fainter than any of the vessel's own echoes and never filled, so the crew
## sees where its own scan has replaced the survey; a cross, not a square,
## so it still reads apart from an echo's filled square where the screen is
## seen small (#151).
const SURVEY_PX := 6.0
const SURVEY_ALPHA := 0.5
## On the pair's plan (#226) the survey's crosses are calmer: one at most in
## each square this many pixels on a side (a survey's column of points lies
## on one spot seen from above, and its grid packs tight zoomed out), and
## fainter, so the plan is not a lattice of crosses.
const SURVEY_PLAN_GAP_PX := 24.0
const SURVEY_PLAN_ALPHA := 0.3
## The pair's plan draws the survey's crosses only from this zoom step out,
## metres across (#226): nearer, they are a lattice over the vessel's own
## echoes and the survey shows through its Boundaries' fills; wide, they
## mark where the survey looked.
const SURVEY_PLAN_FROM_M := 2000.0
## On the pair's plan a patch lying about level (its normal's up part at
## least this) is drawn without its edge (#226): seen from above the
## survey's level patches tile the plan, and their edges were a lattice
## over everything; their faint fill and the rock's density colours stay.
const PLAN_EDGELESS_UP := 0.9
## The Orders' depth's dashed line on the section (#226), how opaque.
const ORDERS_DEPTH_ALPHA := 0.6
## Seconds for a point to fade to about a third of its brightness: an old echo
## describes rock the vessel has since moved relative to.
const FADE_S := 90.0
## Inferred Boundary patches: their colour, how opaque a certain, fresh one's
## edge and face are (the face never solid, so points behind still show), and
## the least face, in square pixels, worth filling (seen edge-on a patch is
## only its edge).
const SURFACE_COLOUR := StationTheme.NOW_COLOUR
const SURFACE_EDGE_ALPHA := 0.9
const SURFACE_MOST_ALPHA := 0.3
const SURFACE_LEAST_FACE_PX := 12.0
## Range marks: a grid line or a tick of the plumb line every this many
## metres (the forward scope's rings go with its range, SCOPE_RANGES_M).
const TICK_M := 50.0
## The Course line: how far out it reaches, metres, its dashes in pixels, and
## its colour (cyan: what the crew has selected, apart from the vessel's
## white heading).
const COURSE_M := 300.0
const DASH_PX := 7.0
const COURSE_COLOUR := StationTheme.SELECTED_COLOUR
const VESSEL_COLOUR := StationTheme.NOW_COLOUR
## The vessel's heading line, metres, and its marker, pixels.
const HEADING_M := 45.0
const VESSEL_PX := 9.0
## The projected path is worked out afresh every this many frames: it changes
## slowly, and running the turn forward is not free. The picture is redrawn
## every REDRAW_FRAMES.
const PROJECTED_PATH_FRAMES := 15
const REDRAW_FRAMES := 2
## Each pane is drawn in three layers, one over another: what lies under the
## scan (the view's scale marks, the Beam's cone, a Sweep's fill, the
## targets), the scan's own marks (the rock's colours, the Inferred
## Boundaries and the points: a full cloud is thousands of marks), and what
## lies over it (a Sweep's leading edge, the Course, the projected path, the
## Glide, the vessel and the words). The scan's layer is drawn again only
## when it would be drawn otherwise (_marks_stale()): the cloud changed, the
## view did, where the world lies on the pane moved by half a pixel
## (_marks_key()), or SCAN_REFRESH_S of the dive passed, so its fading with
## age (FADE_S) steps by about a hundredth of its brightness at most (#207).
const LAYER_UNDER := 0
const LAYER_MARKS := 1
const LAYER_OVER := 2
const SCAN_REFRESH_S := 1.0

## The forward scope: the ranges it steps between, the furthest it shows
## ahead, metres, each with its ring spacing, nearest first; the share of a
## range the nearest Inferred Boundary ahead may lie at before the scope steps
## out to the next; and how far down the pane the vessel sits (a share),
## leaving a little room behind it. With no Boundary ahead it shows the
## furthest. The vessel's heading line is a share of the range.
const SCOPE_RANGES_M: Array[Vector2] = [Vector2(60.0, 10.0), Vector2(120.0, 25.0), Vector2(260.0, 50.0)]
const SCOPE_KEEP_SHARE := 0.75
const SCOPE_VESSEL_AT := 0.84
const SCOPE_HEADING_SHARE := 0.12
## The Beam's cone: drawn faint, what the crew has selected; its edges reach
## to the Beam's reach.
const BEAM_COLOUR := StationTheme.SELECTED_COLOUR
const BEAM_ALPHA := 0.45
## The Glide's bar (_draw_glide()): its width and how opaque, in pixels, and
## half the bar across its end.
const GLIDE_PX := 7.0
const GLIDE_ALPHA := 0.55
const GLIDE_END_PX := 10.0
## The reach the Head's heat allows past the plotted Glide: a thin line on
## along the Course this opaque, with a shorter bar across where the heat
## stops it (#172).
const GLIDE_REACH_ALPHA := 0.35
## The Glide plot's colour (#246): the blue of a plan, as the prototype's
## violet line, never the Course's cyan.
const GLIDE_PLOT_COLOUR := StationTheme.PLANNED_COLOUR
const GLIDE_REACH_END_PX := 6.0
## The aim's marker, drawn only while the Beam is aimed off the vessel's
## axis: a hollow diamond this many pixels from the Head along the aim (at
## any view's scale), this many pixels from its centre to a point. Seen
## end-on, the aim is the diamond about the Head.
const AIM_MARK_AT_PX := 46.0
const AIM_MARK_PX := 7.0
## A running Sweep: green, a system at work; the spiral swept so far filled
## this faint, its leading edge this strong.
const SWEEP_COLOUR := StationTheme.ENGAGED_COLOUR
const SWEEP_FILL_ALPHA := 0.12
const SWEEP_EDGE_ALPHA := 0.8
## The pieces the ring a running Sweep has swept round its axis is drawn in.
const SWEEP_RING_PIECES := 32
## A target's region: cyan, what the crew aims for; drawn as nested outlines
## of the region scaled by these shares, each filled this faint, so it builds
## up toward the middle and fades out at its edge, with its outermost rim at
## this strength.
const TARGET_COLOUR := StationTheme.SELECTED_COLOUR
const TARGET_SHARES: Array[float] = [1.0, 0.8, 0.6, 0.4]
const TARGET_FILL_ALPHA := 0.08
const TARGET_RIM_ALPHA := 0.35
## How finely a region's ellipsoid is sampled for its outline on the screen:
## rings of latitude and points round each.
const TARGET_RINGS := 7
const TARGET_ROUND := 16
## The rock between Inferred Boundaries, coloured by the scan's estimate of
## its density (#175, DensityPalette): each patch's rock above and below it
## filled up or down the screen from its outline, halfway to the next patch
## of its cell (BoundaryPatch.gap_above), or DENSITY_REACH_M with none, never
## less than ROCK_BAND_PX deep on the screen (so it reads at every range and
## scale) nor more than DENSITY_MOST_PX. Faint, under the points, as sure as
## the patch and faded with its age; a side worked out across the surface
## from the other (not sounded) the fainter by DENSITY_UNSOUNDED. Seen from
## above (the plan) a patch's face is filled with the rock under it.
const ROCK_BAND_PX := 16.0
const DENSITY_REACH_M := 40.0
const DENSITY_MOST_PX := 120.0
const DENSITY_ALPHA := 0.45
const DENSITY_LEAST_ALPHA := 0.15
const DENSITY_UNSOUNDED := 0.6
## The density palette's key on the plan (#197: the plan zoomed out is the
## map, so the key the moving map had is here): its share of the plan's
## width, at most this many pixels wide, its font this share of the pane's.
const KEY_SHARE := 0.4
const KEY_MOST_PX := 320.0
const KEY_FONT_SHARE := 0.75
## The colour the centre dot is on (hover()): outlined this wide, and its
## card of the rocks it could be written this far from the dot.
const HOVER_OUTLINE_PX := 2.0
const HOVER_OFFSET_PX := 10.0
const HOVER_FONT_SIZE := 14
## The plan and section pair, side by side at one scale: the metres the
## section shows under the vessel, where the vessel sits across both and down
## the section (shares; in the plan it is half way down), and the plan's
## share of the width.
## The plan over the section (#197): where the vessel sits in the section
## (shares across and down; in the plan it is in the middle), the plan's
## share of the height, and the gap between them, pixels.
const PAIR_VESSEL_AT := Vector2(0.25, 0.3)
const PLAN_SHARE := 0.55
const PAIR_GAP_PX := 4.0
## The zoom steps of the plan, the section and the world-up view (#197): the
## metres each shows across, nearest first, one key cycling them; and the
## section's vertical exaggeration at each, always labelled ("V.E. x4"), true
## at the nearest. Real basis: geological cross-sections stretch their
## vertical over long distances so thin layers stay visible. Built to grow
## (the developer: later, jumps between worlds).
## Navigation's one scope (#246) gained 250 m; the section is true at the
## two nearest.
const ZOOM_STEPS_M: Array[float] = [100.0, 250.0, 500.0, 2000.0, 10000.0]
const EXAGGERATIONS: Array[float] = [1.0, 1.0, 2.0, 5.0, 10.0]
## Navigation's one scope (#246): in ARC the vessel sits back from the plan's
## middle, opposite its heading, by this share of the plan's side, so most of
## the plan lies ahead; and on the section it sits this far in from the
## pane's edge, so the path runs through the middle. ROSE centres it on both.
const ARC_BACK_SHARE := 0.36
const ARC_INSET_SHARE := 0.08
## The scope's plan: its range ring and compass arc about the vessel, as
## shares of the span; the compass's ticks every TICK_DEG, longer every
## LONG_TICK_DEG, where its bearings are written in tens.
const RANGE_RING_SHARE := 0.2
const COMPASS_SHARE := 0.4
const TICK_DEG := 10
const LONG_TICK_DEG := 30
const TICK_PX := 6.0
## The Beam's handles on the scope (#246): a disc on its axis this share of
## the span out, dragged to swing it, and a ring on its edge as far out,
## dragged to widen or narrow it; each this big, and found by a click within
## HANDLE_REACH_PX of it.
const HANDLE_SHARE := 0.25
const HANDLE_PX := 5.0
const HANDLE_REACH_PX := 14.0
## The next automatic pulse's tick across the path, and the expected
## crossing's bow-tie and its brackets (#246), pixels.
const PULSE_TICK_PX := 7.0
const CROSSING_PX := 7.0
const BRACKET_PX := 8.0
## A Target's diamond on the scope (#246), pixels from its middle to a tip,
## and how near a click must be to pick it.
const DIAMOND_PX := 6.0
const DIAMOND_REACH_PX := 16.0
## The Glide plot's flag at its end (#246), pixels.
const FLAG_PX := 8.0
## The section's slice (#197): what lies within this share of the Beam's
## half-width at its reach of the slice is on it, drawn as the scan draws it;
## further off but within that half-width it is drawn this faint; beyond,
## not at all.
const SLICE_ON_SHARE := 0.1
const SLICE_FAINT := 0.3
## The grid's spacing in the plan and the section: about this share of the
## span, rounded to a 1, 2 or 5.
const GRID_SHARE := 0.1
## The Course's line in the pair's views: this share of the span long, so it
## shows at every zoom step; the vessel's heading line this share.
const PAIR_COURSE_SHARE := 0.4
const PAIR_HEADING_SHARE := 0.06
## How far `orbit` may turn the world-up view's eye above level, degrees,
## either way of WORLD_ABOVE_DEG.
const ORBIT_ABOVE_LEAST_DEG := -15.0
const ORBIT_ABOVE_MOST_DEG := 85.0
## How fast the world-up view's eye springs back once let go: its turn from
## rest falls to 1/e in 1/this seconds.
const ORBIT_SPRING_PER_S := 5.0
## The slice's band on the plan, how faint; the dive's track behind, how
## faint, and the ring where it entered, pixels.
const SLICE_BAND_ALPHA := 0.08
const TRACK_ALPHA := 0.8
const ENTRY_PX := 4.0
## The ground above on the plan zoomed out (#233): how strongly a dune's
## crest is drawn, and the camp's square, its side in pixels.
const CREST_ALPHA := 0.35
const CAMP_PX := 8.0
const CAMP_ALPHA := 0.8
## The dive's track is fetched again every this many frames.
const TRACK_FRAMES := 30
## The world-up view: the metres it shows across and under the vessel
## (whichever asks the smaller scale), where the vessel sits in it (shares),
## how far round from the vessel's right side toward its Tail
## the eye is, how far above level, degrees, and the radius of the level ring
## drawn round the vessel, metres.
const WORLD_BELOW_SHARE := 0.55
const WORLD_VESSEL_AT := Vector2(0.42, 0.24)
const WORLD_ROUND_DEG := 12.0
const WORLD_ABOVE_DEG := 20.0
const WORLD_RING_M := 100.0
const WORLD_PLUMB_M := 200.0
## How far from the ring's north tick N may go to keep off the scan's marks,
## and the step between the places tried, pixels (#201).
const WORLD_NORTH_REACH_PX := 80.0
const WORLD_NORTH_STEP_PX := 8.0

const FONT_SIZE := StationTheme.FONT_SIZE_SMALL
const CAPTION_PX := 28.0
## The strip under the views for the tools' labels (#151): a line each, the
## Sweep's over the Beam's, this many pixels apart, so neither ever lies over
## the scan, a scale or another label; the smallest their font may shrink to
## in a pane too narrow for the longest whole.
const TOOL_LINE_PX := 22.0
const TOOL_STRIP_PX := 2.0 * TOOL_LINE_PX + 4.0
const FONT_SIZE_LEAST := 12
## How far a rock's name may be moved further into the rock, in lines, to
## clear a label already there; and the room kept clear round the vessel's
## marker, pixels.
const EXPECTED_SHIFTS := 3
const MARKER_CLEAR_PX := 3.0

## _north_offsets(), once worked out.
static var _north_near: Array = []

var sim: DiveSimulation
## A caption over the panes and the tools' strip under them; Navigation's
## pair shows neither (#197): its strips say what the tools do.
var framed := true
## The view shown, one of DiveSimulation.SCAN_VIEWS; empty for the
## simulation's (scan_view()). Navigation's pair sets it (view()).
var shown_view := &""
## Metres the plan, the section and the world-up view show across, one of
## ZOOM_STEPS_M (#197).
var span_m := ZOOM_STEPS_M[1]
## The world-up view's eye turned from its rest (#197), degrees: round the
## vessel (x) and up (y); dragged, it springs back (spring_back()).
var orbit := Vector2.ZERO
## True while the crew drags the world-up view round: its eye is held.
var holding := false
## Navigation's one scope (#246): where the plan and the section lie on the
## display, side by side, its pixels; while set, the plan stays in its pane
## and the 3D view takes the section's (pane_view()). Empty for the older
## layouts.
var panes_at: Array[Rect2] = []
## ARC (the vessel set back, most of the scope ahead) or ROSE (centred).
var arc := true
## The Target the crew has picked on the scope (NavigationStation), by its
## label: its diamond is drawn filled.
var picked_target := ""
## The words' size, pixels; the pair's own on Navigation's panels.
var font_size := FONT_SIZE
## The words' face: the fallback font, or the pair's (StationTheme.font()).
var font: Font = ThemeDB.fallback_font

## The panes a view is drawn in (the pair uses both), each clipping what is
## drawn in it; and over them the caption and the panes' frames.
var _panes: Array[Control] = []
var _over := Control.new()
var _backing := ColorRect.new()
## The points drawn, refreshed only when the cloud changes (a pulse, or a
## batch of a Sweep's points), and the patches fitted to them.
var _points: Array[ScanPoint] = []
var _patches: Array[BoundaryPatch] = []
var _regions: Array[TargetRegion] = []
var _revision_shown := -1
## The forward scope's range and ring spacing, metres (one of
## SCOPE_RANGES_M), stepped only when the scan changes.
var _scope := SCOPE_RANGES_M[-1]
var _projected := PackedVector3Array()
var _track := PackedVector3Array()
var _frames_to_track := 0
var _frames_to_projection := 0
var _frames_to_redraw := 0
## The cloud and the patches as the scan's layer draws them, worked out as
## they are fetched (_look_up_marks()): each point's place in the world, its
## colour and opacity before it fades, its square's side in pixels (0 for a
## survey point, a cross) and when it returned; each patch's four corners.
var _point_positions := PackedVector3Array()
var _point_colours := PackedColorArray()
var _point_sides := PackedFloat32Array()
var _point_returned := PackedFloat64Array()
var _patch_corners := PackedVector3Array()
## Each pane's marks the words keep off, as last worked out (_draw_pane()).
var _marks_kept: Array[Dictionary] = [{}, {}]
## What each pane's scan layer last drew, and for what: {sim, revision, view,
## key, time, points (where it drew them), outlines (each Boundary's
## corners)}; {} before it has drawn.
var _drawn: Array[Dictionary] = [{}, {}]
## Where the centre dot is on the display (hover()), its pixels, or INF for
## nowhere on it; and what lies under it as last worked out (rock_under()),
## with what it was worked out for.
var _hover := Vector2.INF
var _hovered := {}
var _hovered_for := []
## The screen's own seconds, for the 3D view's idle sway and listening's
## ripples (Scope3D); and the next Boundary's patches it draws, with what
## they were found for.
var _clock := 0.0
var _surface: Array[BoundaryPatch] = []
var _surface_for := []
var _sheet := []


func _ready() -> void:
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_backing.color = StationTheme.SCREEN_COLOUR
	_backing.size = area()
	add_child(_backing)
	for i in 2:
		var pane := Control.new()
		pane.clip_contents = true
		add_child(pane)
		for layer in [LAYER_UNDER, LAYER_MARKS, LAYER_OVER]:
			var canvas := Control.new()
			canvas.draw.connect(_draw_pane.bind(canvas, i, layer))
			pane.add_child(canvas)
		_panes.append(pane)
	_over.size = area()
	_over.draw.connect(_draw_over)
	add_child(_over)


func _process(delta: float) -> void:
	if sim == null:
		return
	_clock += delta
	spring_back(delta)
	_frames_to_projection -= 1
	if _frames_to_projection <= 0:
		_frames_to_projection = PROJECTED_PATH_FRAMES
		_projected = sim.projected_path()
	_frames_to_track -= 1
	if _frames_to_track <= 0:
		_frames_to_track = TRACK_FRAMES
		_track = sim.remembered_track()
	if sim.scan_revision() != _revision_shown:
		_revision_shown = sim.scan_revision()
		_points = sim.points()
		_patches = sim.inferred_boundaries()
		_look_up_marks()
		_regions = sim.target_regions()
		_scope = scope_range(BoundaryFit.ahead(_patches, sim.head_position(), sim.heading()).x)
	_frames_to_redraw -= 1
	if _frames_to_redraw > 0:
		return
	_frames_to_redraw = REDRAW_FRAMES
	_lay_out_panes()
	for index in _panes.size():
		var pane := _panes[index]
		# The scan's layer first, so the words over it keep off what it drew.
		if pane.visible and _marks_stale(index, pane.size):
			pane.get_child(LAYER_MARKS).queue_redraw()
		pane.get_child(LAYER_UNDER).queue_redraw()
		pane.get_child(LAYER_OVER).queue_redraw()
	_over.queue_redraw()


## Works out the look of each of the cloud's points and the corners of each
## patch as fetched, for the scan's layer (_draw_scan()): a point is white as
## it is certain, the legend's grey as it is a guess, larger and more opaque
## the surer.
func _look_up_marks() -> void:
	var count := _points.size()
	_point_positions.resize(count)
	_point_colours.resize(count)
	_point_sides.resize(count)
	_point_returned.resize(count)
	for i in count:
		var point := _points[i]
		_point_positions[i] = point.position
		_point_returned[i] = point.returned_at
		var colour := DOUBTFUL.lerp(CERTAIN, point.confidence)
		colour.a = lerpf(POINT_ALPHA.x, POINT_ALPHA.y, point.confidence)
		_point_colours[i] = colour
		_point_sides[i] = 0.0 if point.surveyed else roundf(lerpf(POINT_PX.x, POINT_PX.y, point.confidence))
	_patch_corners.clear()
	for patch in _patches:
		_patch_corners.append_array(PackedVector3Array(patch.corners()))


## A view's `place` (a place from the Head at `head`, metres, to the pane's
## pixels) as one transform of places in the world to the pane's pixels (x
## and y; z is nothing), so the whole cloud goes through it at once. Every
## view's place is linear in the offset, so this is that place exactly.
static func _world_to_pane(place: Callable, head: Vector3) -> Transform3D:
	var origin: Vector2 = place.call(-head)
	var x: Vector2 = (place.call(Vector3.RIGHT - head) as Vector2) - origin
	var y: Vector2 = (place.call(Vector3.UP - head) as Vector2) - origin
	var z: Vector2 = (place.call(Vector3.BACK - head) as Vector2) - origin
	return Transform3D(Basis(Vector3(x.x, x.y, 0.0), Vector3(y.x, y.y, 0.0), Vector3(z.x, z.y, 0.0)),
			Vector3(origin.x, origin.y, 0.0))


## True when a pane this big would draw the scan's own marks otherwise than
## its scan layer last did (LAYER_MARKS).
func _marks_stale(index: int, area: Vector2) -> bool:
	var drawn: Dictionary = _drawn[index]
	if drawn.is_empty() or drawn.sim != sim or drawn.revision != _revision_shown \
			or drawn.view != pane_view(index) or sim.dive_time() - drawn.time >= SCAN_REFRESH_S \
			or drawn.slice != _slice_half():
		return true
	return not _same_key(drawn.key, _marks_key(_frame(index, area).place, area))


## The name a candidate view goes by on the screen.
static func title(view: StringName) -> String:
	return TITLES.get(view, "")


## The view drawn: shown_view, or the simulation's (scan_view()).
func view() -> StringName:
	return shown_view if shown_view != &"" else sim.scan_view()


## The view pane `index` draws: view(), except on Navigation's one scope
## (panes_at), where the plan stays on pane 0 and the 3D view, while shown,
## takes the section's pane (#246).
func pane_view(index: int) -> StringName:
	if panes_at.is_empty():
		return view()
	return DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION if index == 0 else view()


## The display's size in its own pixels, where it is laid out: its size, or
## the pair's pixels once sharpened (set_pixels()).
func area() -> Vector2:
	return StationPanel.layout_size(self)


## Lays the display out in `pixels` of its own, drawn at the pair's sharp
## scale (StationPanel.sharpen()), as a pair's panel is (#197).
func set_pixels(pixels: Vector2i) -> void:
	if Vector2i(area()) == pixels and size_2d_override == pixels:
		return
	StationPanel.sharpen(self, pixels)
	_backing.size = Vector2(pixels)
	_over.size = Vector2(pixels)
	_frames_to_redraw = 0


## Where each pane lies on the display, its pixels: the plan's and the
## section's, or the one pane of a single view (and an empty second).
func pane_rects() -> Array[Rect2]:
	_lay_out_panes()
	var rects: Array[Rect2] = []
	for pane in _panes:
		rects.append(Rect2(pane.position, pane.size) if pane.visible else Rect2())
	return rects


## The Course a click at `at` on the display (its pixels) sets (#197): on
## the plan, the heading toward it from the vessel (x); on the section, the
## pitch toward it from the vessel (y), + diving, as the exaggeration is
## undone, so the true pitch; NAN for the other, and for both elsewhere.
func course_at(at: Vector2) -> Vector2:
	if sim == null:
		return Vector2(NAN, NAN)
	var rects := pane_rects()
	for index in 2:
		if not rects[index].has_point(at) or pane_view(index) != DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION:
			continue
		var frame := _frame(index, rects[index].size)
		var off: Vector2 = at - rects[index].position - frame.vessel
		if index == 0:
			if off.length() < 1.0:
				return Vector2(NAN, NAN)
			return Vector2(fposmod(rad_to_deg(atan2(off.x, -off.y)), 360.0), NAN)
		var ahead := maxf(off.x / frame.scale, 0.001)
		return Vector2(NAN, rad_to_deg(atan2(off.y / frame.vertical, ahead)))
	return Vector2(NAN, NAN)


## The section's vertical exaggeration at the span shown (#197): true at
## the nearest zoom step, rising with each (EXAGGERATIONS); at a span between
## steps, the step's at or under it.
func exaggeration() -> float:
	var at := 0
	for i in ZOOM_STEPS_M.size():
		if span_m >= ZOOM_STEPS_M[i] - 0.001:
			at = i
	return EXAGGERATIONS[mini(at, EXAGGERATIONS.size() - 1)]


## The next zoom step after `metres` (ZOOM_STEPS_M), round again after the
## widest.
static func next_zoom(metres: float) -> float:
	var at := ZOOM_STEPS_M.find(metres)
	return ZOOM_STEPS_M[(at + 1) % ZOOM_STEPS_M.size()]


## The zoom step `by` steps wider (negative: nearer) than `metres`, held to
## the nearest and the widest (#246: C out, Shift+C in, - and + on the scope).
static func zoom_step(metres: float, by: int) -> float:
	var at := ZOOM_STEPS_M.find(metres)
	if at < 0:
		at = 1
	return ZOOM_STEPS_M[clampi(at + by, 0, ZOOM_STEPS_M.size() - 1)]


## A span in words: "500 m", "2 km".
static func span_words(metres: float) -> String:
	return "%d m" % roundi(metres) if metres < 1000.0 else "%s km" % String.num(metres / 1000.0, 1).trim_suffix(".0")


## The world-up view's eye eases back to its rest by `delta` seconds of the
## screen's own time, unless held (`holding`, while dragged).
func spring_back(delta: float) -> void:
	if holding or orbit == Vector2.ZERO:
		return
	orbit *= exp(-delta * ORBIT_SPRING_PER_S)
	if orbit.length() < 0.05:
		orbit = Vector2.ZERO


## The line over the picture: which candidate this is, of how many, and the
## debug key that flips to the next.
func caption() -> String:
	var views := sim.scan_views()
	return "%s  %d/%d  %s next" % [title(view()), views.find(view()) + 1,
			views.size(), KeyMap.label(&"scan_view")]


## The Beam's width and cone, written on the bottom line of the strip under
## every view: "BEAM NARROW 30 deg", with its aim once it is aimed off the
## vessel's axis: "BEAM NARROW 30 deg  AIM R45 U15", and while it pulses by
## itself the ground left to its next pulse, falling as the vessel covers it
## (#171): "BEAM NARROW 30 deg  PULSE IN 12 m". Without `next_pulse`, the
## label leaves the countdown out, for a display too narrow for it whole.
func beam_label(next_pulse := true) -> String:
	var label := "BEAM %s %d deg" % [String(sim.beam_width()).to_upper(), roundi(2.0 * sim.beam_half_angle())]
	if sim.beam_aim() != Vector2.ZERO:
		label = "%s  AIM %s" % [label, aim_words(sim.beam_aim())]
	var next := sim.beam_next_pulse_in()
	return label if is_inf(next) or not next_pulse else "%s  PULSE IN %d m" % [label, ceili(next)]


## The Beam's aim (DiveSimulation.beam_aim()) in words: how far to the
## vessel's right (R) or left (L), then toward its top (U) or underside (D),
## each left out when nothing; "AHEAD" when it is dead ahead.
static func aim_words(aim: Vector2) -> String:
	var words := PackedStringArray()
	if roundi(aim.x) != 0:
		words.append("%s%d" % ["R" if aim.x > 0.0 else "L", absi(roundi(aim.x))])
	if roundi(aim.y) != 0:
		words.append("%s%d" % ["U" if aim.y > 0.0 else "D", absi(roundi(aim.y))])
	return "AHEAD" if words.is_empty() else " ".join(words)


## The Sweep's range and how far it has got, written on the strip under
## every view, on the line over the Beam's: "SWEEP 200 m  45%  1:06 left"
## while one runs, else its range, how long it would take and the key that
## starts it.
func sweep_label() -> String:
	if sim.sweep_running():
		return "SWEEP %d m  %d%%  %s left" % [roundi(sim.sweep_range()),
				floori(sim.sweep_progress() * 100.0), minutes(sim.sweep_time_left())]
	return "SWEEP %d m  %s  %s start" % [roundi(sim.sweep_range()), minutes(sim.sweep_duration()),
			KeyMap.label(&"sweep")]


## Seconds as minutes and seconds: "1:06".
static func minutes(seconds: float) -> String:
	var whole := ceili(seconds)
	return "%d:%02d" % [whole / 60, whole % 60]


## The forward scope's range for an Inferred Boundary this many metres ahead
## along the heading (INF for none): the nearest of SCOPE_RANGES_M that holds
## it within SCOPE_KEEP_SHARE of its reach, or the furthest. Vector2(range,
## ring spacing), metres.
static func scope_range(boundary_ahead_m: float) -> Vector2:
	for scope in SCOPE_RANGES_M:
		if boundary_ahead_m <= scope.x * SCOPE_KEEP_SHARE:
			return scope
	return SCOPE_RANGES_M[-1]


## The forward scope's range shown now and its ring spacing, metres: changed
## only when the scan changes, never between pulses.
func scope_shown() -> Vector2:
	return _scope


## Pixels per metre on the forward scope, in a pane this big, at this range.
static func scope_scale(pane: Vector2, range_m: float) -> float:
	return (pane.y * SCOPE_VESSEL_AT - 22.0) / range_m


## The size of the pane a single-pane view (the forward scope, world-up) is
## drawn in: the whole display between the caption and the tools' strip.
func single_pane() -> Vector2:
	if not framed:
		return area()
	return Vector2(area().x, area().y - CAPTION_PX - TOOL_STRIP_PX)


## The tools' labels on the strip under the views, top line first, each
## [text, colour]: the Sweep's (green while it runs), then the Beam's, which
## leaves its next pulse out only where the display is too narrow for it whole
## at the smallest font.
func tool_labels() -> Array:
	var beam := beam_label()
	if ThemeDB.fallback_font.get_string_size(beam, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE_LEAST).x > area().x - 12.0:
		beam = beam_label(false)
	return [[sweep_label(), SWEEP_COLOUR if sim.sweep_running() else StationTheme.SELECTED_COLOUR],
			[beam, StationTheme.SELECTED_COLOUR]]


## The words over the panes, laid out (#151): the caption in the strip over
## them, and each tool's label on its own line of the strip under them, so
## each keeps one place whatever the view shows. All at the small font, or
## smaller only as the display is too narrow for the longest whole.
func over_labels() -> ScanLabels:
	var labels := _new_labels(Rect2(Vector2.ZERO, area()))
	if not framed:
		_hover_card(labels)
		return labels
	var texts := PackedStringArray([caption()])
	var colours: Array[Color] = [StationTheme.LEGEND_COLOUR]
	for label: Array in tool_labels():
		texts.append(label[0])
		colours.append(label[1])
	var points := font_size
	for text in texts:
		while points > FONT_SIZE_LEAST and labels.width(text, points) > area().x - 12.0:
			points -= 1
	var strip := area().y - TOOL_STRIP_PX + 2.0 + points * ScanLabels.CAP_SHARE
	var places: Array[Vector2] = [Vector2(6.0, CAPTION_PX - 8.0), Vector2(8.0, strip),
			Vector2(8.0, strip + TOOL_LINE_PX)]
	for i in texts.size():
		labels.place(texts[i], [places[i]], colours[i], points)
	_hover_card(labels)
	return labels


## The card of the rocks the colour under the centre dot could be
## (hover_lines()), at HOVER_FONT_SIZE, beside the dot within the panes
## (between the caption and the tools' strip): to its right where it fits,
## else its left, else pushed in from the edge; below it where it fits, else
## above, else pushed in. Its first line (the density) and the likeliest rock
## white, the rest the legend's grey. It must show, so it goes over the scan.
func _hover_card(labels: ScanLabels) -> void:
	var lines := hover_lines()
	if lines.is_empty():
		return
	var points := _hover_font_size()
	var line_px := points + 3.0
	var wide := 0.0
	for line in lines:
		wide = maxf(wide, labels.width(line, points))
	var tall := line_px * lines.size()
	var room := Rect2(Vector2(2.0, 2.0), area() - Vector2(4.0, 4.0))
	if framed:
		room = Rect2(2.0, CAPTION_PX + 2.0, area().x - 4.0, area().y - CAPTION_PX - TOOL_STRIP_PX - 4.0)
	var x := _hover.x + HOVER_OFFSET_PX
	if x + wide > room.end.x:
		x = _hover.x - HOVER_OFFSET_PX - wide
	var y := _hover.y + HOVER_OFFSET_PX
	if y + tall > room.end.y:
		y = _hover.y - HOVER_OFFSET_PX - tall
	var corner := Vector2(clampf(x, room.position.x, maxf(room.end.x - wide, room.position.x)),
			clampf(y, room.position.y, maxf(room.end.y - tall, room.position.y)))
	for i in lines.size():
		var colour := CERTAIN if i < 2 else DOUBTFUL
		labels.place(lines[i], [corner + Vector2(0.0, line_px * i + points * ScanLabels.CAP_SHARE)],
				colour, points, true)


## The hover card's words' size: HOVER_FONT_SIZE, scaled as font_size is.
func _hover_font_size() -> int:
	return maxi(roundi(HOVER_FONT_SIZE * float(font_size) / FONT_SIZE), 8)


## A ScanLabels inside `within` at the words' size and face.
func _new_labels(within: Rect2) -> ScanLabels:
	var labels := ScanLabels.new(within, font_size)
	labels.font = font
	return labels


## Every word on the display as laid out now, in the display's pixels
## (#151): `labels`, each [text, box]; `tools`, the tools' labels' boxes;
## `markers`, the vessel's and the aim's marks that words are kept off;
## `panes`, each pane's rectangle; and `over_scan`, the words that had to go
## over the scan's own marks (a title or the scope's range, nowhere else
## clear); `scan`, where those marks lie (scan_marks()); `key`, the density
## palette's key on the plan (plan_key()), empty in another view.
func label_boxes() -> Dictionary:
	_lay_out_panes()
	var over := over_labels()
	var words := []
	var tools: Array[Rect2] = []
	var markers: Array[Rect2] = []
	var panes: Array[Rect2] = []
	var over_scan_words := PackedStringArray()
	var scan := PackedVector2Array()
	var key := Rect2()
	for i in over.boxes().size():
		words.append([over.texts()[i], over.boxes()[i]])
		if i > 0:
			tools.append(over.boxes()[i])
	for index in _panes.size():
		var pane := _panes[index]
		if not pane.visible:
			continue
		panes.append(Rect2(pane.position, pane.size))
		var key_rect := plan_key(index, pane.size)
		if key_rect.has_area():
			key = Rect2(key_rect.position + pane.position, key_rect.size)
		var frame := _frame(index, pane.size)
		var laid := _pane_labels(index, pane.size, frame, _point_places(frame.place, pane.size))
		for mark in scan_marks(frame.place, pane.size):
			# The pane clips what is drawn past its edge.
			if Rect2(Vector2.ZERO, pane.size).has_point(mark):
				scan.append(mark + pane.position)
		var over_scan := laid.over_scan()
		for i in laid.boxes().size():
			words.append([laid.texts()[i], Rect2(laid.boxes()[i].position + pane.position, laid.boxes()[i].size)])
			if over_scan[i]:
				over_scan_words.append(laid.texts()[i])
		for marker in laid.markers():
			markers.append(Rect2(marker.position + pane.position, marker.size))
	return {labels = words, tools = tools, markers = markers, panes = panes, over_scan = over_scan_words,
			scan = scan, key = key}


# --- Where a place in the world lies on the screen ---------------------------
# Each takes where the place lies from the Head (metres, the world frame) and
# gives where it is drawn from the vessel's marker: metres, x to the right of
# the screen, y down it.

## The forward scope: the vessel's vertical plane (the one through its
## heading and straight down) turned so ahead is up the screen. A place off
## that plane is drawn where it meets it square on, so a level surface is one
## line whatever the pitch. In a dive, onward along the compass heading is to
## the right, as on the section, so a turn bends the same way on both;
## down then swings round to the left as the vessel levels. `heading` is the
## way the Head points; `bearing_degrees` its compass heading. Given the
## vessel's top (`top`, DiveSimulation.vessel_top(), #204), the plane is the
## vessel's own, through its heading and its top, so it rolls with the
## vessel; upright that is the plane above.
static func scope_place(offset: Vector3, heading: Vector3, bearing_degrees: float,
		top := Vector3.ZERO) -> Vector2:
	var across := top if not top.is_zero_approx() else _right(bearing_degrees).cross(heading).normalized()
	return Vector2(offset.dot(across), -offset.dot(heading))


## The section (#197): sliced along the compass heading `slice_degrees`
## (the Course's), side-on from its right: distance along it to the right,
## depth down, stretched `exaggeration` times.
static func section_place(offset: Vector3, slice_degrees: float, exaggeration := 1.0) -> Vector2:
	return Vector2(offset.dot(_onward(slice_degrees)), -offset.y * exaggeration)


## The plan (#197): from above, north up the screen, east to the right.
static func plan_place(offset: Vector3) -> Vector2:
	return Vector2(offset.x, offset.z)


## The world-up view: seen from above the vessel's right side and a little
## behind it, from far off (no perspective), up always up the screen. The eye
## goes round only with the compass heading, and as it is `turned` from
## there (degrees round toward the Tail, and up; #197's orbit).
static func world_up_place(offset: Vector3, bearing_degrees: float, turned := Vector2.ZERO) -> Vector2:
	var around := deg_to_rad(WORLD_ROUND_DEG + turned.x)
	var above := deg_to_rad(clampf(WORLD_ABOVE_DEG + turned.y, ORBIT_ABOVE_LEAST_DEG, ORBIT_ABOVE_MOST_DEG))
	var to_eye := (_right(bearing_degrees) * cos(around) - _onward(bearing_degrees) * sin(around)) * cos(above) \
			+ Vector3.UP * sin(above)
	var rightward := Vector3.UP.cross(to_eye).normalized()
	var upward := to_eye.cross(rightward)
	return Vector2(offset.dot(rightward), -offset.dot(upward))


## Level and along this compass heading (0 along -Z, 90 along +X).
static func _onward(bearing_degrees: float) -> Vector3:
	var bearing := deg_to_rad(bearing_degrees)
	return Vector3(sin(bearing), 0.0, -cos(bearing))


## Level and to the right of this compass heading.
static func _right(bearing_degrees: float) -> Vector3:
	var bearing := deg_to_rad(bearing_degrees)
	return Vector3(cos(bearing), 0.0, sin(bearing))


# --- Drawing -----------------------------------------------------------------

## Gives each pane its rectangle for the view shown: one pane under the
## caption (the whole display unframed), or the plan over the section
## (#197).
func _lay_out_panes() -> void:
	var whole := Rect2(Vector2(0.0, CAPTION_PX if framed else 0.0), single_pane())
	var rects: Array[Rect2] = [whole, Rect2()]
	if not panes_at.is_empty():
		rects = panes_at.duplicate()
	elif view() == DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION:
		var plan := roundf((whole.size.y - PAIR_GAP_PX) * PLAN_SHARE)
		rects[0] = Rect2(whole.position, Vector2(whole.size.x, plan))
		rects[1] = Rect2(whole.position + Vector2(0.0, plan + PAIR_GAP_PX),
				Vector2(whole.size.x, whole.size.y - plan - PAIR_GAP_PX))
	for i in _panes.size():
		_panes[i].position = rects[i].position
		_panes[i].size = rects[i].size
		_panes[i].visible = rects[i].size.y > 0.0
		for canvas in _panes[i].get_children():
			(canvas as Control).size = rects[i].size


## The caption, the tools' strip (over_labels()), and a rule round each pane.
func _draw_over() -> void:
	if sim == null:
		return
	over_labels().draw(_over)
	for pane in _panes:
		if pane.visible:
			_over.draw_rect(Rect2(pane.position, pane.size).grow(-1.0), StationTheme.RULE_COLOUR, false,
					2.0 if framed else 1.0)


## One layer of one pane (LAYER_UNDER, LAYER_MARKS or LAYER_OVER).
func _draw_pane(canvas: Control, index: int, layer: int) -> void:
	var area := canvas.size
	# Nothing to draw in until the panes are laid out.
	if sim == null or area.x < 2.0 * CAPTION_PX or area.y < 2.0 * CAPTION_PX:
		return
	var frame := _frame(index, area)
	var place: Callable = frame.place
	if layer == LAYER_UNDER and scope_3d(index):
		_draw_3d_under(canvas, frame)
		return
	if layer == LAYER_UNDER:
		match pane_view(index):
			DiveSimulation.SCAN_VIEW_FORWARD_SCOPE:
				_draw_surface(canvas, place)
				_draw_scope_marks(canvas, frame.vessel, frame.scale, place)
			DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION:
				_draw_grid(canvas, frame, index == 1)
				if index == 0:
					_draw_ground_above(canvas, place)
					_draw_slice(canvas, place)
					if not panes_at.is_empty():
						_draw_compass(canvas, frame)
			DiveSimulation.SCAN_VIEW_WORLD_UP:
				_draw_world_marks(canvas, place)
		if pane_view(index) != DiveSimulation.SCAN_VIEW_FORWARD_SCOPE:
			_draw_track(canvas, place)
		_draw_under_scan(canvas, place)
		return
	var key := _marks_key(place, area)
	if layer == LAYER_MARKS:
		var depth := {eye = frame.eye, centre = frame.centre} if scope_3d(index) else {}
		var drawn := _draw_scan(canvas, place, frame.get(&"slice", {}), pair_plan(index), depth)
		drawn.merge({sim = sim, revision = _revision_shown, view = pane_view(index), key = key,
				time = sim.dive_time(), slice = _slice_half()})
		_drawn[index] = drawn
		return
	if scope_3d(index):
		_draw_3d_over(canvas, frame)
	else:
		_draw_over_scan(canvas, place, frame.heading_m)
	if not panes_at.is_empty():
		_draw_scope_marks_over(canvas, index, frame)
	var key_rect := plan_key(index, area)
	if key_rect.has_area():
		canvas.draw_rect(key_rect.grow(3.0), StationTheme.faded(StationTheme.SCREEN_COLOUR, 0.8))
		DensityPalette.draw_strip(canvas, key_rect, _key_font_size(), sim.density_ahead().x)
	var hovered := rock_under(_hover)
	if not hovered.is_empty() and hovered.pane == index:
		var ring: PackedVector2Array = hovered.polygon.duplicate()
		ring.append(ring[0])
		canvas.draw_polyline(ring, CERTAIN, HOVER_OUTLINE_PX)
	# The scan's marks the words keep off are kept from the last redraw while
	# the scan and where it lies on the pane are the same, to the pixel: a full
	# cloud is thousands of marks. Worked out afresh, they are where the scan's
	# layer drew them, when it drew this scan where it lies now.
	var kept: Dictionary = _marks_kept[index]
	var fresh: bool = kept.is_empty() or kept.revision != _revision_shown or not _same_key(kept.key, key)
	var points := PackedVector2Array()
	var outlines := []
	if fresh:
		var drawn: Dictionary = _drawn[index]
		if not drawn.is_empty() and drawn.sim == sim and drawn.revision == _revision_shown \
				and _same_key(drawn.key, key):
			points = drawn.points
			outlines = drawn.outlines
		else:
			points = _point_places(place, area)
	var labels := _pane_labels(index, area, frame, points, outlines, {} if fresh else kept.grid)
	if fresh:
		_marks_kept[index] = {revision = _revision_shown, key = key, grid = labels.grid()}
	labels.draw(canvas)


## Where three fixed places in the world and the pane's far corner lie on
## the pane: while each is within half a pixel of where it was, every mark
## of the scan is too (each view's `place` is linear in the world).
func _marks_key(place: Callable, area: Vector2) -> PackedVector2Array:
	var world := -sim.head_position()
	return PackedVector2Array([place.call(world), place.call(world + Vector3.RIGHT * 100.0),
			place.call(world + Vector3.UP * 100.0), place.call(world + Vector3.BACK * 100.0), area])


static func _same_key(kept: PackedVector2Array, key: PackedVector2Array) -> bool:
	for i in key.size():
		if kept[i].distance_squared_to(key[i]) > 0.25:
			return false
	return true


## Where the density palette's key (DensityPalette.draw_strip()) lies on
## pane `index`, this big, in its pixels: at the plan's top right, under the
## caption's line, the chip of the rock beyond the Boundary ahead
## (density_ahead()) outlined; an empty Rect2 on any other pane or view.
## Words are kept off it.
func plan_key(index: int, area: Vector2) -> Rect2:
	if pane_view(index) != DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION or index != 0:
		return Rect2()
	var wide := minf(area.x * KEY_SHARE, KEY_MOST_PX)
	var high := _key_font_size() * 2.0 + 4.0
	if area.y < high * 3.0:
		return Rect2()
	return Rect2(area.x - wide - 6.0, 6.0, wide, high)


func _key_font_size() -> int:
	return maxi(roundi(font_size * KEY_FONT_SHARE), 8)


## How one pane of the view shown draws the world, in a pane this big:
## `place` (a place from the Head, metres, to the pane's pixels), `vessel`
## (where the Head is drawn), `scale` (pixels per metre) and `heading_m`
## (the heading line's length, metres).
func _frame(index: int, area: Vector2) -> Dictionary:
	var bearing := sim.heading_degrees()
	var heading := sim.heading()
	var top := sim.vessel_top()
	var heading_m := span_m * PAIR_HEADING_SHARE
	var vessel := area * WORLD_VESSEL_AT
	var scale := minf(area.x / span_m, area.y * (1.0 - WORLD_VESSEL_AT.y) / (span_m * WORLD_BELOW_SHARE))
	var turned := orbit
	var place := func(offset: Vector3) -> Vector2:
		return vessel + world_up_place(offset, bearing, turned) * scale
	var frame := {}
	match pane_view(index):
		DiveSimulation.SCAN_VIEW_FORWARD_SCOPE:
			vessel = Vector2(area.x * 0.5, area.y * SCOPE_VESSEL_AT)
			scale = scope_scale(area, _scope.x)
			heading_m = _scope.x * SCOPE_HEADING_SHARE
			place = func(offset: Vector3) -> Vector2:
				return vessel + scope_place(offset, heading, bearing, top) * scale
		DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION:
			scale = area.x / span_m
			if index == 0:
				vessel = area * 0.5
				if not panes_at.is_empty() and arc:
					vessel = arc_plan_vessel(area, bearing)
				place = func(offset: Vector3) -> Vector2:
					return vessel + plan_place(offset) * scale
			else:
				vessel = area * PAIR_VESSEL_AT
				var slice := section_heading()
				var stretch := exaggeration()
				if not panes_at.is_empty():
					vessel = area * 0.5
					if arc:
						vessel = arc_section_vessel(area, section_place(section_direction(), slice, stretch))
				place = func(offset: Vector3) -> Vector2:
					return vessel + section_place(offset, slice, stretch) * scale
				frame = {vertical = scale * stretch, slice = {across = _right(slice), half = _slice_half(),
						head = sim.head_position()}}
	if scope_3d(index):
		var swayed := orbit + Vector2(Scope3D.sway_degrees(_clock), 0.0)
		var axes := Scope3D.axes(bearing, swayed)
		scale = area.x / (span_m * Scope3D.ACROSS_SHARE)
		var centre := heading * span_m * Scope3D.CENTRE_AHEAD_SHARE
		vessel = area * 0.5 - Scope3D.place(centre, bearing, swayed) * scale
		var origin := vessel
		var across := scale
		place = func(offset: Vector3) -> Vector2:
			return origin + Vector2(offset.dot(axes[0]), -offset.dot(axes[1])) * across
		frame = {eye = Scope3D.eye(bearing, swayed), centre = centre}
	frame.merge({place = place, vessel = vessel, scale = scale, heading_m = heading_m})
	return frame


## The words in one pane, each clear of the others, of the vessel's and
## the aim's marks and of the scan's own (scan_marks(); #173: only a title,
## and the scope's one range, go over the scan when nowhere else is clear;
## ScanLabels), placed in the order they matter: the pane's
## title, the forward scope's range (so it never loses its scale), surface
## control's names for the rocks, the other scale words (a depth, DOWN, N,
## "+100 m", each with places either side), then the targets' names.
## `frame` is _frame() of the pane.
## `points` is where the pane draws the scan's points (_point_places()),
## `outlines` each Inferred Boundary's corners there (empty: worked out).
## `grid`, a ScanLabels.grid() of these marks already worked out, is used
## in their place.
func _pane_labels(index: int, area: Vector2, frame: Dictionary, points: PackedVector2Array,
		outlines: Array = [], grid: Dictionary = {}) -> ScanLabels:
	var shown := pane_view(index)
	var labels := _new_labels(Rect2(Vector2.ZERO, area))
	var place: Callable = frame.place
	var vessel: Vector2 = frame.vessel
	if grid.is_empty():
		labels.avoid(points, POINT_PX.y * 0.5 + 1.0)
		# The 3D view draws no Boundary's outline: only the next one's surface.
		if not scope_3d(index):
			labels.avoid(_boundary_marks(place, area, outlines), POINT_PX.y * 0.5 + 1.0)
	else:
		labels.use_grid(grid)
	var around := Vector2.ONE * (VESSEL_PX + MARKER_CLEAR_PX)
	labels.block(Rect2(vessel - around, around * 2.0))
	var aim := _aim_at(place)
	if aim.is_finite():
		around = Vector2.ONE * (AIM_MARK_PX + MARKER_CLEAR_PX)
		labels.block(Rect2(aim - around, around * 2.0))
	var key_rect := plan_key(index, area)
	if key_rect.has_area():
		labels.block(key_rect.grow(3.0))
	var legend := StationTheme.LEGEND_COLOUR
	var top := font_size + 4.0
	match shown:
		DiveSimulation.SCAN_VIEW_FORWARD_SCOPE:
			var ahead := "AHEAD  m"
			labels.place(ahead, [Vector2(vessel.x + 8.0, top), Vector2(vessel.x - 8.0 - labels.width(ahead), top),
					Vector2(8.0, top), Vector2(area.x - labels.width(ahead) - 6.0, top)], legend, 0, true)
		DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION:
			# At the top left, else wherever its corners are clear of the vessel.
			if panes_at.is_empty():
				var title := "PLAN  N UP" if index == 0 else "SECTION  ALONG THE COURSE"
				var right := area.x - labels.width(title) - 6.0
				labels.place(title, [Vector2(8.0, top), Vector2(right, top), Vector2(8.0, area.y - 6.0),
						Vector2(right, area.y - 6.0)], legend, 0, true)
				_pair_labels(labels, index, area, frame)
			else:
				_scope_labels(labels, index, area, frame)
	if shown == DiveSimulation.SCAN_VIEW_FORWARD_SCOPE:
		_scope_ring_labels(labels, vessel, frame.scale, area)
	_expected_labels(labels, place, area)
	match shown:
		DiveSimulation.SCAN_VIEW_FORWARD_SCOPE:
			_surface_label(labels, place, area)
			_scope_down_label(labels, vessel, frame.scale, place)
		DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION:
			if index == 1:
				_section_scale_labels(labels, vessel, frame.vertical, area)
		DiveSimulation.SCAN_VIEW_WORLD_UP:
			if scope_3d(index):
				_scope_3d_labels(labels, place, area)
			else:
				_world_scale_labels(labels, place)
	_target_labels(labels, place)
	return labels


## The plan's and the section's own words (#197), which must show: the
## plan's span across at its foot; the section's vertical exaggeration
## ("V.E. x4", amber while it stretches, "true scale" at 1) at its foot, the
## path's true signed pitch beside the Course where it leaves the vessel
## ("+45 deg true"), and a pending Course's ("PENDING +30 deg  EXEC").
func _pair_labels(labels: ScanLabels, index: int, area: Vector2, frame: Dictionary) -> void:
	var foot := area.y - 6.0
	var legend := StationTheme.LEGEND_COLOUR
	var place: Callable = frame.place
	var vessel: Vector2 = frame.vessel
	if index == 0:
		labels.place("%s across" % span_words(span_m), [Vector2(8.0, foot)], legend, 0, true)
		_ground_above_labels(labels, place, area)
		if sim.has_pending_course():
			var end: Vector2 = place.call(DriveSteering.direction_of(sim.pending_course_heading(),
					sim.pending_course_pitch()) * _course_m())
			_place_near(labels, "PENDING  EXEC", end, StationTheme.CAUTION_COLOUR, area)
		return
	var stretch := exaggeration()
	var words := "V.E. x%d" % roundi(stretch) if stretch > 1.0 else "V.E. x1  true scale"
	labels.place(words, [Vector2(area.x - labels.width(words) - 6.0, foot), Vector2(8.0, foot)],
			StationTheme.CAUTION_COLOUR if stretch > 1.0 else legend, 0, true)
	var along: Vector2 = place.call(sim.course_direction() * _course_m() * 0.5)
	_place_near(labels, "%s true" % signed_degrees(sim.steered_pitch()), along, StationTheme.NOW_COLOUR, area)
	if sim.has_pending_course():
		var end: Vector2 = place.call(DriveSteering.direction_of(sim.pending_course_heading(),
				sim.pending_course_pitch()) * _course_m())
		_place_near(labels, "PENDING %s  EXEC" % signed_degrees(sim.pending_course_pitch()), end,
				StationTheme.CAUTION_COLOUR, area)
	labels.block(Rect2(vessel - Vector2.ONE * 2.0, Vector2.ONE * 4.0))


## A word beside a place on the pane: right of it and over, else under, else
## left of it, kept inside the pane; placed whatever lies there (it must
## show), but clear of the words before it where it can be.
func _place_near(labels: ScanLabels, text: String, at: Vector2, colour: Color, area: Vector2) -> void:
	var wide := labels.width(text)
	var places := []
	for off: Vector2 in [Vector2(8.0, -6.0), Vector2(8.0, font_size + 4.0), Vector2(-wide - 8.0, -6.0),
			Vector2(-wide - 8.0, font_size + 4.0)]:
		var x := clampf(at.x + off.x, 4.0, maxf(area.x - wide - 4.0, 4.0))
		var y := clampf(at.y + off.y, font_size + 2.0, area.y - font_size - 4.0)
		places.append(Vector2(x, y))
	if not labels.place(text, places, colour):
		labels.place(text, places, colour, 0, true)


## Degrees with their sign as Navigation writes a pitch: "+45 deg", "-10 deg",
## "0 deg" (pitch + is diving).
static func signed_degrees(degrees: float) -> String:
	var whole := roundi(degrees)
	return "%s%d deg" % ["+" if whole > 0 else "", whole]


## How long the Course's line is drawn, metres: COURSE_M on the framed
## display; a share of the span on the pair's, so it shows at every zoom
## step (#197).
func _course_m() -> float:
	return COURSE_M if framed else span_m * PAIR_COURSE_SHARE


## Where the scan's own marks lie in a pane this big, through its `place`:
## each point it draws, and the edges of each Inferred Boundary, a few
## pixels apart. The pane's words keep off them
## (ScanLabels.avoid(); #173).
func scan_marks(place: Callable, area: Vector2) -> PackedVector2Array:
	return _point_places(place, area) + _boundary_marks(place, area)


## Where each point of the scan is drawn in a pane this big (those in it).
func _point_places(place: Callable, area: Vector2) -> PackedVector2Array:
	var head := sim.head_position()
	var within := Rect2(Vector2.ZERO, area).grow(POINT_PX.y)
	var places := PackedVector2Array()
	for point in _points:
		var at: Vector2 = place.call(point.position - head)
		if within.has_point(at):
			places.append(at)
	return places


## Places along each Inferred Boundary drawn in a pane this big, a label's
## cell or two apart (the density's colour behind is no mark: a word's
## backdrop may lie on it): along the longer of
## the lines through the middles of its outline's opposite edges, which is
## the patch itself where it is seen side-on, as the scope and the section see
## a Boundary. `outlines` is each patch's four corners on the screen, as
## _draw_scan() has them; empty, they are worked out here.
func _boundary_marks(place: Callable, area: Vector2, outlines: Array = []) -> PackedVector2Array:
	var head := sim.head_position()
	var within := Rect2(Vector2.ZERO, area).grow(POINT_PX.y)
	var marks := PackedVector2Array()
	var spacing := ScanLabels.DATA_CELL_PX * 2.0
	for p in _patches.size():
		var patch := _patches[p]
		var corners := PackedVector2Array()
		if p < outlines.size():
			corners = outlines[p]
		else:
			for corner in patch.corners():
				corners.append(place.call(corner - head))
		var across := [(corners[0] + corners[1]) * 0.5, (corners[2] + corners[3]) * 0.5]
		var along := [(corners[1] + corners[2]) * 0.5, (corners[3] + corners[0]) * 0.5]
		var line: Array = across if (across[0] as Vector2).distance_squared_to(across[1]) \
				>= (along[0] as Vector2).distance_squared_to(along[1]) else along
		var from: Vector2 = line[0]
		var to: Vector2 = line[1]
		if not Rect2(from, Vector2.ZERO).expand(to).intersects(within):
			continue
		var pieces := clampi(ceili(from.distance_to(to) / spacing), 1, 512)
		for piece in pieces + 1:
			marks.append(from.lerp(to, float(piece) / pieces))
	return marks


## What every view shows, through its own `place` (a place from the Head, in
## metres, to the pane's pixels), in three layers: under the scan
## (_draw_under_scan()) listening's band (ListeningBand), the Beam's cone,
## the Sweep's progress and the targets; the scan itself (_draw_scan()) the rock's density colours
## (_density_areas()), the Inferred Boundaries and the points; over it
## (_draw_over_scan()) the Sweep's leading edge, so the points never bury
## it, the Course, the projected path and the vessel, so the vessel and what
## the crew has selected are never under the rock. The words are the pane's
## own (_pane_labels()), over everything with the outline of the colour the
## centre dot is on.
func _draw_under_scan(canvas: Control, place: Callable) -> void:
	ListeningBand.draw(canvas, sim.listening(), sim.head_position(), place)
	_draw_beam(canvas, place)
	_draw_sweep(canvas, place)
	_draw_targets(canvas, place)


## The scan's own marks (see _draw_under_scan()). Gives where it drew the
## points (`points`, as _point_places()) and each Boundary's corners
## (`outlines`), for the words to keep off.
## The whole cloud and every patch's corners go through the view at once
## (_world_to_pane()), each mark's look worked out as the cloud was fetched.
## On the section (`slice`: {across, the unit across its slice; half, its
## half-width; head}) each mark is as strong as slice_weight() of how far
## off the slice it lies (#197): what lies within the Beam's width faintly,
## nothing beyond. On the pair's `plan` the survey's crosses are calmer
## (calm_crosses(), #226).
func _draw_scan(canvas: Control, place: Callable, slice := {}, plan := false, depth := {}) -> Dictionary:
	var survey := PackedVector2Array()
	var to_pane := _world_to_pane(place, sim.head_position())
	if not depth.is_empty():
		return _draw_echo_dust(canvas, to_pane, depth)
	var on_pane := to_pane * _patch_corners
	var outlines: Array[PackedVector2Array] = []
	var sure: Array[float] = []
	var weights := PackedFloat32Array()
	for p in _patches.size():
		var at := p * 4
		outlines.append(PackedVector2Array([Vector2(on_pane[at].x, on_pane[at].y),
				Vector2(on_pane[at + 1].x, on_pane[at + 1].y), Vector2(on_pane[at + 2].x, on_pane[at + 2].y),
				Vector2(on_pane[at + 3].x, on_pane[at + 3].y)]))
		var weight := 1.0
		if not slice.is_empty():
			weight = slice_weight((_patches[p].centre - slice.head).dot(slice.across), slice.half)
		weights.append(weight)
		sure.append(_patches[p].confidence * exp(-sim.patch_age(_patches[p]) / FADE_S) * weight)
	for rock in _density_areas(place, canvas.size, outlines, weights):
		canvas.draw_colored_polygon(rock.polygon, DensityPalette.colour(rock.density,
				DENSITY_ALPHA * maxf(rock.sureness, DENSITY_LEAST_ALPHA)))
	for p in _patches.size():
		if weights[p] <= 0.0:
			continue
		var sureness := sure[p]
		var corners := outlines[p].duplicate()
		if _face(corners) >= SURFACE_LEAST_FACE_PX:
			canvas.draw_colored_polygon(corners, StationTheme.faded(SURFACE_COLOUR, SURFACE_MOST_ALPHA * sureness))
		if plan and _patches[p].normal.y >= PLAN_EDGELESS_UP:
			continue
		corners.append(corners[0])
		canvas.draw_polyline(corners, StationTheme.faded(SURFACE_COLOUR,
				SURFACE_EDGE_ALPHA * maxf(sureness, POINT_LEAST_ALPHA)), 1.5)

	var within := Rect2(Vector2.ZERO, canvas.size).grow(POINT_PX.y)
	var crosses := PackedVector2Array()
	var arm := SURVEY_PX * 0.5
	var drawn := PackedVector2Array()
	var places := to_pane * _point_positions
	# Each point's age is point_age(), for the whole cloud at once.
	var now := sim.dive_time()
	for i in places.size():
		var at := Vector2(places[i].x, places[i].y)
		if not within.has_point(at):
			continue
		var weight := 1.0
		if not slice.is_empty():
			weight = slice_weight((_point_positions[i] - slice.head).dot(slice.across), slice.half)
			if weight <= 0.0:
				continue
		drawn.append(at)
		var side := _point_sides[i]
		if side <= 0.0:
			survey.append(at)
			continue
		var colour := _point_colours[i]
		colour.a = maxf(colour.a * exp((_point_returned[i] - now) / FADE_S), POINT_LEAST_ALPHA) * weight
		canvas.draw_rect(Rect2(at.x - side * 0.5, at.y - side * 0.5, side, side), colour)
	if plan:
		survey = plan_crosses(survey, span_m)
	for at in survey:
		crosses.append_array([at - Vector2(arm, arm), at + Vector2(arm, arm),
				at + Vector2(-arm, arm), at + Vector2(arm, -arm)])
	if not crosses.is_empty():
		canvas.draw_multiline(crosses, StationTheme.faded(DOUBTFUL, SURVEY_PLAN_ALPHA if plan else SURVEY_ALPHA), 1.0)
	return {points = drawn, outlines = outlines}


## The survey's crosses the pair's plan draws of those at `places` (#226),
## `span` metres across: none nearer than SURVEY_PLAN_FROM_M; from there,
## calm_crosses(), so a survey's column (one spot seen from above) is one
## cross and a tight grid thins out.
static func plan_crosses(places: PackedVector2Array, span: float) -> PackedVector2Array:
	return calm_crosses(places) if span >= SURVEY_PLAN_FROM_M else PackedVector2Array()


## Of the survey's crosses at `places`, the first in each square
## SURVEY_PLAN_GAP_PX on a side.
static func calm_crosses(places: PackedVector2Array) -> PackedVector2Array:
	var taken := {}
	var kept := PackedVector2Array()
	for at in places:
		var cell := Vector2i((at / SURVEY_PLAN_GAP_PX).floor())
		if not taken.has(cell):
			taken[cell] = true
			kept.append(at)
	return kept


## Whether pane `index` is the pair's plan (#197), where the survey's
## crosses are calmer (#226).
func pair_plan(index: int) -> bool:
	return not framed and pane_view(index) == DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION and index == 0


## What is drawn over the scan (see _draw_under_scan()); the vessel's
## heading line is `heading_m` long.
func _draw_over_scan(canvas: Control, place: Callable, heading_m: float) -> void:
	var head := sim.head_position()
	_draw_sweep_edge(canvas, place)
	var vessel: Vector2 = place.call(Vector3.ZERO)
	_draw_aim(canvas, place)
	_dashes(canvas, vessel, place.call(sim.course_direction() * _course_m()), COURSE_COLOUR)
	if sim.has_pending_course():
		# Pending under the Drive's autopilot (#195): dashed amber beside the
		# live Course until EXEC, with a ring at its end (#197).
		var pending: Vector2 = place.call(DriveSteering.direction_of(sim.pending_course_heading(),
				sim.pending_course_pitch()) * _course_m())
		_dashes(canvas, vessel, pending, StationTheme.CAUTION_COLOUR)
		canvas.draw_arc(pending, 4.0, 0.0, TAU, 16, StationTheme.CAUTION_COLOUR, 1.5)
	var coming := PackedVector2Array()
	for step in _projected:
		coming.append(place.call(step - head))
	if coming.size() > 1:
		canvas.draw_polyline(coming, StationTheme.PROJECTED_PATH_COLOUR, 2.5)
	_draw_glide(canvas, place)
	_draw_vessel(canvas, vessel, place.call(sim.heading() * heading_m))


## The Glide (ticket #123): the one plotted, a broad cyan bar along the Course
## from the Head as far as it runs, or the running one's range left, a broad
## green bar to its end; each with a bar across its end. Past a plotted one,
## a thin line on to the reach the Head's heat allows, the plot's cap (#172).
## Nothing with neither. A plot never pends (#240), so none is dashed.
func _draw_glide(canvas: Control, place: Callable) -> void:
	if not sim.gliding() and sim.glide_plotted() > 0.0 and sim.glide_reach() > sim.glide_plotted():
		var on: Vector2 = place.call(sim.course_direction() * sim.glide_plotted())
		var cap: Vector2 = place.call(sim.course_direction() * sim.glide_reach())
		var faint := StationTheme.faded(StationTheme.SELECTED_COLOUR, GLIDE_REACH_ALPHA)
		canvas.draw_line(on, cap, faint, 2.0)
		var bar := (cap - on).orthogonal().normalized() * GLIDE_REACH_END_PX
		canvas.draw_line(cap - bar, cap + bar, faint, 2.0)
	var to := Vector3.ZERO
	var colour := GLIDE_PLOT_COLOUR
	if sim.gliding():
		to = sim.glide_end() - sim.head_position()
		colour = StationTheme.ENGAGED_COLOUR
	elif sim.glide_plotted() > 0.0:
		to = sim.course_direction() * sim.glide_plotted()
	if to.is_zero_approx():
		return
	var from: Vector2 = place.call(Vector3.ZERO)
	var end: Vector2 = place.call(to)
	var across := (end - from).orthogonal().normalized() * GLIDE_END_PX
	if sim.gliding():
		canvas.draw_line(from, end, StationTheme.faded(colour, GLIDE_ALPHA), GLIDE_PX)
	else:
		# The plot (#246): a line along the path for its length, an end bar
		# and a flag.
		canvas.draw_line(from, end, colour, 2.0)
		if across.length() > 0.0:
			var pole := end + across
			var onward := (end - from).normalized() * FLAG_PX
			canvas.draw_colored_polygon(PackedVector2Array([pole, pole + onward + across.normalized() * FLAG_PX * 0.4,
					pole + across.normalized() * FLAG_PX * 0.8]), colour)
	canvas.draw_line(end - across, end + across, colour, 2.0)


## The Beam's cone at its width, as two fans from the Head out to its reach,
## about its aim (beam_axis()): one in the plane through the aim and the
## vessel's top (dead ahead, the vessel's vertical plane: the scope's and the
## section's), one square across it (the plan's), each its two edges and the
## arc between. What of a fan would lie behind the vessel, where nothing is
## sent, is drawn flat along square across it. Every view draws both through
## its own `place`; one seen edge-on is a line along the aim.
func _draw_beam(canvas: Control, place: Callable) -> void:
	var heading := sim.heading()
	var axis := sim.beam_axis()
	var half := deg_to_rad(sim.beam_half_angle())
	var reach := sim.beam_reach()
	var colour := StationTheme.faded(BEAM_COLOUR, BEAM_ALPHA)
	for square in aim_squares(heading, sim.vessel_right(), sim.beam_aim()):
		var fan := PackedVector2Array([place.call(Vector3.ZERO)])
		for i in 17:
			var angle := lerpf(-half, half, i / 16.0)
			var ray := axis * cos(angle) + square * sin(angle)
			if ray.dot(heading) < 0.0:
				ray = (ray - heading * ray.dot(heading)).normalized()
			fan.append(place.call(ray * reach))
		fan.append(fan[0])
		canvas.draw_polyline(fan, colour, 1.5)


## The two ways square to the Beam's aimed axis that a view draws its cone's
## fans along: [toward the vessel's top, toward its right], each turned as the
## aim (`aim` as DiveSimulation.beam_aim(), degrees) turns the axis, so dead
## ahead they are the vessel's top (its `right` turned square to `heading`)
## and its right.
static func aim_squares(heading: Vector3, right: Vector3, aim: Vector2) -> Array[Vector3]:
	var across := deg_to_rad(aim.x)
	var up := deg_to_rad(aim.y)
	var top := right.cross(heading).normalized()
	var swung := heading * cos(across) + right * sin(across)
	return [top * cos(up) - swung * sin(up), right * cos(across) - heading * sin(across)]


## The aim's marker while the Beam is aimed off the vessel's axis: a small
## hollow diamond a fixed few pixels from the Head along the aim, so it shows
## at any view's scale; seen end-on, round the Head itself. Nothing while it
## is dead ahead, where the vessel's own heading line says the same.
func _draw_aim(canvas: Control, place: Callable) -> void:
	var at := _aim_at(place)
	if not at.is_finite():
		return
	var r := AIM_MARK_PX
	canvas.draw_polyline(PackedVector2Array([at + Vector2(0.0, -r), at + Vector2(r, 0.0),
			at + Vector2(0.0, r), at + Vector2(-r, 0.0), at + Vector2(0.0, -r)]), BEAM_COLOUR, 2.0)


## Where the aim's marker is drawn through a view's `place`, or
## Vector2.INF while the Beam is dead ahead and none is.
func _aim_at(place: Callable) -> Vector2:
	if sim.beam_aim() == Vector2.ZERO:
		return Vector2.INF
	var vessel: Vector2 = place.call(Vector3.ZERO)
	var along: Vector2 = (place.call(sim.beam_axis() * sim.beam_reach()) as Vector2) - vessel
	if along.length() <= AIM_MARK_PX:
		return vessel
	return vessel + along.normalized() * minf(AIM_MARK_AT_PX, along.length())


## A running Sweep's progress, as the Beam's cone is drawn: in the plane of
## its axis and down (the scope's and the section's) and the plane square
## across it (the plan's), from where it began, the spiral swept so far as a
## faint band each side of its axis from where it started (the Beam's edge)
## out to where it has reached, at its range, and that reach as a strong
## leading edge, sweeping outward to square across as the Sweep goes on.
## The cone swept so far is drawn too, round its axis at its range: a faint
## ring between where it started and where it has reached, so a view that
## looks along the axis (the plan diving, #159), where both bands are
## edge-on, still shows it growing outward. Every view draws both through its
## own `place`; a band or a piece of ring seen edge-on is not filled. Under
## everything; its leading edge goes over the points (_draw_sweep_edge()).
func _draw_sweep(canvas: Control, place: Callable) -> void:
	if not sim.sweep_running():
		return
	var cone := _sweep_cone(place)
	var fill := StationTheme.faded(SWEEP_COLOUR, SWEEP_FILL_ALPHA)
	for band: PackedVector2Array in cone.bands:
		if _face(band) >= SURFACE_LEAST_FACE_PX:
			canvas.draw_colored_polygon(band, fill)
	var inner: PackedVector2Array = cone.inner
	var outer: PackedVector2Array = cone.outer
	for i in outer.size() - 1:
		var piece := PackedVector2Array([inner[i], outer[i], outer[i + 1], inner[i + 1]])
		if _face(piece) >= SURFACE_LEAST_FACE_PX:
			canvas.draw_colored_polygon(piece, fill)


## A running Sweep's leading edge, strong and over the points so it is never
## lost under them: the four edges of its bands and the ring it has reached
## round its axis (_draw_sweep()).
func _draw_sweep_edge(canvas: Control, place: Callable) -> void:
	if not sim.sweep_running():
		return
	var cone := _sweep_cone(place)
	var edge := StationTheme.faded(SWEEP_COLOUR, SWEEP_EDGE_ALPHA)
	for band: PackedVector2Array in cone.bands:
		canvas.draw_line(band[0], band[band.size() - 1], edge, 2.0)
	canvas.draw_polyline(cone.outer, edge, 2.0)


## The running Sweep's cone through a view's `place`: `bands`, the four fans
## from its origin from where it started to where it has reached, each side
## of its axis in its two planes, and `inner` and `outer`, the rings round
## its axis at its range where it started and where it has reached, closed.
func _sweep_cone(place: Callable) -> Dictionary:
	var from := sim.sweep_origin() - sim.head_position()
	var axis := sim.sweep_axis()
	var square_down := _right(sim.heading_degrees()).cross(axis)
	if square_down.length() < 0.01:
		square_down = Vector3.UP.cross(axis)
	square_down = square_down.normalized()
	var square_across := axis.cross(square_down).normalized()
	var start := deg_to_rad(sim.sweep_from_angle())
	var reached := deg_to_rad(sim.sweep_reached_angle())
	var reach := sim.sweep_range()
	var origin: Vector2 = place.call(from)
	var bands: Array[PackedVector2Array] = []
	for square: Vector3 in [square_down, square_across]:
		for side: float in [-1.0, 1.0]:
			var band := PackedVector2Array([origin])
			for i in 9:
				var angle := lerpf(start, reached, i / 8.0) * side
				band.append(place.call(from + (axis * cos(angle) + square * sin(angle)) * reach))
			bands.append(band)
	var inner := PackedVector2Array()
	var outer := PackedVector2Array()
	for i in SWEEP_RING_PIECES + 1:
		var round_axis := TAU * i / SWEEP_RING_PIECES
		var out := square_down * cos(round_axis) + square_across * sin(round_axis)
		inner.append(place.call(from + (axis * cos(start) + out * sin(start)) * reach))
		outer.append(place.call(from + (axis * cos(reached) + out * sin(reached)) * reach))
	return {bands = bands, inner = inner, outer = outer}


## Each target's region (target_regions()) as the scan has it: a fuzzy cyan
## patch, the outline of its ellipsoid on the screen at each of
## TARGET_SHARES of its size filled faintly, so the fill builds toward the
## middle, a faint rim at its edge; its name beside it is _target_labels().
## Under the points and the Inferred Boundaries, so the echoes heard from it
## show over it.
func _draw_targets(canvas: Control, place: Callable) -> void:
	var head := sim.head_position()
	for region in _regions:
		var rim := PackedVector2Array()
		for share in TARGET_SHARES:
			var outline := region_outline(region, head, place, share)
			if outline.size() < 3:
				continue
			canvas.draw_colored_polygon(outline, StationTheme.faded(TARGET_COLOUR, TARGET_FILL_ALPHA))
			if rim.is_empty():
				rim = outline
		if rim.is_empty():
			continue
		var closed := rim.duplicate()
		closed.append(rim[0])
		canvas.draw_polyline(closed, StationTheme.faded(TARGET_COLOUR, TARGET_RIM_ALPHA), 1.5)


## Each target's name beside its region (_draw_targets()): to its right,
## else its left, above or below it, else over its middle, wherever is first
## clear of the pane's other words.
func _target_labels(labels: ScanLabels, place: Callable) -> void:
	var head := sim.head_position()
	for region in _regions:
		var rim := region_outline(region, head, place, TARGET_SHARES[0])
		if rim.size() < 3:
			continue
		var around := Rect2(rim[0], Vector2.ZERO)
		for corner in rim:
			around = around.expand(corner)
		var text := "TARGET %s" % region.label
		var wide := labels.width(text)
		var middle := around.get_center()
		var baseline := middle.y + font_size * 0.35
		labels.place(text, [Vector2(around.end.x + 6.0, baseline), Vector2(around.position.x - 6.0 - wide, baseline),
				Vector2(middle.x - wide * 0.5, around.position.y - 6.0),
				Vector2(middle.x - wide * 0.5, around.end.y + font_size), Vector2(middle.x - wide * 0.5, baseline)],
				TARGET_COLOUR)


## The outline on the screen of a target's region scaled to `share` of its
## size about its middle, through a view's `place` (a place from the Head at
## `head`, metres, to pixels): the convex hull of points sampled over its
## ellipsoid, so it is its true outline seen from any view; not closed.
static func region_outline(region: TargetRegion, head: Vector3, place: Callable, share: float) -> PackedVector2Array:
	var drawn := PackedVector2Array()
	for ring in TARGET_RINGS:
		var up := lerpf(-PI / 2.0, PI / 2.0, (ring + 0.5) / TARGET_RINGS)
		for i in TARGET_ROUND:
			var around := TAU * i / TARGET_ROUND
			var on := Vector3(cos(up) * cos(around), sin(up), cos(up) * sin(around))
			drawn.append(place.call(region.centre + on * region.half_size * share - head))
	var hull := Geometry2D.convex_hull(drawn)
	if hull.size() > 1 and hull[0] == hull[hull.size() - 1]:
		hull.remove_at(hull.size() - 1)
	return hull


## The vessel: its heading line and an arrowhead along it; seen end-on (the
## plan, diving straight down) a ring, since it points nowhere on the screen.
func _draw_vessel(canvas: Control, vessel: Vector2, heading_end: Vector2) -> void:
	var along := heading_end - vessel
	if along.length() < VESSEL_PX:
		canvas.draw_arc(vessel, VESSEL_PX * 0.7, 0.0, TAU, 20, VESSEL_COLOUR, 2.5)
		canvas.draw_circle(vessel, 2.0, VESSEL_COLOUR)
		return
	canvas.draw_line(vessel, heading_end, VESSEL_COLOUR, 2.0)
	var facing := along.normalized()
	var side := Vector2(-facing.y, facing.x)
	canvas.draw_colored_polygon(PackedVector2Array([vessel + facing * VESSEL_PX,
			vessel - facing * VESSEL_PX * 0.6 + side * VESSEL_PX * 0.6,
			vessel - facing * VESSEL_PX * 0.6 - side * VESSEL_PX * 0.6]), VESSEL_COLOUR)


## The forward scope's marks: range rings about the Head at the range's ring
## spacing, the fan's centre line, and a plumb line to where down is, a tick
## mark on each ring it crosses. Their words: _scope_ring_labels(), _scope_down_label().
func _draw_scope_marks(canvas: Control, vessel: Vector2, scale: float, place: Callable) -> void:
	var tick_m := _scope.y
	for ring in range(1, ceili(canvas.size.length() / (tick_m * scale))):
		canvas.draw_arc(vessel, ring * tick_m * scale, 0.0, TAU, 96, StationTheme.RULE_COLOUR, 1.5)
	canvas.draw_line(Vector2(vessel.x, 0.0), Vector2(vessel.x, canvas.size.y), StationTheme.RULE_COLOUR, 1.0)
	var down := _scope_down(vessel, place)
	if down == Vector2.ZERO:
		return
	var reach := (_scope.x - tick_m * 0.5) * scale
	canvas.draw_line(vessel, vessel + down * reach, StationTheme.LEGEND_COLOUR, 1.0)
	var square := Vector2(-down.y, down.x)
	for tick in range(1, floori(reach / (tick_m * scale)) + 1):
		canvas.draw_line(vessel + down * tick * tick_m * scale - square * 5.0,
				vessel + down * tick * tick_m * scale + square * 5.0, StationTheme.LEGEND_COLOUR, 1.5)


## Which way straight down lies on the forward scope from the vessel's
## marker, a unit on the screen, or nothing.
static func _scope_down(vessel: Vector2, place: Callable) -> Vector2:
	var down: Vector2 = (place.call(Vector3.DOWN) as Vector2) - vessel
	return down.normalized() if down.length() > 0.0 else Vector2.ZERO


## DOWN at the end of the forward scope's plumb line, beside it either side.
func _scope_down_label(labels: ScanLabels, vessel: Vector2, scale: float, place: Callable) -> void:
	var down := _scope_down(vessel, place)
	if down == Vector2.ZERO:
		return
	var end := vessel + down * (_scope.x - _scope.y * 0.5) * scale
	var wide := labels.width("DOWN")
	labels.place("DOWN", [end + Vector2(-wide - 8.0, 6.0), end + Vector2(8.0, 6.0),
			end + Vector2(-wide - 8.0, -6.0), end + Vector2(8.0, font_size)], StationTheme.LEGEND_COLOUR)


## The forward scope's range: each second ring's, beside the vessel's row
## (under it, else over it).
func _scope_ring_labels(labels: ScanLabels, vessel: Vector2, scale: float, area: Vector2) -> void:
	var legend := StationTheme.LEGEND_COLOUR
	var tick_m := _scope.y
	# Every second ring's range, or every fourth (eighth...) where they would
	# crowd, so the numbers stay apart enough to read.
	var every := 2
	while every * tick_m * scale < labels.width("%d" % roundi(_scope.x)) + 3.0 * font_size / 2.0:
		every *= 2
	# Off the scan where it can be; if no ring's number is, the first that is
	# otherwise clear goes over it, so the scope never loses its range.
	var shown := false
	var first := []
	for ring in range(every, ceili(area.length() / (tick_m * scale)), every):
		var x := vessel.x + ring * tick_m * scale
		if x >= area.x:
			break
		var text := "%d" % roundi(ring * tick_m)
		var left := x - labels.width(text) - 4.0
		var places := [Vector2(left, vessel.y + font_size), Vector2(left, vessel.y - 6.0),
				Vector2(left, vessel.y - 8.0 - font_size)]
		if first.is_empty():
			first = [text, places]
		shown = labels.place(text, places, legend) or shown
	if not shown and not first.is_empty():
		labels.place(first[0], first[1], legend, 0, true)


## The plan's and the section's grid (#197): a line every grid_m() each
## way of the vessel, the same spacing in both so the eye carries between
## them; in the section the lines across are depths (every grid_m() of
## depth, stretched with the rest), the surface's the strong one with the
## sky above it. Their words: _section_scale_labels().
func _draw_grid(canvas: Control, frame: Dictionary, section: bool) -> void:
	var faint := StationTheme.RULE_COLOUR
	var vessel: Vector2 = frame.vessel
	var step: float = grid_m() * frame.scale
	var steps := ceili(canvas.size.x / step) + 1
	for i in range(-steps, steps + 1):
		var x := vessel.x + i * step
		canvas.draw_line(Vector2(x, 0.0), Vector2(x, canvas.size.y), faint, 1.0)
	if not section:
		for i in range(-steps, steps + 1):
			var y := vessel.y + i * step
			canvas.draw_line(Vector2(0.0, y), Vector2(canvas.size.x, y), faint, 1.0)
		return
	for line: Vector2 in _depth_lines(vessel, frame.vertical, canvas.size):
		if line.x == 0.0:
			canvas.draw_rect(Rect2(0.0, 0.0, canvas.size.x, line.y), StationTheme.SURFACEWARD_COLOUR)
			canvas.draw_line(Vector2(0.0, line.y), Vector2(canvas.size.x, line.y), StationTheme.LEGEND_COLOUR, 2.0)
		else:
			canvas.draw_line(Vector2(0.0, line.y), Vector2(canvas.size.x, line.y), faint, 1.0)
	var orders := orders_depth_y(vessel, frame.vertical)
	if orders >= 0.0 and orders <= canvas.size.y:
		canvas.draw_dashed_line(Vector2(0.0, orders), Vector2(canvas.size.x, orders),
				StationTheme.faded(StationTheme.SELECTED_COLOUR, ORDERS_DEPTH_ALPHA), 1.5, 6.0)


## Where the Orders' depth (DiveSimulation.target_depth(), #226) lies down
## the section, `vertical` pixels to a metre of depth from the vessel's
## place; NAN when the Orders set none.
func orders_depth_y(vessel: Vector2, vertical: float) -> float:
	var target := sim.target_depth()
	if is_nan(target):
		return NAN
	return vessel.y + (target + sim.head_position().y) * vertical


## The grid's spacing, metres: about GRID_SHARE of the span, a 1, 2 or 5
## times a power of ten.
func grid_m() -> float:
	var rough := span_m * GRID_SHARE
	var power := pow(10.0, floorf(log(rough) / log(10.0)))
	for nice: float in [1.0, 2.0, 5.0, 10.0]:
		if nice * power >= rough * 0.75:
			return nice * power
	return 10.0 * power


## The section's depth lines in a pane this big, `vertical` pixels to a
## metre of depth: each Vector2(its depth, metres, where it is down the
## pane), every grid_m() from the surface.
func _depth_lines(vessel: Vector2, vertical: float, area: Vector2) -> Array[Vector2]:
	var depth := -sim.head_position().y
	var tick := grid_m()
	var first := floori((depth - vessel.y / vertical) / tick)
	var lines: Array[Vector2] = []
	for line in range(maxi(first, 0), first + ceili(area.y / (tick * vertical)) + 2):
		lines.append(Vector2(line * tick, vessel.y + (line * tick - depth) * vertical))
	return lines


## The section's words: each second depth line's depth at the left, just
## over it, and "surface" at the right over the surface line, else under it.
func _section_scale_labels(labels: ScanLabels, vessel: Vector2, vertical: float, area: Vector2) -> void:
	var legend := StationTheme.LEGEND_COLOUR
	for line: Vector2 in _depth_lines(vessel, vertical, area):
		if line.x == 0.0:
			var right := area.x - labels.width("surface") - 6.0
			labels.place("surface", [Vector2(right, line.y - 5.0), Vector2(right, line.y + font_size)], legend)
		elif roundi(line.x / grid_m()) % 2 == 0:
			labels.place("%d m" % roundi(line.x), [Vector2(8.0, line.y - 4.0)], legend)
	# The Orders' depth (#226), which must show: on its dashed line at the
	# right, else at the pane's top or foot saying which way it lies.
	var orders := orders_depth_y(vessel, vertical)
	if is_nan(orders):
		return
	var depth := roundi(sim.target_depth())
	var colour := StationTheme.SELECTED_COLOUR
	var words := "ORDERS' DEPTH %d m" % depth
	if orders < 0.0:
		words += " above"
	elif orders > area.y:
		words += " below"
	var right := area.x - labels.width(words) - 6.0
	var at := clampf(orders, font_size + 4.0, area.y - font_size - 10.0)
	labels.place(words, [Vector2(right, at - 4.0), Vector2(right, at + font_size + 2.0),
			Vector2(right * 0.5, at - 4.0), Vector2(right * 0.5, at + font_size + 2.0)], colour, 0, true)


## Half the width of the section's slice, metres (#197): the Beam's cone's
## half-width at its reach, so what the Beam could have heard either side of
## the slice is drawn on it.
func _slice_half() -> float:
	return sim.beam_reach() * tan(deg_to_rad(sim.beam_half_angle()))


## How strongly a mark `across` metres off the section's slice of half-width
## `half` is drawn on it (#197): wholly on the slice, SLICE_FAINT within the
## Beam's width, not at all beyond.
static func slice_weight(across: float, half: float) -> float:
	var off := absf(across)
	if off <= half * SLICE_ON_SHARE:
		return 1.0
	return SLICE_FAINT if off <= half else 0.0


## The section's slice seen from above (#197): a faint band along the
## Course's heading through the vessel, as wide as the Beam's reach either
## side (_slice_half()), its middle line dashed.
func _draw_slice(canvas: Control, place: Callable) -> void:
	var onward := _onward(sim.course_heading())
	var across := _right(sim.course_heading()) * _slice_half()
	var reach := onward * span_m
	var band := PackedVector2Array([place.call(-reach - across), place.call(reach - across),
			place.call(reach + across), place.call(-reach + across)])
	canvas.draw_colored_polygon(band, StationTheme.faded(StationTheme.SELECTED_COLOUR, SLICE_BAND_ALPHA))
	_dashes(canvas, place.call(-reach), place.call(reach),
			StationTheme.faded(StationTheme.SELECTED_COLOUR, SLICE_BAND_ALPHA * 4.0))


## The ground above on the plan zoomed out (PlanSurface, #233, the
## prototype's): each dune's crest a faint contour, and surface control's
## camp a small square; nothing zoomed in.
func _draw_ground_above(canvas: Control, place: Callable) -> void:
	var head := sim.head_position()
	var faint := StationTheme.faded(StationTheme.LEGEND_COLOUR, CREST_ALPHA)
	for crest in PlanSurface.crests(head, span_m):
		var line := PackedVector2Array()
		for at in crest:
			line.append(place.call(at))
		canvas.draw_polyline(line, faint, 1.0)
	if PlanSurface.shown(span_m):
		var camp: Vector2 = place.call(PlanSurface.camp(head))
		canvas.draw_rect(Rect2(camp - Vector2.ONE * CAMP_PX * 0.5, Vector2.ONE * CAMP_PX),
				StationTheme.faded(StationTheme.LEGEND_COLOUR, CAMP_ALPHA), false, 1.5)


## The ground above's words on the plan zoomed out (#233): "CAMP" beside
## the camp's square while it lies on the pane, "ENTRY" beside the track's
## ringed start (where the dive left the surface), and "SURFACE  DUNES ABOVE"
## at the plan's foot, right, else over the span's words; neither need show.
func _ground_above_labels(labels: ScanLabels, place: Callable, area: Vector2) -> void:
	if not PlanSurface.shown(span_m):
		return
	var legend := StationTheme.LEGEND_COLOUR
	var camp: Vector2 = place.call(PlanSurface.camp(sim.head_position()))
	if Rect2(Vector2.ZERO, area).has_point(camp):
		var wide := labels.width("CAMP")
		var low := camp.y + font_size * 0.35
		labels.place("CAMP", [Vector2(camp.x - CAMP_PX - wide, low), Vector2(camp.x + CAMP_PX, low),
				Vector2(camp.x - wide * 0.5, camp.y - CAMP_PX), Vector2(camp.x - wide * 0.5, camp.y + CAMP_PX + font_size)],
				legend)
	if not _track.is_empty():
		var entry: Vector2 = place.call(_track[0] - sim.head_position())
		# Clear of the vessel's marker, which lies on the entry as the dive begins.
		var clear := VESSEL_PX + MARKER_CLEAR_PX + 2.0
		var low := entry.y + font_size * 0.35
		var wide := labels.width("ENTRY")
		labels.place("ENTRY", [Vector2(entry.x + clear, low), Vector2(entry.x - clear - wide, low),
				Vector2(entry.x - wide * 0.5, entry.y - clear), Vector2(entry.x - wide * 0.5, entry.y + clear + font_size)],
				legend)
	var words := "SURFACE  DUNES ABOVE"
	var right := area.x - labels.width(words) - 6.0
	labels.place(words, [Vector2(right, area.y - 6.0), Vector2(8.0, area.y - font_size - 10.0)], legend)


## The dive's track behind (remembered_track(), #197): a dim line from where
## the dive began, its start ringed as where it entered from the surface.
## The moving map is the plan zoomed out (design 32).
func _draw_track(canvas: Control, place: Callable) -> void:
	var head := sim.head_position()
	var line := PackedVector2Array()
	for at in _track:
		line.append(place.call(at - head))
	if line.size() > 1:
		canvas.draw_polyline(line, StationTheme.faded(StationTheme.LEGEND_COLOUR, TRACK_ALPHA), 1.5)
	if not line.is_empty():
		canvas.draw_arc(line[0], ENTRY_PX, 0.0, TAU, 16, StationTheme.LEGEND_COLOUR, 1.5)


## The surface on the forward scope (#173, the play test's finding 19), as
## the section shows it and an airliner's display shows land and sky: the
## level of the ground is one line on the scope at any pitch, `point` on it
## and `along` its way on the screen; `sky` the way up from it. {} where the
## view shows no depth that way (`place` maps the world to a pane's pixels,
## `head` the Head's place, `bearing_degrees` its compass heading).
static func surface_on_screen(place: Callable, head: Vector3, bearing_degrees: float) -> Dictionary:
	var at := Vector3(0.0, -head.y, 0.0)
	var point: Vector2 = place.call(at)
	var along := Vector2.ZERO
	for way: Vector3 in [_onward(bearing_degrees), _right(bearing_degrees)]:
		var drawn: Vector2 = (place.call(at + way * 100.0) as Vector2) - point
		if drawn.length() > along.length():
			along = drawn
	var sky: Vector2 = (place.call(at + Vector3.UP * 100.0) as Vector2) - point
	if along.length() < 1.0 or sky.length() < 1.0:
		return {}
	return {point = point, along = along.normalized(), sky = sky.normalized()}


## The surface's line across the pane and the sky beyond it in the
## surfaceward backdrop, under everything; nothing while it lies off the pane.
func _draw_surface(canvas: Control, place: Callable) -> void:
	var surface := surface_on_screen(place, sim.head_position(), sim.heading_degrees())
	if surface.is_empty():
		return
	var pane := PackedVector2Array([Vector2.ZERO, Vector2(canvas.size.x, 0.0), canvas.size,
			Vector2(0.0, canvas.size.y)])
	var reach := canvas.size.length() * 2.0
	var from: Vector2 = surface.point - surface.along * reach
	var to: Vector2 = surface.point + surface.along * reach
	var sky := PackedVector2Array([from, to, to + surface.sky * reach, from + surface.sky * reach])
	for piece in Geometry2D.intersect_polygons(pane, sky):
		canvas.draw_colored_polygon(piece, StationTheme.SURFACEWARD_COLOUR)
	canvas.draw_line(from, to, StationTheme.LEGEND_COLOUR, 2.0)


## "surface" on the scope at the pane's right or left, just on the sky's side
## of its line, else just under it; nowhere while the line is off the pane.
func _surface_label(labels: ScanLabels, place: Callable, area: Vector2) -> void:
	var surface := surface_on_screen(place, sim.head_position(), sim.heading_degrees())
	if surface.is_empty():
		return
	var along: Vector2 = surface.along
	var point: Vector2 = surface.point
	var places := []
	var wide := labels.width("surface")
	for x: float in [area.x - wide - 6.0, 8.0]:
		# Where the line crosses this far across the pane.
		if absf(along.x) < 0.001:
			continue
		var y: float = point.y + (x + wide * 0.5 - point.x) * along.y / along.x
		var up := -5.0 if surface.sky.y < 0.0 else float(font_size)
		var down := float(font_size) if surface.sky.y < 0.0 else -5.0
		places.append(Vector2(x, y + up))
		places.append(Vector2(x, y + down))
	labels.place("surface", places, StationTheme.LEGEND_COLOUR)


## The world-up view's marks: a level ring round the vessel with north on it
## (it goes round as the compass heading does), a plumb line under the
## vessel with a tick every TICK_M, to read depth by and to show which way is
## down, and the same ring at the surface straight over it (#173), which
## shows once the surface is near enough for it to be whole in the pane
## (surface_ring()). Their words: _world_scale_labels().
func _draw_world_marks(canvas: Control, place: Callable) -> void:
	var ring := PackedVector2Array()
	for i in 65:
		var angle := TAU * i / 64.0
		ring.append(place.call(Vector3(sin(angle), 0.0, -cos(angle)) * WORLD_RING_M))
	canvas.draw_polyline(ring, StationTheme.RULE_COLOUR, 1.5)
	var over := surface_ring(place, sim.head_position(), canvas.size)
	if not over.is_empty():
		canvas.draw_colored_polygon(over.slice(0, over.size() - 1), StationTheme.SURFACEWARD_COLOUR)
		canvas.draw_polyline(over, StationTheme.LEGEND_COLOUR, 2.0)
	var north: Vector2 = place.call(Vector3.FORWARD * WORLD_RING_M)
	canvas.draw_line(place.call(Vector3.FORWARD * WORLD_RING_M * 0.85), north, StationTheme.LEGEND_COLOUR, 2.0)
	var vessel: Vector2 = place.call(Vector3.ZERO)
	var foot: Vector2 = place.call(Vector3.DOWN * WORLD_PLUMB_M)
	canvas.draw_line(vessel, foot, StationTheme.LEGEND_COLOUR, 1.0)
	for tick in range(1, floori(WORLD_PLUMB_M / TICK_M) + 1):
		var at: Vector2 = place.call(Vector3.DOWN * tick * TICK_M)
		canvas.draw_line(at - Vector2(6.0, 0.0), at + Vector2(6.0, 0.0), StationTheme.LEGEND_COLOUR, 1.5)


## The world-up view's ring at the surface straight over the Head at `head`
## (a closed line of places on the pane, through the view's `place`), or none
## while any of it lies off a pane this big: drawn only whole, never cut by
## the pane's edge (#201).
static func surface_ring(place: Callable, head: Vector3, area: Vector2) -> PackedVector2Array:
	var over := PackedVector2Array()
	var surface := Vector3(0.0, -head.y, 0.0)
	for i in 65:
		var angle := TAU * i / 64.0
		over.append(place.call(surface + Vector3(sin(angle), 0.0, -cos(angle)) * WORLD_RING_M))
	return over if Rect2(Vector2.ZERO, area).encloses(_bounds(over)) else PackedVector2Array()


## The world-up view's words: N by the ring's north tick, and each second
## tick's depth below the vessel beside the plumb line, right of it, else
## left. N keeps off the scan's marks (#201): at the first place clear of them
## nearest the tick, out to WORLD_NORTH_REACH_PX, and over them by the tick
## only where none is.
func _world_scale_labels(labels: ScanLabels, place: Callable) -> void:
	var legend := StationTheme.LEGEND_COLOUR
	# Beyond the north tick, else as near it either side as clears the vessel.
	var north: Vector2 = place.call(Vector3.FORWARD * WORLD_RING_M * 1.15)
	var places := []
	for x: float in [-5.0, 4.0, -14.0, 13.0, -23.0, 22.0, -32.0]:
		places.append(north + Vector2(x, 7.0))
		places.append(north + Vector2(x, 18.0))
	if not labels.place("N", places, legend):
		var near := []
		for off: Vector2 in _north_offsets():
			near.append(north + off)
		if not labels.place("N", near, legend):
			labels.place("N", places, legend, 0, true)
	for tick in range(2, floori(WORLD_PLUMB_M / TICK_M) + 1, 2):
		var at: Vector2 = place.call(Vector3.DOWN * tick * TICK_M)
		var text := "+%d m" % roundi(tick * TICK_M)
		labels.place(text, [at + Vector2(10.0, 6.0), at + Vector2(-10.0 - labels.width(text), 6.0)], legend)


## Where N's baseline may go from the place beyond the north tick, a grid
## WORLD_NORTH_STEP_PX apart out to WORLD_NORTH_REACH_PX, nearest first;
## worked out once.
static func _north_offsets() -> Array:
	if _north_near.is_empty():
		var steps := floori(WORLD_NORTH_REACH_PX / WORLD_NORTH_STEP_PX)
		for x in range(-steps, steps + 1):
			for y in range(-steps, steps + 1):
				var off := Vector2(x, y) * WORLD_NORTH_STEP_PX
				if off.length() <= WORLD_NORTH_REACH_PX:
					_north_near.append(off + Vector2(-4.0, 7.0))
		_north_near.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length() < b.length())
	return _north_near


## The smallest rectangle round these places.
static func _bounds(places: PackedVector2Array) -> Rect2:
	var box := Rect2(places[0], Vector2.ZERO)
	for at in places:
		box = box.expand(at)
	return box


## The area a four-cornered outline covers on the screen, square pixels.
static func _face(corners: PackedVector2Array) -> float:
	var twice := 0.0
	for i in corners.size():
		twice += corners[i].cross(corners[(i + 1) % corners.size()])
	return absf(twice) * 0.5


func _dashes(canvas: Control, from: Vector2, to: Vector2, colour: Color) -> void:
	var length := from.distance_to(to)
	for dash in ceili(length / (2.0 * DASH_PX)):
		var along := dash * 2.0 * DASH_PX
		canvas.draw_line(from.lerp(to, along / length), from.lerp(to, minf(along + DASH_PX, length) / length),
				colour, 2.0)


# --- The rock's density (#175) -------------------------------------------------
# What sound can know of the rock: how fast it carries sound, so how dense it
# is, never its name (DiveSimulation.density_at()). The names a density
# could be are surface knowledge, listed likeliest first where the centre
# dot is on a colour (DiveSimulation.candidate_rocks()); a rock's own name is
# written only as surface control's expectation, marked as one, until the
# Column has shown it (DiveSimulation.expected_rocks()).

## A density in words, the spread after it where there is one: "2.27 g/cm3
## +-0.04".
static func density_words(estimate: Vector3) -> String:
	var spread := "" if is_nan(estimate.y) else " +-%.2f" % estimate.y
	return "%.2f %s%s" % [estimate.x, DensityPalette.UNIT, spread]


## Navigation's status line for the rock beyond the Inferred Boundary ahead
## (the Habitat shows it), its density as the scan estimates it
## (DiveSimulation.density_ahead()): "Density beyond: 2.72 g/cm3 +-0.05  64%
## sure", the figure of the colour the display draws there; or that the scan
## shows no Boundary ahead, or nothing of the rock beyond it.
static func rock_label(of: DiveSimulation) -> String:
	var ahead := of.density_ahead()
	if is_nan(ahead.x):
		if of.rock_ahead_confidence() <= 0.0:
			return "Density beyond: no Boundary ahead in the scan"
		return "Density beyond the Boundary ahead: the scan cannot say"
	return "Density beyond: %s  %d%% sure" % [density_words(ahead), roundi(ahead.z * 100.0)]


## Puts the centre dot at `at` on the display, its pixels (Vector2.INF for
## nowhere on it): the colour under it is outlined and the rocks its density
## could be listed beside it (hover_lines()).
func hover(at: Vector2) -> void:
	_hover = at


## Where the centre dot is on the display (hover()), INF for nowhere.
func hovered_at() -> Vector2:
	return _hover


## The rock coloured under `at` on the display (its pixels): {} for none,
## else {pane, polygon (in the pane's pixels), density, spread (g/cm3),
## depth (metres), candidates (DiveSimulation.candidate_rocks(), likeliest
## first)}. Worked out again only when the place, the scan or where it lies
## on the pane changes.
func rock_under(at: Vector2) -> Dictionary:
	if not at.is_finite() or sim == null:
		return {}
	_lay_out_panes()
	for index in _panes.size():
		var pane := _panes[index]
		if not pane.visible or not Rect2(pane.position, pane.size).has_point(at):
			continue
		var frame := _frame(index, pane.size)
		var key := _marks_key(frame.place, pane.size)
		if _hovered_for.size() == 3 and _hovered_for[0] == at and _hovered_for[1] == _revision_shown \
				and _same_key(_hovered_for[2], key):
			return _hovered
		_hovered_for = [at, _revision_shown, key]
		_hovered = {}
		var local := at - pane.position
		var weights := PackedFloat32Array()
		if frame.has(&"slice"):
			for patch in _patches:
				weights.append(slice_weight((patch.centre - frame.slice.head).dot(frame.slice.across),
						frame.slice.half))
		var areas := _density_areas(frame.place, pane.size, [], weights)
		for i in range(areas.size() - 1, -1, -1):
			var rock: Dictionary = areas[i]
			if Geometry2D.is_point_in_polygon(local, rock.polygon):
				_hovered = {pane = index, polygon = rock.polygon, density = rock.density,
						spread = rock.spread, depth = rock.depth,
						candidates = sim.candidate_rocks(rock.density, rock.spread, rock.depth)}
				break
		return _hovered
	return {}


## The card the centre dot on a colour shows (hover()): its density, as sure
## as the scan is, and the depth it lies at, then each rock it could be with
## the chance it is, likeliest first ("SANDSTONE 71%"); empty off the colours.
func hover_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	var rock := rock_under(_hover)
	if rock.is_empty():
		return lines
	lines.append("%s at %d m" % [density_words(Vector3(rock.density, rock.spread, 0.0)), roundi(rock.depth)])
	for candidate: Dictionary in rock.candidates:
		lines.append("%s %d%%" % [String(candidate.name).to_upper(), roundi(candidate.share * 100.0)])
	return lines


## The rock between Inferred Boundaries in a pane this big through its
## `place`, as the scan estimates its density (#175): for each side of each
## patch with an estimate (BoundaryPatch.density_on()), {polygon (the pane's
## pixels), density, spread (g/cm3), depth (metres, the middle of the rock
## it covers), sureness (the patch's, faded with age, fainter for a side not
## sounded)}, in drawing order. Each fills from the patch's outline up or down
## the screen as far as the rock reaches (DENSITY_REACH_M, or halfway to the
## next patch); seen from above, the face over the rock under it. Those wholly
## off the pane are left out. `outlines` is each patch's corners on the pane,
## as _draw_scan() has them; empty, they are worked out here. `weights`, by
## patch, fade each (the section's slice, #197); none, each is whole.
func _density_areas(place: Callable, area: Vector2, outlines: Array = [],
		weights := PackedFloat32Array()) -> Array[Dictionary]:
	var head := sim.head_position()
	var origin: Vector2 = place.call(Vector3.ZERO)
	var up: Vector2 = (place.call(Vector3.UP * 10.0) as Vector2) - origin
	var per_metre := up.length() / 10.0
	var within := Rect2(Vector2.ZERO, area)
	var areas: Array[Dictionary] = []
	for p in _patches.size():
		var patch := _patches[p]
		var corners := PackedVector2Array()
		if p < outlines.size():
			corners = outlines[p]
		else:
			for corner in patch.corners():
				corners.append(place.call(corner - head))
		var weight := weights[p] if p < weights.size() else 1.0
		if weight <= 0.0:
			continue
		var sureness := patch.confidence * exp(-sim.patch_age(patch) / FADE_S) * weight
		for above: bool in [true, false]:
			var estimate := patch.density_on(above)
			if is_nan(estimate.x):
				continue
			var gap := patch.gap_above if above else patch.gap_below
			var metres := DENSITY_REACH_M if is_inf(gap) else gap * 0.5
			var polygon := _density_polygon(corners, up, per_metre * metres, above)
			if polygon.size() < 3:
				continue
			var box := Rect2(polygon[0], Vector2.ZERO)
			for corner in polygon:
				box = box.expand(corner)
			if not box.intersects(within):
				continue
			var sounded := patch.sounded_above if above else patch.sounded_below
			areas.append({polygon = polygon, density = estimate.x, spread = estimate.y,
					depth = -patch.centre.y + (-1.0 if above else 1.0) * metres * 0.5,
					sureness = sureness * (1.0 if sounded else DENSITY_UNSOUNDED)})
	return areas


## The polygon a patch's rock on one side (`above` or below) fills on the
## screen: its outline (`corners`) and the outline moved `reach_px` up the
## screen's way up (`up`, a place 10 m up less the Head's), or down, at
## least ROCK_BAND_PX and at most DENSITY_MOST_PX; seen from straight above,
## where up has no length, the face itself for the rock below and nothing for
## the rock above. Empty when there is nothing to fill.
static func _density_polygon(corners: PackedVector2Array, up: Vector2, reach_px: float,
		above: bool) -> PackedVector2Array:
	if up.length() < 1.0:
		if above or _face(corners) < SURFACE_LEAST_FACE_PX:
			return PackedVector2Array()
		return corners
	var reach := up.normalized() * clampf(reach_px, ROCK_BAND_PX, DENSITY_MOST_PX) * (1.0 if above else -1.0)
	var both := corners.duplicate()
	for corner in corners:
		both.append(corner + reach)
	var hull := Geometry2D.convex_hull(both)
	if hull.size() > 1 and hull[0] == hull[hull.size() - 1]:
		hull.remove_at(hull.size() - 1)
	return hull if hull.size() >= 3 else PackedVector2Array()


## Surface control's name for a rock it expects (one of
## DiveSimulation.expected_rocks()), written as a guess until the Column has
## shown it: "GRANITE EXPECTED" ("GRANITE?" when `short`, for a narrow pane),
## then "GRANITE". Written where surface control expects it, so its depth is
## the place it is written.
static func expected_label(expected: Dictionary, short := false) -> String:
	var rock := String(expected.name).to_upper()
	if expected.confirmed:
		return rock
	return rock + ("?" if short else " EXPECTED")


## Which way straight down goes on the screen through `place`, ROCK_BAND_PX
## long, or nothing in the plan, which looks straight down.
static func _rock_band(place: Callable) -> Vector2:
	var down := (place.call(Vector3.DOWN * 10.0) as Vector2) - (place.call(Vector3.ZERO) as Vector2)
	return Vector2.ZERO if down.length() < 1.0 else down.normalized() * ROCK_BAND_PX


## Surface control's names for the rocks it expects, each at the right of
## the pane at the depth it surveyed (straight under or over the Head), just
## into the rock below, or as little further into it as clears the pane's
## words already placed (EXPECTED_SHIFTS lines at most): the legend's grey
## while a guess, white once the Column has shown it (expected_label()),
## shortened in a narrow pane. Not in the plan, which shows no depth.
func _expected_labels(labels: ScanLabels, place: Callable, area: Vector2) -> void:
	var band := _rock_band(place)
	if band == Vector2.ZERO:
		return
	var into := band.normalized()
	var step := signf(into.y) if into.y != 0.0 else 1.0
	var head := sim.head_position()
	for expected in sim.expected_rocks():
		var at: Vector2 = place.call(Vector3(0.0, -expected.depth - head.y, 0.0))
		# Just into the rock below the Boundary, whichever way down goes.
		var line := at + into * (font_size * 0.5 + 4.0)
		var text := expected_label(expected)
		if labels.width(text) > area.x * 0.6:
			text = expected_label(expected, true)
		var left := maxf(2.0, area.x - labels.width(text) - 5.0)
		# At the right, else at the left; only then back over the Boundary.
		var places := []
		for shift: int in range(EXPECTED_SHIFTS + 1) + range(-1, -EXPECTED_SHIFTS - 1, -1):
			for x: float in [left, 8.0]:
				places.append(Vector2(x, line.y + font_size * 0.5 - 2.0 + step * shift * font_size))
		labels.place(text, places, CERTAIN if expected.confirmed else DOUBTFUL)


# --- Navigation's one scope (#246) -------------------------------------------

## The compass heading the section is sliced along: a pending Course's while
## one waits, so the Target being turned to lies in it; else the Course's.
func section_heading() -> float:
	return sim.pending_course_heading() if sim.has_pending_course() else sim.course_heading()


## The way the path the section is set back along runs: the pending Course's
## while one waits, else the Course's; unit length.
func section_direction() -> Vector3:
	if sim.has_pending_course():
		return DriveSteering.direction_of(sim.pending_course_heading(), sim.pending_course_pitch())
	return sim.course_direction()


## Where the vessel sits on the scope's plan in ARC: back from the middle,
## opposite its heading (compass `bearing`), so most of the plan lies ahead.
static func arc_plan_vessel(area: Vector2, bearing: float) -> Vector2:
	var ahead := plan_place(_onward(bearing))
	return area * 0.5 - ahead * area.x * ARC_BACK_SHARE


## Where the vessel sits on the scope's section in ARC: in from the pane's
## edge by ARC_INSET_SHARE, opposite the way the path runs on it (`along`,
## the path's direction as the section draws it), so the path runs through
## the middle and on to the far side.
static func arc_section_vessel(area: Vector2, along: Vector2) -> Vector2:
	var middle := area * 0.5
	if along.length() < 0.001:
		return middle
	var way := along.normalized()
	var room := middle - Vector2.ONE * minf(area.x, area.y) * ARC_INSET_SHARE
	var reach := INF
	if absf(way.x) > 0.001:
		reach = room.x / absf(way.x)
	if absf(way.y) > 0.001:
		reach = minf(reach, room.y / absf(way.y))
	return middle - way * reach


## The meaning of the time to the next Boundary (NEXT BOUNDARY and the
## expected crossing, #246): a caution under 30 s, a warning under 5 s, else
## a reading.
static func boundary_meaning(seconds: float) -> StringName:
	if seconds < 5.0:
		return StationTheme.WARNING
	if seconds < 30.0:
		return StationTheme.CAUTION
	return StationTheme.NOW


## A place from the Head, metres, on pane `index` of the scope, its pixels
## (as _frame() places it).
func pane_place(index: int, offset: Vector3) -> Vector2:
	var area := pane_rects()[index].size
	return _frame(index, area).place.call(offset)


## The place from the Head, metres, under `at` (pane `index`'s pixels) on
## the scope's plan (level with the Head) or section (in its slice, its
## exaggeration undone); Vector3.INF on the 3D view.
func pane_offset(index: int, at: Vector2) -> Vector3:
	if pane_view(index) != DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION:
		return Vector3.INF
	var frame := _frame(index, pane_rects()[index].size)
	var off: Vector2 = at - frame.vessel
	if index == 0:
		return Vector3(off.x, 0.0, off.y) / frame.scale
	return _onward(section_heading()) * off.x / frame.scale + Vector3.DOWN * off.y / frame.vertical


## Level and to the right of this compass heading (0 north), unit length.
static func level_right(bearing_degrees: float) -> Vector3:
	return _right(bearing_degrees)


## The way square to the Beam's axis that pane `index` draws its cone's
## edges along: across on the plan, up and down on the section.
func cone_square(index: int) -> Vector3:
	return aim_squares(sim.heading(), sim.vessel_right(), sim.beam_aim())[1 if index == 0 else 0]


## The Beam's handles on pane `index` (#246), its pixels: {tip, the disc on
## its axis that swings it; ring, the ring on its edge that widens it}, or {}
## on the 3D view or while either lies off the pane.
func beam_handles(index: int) -> Dictionary:
	if pane_view(index) != DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION:
		return {}
	var area := pane_rects()[index].size
	var place: Callable = _frame(index, area).place
	var out := span_m * HANDLE_SHARE
	var half := deg_to_rad(sim.beam_half_angle())
	var axis := sim.beam_axis()
	var tip: Vector2 = place.call(axis * out)
	var ring: Vector2 = place.call((axis * cos(half) + cone_square(index) * sin(half)) * out)
	var vessel: Vector2 = place.call(Vector3.ZERO)
	if tip.distance_to(vessel) < HANDLE_REACH_PX:
		return {}
	return {tip = tip, ring = ring}


## Whether `at` (pane `index`'s pixels) lies inside the Beam's cone as the
## pane draws it: within the angle its ring makes with its axis about the
## vessel, or, seen end-on, near the vessel.
func in_cone(index: int, at: Vector2) -> bool:
	if pane_view(index) != DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION:
		return false
	var vessel := pane_place(index, Vector3.ZERO)
	var handles := beam_handles(index)
	if handles.is_empty():
		return at.distance_to(vessel) <= HANDLE_REACH_PX * 2.0
	var off := at - vessel
	var tip: Vector2 = handles.tip - vessel
	if off.length() < 1.0:
		return false
	var spread := maxf(absf(tip.angle_to(handles.ring - vessel)), deg_to_rad(2.0))
	return absf(tip.angle_to(off)) <= spread


## The Target whose diamond lies within DIAMOND_REACH_PX of `at` (pane
## `index`'s pixels), by its label; "" for none.
func target_at(index: int, at: Vector2) -> String:
	if pane_view(index) != DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION:
		return ""
	var head := sim.head_position()
	var nearest := ""
	var best := DIAMOND_REACH_PX
	for region in _regions:
		var seen := at.distance_to(pane_place(index, region.centre - head))
		if seen < best:
			best = seen
			nearest = region.label
	return nearest


## The place `metres` along the projected path from the Head (from the
## Head, metres), on along the Head's line past the path's end.
func _along_path(metres: float) -> Vector3:
	var head := sim.head_position()
	var along := 0.0
	for i in range(1, _projected.size()):
		var piece := _projected[i].distance_to(_projected[i - 1])
		if piece > 0.0 and along + piece >= metres:
			return _projected[i - 1].lerp(_projected[i], (metres - along) / piece) - head
		along += piece
	var last := _projected[-1] - head if not _projected.is_empty() else Vector3.ZERO
	return last + sim.heading() * maxf(metres - along, 0.0)


## The plan's range ring and compass arc about the vessel (#246): a dotted
## ring at RANGE_RING_SHARE of the span, the compass at COMPASS_SHARE with a
## tick every TICK_DEG, and the Course's bug on it (cyan, a pending one's
## amber). Their words: _scope_labels().
func _draw_compass(canvas: Control, frame: Dictionary) -> void:
	var vessel: Vector2 = frame.vessel
	var ring: float = span_m * RANGE_RING_SHARE * frame.scale
	for i in 48:
		var from := TAU * i / 48.0
		canvas.draw_arc(vessel, ring, from, from + TAU / 96.0, 3, StationTheme.RULE_COLOUR, 1.0)
	var compass: float = span_m * COMPASS_SHARE * frame.scale
	canvas.draw_arc(vessel, compass, 0.0, TAU, 128, StationTheme.LEGEND_COLOUR, 1.0)
	for degrees in range(0, 360, TICK_DEG):
		var way := plan_place(_onward(degrees))
		var long := TICK_PX * (2.0 if degrees % LONG_TICK_DEG == 0 else 1.0)
		canvas.draw_line(vessel + way * compass, vessel + way * (compass - long), StationTheme.LEGEND_COLOUR, 1.0)
	var bugs := [[sim.course_heading(), StationTheme.SELECTED_COLOUR]]
	if sim.has_pending_course():
		bugs.append([sim.pending_course_heading(), StationTheme.CAUTION_COLOUR])
	for bug: Array in bugs:
		var way := plan_place(_onward(bug[0]))
		var at: Vector2 = vessel + way * compass
		var side := way.orthogonal() * TICK_PX
		canvas.draw_colored_polygon(PackedVector2Array([at, at + way * TICK_PX * 1.6 + side,
				at + way * TICK_PX * 1.6 - side]), bug[1])


## What the scope draws over the scan on its plan and section (#246): the
## next automatic pulse's tick on the path, the expected crossing's bow-tie
## and brackets, the Beam's handles, and the Targets' diamonds.
func _draw_scope_marks_over(canvas: Control, index: int, frame: Dictionary) -> void:
	if pane_view(index) != DiveSimulation.SCAN_VIEW_PLAN_AND_SECTION:
		return
	var place: Callable = frame.place
	_draw_pulse_tick(canvas, place)
	_draw_crossing(canvas, place)
	var handles := beam_handles(index)
	if not handles.is_empty():
		canvas.draw_circle(handles.tip, HANDLE_PX, StationTheme.NOW_COLOUR)
		canvas.draw_arc(handles.ring, HANDLE_PX, 0.0, TAU, 16, StationTheme.NOW_COLOUR, 1.5)
	var head := sim.head_position()
	_draw_diamonds(canvas, place, func(region: TargetRegion) -> float:
		if index == 0:
			return 1.0
		var across := absf((region.centre - head).dot(_right(section_heading())))
		return clampf(1.0 - across / (span_m * 0.5), 0.25, 1.0))


## The next automatic pulse's tick across the path (#246).
func _draw_pulse_tick(canvas: Control, place: Callable) -> void:
	var next := sim.beam_next_pulse_in()
	if is_finite(next):
		var at := _along_path(next)
		var p: Vector2 = place.call(at)
		var way: Vector2 = ((place.call(at + sim.heading()) as Vector2) - p).normalized()
		var across := way.orthogonal() * PULSE_TICK_PX
		canvas.draw_line(p - across, p + across, StationTheme.NOW_COLOUR, 2.0)


## Each Target's diamond (#246), filled for the one picked, as strong as
## `alpha_of` gives for its region.
func _draw_diamonds(canvas: Control, place: Callable, alpha_of: Callable) -> void:
	var head := sim.head_position()
	for region in _regions:
		var p: Vector2 = place.call(region.centre - head)
		var alpha: float = alpha_of.call(region)
		if alpha <= 0.0:
			continue
		var colour := StationTheme.faded(TARGET_COLOUR, alpha)
		var r := DIAMOND_PX
		var diamond := PackedVector2Array([p + Vector2(0.0, -r), p + Vector2(r, 0.0), p + Vector2(0.0, r),
				p + Vector2(-r, 0.0)])
		if region.label == picked_target:
			canvas.draw_colored_polygon(diamond, colour)
		diamond.append(diamond[0])
		canvas.draw_polyline(diamond, colour, 1.5)


## The expected crossing (#246): a bow-tie across the path where it meets the
## next Boundary, and a bracket each way where it may truly lie
## (DiveSimulation.expected_crossing_doubt_m()), in NEXT BOUNDARY's colour;
## nothing while nothing has found it, or in a Glide.
func _draw_crossing(canvas: Control, place: Callable) -> void:
	var crossing := sim.expected_crossing()
	if not crossing.is_finite():
		return
	var off := crossing - sim.head_position()
	var colour := StationTheme.colour(boundary_meaning(sim.boundary_countdown()))
	var p: Vector2 = place.call(off)
	var way: Vector2 = (place.call(off + sim.heading()) as Vector2) - p
	if way.length() < 0.001:
		way = Vector2.RIGHT
	way = way.normalized()
	var across := way.orthogonal()
	var r := CROSSING_PX
	for side: float in [-1.0, 1.0]:
		canvas.draw_colored_polygon(PackedVector2Array([p, p + across * r * side + way * r * 0.6,
				p + across * r * side - way * r * 0.6]), colour)
	var doubt := sim.expected_crossing_doubt_m()
	if not is_finite(doubt):
		return
	for side: float in [-1.0, 1.0]:
		var at: Vector2 = place.call(off + sim.heading() * doubt * side)
		var b := BRACKET_PX
		canvas.draw_polyline(PackedVector2Array([at + across * b - way * side * b * 0.4, at + across * b,
				at - across * b, at - across * b - way * side * b * 0.4]), colour, 1.5)


## The scope's own words (#246), each through `labels`: on the plan its
## bearings in tens round the compass and N E S W, the range ring's metres,
## ARC or ROSE, and the Beam's width beside its axis away from its ring; on
## the section the path's true pitch, "V.E. xn" while exaggerated, and
## "SECTION n°" at its foot (amber while it is turned to a pending Course).
func _scope_labels(labels: ScanLabels, index: int, area: Vector2, frame: Dictionary) -> void:
	var legend := StationTheme.LEGEND_COLOUR
	var vessel: Vector2 = frame.vessel
	var foot := area.y - 6.0
	var handles := beam_handles(index)
	if not handles.is_empty():
		var tip: Vector2 = handles.tip
		var away: Vector2 = (tip - handles.ring).normalized()
		var word := String(sim.beam_width()).to_upper()
		var wide := labels.width(word)
		var at := tip + away * 14.0
		labels.place(word, [at - Vector2(wide * 0.5, -font_size * 0.35), at + away * 10.0 - Vector2(wide * 0.5, 0.0)],
				StationTheme.NOW_COLOUR)
	if index == 0:
		var compass: float = span_m * COMPASS_SHARE * frame.scale
		for degrees in range(0, 360, LONG_TICK_DEG):
			var word: String = ["N", "E", "S", "W"][degrees / 90] if degrees % 90 == 0 else str(degrees / 10)
			var at: Vector2 = vessel + plan_place(_onward(degrees)) * (compass - TICK_PX * 2.0 - font_size)
			var wide := labels.width(word)
			labels.place(word, [at + Vector2(-wide * 0.5, font_size * 0.35)], legend)
		var ring: float = span_m * RANGE_RING_SHARE * frame.scale
		var metres := span_words(span_m * RANGE_RING_SHARE)
		var behind: Vector2 = vessel - plan_place(_onward(sim.heading_degrees())) * ring
		labels.place(metres, [behind + Vector2(6.0, 0.0), behind - Vector2(labels.width(metres) + 6.0, 0.0)], legend)
		_ground_above_labels(labels, frame.place, area)
		var mode := "ARC" if arc else "ROSE"
		var right := area.x - labels.width(mode) - 8.0
		labels.place(mode, [Vector2(right, foot), Vector2(8.0, foot), Vector2(right, font_size + 4.0)], legend, 0, true)
		return
	var stretch := exaggeration()
	var along: Vector2 = frame.place.call(section_direction() * span_m * 0.25)
	_place_near(labels, pitch_label(sim.steered_pitch(), stretch), along, COURSE_COLOUR, area)
	var slice := "SECTION %03d°" % (roundi(section_heading()) % 360)
	labels.place(slice, [Vector2(8.0, foot)], StationTheme.CAUTION_COLOUR if sim.has_pending_course() else legend,
			0, true)
	if stretch > 1.0:
		var words := "V.E. x%d" % roundi(stretch)
		labels.place(words, [Vector2(area.x - labels.width(words) - 6.0, foot - font_size - 4.0),
				Vector2(area.x - labels.width(words) - 6.0, font_size + 4.0)], StationTheme.CAUTION_COLOUR, 0, true)


# --- Navigation's 3D view (#246) ---------------------------------------------

## Whether pane `index` is the one scope's 3D view (Scope3D), in the
## section's place; the framed display's world-up view is the older
## candidate.
func scope_3d(index: int) -> bool:
	return not panes_at.is_empty() and index == 1 and pane_view(index) == DiveSimulation.SCAN_VIEW_WORLD_UP


## The path's true pitch as the scope's section writes it beside the path,
## an instrument's label: "+20°", and "+20° TRUE" while the section is
## stretched (`stretch`, its vertical exaggeration), where the path's slope
## on the screen is not its pitch. + is diving, as the PITCH dial reads.
static func pitch_label(degrees: float, stretch: float) -> String:
	var whole := roundi(degrees)
	return "%s%d°%s" % ["+" if whole > 0 else "", whole, " TRUE" if stretch > 1.0 else ""]


## Where the 3D view finds the next Boundary from, the world frame: the
## expected crossing, else where listening hears it, else where the Head's
## line meets the Inferred Boundary ahead (as in a Glide, when no crossing is
## drawn); NAN in every part for none.
func _surface_at() -> Vector3:
	var crossing := sim.expected_crossing()
	if crossing.is_finite():
		return crossing
	var heard := sim.listening()
	if heard.hears():
		return heard.place
	var ahead := BoundaryFit.ahead(_patches, sim.head_position(), sim.heading()).x
	if is_finite(ahead):
		return sim.head_position() + sim.heading() * ahead
	return Vector3(NAN, NAN, NAN)


## The patches of the next Inferred Boundary the 3D view draws as its
## contoured surface (Scope3D.next_surface()), within
## Scope3D.SURFACE_REACH_SHARE of the span round where it is found
## (_surface_at()); the first is the one there. Found again only when the
## scan, the zoom, or the cell of ground and the height it is found at change.
## Empty while nothing has found it.
func scope_surface() -> Array[BoundaryPatch]:
	var at := _surface_at()
	if not at.is_finite():
		_surface_for = []
		_surface = []
		_sheet = []
		return _surface
	var key := [_revision_shown, BoundaryFit.cell_of(at), roundi(at.y / Scope3D.SAME_SURFACE_M), span_m]
	if key != _surface_for:
		_surface_for = key
		var reach := span_m * Scope3D.SURFACE_REACH_SHARE
		_surface = Scope3D.next_surface(_patches, at, reach)
		_sheet = Scope3D.contoured(Scope3D.surface_sheet(_surface, at, reach, Scope3D.SHEET_PIECES,
				sim.head_position()), Scope3D.contour_interval(span_m))
	return _surface


## The expected crossing's ring on the 3D view (#246): round the crossing
## (expected_crossing()), as wide across the ground as the crossing's doubt
## along the path makes it (and never less than a little of the span), lying
## on the Boundary's surface there (scope_surface()), else on the surface
## listening hears, else level. Places from the Head, closed; empty while
## there is no crossing.
func crossing_ring() -> PackedVector3Array:
	var crossing := sim.expected_crossing()
	if not crossing.is_finite():
		return PackedVector3Array()
	var head := sim.head_position()
	var heading := sim.heading()
	var doubt := sim.expected_crossing_doubt_m()
	var radius := span_m * Scope3D.CROSSING_LEAST_SHARE
	if is_finite(doubt):
		radius = maxf(radius, doubt * Vector2(heading.x, heading.z).length())
	var surface := scope_surface()
	if surface.is_empty():
		var heard := sim.listening()
		return Scope3D.circle(crossing - head, heard.normal if heard.hears() else Vector3.UP, radius,
				Scope3D.CROSSING_PIECES)
	var ring := Scope3D.circle(crossing - head, Vector3.UP, radius, Scope3D.CROSSING_PIECES)
	for i in ring.size():
		var world := ring[i] + head
		ring[i].y = surface[0].height_at(world.x, world.z) - head.y
	return ring


## A place from the Head to how bright the 3D view draws it (Scope3D.fade()).
func _shade(frame: Dictionary) -> Callable:
	var eye: Vector3 = frame.eye
	var centre: Vector3 = frame.centre
	var span := span_m
	return func(offset: Vector3) -> float: return Scope3D.fade(offset, centre, eye, span)


## Under the 3D view's echo dust: the surface overhead, the next Boundary's
## contoured surface, listening's glow, the level disc, the dive's track,
## the Beam's cone and a running Sweep.
func _draw_3d_under(canvas: Control, frame: Dictionary) -> void:
	var place: Callable = frame.place
	var head := sim.head_position()
	Scope3D.draw_sky(canvas, place, -head.y, span_m)
	if not scope_surface().is_empty():
		Scope3D.draw_surface(canvas, place, _shade(frame), _sheet, head, _surface_at() - head,
				span_m * Scope3D.SURFACE_REACH_SHARE, Scope3D.contour_interval(span_m))
	Scope3D.draw_listening(canvas, place, sim.listening(), head, _clock)
	Scope3D.draw_disc(canvas, place, span_m)
	_draw_track(canvas, place)
	Scope3D.draw_cone(canvas, place, sim.beam_axis(), deg_to_rad(sim.beam_half_angle()),
			minf(sim.beam_reach(), span_m * Scope3D.CONE_REACH_SHARE), BEAM_COLOUR)
	_draw_sweep(canvas, place)


## Over the 3D view's echo dust: a Sweep's leading edge, the Course (and a
## pending one), the Glide, the stalks to the path and the Targets, the path
## as a rod, the next pulse's tick, the expected crossing's ring, the
## Targets' diamonds and the vessel's dart.
func _draw_3d_over(canvas: Control, frame: Dictionary) -> void:
	var place: Callable = frame.place
	var shade := _shade(frame)
	var head := sim.head_position()
	_draw_sweep_edge(canvas, place)
	var vessel: Vector2 = place.call(Vector3.ZERO)
	_dashes(canvas, vessel, place.call(sim.course_direction() * _course_m()), COURSE_COLOUR)
	if sim.has_pending_course():
		_dashes(canvas, vessel, place.call(DriveSteering.direction_of(sim.pending_course_heading(),
				sim.pending_course_pitch()) * _course_m()), StationTheme.CAUTION_COLOUR)
	_draw_glide(canvas, place)
	for share in Scope3D.STALK_SHARES:
		var at := _along_path(span_m * share)
		Scope3D.draw_stalk(canvas, place, at, StationTheme.NOW_COLOUR, shade.call(at) * Scope3D.STALK_PATH_ALPHA)
	var reach := span_m * Scope3D.STALK_REACH_SPANS
	for region in _regions:
		var at := region.centre - head
		if Vector2(at.x, at.z).length() < reach:
			Scope3D.draw_stalk(canvas, place, at, TARGET_COLOUR if region.label == picked_target
					else StationTheme.NOW_COLOUR, shade.call(at))
	Scope3D.draw_rod(canvas, place, shade, _path_samples(span_m * Scope3D.ROD_SHARE, Scope3D.ROD_PIECES),
			StationTheme.PROJECTED_PATH_COLOUR)
	_draw_pulse_tick(canvas, place)
	var crossing := sim.expected_crossing()
	if crossing.is_finite():
		Scope3D.draw_crossing(canvas, place, crossing_ring(), crossing - head,
				StationTheme.colour(boundary_meaning(sim.boundary_countdown())))
	_draw_diamonds(canvas, place, func(region: TargetRegion) -> float:
		var at := region.centre - head
		return shade.call(at) if Vector2(at.x, at.z).length() < reach else 0.0)
	Scope3D.draw_dart(canvas, place, sim.heading(), frame.eye, span_m)


## The 3D view's scan layer: the points alone, as echo dust (the next
## Boundary is its surface under them, not every patch's outline), each the
## dimmer the farther from the eye (`depth`: {eye, centre}, as
## Scope3D.fade()), the survey's as faint crosses. Gives where it drew them,
## as _draw_scan() does, and no outlines.
func _draw_echo_dust(canvas: Control, to_pane: Transform3D, depth: Dictionary) -> Dictionary:
	var within := Rect2(Vector2.ZERO, canvas.size).grow(POINT_PX.y)
	var places := to_pane * _point_positions
	var eye: Vector3 = depth.eye
	var middle := (sim.head_position() + (depth.centre as Vector3)).dot(eye)
	var per_metre := Scope3D.FADE_PER_SPAN / span_m
	var now := sim.dive_time()
	var drawn := PackedVector2Array()
	var survey := PackedVector2Array()
	var crosses := PackedVector2Array()
	var arm := SURVEY_PX * 0.5
	for i in places.size():
		var at := Vector2(places[i].x, places[i].y)
		if not within.has_point(at):
			continue
		drawn.append(at)
		var side := _point_sides[i]
		if side <= 0.0:
			survey.append(at)
			continue
		var bright := clampf(Scope3D.FADE_AT_CENTRE + (_point_positions[i].dot(eye) - middle) * per_metre,
				Scope3D.FADE_LEAST, 1.0)
		var colour := _point_colours[i]
		colour.a = maxf(colour.a * exp((_point_returned[i] - now) / FADE_S), POINT_LEAST_ALPHA) * bright
		canvas.draw_rect(Rect2(at.x - side * 0.5, at.y - side * 0.5, side, side), colour)
	# The survey's crosses as calm as the plan's (#226): none nearer than
	# SURVEY_PLAN_FROM_M, where they were a lattice over the dust.
	for at in plan_crosses(survey, span_m):
		crosses.append_array([at - Vector2(arm, arm), at + Vector2(arm, arm),
				at + Vector2(-arm, arm), at + Vector2(arm, -arm)])
	if not crosses.is_empty():
		canvas.draw_multiline(crosses, StationTheme.faded(DOUBTFUL, SURVEY_PLAN_ALPHA), 1.0)
	return {points = drawn, outlines = []}


## The 3D view's words: "3D" at its foot, N beyond the disc's north tick,
## the disc's radius, and the surface's depth over the Head at the top of the
## dashed line up to it ("SURFACE 420 m ↑").
func _scope_3d_labels(labels: ScanLabels, place: Callable, area: Vector2) -> void:
	var legend := StationTheme.LEGEND_COLOUR
	labels.place("3D", [Vector2(8.0, area.y - 6.0)], legend, 0, true)
	var north: Vector2 = place.call(Vector3.FORWARD * span_m * Scope3D.NORTH_SHARE)
	var places := [north + Vector2(-labels.width("N") * 0.5, font_size * 0.35)]
	for off: Vector2 in _north_offsets():
		places.append(north + off)
	labels.place("N", places, StationTheme.NOW_COLOUR, 0, true)
	var rim := span_m * Scope3D.DISC_SHARE
	var at: Vector2 = place.call(Vector3(rim, 0.0, rim) * 0.7)
	var metres := span_words(rim)
	labels.place(metres, [at + Vector2(4.0, 12.0), at - Vector2(labels.width(metres) + 4.0, -12.0)], legend)
	var above := -sim.head_position().y
	_place_near(labels, "SURFACE %d m ↑" % roundi(above), place.call(Scope3D.sky_top(above, span_m)), legend, area)


## Places from the Head along the projected path, `pieces` + 1 of them
## evenly spaced from the Head out to `metres` (on along the Head's line past
## the path's end), in one pass over it.
func _path_samples(metres: float, pieces: int) -> PackedVector3Array:
	var head := sim.head_position()
	var step := metres / pieces
	var places := PackedVector3Array([Vector3.ZERO])
	var along := 0.0
	var next := step
	var last := Vector3.ZERO
	for i in range(1, _projected.size()):
		var from := _projected[i - 1] - head
		var to := _projected[i] - head
		var piece := from.distance_to(to)
		while piece > 0.0 and next <= along + piece and places.size() <= pieces:
			places.append(from.lerp(to, (next - along) / piece))
			next += step
		along += piece
		last = to
		if places.size() > pieces:
			return places
	while places.size() <= pieces:
		places.append(last + sim.heading() * (next - along))
		next += step
	return places
