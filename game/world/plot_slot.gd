class_name PlotSlot
extends Area3D
## A BUILDABLE SQUARE OF GROUND. Walk into it, press interact, choose what goes here.
##
## Four of these sit in the ranch's reserved clearing (game/world/props.gd's PEN_PLOTS_*,
## a patch of map that has been kept deliberately empty since Phase 1A for exactly this).
## An empty slot is a marked-out plot with corner stakes; a built one holds whatever its
## PlotData named.
##
## --- IT BUILDS ONCE ------------------------------------------------------------------
##
## The single rule this file exists to enforce. "Build" is triggered by standing somewhere
## and pressing a button, which players do twice by accident constantly -- a double tap, a
## held button, a menu that did not close on the first frame. A slot that built twice would
## leave two pens interpenetrating in the same square metre, each with its own roster and
## one of them unreachable, and would charge for both. build() therefore refuses on an
## occupied slot BEFORE it instantiates anything, and game/test/test_plot_slot.gd asserts
## the refusal against the child count as well as against the return value -- because a
## version that returned false after instantiating would look correct from the outside and
## be precisely the bug described.
##
## --- IT DOES NOT KNOW WHAT A PEN IS ------------------------------------------------------
##
## build() loads `plot.scene_path`, instantiates it, and -- if the result has a configure()
## method -- hands it the PlotData and this slot's id. That is duck typing on purpose: when
## Task 4's garden and Task 6's market stall arrive they are new .tres files pointing at new
## scenes, and this file does not change. Adding a buildable is authoring data, which is the
## same rule game/systems/pony_data.gd holds for characters.
##
## --- WHAT IS SAVED -----------------------------------------------------------------------
##
## Nothing, by this file. `GameState.plots` is a {slot id -> plot id} Dictionary of Strings
## (JSON has no integer keys, which is why both halves are Strings -- see game_state.gd),
## written by game/world/ranch.gd from the live slots before every save and replayed back
## through build() on load. The slot is the thing that knows its own state; the state is
## copied out of it, not kept in two places.

const LayersScript := preload("res://world/collision_layers.gd")
const PlotDataScript := preload("res://systems/plot_data.gd")

## How far past a built pen's fence line the trigger volume reaches, in metres. See
## TRIGGER_HALF below for the two constraints that fix this number.
const TRIGGER_MARGIN := 0.45

## Half-extent of the trigger box on XZ: the pen's 3.9 m plus the margin, 4.35 m.
##
## THE TWO CONSTRAINTS THIS NUMBER IS SQUEEZED BETWEEN, both asserted by game/world/ranch.gd.
## Upper bound: a slot centre sits 4.5 m from the edge of the reserved clearing
## (PropsScript.PEN_PLOTS_*), so anything past 4.5 puts a corner of the trigger outside the
## ground that was set aside for it. Also 4.5, from the other side: the slots are on a 9 m
## grid, and 2 x 4.5 is where neighbouring triggers would start to overlap. 4.35 clears both
## with 0.15 m to spare.
##
## Lower bound: a player pressed against a built pen's gate has her centre 4.40 m out (3.90
## fence + 0.08 half the rail + 0.42 her capsule radius) -- FURTHER than the trigger's own
## half-extent. That is fine and is why this is a box-versus-capsule overlap and not a
## distance comparison: her 0.42 m radius reaches in, and she stays inside the trigger until
## her centre is 4.77 m out, nearly a metre clear of the fence.
const TRIGGER_HALF := 3.9 + TRIGGER_MARGIN

## Height of the trigger box. Tall enough that a player mid-jump is still inside it.
const TRIGGER_HEIGHT := 4.0

## What an EMPTY slot looks like: four corner stakes and a marked-out boundary between
## them, matching the footprint the pen will occupy.
##
## THE BOUNDARY BOARDS EXIST BECAUSE OF A RENDER. The first version of this was corner
## stakes alone, and an offscreen capture of the clearing showed the result plainly: sixteen
## 0.95 m sticks scattered across an open field, reading as debris rather than as four
## marked-out plots -- from the establishing camera they were barely visible at all, and at
## ground level they looked like something had been knocked over. A closed pale line on the
## ground is what makes a square of grass legible as "something goes here", and it doubles
## as a preview: it is drawn on exactly the footprint the fence will land on.
const STAKE_SIZE := 0.18
const STAKE_HEIGHT := 1.05
const STAKE_COLOR := Color(0.541, 0.435, 0.298)
## Half-extent of the marked footprint -- the same 3.9 m game/world/pen.gd builds its fence
## on, so what you see marked out is what you get.
const STAKE_INSET := 3.9
const MARK_WIDTH := 0.24
const MARK_HEIGHT := 0.12
const MARK_COLOR := Color(0.745, 0.694, 0.541)

## HOW NEAR SHE HAS TO BE FOR A MARKED PLOT TO BE DRAWN AT ALL.
##
## The four slots are on a 9 m grid and each marks a 7.8 m square, so a fence rail and its
## neighbour's boundary board sit 1.2 m apart and the clearing draws four sets of parallel
## pale lines whether anybody is looking or not. Add one real 2.25 m fence and the picture is
## the one the owner reported: "wtf is happening here".
##
## MARK_FAR_METRES IS UNDER THE GRID SPACING ON PURPOSE. At 8.0 m, standing at a plot's
## CENTRE leaves its neighbour 9 m away and therefore dark, so exactly one marked square is
## lit from there -- which is what makes the centre case read as an answer to "where am I"
## rather than as scenery. THAT IS NOT THE ONLY POSITION SHE STANDS IN, THOUGH (final review
## F7): from the legal build band between two plots, or at a built pen's own gate, her
## distance to each of two neighbours can both fall inside MARK_NEAR_METRES at once (4.40 m
## and 4.60 m, measured live), so the honest claim is "at most two marked squares ever carry
## light in that band, and exactly one from a plot's centre" -- an improvement over four
## permanently lit squares, not a guarantee of one. MARK_NEAR_METRES is the slot's own
## trigger reach (TRIGGER_HALF plus a body radius, 4.77 m), so the markers are at full
## strength for precisely as long as the build prompt can be up.
const MARK_NEAR_METRES := 4.8
const MARK_FAR_METRES := 8.0
## NEVER GONE, ONLY DIMMED, out to MARK_SEEN_METRES (owner playtest 2026-10-25: "i dont like
## how hard it is to find the build area"). Faded to nothing past 8 m, an empty plot was bare
## grass from the path; now it holds this much of its strength, and the plot she stands in
## still lights up full.
const MARK_FLOOR_ALPHA := 0.6
const MARK_SEEN_METRES := 60.0
## The gold pennant on an empty plot's corner stake: "build here", seen from the plaza.
const PENNANT_COLOR := Color(1.0, 0.78, 0.25)

## THE GHOST: WHAT THE GROUND LOOKS LIKE WHILE SHE IS DECIDING.
##
## The owner: "finding the right spot to build the paddock can be harder than it should".
## The rule that was refusing him is older than the complaint (a fence may not materialise
## through the body of the person who ordered it, PlotSlot.is_on_footprint) but it was only
## ever spoken after he had walked in, pressed E, read a catalogue and picked a pen. So the
## answer is shown on the ground, live, before anything is spent: the footprint the fence
## will stand on, filled green while she is standing somewhere it can go up and red while
## she is not, with the reason on the HUD prompt she is already reading.
##
## Colours are literals rather than imports: game/ui/menu_style.gd is a UI file and a
## world node must not depend on one. Green-for-take and red-for-refuse in the same
## register the menus speak, chosen for this ground plane, not copied from any const.
enum Ghost { OFF, VALID, REFUSED }
const GHOST_VALID_COLOR := Color(1.0, 0.86, 0.45, 0.7)
const GHOST_REFUSED_COLOR := Color(0.95, 0.42, 0.40, 0.7)
## The filled footprint sits a hair above the marker boards so the two never z fight.
const GHOST_HEIGHT := 0.05
## THE FENCE THAT WILL STAND HERE, drawn in light (Fable AAA round 2, #5: the old low
## translucent upstands read as "permanently translucent glass boxes"). Posts and two rails
## at the real fence's height, glowing gold where it can go up and red where it cannot, over
## a faint wash on the ground.
const GHOST_WALL_HEIGHT := 0.95
const GHOST_WALL_WIDTH := 0.07
const GHOST_POST_EVERY := 1.3
const GHOST_FLOOR_ALPHA := 0.16

## Emitted when the pen standing here grew to a bigger plot in place (upgrade()).
signal upgraded(plot: PlotData, node: Node)

## Emitted when something is successfully built here. Carries both halves: the data for a
## HUD toast, the node for anything that wants to talk to it.
signal built(plot: PlotData, node: Node)

## Identity in the save file. Set in ranch.tscn, one per slot, and never reused -- it is
## the key GameState.plots is written under and the address stamped into every resident
## pony's PonyInstance.home_slot.
@export var slot_id: StringName = &""

## The PlotData built here, or null while the slot is empty. Read-only in practice; build()
## is the only thing that sets it.
var contents: PlotData = null

var _built_node: Node = null

## OVERGROWN: a plot that has to be cleared, for bits, before anything can be built on it.
## Owner playtest 2026-10-25: "its super easy to catch ponies so you can collect all the
## spots before you get upgrades" -- all four plots were open from minute one, so a free
## Paddock went on every one of them and the Big Pen never had a reason to exist. Two
## plots start open; the other two are brambles with a price on a signpost. Set by
## game/world/ranch.gd from its PLOT_CLEAR_COSTS and the save, never by the slot itself:
## whether she has paid is the player's record, not a fact about the ground.
var _overgrown := false
var _clear_cost := 0
var _brambles: Node3D = null
var _stakes: Node3D = null
var _ghost: Node3D = null
var _ghost_state: int = Ghost.OFF
var _mark_alpha := 1.0
var _mark_materials: Array[StandardMaterial3D] = []


## Layers assigned in _init() rather than only in _ready(), so a slot is on the right ones
## the moment it exists -- including a `PlotSlot.new()` in a test that never enters a tree.
## The world's layer policy is not something a slot should only acquire by being mounted.
func _init() -> void:
	collision_layer = LayersScript.INTERACTION
	collision_mask = LayersScript.PLAYER
	monitoring = true
	# A slot has nothing to say to another Area3D, and being monitorable would put it in
	# every pony's DetectionArea results.
	monitorable = false


func _ready() -> void:
	_ensure_shape()
	_refresh_stakes()


## Nothing has been built here yet.
func is_empty() -> bool:
	return contents == null


## Brambles on the plot: nothing can be built here until it is cleared.
func is_overgrown() -> bool:
	return _overgrown


## What clearing it costs, in bits. Meaningful only while is_overgrown().
func clear_cost() -> int:
	return _clear_cost


## Grow brambles over an EMPTY plot (`on`, at `cost` bits to clear) or clear them away. A
## built plot refuses to be overgrown: a pen a save already put here keeps its ground,
## which is what keeps an old save whose third and fourth plots hold pens loading as it did.
func set_overgrown(on: bool, cost: int = 0) -> void:
	var wanted: bool = on and is_empty()
	_clear_cost = maxi(0, cost) if wanted else 0
	if wanted == _overgrown and (wanted == (_brambles != null)):
		return
	_overgrown = wanted
	if _overgrown:
		set_ghost(Ghost.OFF)
	_refresh_stakes()
	_refresh_brambles()


## The node that was built here, or null. Re-validated every call so a node freed by
## something else cannot be handed back as a dangling reference.
func get_built() -> Node:
	if _built_node != null and not is_instance_valid(_built_node):
		_built_node = null
		contents = null
	return _built_node


## Build `plot` here. Returns false and changes NOTHING if the slot is already occupied, if
## `plot` is null, or if its scene cannot be loaded.
##
## COST IS NOT CHECKED HERE. That is deliberate: the slot's job is "can this ground take a
## building", the wallet's job is "can you pay for it", and the build menu
## (game/ui/build_menu.gd) is where the two meet. Folding the wallet in here would make
## every test of the slot's own rule need an Economy, and would make a free rebuild after a
## load -- which is exactly what happens on every load -- have to fake a purchase.
##
## A PLOT WHOSE SCENE IS MISSING LEAVES THE SLOT EMPTY AND BUILDABLE. A hand-edited .tres,
## or a scene renamed without its data following it, must not permanently brick a square of
## the ranch.
func build(plot: PlotData) -> bool:
	if plot == null or not is_empty() or _overgrown:
		return false
	if plot.scene_path.is_empty() or not ResourceLoader.exists(plot.scene_path):
		push_error("PlotSlot '%s': plot '%s' points at scene '%s', which does not exist."
			% [String(slot_id), String(plot.id), plot.scene_path])
		return false

	var packed: Resource = load(plot.scene_path)
	if packed == null or not (packed is PackedScene):
		push_error("PlotSlot '%s': plot '%s' scene '%s' did not load as a PackedScene."
			% [String(slot_id), String(plot.id), plot.scene_path])
		return false

	var node: Node = (packed as PackedScene).instantiate()
	if node == null:
		push_error("PlotSlot '%s': plot '%s' scene '%s' failed to instantiate."
			% [String(slot_id), String(plot.id), plot.scene_path])
		return false

	# CONFIGURED BEFORE add_child(), so the built scene's _ready() sees its real capacity
	# and slot id rather than the scene's authored defaults. A Pen builds its fence and
	# spawns its residents in _ready(); handing it its capacity afterwards would mean a
	# grand pen briefly being a three-pony pen, which is a race the moment anything restores
	# a roster during the same frame.
	node.name = "%s_%s" % [String(plot.id), String(slot_id)]
	if node.has_method("configure"):
		node.call("configure", plot, slot_id)

	add_child(node)
	contents = plot
	_built_node = node
	_refresh_stakes()
	set_ghost(Ghost.OFF)
	clear_bystanders()
	built.emit(plot, node)
	return true


## Grow the pen standing here into `plot`, IN PLACE: same node, same fence, same residents,
## a bigger capacity. Returns false and changes nothing on an empty slot, a null plot, or a
## plot that is not what the current one upgrades to (PlotData.upgrades_to).
##
## NOT A DEMOLISH AND A REBUILD. That would have to take every resident out, free her body,
## build a new pen and put her back, which is four chances to lose a pony (NO PONY EVER
## DIES) for a change that is, underneath, one integer. The pen's configure() is the same
## hook build() hands the PlotData through, so the Big Pen a Paddock grows into is the Big
## Pen a fresh build would have made.
##
## COST IS NOT CHECKED HERE, for the reason build() gives.
func upgrade(plot: PlotData) -> bool:
	var node := get_built()
	if plot == null or node == null or contents == null:
		return false
	if contents.upgrades_to != plot.id:
		return false
	if node.has_method("configure"):
		node.call("configure", plot, slot_id)
	contents = plot
	clear_bystanders()
	upgraded.emit(plot, node)
	return true


## NOBODY IS FENCED IN BY A BUILD (playtest 2026-11-10 item 29: a townspony standing on the
## plot was shut inside the new Grand Pen with the herd, for good). A pen that goes up, or
## grows, steps every townspony standing on it out past the
## nearest fence, onto the ground there. Returns how many were moved.
const BYSTANDER_GAP := 1.3


func clear_bystanders() -> int:
	var node := get_built() as Node3D
	if node == null or not is_inside_tree():
		return 0
	var half_v = node.get("HALF_EXTENT")
	if half_v == null:
		return 0
	var half := float(half_v)
	var moved := 0
	var bodies: Array[Node] = []
	# Townsfolk only: the player stands at the plot to build it and leaves by the gate.
	bodies.append_array(get_tree().get_nodes_in_group(&"townsfolk"))
	for b in bodies:
		var body := b as Node3D
		if body == null or not body.is_inside_tree():
			continue
		var local := node.to_local(body.global_position)
		if absf(local.x) > half + 0.2 or absf(local.z) > half + 0.2:
			continue
		var out := local
		if absf(local.x) >= absf(local.z):
			out.x = (1.0 if local.x >= 0.0 else -1.0) * (half + BYSTANDER_GAP)
		else:
			out.z = (1.0 if local.z >= 0.0 else -1.0) * (half + BYSTANDER_GAP)
		var world := node.to_global(out)
		var space := body.get_world_3d().direct_space_state
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			world + Vector3(0, 4, 0), world + Vector3(0, -6, 0), LayersScript.TERRAIN))
		if not hit.is_empty():
			world = hit.position
		body.global_position = world + Vector3(0, 0.3, 0)
		if body is CharacterBody3D:
			(body as CharacterBody3D).velocity = Vector3.ZERO
		moved += 1
	return moved


## Take down whatever is here and return the slot to empty and buildable. Returns false if
## there was nothing on it.
##
## NO REFUND, AND NO CARE FOR WHAT WAS INSIDE. This is deliberately the mechanism only:
## game/world/ranch.gd's boot-time containment probe uses it to put its own scratch pen back
## down, and it empties that pen's roster first. A player-facing "demolish this pen" -- what
## it costs, what happens to the ponies living in it, whether they go back in the saddlebag
## or into the wild -- is a design decision nobody has made yet, and the day somebody makes
## it, it belongs in the caller. NO PONY EVER DIES, so a caller that demolishes an occupied
## pen without emptying it first is a bug in that caller; this refuses to hide it by
## silently rehoming her somewhere she was never sent.
func demolish() -> bool:
	var node := get_built()
	if node == null:
		return false
	if node.has_method("count") and int(node.call("count")) > 0:
		push_error(("PlotSlot '%s': demolishing a plot that still holds %d pony/ponies. " +
			"They have to be moved out first -- see this method's comment.")
			% [String(slot_id), int(node.call("count"))])
	remove_child(node)
	node.queue_free()
	_built_node = null
	contents = null
	_refresh_stakes()
	return true


## WOULD A BODY OF `radius` STANDING AT WORLD `point` BE INSIDE THE FENCE THIS PLOT IS ABOUT
## TO GROW? True if any part of it overlaps the marked footprint.
##
## THE RULE THIS EXISTS FOR: YOU MUST NOT BE ABLE TO SEAL YOURSELF IN BY BUILDING. From the
## owner's playtest -- "i also trapped myself inside the pen and couldnt leave" -- he built a
## paddock while standing on the plot and the finished pen closed around him. A pen's gateway
## is a gate now (game/world/pen.gd) so that is survivable, but a fence that materialises
## through the body of the person who ordered it is still a bug: she is left overlapping a
## slab, to be shoved out of it on whichever side the depenetration picks.
##
## MEASURED AGAINST THE MARKED SQUARE, not against some separate safety radius, and that is
## the point of putting it here rather than in the caller: STAKE_INSET is the boundary this
## slot has been DRAWING ON THE GROUND since before anything was built on it, and it is the
## same 3.9 m game/world/pen.gd stands its fence on. So the line a player is asked to step
## outside of is a line she can already see -- which is what makes a refusal actionable
## instead of mysterious. game/test/test_pen_gate.gd pins those two numbers together.
##
## IN THIS SLOT'S OWN FRAME. Two of ranch.tscn's four slots are turned 180 degrees so their
## gates face open ground, and a world-space comparison would silently be measuring the wrong
## axis for them -- the same trap game/world/ranch.gd's containment probe documents.
func is_on_footprint(point: Vector3, radius: float) -> bool:
	var local: Vector3 = to_local(point)
	return absf(local.x) <= STAKE_INSET + radius and absf(local.z) <= STAKE_INSET + radius


## MAY A PEN GO UP HERE, WITH A BODY OF `radius` STANDING AT `point`, AND IF NOT, WHY NOT.
##
## The one place the build refusals are stated, so the prompt, the ghost and the actual
## refusal in game/world/ranch.gd cannot disagree about what the rule is -- which is exactly
## what a preview is for. Returns {"ok": bool, "reason": String}; `reason` is player-facing
## copy and is empty on a yes.
##
## The reason names the LINE, because the line is drawn on the ground in front of her
## (_refresh_stakes draws it on STAKE_INSET, the same 3.9 m Pen.HALF_EXTENT stands its fence
## on) -- which is what makes a refusal actionable instead of mysterious.
##
## SHORT, ON PURPOSE (final review F6): the full sentence used to read "cannot build, too
## close to the fence line, step outside the markers", which at 1280x720 ran the last four
## words behind the H card. This is the actionable half alone -- what to DO, not the reason
## she already has a marked square in front of her to tell her.
func placement_check(point: Vector3, radius: float) -> Dictionary:
	if _overgrown:
		return {"ok": false, "reason": "clear the brambles first"}
	if not is_empty():
		return {"ok": false, "reason": "something already stands here"}
	if is_on_footprint(point, radius):
		return {"ok": false, "reason": "step outside the markers"}
	return {"ok": true, "reason": ""}


## Show, hide or recolour the preview footprint. A BUILT SLOT REFUSES A GHOST OUTRIGHT: a
## coloured footprint inside a standing fence is the overlapping-frames picture the owner
## already reported once, and the way to not draw it is to not be able to.
func set_ghost(state: int) -> void:
	var wanted: int = Ghost.OFF if not is_empty() or _overgrown else state
	if wanted == _ghost_state:
		return
	_ghost_state = wanted
	if _ghost != null:
		# ADOPT BY REMOVING FIRST, the same hazard _refresh_stakes() below was fixed for:
		# queue_free() only queues, so a flip VALID<->REFUSED on the same frame would leave
		# the old ghost still parented beside the new one, and two translucent volumes
		# would blend over each other for the rest of that frame.
		remove_child(_ghost)
		_ghost.queue_free()
		_ghost = null
	if _ghost_state == Ghost.OFF:
		return
	_ghost = Node3D.new()
	_ghost.name = "PlotGhost"
	var colour: Color = GHOST_VALID_COLOR if _ghost_state == Ghost.VALID else GHOST_REFUSED_COLOR
	var mat := _ghost_material(colour)
	var wash := _ghost_material(Color(colour.r, colour.g, colour.b, GHOST_FLOOR_ALPHA))
	var span := STAKE_INSET * 2.0
	_ghost_box("Floor", Vector3(span, GHOST_HEIGHT, span),
		Vector3(0.0, GHOST_HEIGHT * 0.5, 0.0), wash)
	# A LINE ON THE GROUND, NOT WALLS (Fable rounds 5 and 6 read the light-fence rails as
	# "translucent glass walls"): the plot's outline drawn in light where the fence will stand,
	# with a short post at each corner.
	var w := 0.12
	for s in [-1.0, 1.0]:
		var tag := "N" if s < 0.0 else "P"
		_ghost_box("LineX%s" % tag, Vector3(w, 0.04, span), Vector3(s * STAKE_INSET, 0.04, 0.0), mat)
		_ghost_box("LineZ%s" % tag, Vector3(span, 0.04, w), Vector3(0.0, 0.04, s * STAKE_INSET), mat)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_ghost_box("Post%s%s" % ["N" if sx < 0.0 else "P", "N" if sz < 0.0 else "P"],
				Vector3(0.14, 0.4, 0.14), Vector3(sx * STAKE_INSET, 0.2, sz * STAKE_INSET), mat)
	add_child(_ghost)


func ghost_state() -> int:
	return _ghost_state


## Fade the markers for a player `distance` metres away, in the XZ plane. Full strength
## inside MARK_NEAR_METRES, gone past MARK_FAR_METRES, linear between. Called every frame by
## game/world/ranch.gd; cheap because it writes an alpha on two shared materials rather than
## touching the twelve meshes that wear them.
func set_marker_focus(distance: float) -> void:
	# The brambles are a thing in the world, not a diagram on it: always drawn.
	var span: float = maxf(0.001, MARK_FAR_METRES - MARK_NEAR_METRES)
	var alpha: float = clampf(1.0 - (absf(distance) - MARK_NEAR_METRES) / span, 0.0, 1.0)
	if absf(distance) <= MARK_SEEN_METRES:
		alpha = maxf(alpha, MARK_FLOOR_ALPHA)
	if is_equal_approx(alpha, _mark_alpha):
		return
	_mark_alpha = alpha
	# Drawn solid at any strength (Fable round 8, #1: dimmed see-through, a staked plot read as
	# "a translucent grey bounding box"): the stakes and boards are wood in the world now, with
	# the building site's rails, bale and crate beside them. The fade still decides whether
	# they show at all (past MARK_SEEN_METRES).
	for mat in _mark_materials:
		mat.albedo_color.a = 1.0
		mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	if _stakes != null:
		_stakes.visible = alpha > 0.0


func marker_alpha() -> float:
	return _mark_alpha


## How many marker meshes this slot is actually drawing. The claim a screenshot could not
## make: a built slot draws none, an empty one draws one full set, and no sequence of builds
## and demolitions leaves two coincident copies.
func marker_mesh_count() -> int:
	if _stakes == null or not is_instance_valid(_stakes):
		return 0
	return _stakes.find_children("*", "MeshInstance3D", true, false).size()


## The plot id stored for this slot in a save, or "" when the slot is empty. The exact
## String GameState.plots wants -- see the class comment on why both halves are Strings.
func saved_plot_id() -> String:
	return String(contents.id) if contents != null else ""


## An Area3D with no shape never fires body_entered, and that failure is completely
## invisible -- the build prompt simply never appears and nothing anywhere reports why.
## Built in code rather than authored per-slot in ranch.tscn so four slots cannot drift
## into four different sizes.
func _ensure_shape() -> void:
	if find_children("*", "CollisionShape3D", false, false).size() > 0:
		return
	var box := BoxShape3D.new()
	box.size = Vector3(TRIGGER_HALF * 2.0, TRIGGER_HEIGHT, TRIGGER_HALF * 2.0)
	var col := CollisionShape3D.new()
	col.name = "Trigger"
	col.shape = box
	col.position = Vector3(0.0, TRIGGER_HEIGHT * 0.5, 0.0)
	add_child(col)


## The marked-out plot, shown only while the slot is empty: a boundary on the ground and a
## stake at each corner.
##
## AN EMPTY SLOT HAS TO BE VISIBLE. Without this it is a patch of grass indistinguishable
## from the rest of the field that happens to pop a prompt when you walk over it, and a
## player would never know the clearing was for anything. See STAKE_SIZE above for the
## render that decided the shape of it.
##
## Meshes only, no collision: you walk over a plot you are about to build on, and a marker
## you can trip on is worse than no marker.
func _refresh_stakes() -> void:
	var want_marks := is_empty() and not _overgrown
	# ADOPT BY NAME, NOT BY THE CACHED HANDLE. queue_free() only queues: a build and a
	# demolish inside one frame would leave the old node still parented while a new one was
	# added beside it, and the two would z fight forever afterwards. Sweeping every child
	# called PlotMarks makes the count a fact about the tree rather than about this file's
	# bookkeeping. The boot-time containment probe does exactly one build-then-demolish on
	# slot 0 on every single boot (game/world/ranch.gd _probe_pen_containment).
	for existing in find_children("PlotMarks", "Node3D", false, false):
		remove_child(existing)
		existing.queue_free()
	_stakes = null
	_mark_materials.clear()
	if not want_marks:
		return

	_stakes = Node3D.new()
	_stakes.name = "PlotMarks"

	var stake_mat := _mark_material(STAKE_COLOR)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_mark("Stake%s%s" % ["N" if sx < 0.0 else "P", "N" if sz < 0.0 else "P"],
				Vector3(STAKE_SIZE, STAKE_HEIGHT, STAKE_SIZE),
				Vector3(sx * STAKE_INSET, STAKE_HEIGHT * 0.5 - 0.15, sz * STAKE_INSET),
				stake_mat)

	# A pennant on the near corner stake, so a free plot reads from across the yard.
	var flag_mat := _mark_material(PENNANT_COLOR)
	_mark("PennantPole", Vector3(0.06, 1.1, 0.06),
		Vector3(STAKE_INSET, STAKE_HEIGHT + 0.4, STAKE_INSET), stake_mat)
	_mark("Pennant", Vector3(0.04, 0.42, 0.7),
		Vector3(STAKE_INSET, STAKE_HEIGHT + 0.7, STAKE_INSET - 0.36), flag_mat)

	# The boundary itself: four boards laid flat on the plot's own edge, so the marked
	# square is exactly the square the fence will stand on.
	var board_mat := _mark_material(MARK_COLOR)
	var span := STAKE_INSET * 2.0
	for s in [-1.0, 1.0]:
		_mark("EdgeX%s" % ("N" if s < 0.0 else "P"),
			Vector3(MARK_WIDTH, MARK_HEIGHT, span),
			Vector3(s * STAKE_INSET, MARK_HEIGHT * 0.5 - 0.02, 0.0), board_mat)
		_mark("EdgeZ%s" % ("N" if s < 0.0 else "P"),
			Vector3(span, MARK_HEIGHT, MARK_WIDTH),
			Vector3(0.0, MARK_HEIGHT * 0.5 - 0.02, s * STAKE_INSET), board_mat)

	_dress_plot()
	add_child(_stakes)
	_stakes.visible = _mark_alpha > 0.0


## A STAKED-OUT PLOT, NOT A DIAGRAM (Fable AAA round 1, #4: "four thin posts and one knee-high
## rail in nearly the same green as the grass ... invisible from ten metres"). Turned earth
## inside the line and a rope of bunting round the stakes: things in the world, so solid and
## never faded, and gone with the rest of PlotMarks the moment a pen is built.
func _dress_plot() -> void:
	var earth := MeshInstance3D.new()
	earth.name = "Earth"
	var pm := PlaneMesh.new()
	pm.size = Vector2(STAKE_INSET * 2.0 - 0.3, STAKE_INSET * 2.0 - 0.3)
	var em := StandardMaterial3D.new()
	em.albedo_texture = _earth_texture()
	em.roughness = 1.0
	em.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	pm.material = em
	earth.mesh = pm
	earth.position = Vector3(0.0, 0.035, 0.0)
	earth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stakes.add_child(earth)
	_dress_site()
	var rope_mat := _solid(Color(0.93, 0.88, 0.74), 1.0)
	var y := STAKE_HEIGHT - 0.25
	var corners := [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]
	var k := 0
	for i in 4:
		var a: Vector3 = corners[i] * STAKE_INSET
		var b: Vector3 = corners[(i + 1) % 4] * STAKE_INSET
		var rope := MeshInstance3D.new()
		rope.name = "Rope%d" % i
		var bm := BoxMesh.new()
		bm.size = Vector3(0.035, 0.035, a.distance_to(b))
		bm.material = rope_mat
		rope.mesh = bm
		_stakes.add_child(rope)
		rope.position = (a + b) * 0.5 + Vector3(0.0, y, 0.0)
		rope.look_at_from_position(rope.position, b + Vector3(0.0, y, 0.0), Vector3.UP)
		# Pennants every 0.7 m, hanging point down, in the town's bunting colours.
		var n := int(a.distance_to(b) / 0.7)
		for f in range(1, n):
			var at := a.lerp(b, float(f) / float(n)) + Vector3(0.0, y - 0.13, 0.0)
			var flag := MeshInstance3D.new()
			flag.name = "Flag%d" % k
			var pr := PrismMesh.new()
			pr.size = Vector3(0.26, 0.26, 0.02)
			pr.material = _solid(BUNTING[k % BUNTING.size()], 1.0)
			flag.mesh = pr
			_stakes.add_child(flag)
			flag.position = at
			flag.rotation = Vector3(0.0, atan2(b.x - a.x, b.z - a.z) + PI * 0.5, PI)
			k += 1


## A BUILDING SITE, NOT A PLACEHOLDER (Fable AAA round 3, #2: "the pens area is a greybox ...
## a placement ghost left in"). In one corner of the turned earth, the makings of the pen:
## a stack of rails and posts, a hay bale and a crate, waiting. Scenery only (no collision),
## and gone with the rest of PlotMarks when the pen goes up.
const SITE_WOOD := Color(0.70, 0.50, 0.30)
const SITE_WOOD_DARK := Color(0.52, 0.35, 0.20)


func _dress_site() -> void:
	var corner := Vector3(STAKE_INSET - 1.3, 0.0, -STAKE_INSET + 1.1)
	var rail := _solid(SITE_WOOD, 0.95)
	var post := _solid(SITE_WOOD_DARK, 0.95)
	for i in 4:
		var plank := MeshInstance3D.new()
		plank.name = "SiteRail%d" % i
		var bm := BoxMesh.new()
		bm.size = Vector3(0.16, 0.08, 2.3)
		bm.material = rail
		plank.mesh = bm
		_stakes.add_child(plank)
		plank.position = corner + Vector3(-0.2 * float(i % 2) + 0.18 * float(i / 2), 0.08 + 0.08 * float(i / 2), 0.0)
		plank.rotation.y = deg_to_rad(4.0 * float(i % 3) - 4.0)
	for i in 2:
		var p := MeshInstance3D.new()
		p.name = "SitePost%d" % i
		var pm := BoxMesh.new()
		pm.size = Vector3(0.14, 0.14, 1.2)
		pm.material = post
		p.mesh = pm
		_stakes.add_child(p)
		p.position = corner + Vector3(0.55 + 0.17 * float(i), 0.07, 0.4)
		p.rotation.y = deg_to_rad(80.0 + 12.0 * float(i))
	# (To her chest, not over her head, and she does not trot through them: 2026-12-24.)
	for prop: Array in [["saa_hay_block.glb", 1.2, Vector3(-1.4, 0, 0.3), 20.0, Vector3(1.54, 0.84, 0.76)],
			["mlp_crate.glb", 2.0, Vector3(-0.6, 0, 1.3), -15.0, Vector3(0.99, 0.8, 0.99)]]:
		var path := "res://assets/converted/props/%s" % prop[0]
		if not ResourceLoader.exists(path):
			continue
		var node: Node3D = (load(path) as PackedScene).instantiate()
		for c in node.find_children("*", "CollisionObject3D", true, false):
			c.queue_free()
		node.name = "Site" + String(prop[0]).get_basename().capitalize().replace(" ", "")
		_stakes.add_child(node)
		node.position = corner + (prop[2] as Vector3)
		node.rotation.y = deg_to_rad(float(prop[3]))
		node.scale = Vector3.ONE * float(prop[1])
		ToonStyler.style(node, &"prop", {})
		var body := StaticBody3D.new()
		body.collision_layer = LayersScript.PROPS
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = prop[4]
		cs.shape = box
		body.add_child(cs)
		_stakes.add_child(body)
		body.position = node.position + Vector3(0, box.size.y * 0.5, 0)
		body.rotation.y = node.rotation.y


const BUNTING: Array[Color] = [Color(0.96, 0.55, 0.72), Color(1.0, 0.82, 0.32),
	Color(0.55, 0.78, 0.96), Color(0.72, 0.58, 0.92)]
static var _earth_tex: Texture2D = null


## Turned earth: warm soil with darker furrows across it, the show's flat fill and stripes.
static func _earth_texture() -> Texture2D:
	if _earth_tex != null:
		return _earth_tex
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	var soil := Color(0.62, 0.47, 0.32)
	var furrow := Color(0.50, 0.36, 0.24)
	for y in 64:
		for x in 64:
			var edge := mini(mini(x, 63 - x), mini(y, 63 - y))
			var c := furrow if (y % 8) < 3 else soil
			if edge < 2:
				c = c.lerp(Color(0.46, 0.60, 0.30), 0.5)
			img.set_pixel(x, y, c)
	_earth_tex = ImageTexture.create_from_image(img)
	return _earth_tex


func _mark_material(colour: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(colour.r, colour.g, colour.b, 1.0)
	mat.roughness = 0.95
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	# Opaque (see set_marker_focus()). Kept in a list so set_marker_focus() writes two
	# materials rather than walking twelve meshes a frame.
	mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	_mark_materials.append(mat)
	return mat


func _mark(mark_name: String, size: Vector3, at: Vector3, mat: StandardMaterial3D) -> void:
	var box := BoxMesh.new()
	box.size = size
	box.material = mat
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = mark_name
	mesh_node.mesh = box
	mesh_node.position = at
	_stakes.add_child(mesh_node)


## Unshaded and transparent: this is a diagram drawn on the world, not a thing in it, and a
## lit preview would change colour with the hour and stop meaning yes or no.
##
## CULL_BACK, NOT CULL_DISABLED (final review F5). The third-person rig sits behind and low
## enough that it is routinely inside a neighbouring plot's wall box, and with back-face
## culling off the inside of those walls rendered too -- a 0.34-alpha slab across the bottom
## of the frame, tinting the pony and the HUD. Back-face culling means a camera inside the
## volume looks through the wall it is inside instead of seeing its own lining.
func _ghost_material(colour: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	# A touch over white so the light-fence glows a little under the bloom.
	mat.emission_enabled = true
	mat.emission = Color(colour.r, colour.g, colour.b) * 0.35
	return mat


func _ghost_box(box_name: String, size: Vector3, at: Vector3,
		mat: StandardMaterial3D) -> void:
	var box := BoxMesh.new()
	box.size = size
	box.material = mat
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = box_name
	mesh_node.mesh = box
	mesh_node.position = at
	_ghost.add_child(mesh_node)


# --- the brambles ------------------------------------------------------------------------

## What an OVERGROWN plot looks like: a thicket of round bramble clumps across the marked
## square and a wooden signpost at the front with the price painted on its board. Drawn
## from simple shapes in the show's flat style (the same unshaded-free lit materials the
## stakes use), so it reads from the yard as "a plot, but not yet" without a single
## floating word: the only text is the painted board, which is part of the post.
const BRAMBLE_GREENS: Array[Color] = [Color(0.45, 0.70, 0.30), Color(0.38, 0.62, 0.27),
	Color(0.52, 0.74, 0.33)]
const BRAMBLE_BERRY := Color(0.55, 0.18, 0.42)
const SIGN_WOOD := Color(0.62, 0.45, 0.27)
const SIGN_INK := Color(0.24, 0.15, 0.10)


func _refresh_brambles() -> void:
	for existing in find_children("Brambles", "Node3D", false, false):
		remove_child(existing)
		existing.queue_free()
	_brambles = null
	if not _overgrown:
		return
	_brambles = Node3D.new()
	_brambles.name = "Brambles"
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(slot_id)) + 4421
	# A REAL TANGLE, NOT A FIELD OF BALLS (PT7; playtest 2026-11-05: "these look bad", big
	# green spheres in rows). The valley's own undergrowth -- bushes, tall grass, weeds in
	# flower, a fallen log -- jittered over the marked square, low enough to read as a plot
	# gone wild rather than a hedge, and toon styled like the regions' plants.
	for gx in range(-3, 4):
		for gz in range(-3, 4):
			if rng.randf() < 0.18:
				continue
			var at := Vector3(gx * 0.95 + rng.randf_range(-0.3, 0.3), 0.0,
				gz * 0.95 + rng.randf_range(-0.3, 0.3))
			var pick: Array = UNDERGROWTH[rng.randi() % UNDERGROWTH.size()]
			_brambles.add_child(_wild(String(pick[0]), at, rng.randf_range(pick[1], pick[2]),
				rng.randf() * TAU))
	var log_at := Vector3(rng.randf_range(-1.6, 1.6), 0.0, rng.randf_range(-1.8, 0.4))
	var fallen := _wild("log_large", log_at, 2.4, rng.randf() * TAU)
	_brambles.add_child(fallen)
	_brambles.add_child(_solid_log(fallen))
	_brambles.add_child(_make_sign())
	add_child(_brambles)


## A log a pony's chest high is not walked through (solid_scan.gd, 2026-12-25); the leaves round it are.
func _solid_log(log_: Node3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Log"
	body.collision_layer = preload("res://world/collision_layers.gd").PROPS
	body.collision_mask = 0
	body.position = log_.position
	body.rotation.y = log_.rotation.y
	for mi: MeshInstance3D in log_.find_children("*", "MeshInstance3D", true, false):
		var at := Transform3D.IDENTITY
		var up: Node3D = mi
		while up != log_:
			at = up.transform * at
			up = up.get_parent() as Node3D
		var box := at * mi.get_aabb()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = box.size * log_.scale.x
		cs.shape = sh
		cs.position = box.get_center() * log_.scale.x
		body.add_child(cs)
	return body


## The overgrown plot's plants: [model, scale min, scale max], from the nature kit.
const UNDERGROWTH := [
	["plant_bushDetailed", 2.0, 2.8], ["plant_bushLarge", 1.6, 2.2], ["grass_leafsLarge", 2.4, 3.4],
	["grass_large", 2.0, 3.0], ["flower_purpleA", 2.0, 2.8], ["flower_yellowA", 2.0, 2.8],
	["plant_flatShort", 2.0, 2.8], ["plant_bushDetailed", 2.0, 2.8], ["plant_bushLarge", 1.6, 2.2],
]


func _wild(model: String, at: Vector3, scale: float, yaw: float) -> Node3D:
	var path := "res://assets/models/nature/%s.glb" % model
	var holder := Node3D.new()
	holder.name = "Wild"
	holder.position = at
	holder.rotation.y = yaw
	holder.scale = Vector3.ONE * scale
	if ResourceLoader.exists(path):
		var inst := (load(path) as PackedScene).instantiate() as Node3D
		holder.add_child(inst)
		# The nature kit ships Kenney's teal; the valley's greens are the regions' own
		# (region_dressing.gd's GREEN, by the same material-name rule it uses).
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			for i in range(mi.mesh.get_surface_count() if mi.mesh != null else 0):
				var src := mi.get_active_material(i) as StandardMaterial3D
				if src == null:
					continue
				var lname := src.resource_name.to_lower()
				if "leaf" in lname or "grass" in lname or "green" in lname or "plant" in lname:
					var m := src.duplicate() as StandardMaterial3D
					m.albedo_color = WILD_GREEN.lerp(WILD_GREEN * src.albedo_color.v * 1.4, 0.25)
					mi.set_surface_override_material(i, m)
				elif "wood" in lname or "bark" in lname or "trunk" in lname or model.begins_with("log"):
					var w := src.duplicate() as StandardMaterial3D
					w.albedo_color = WILD_WOOD
					mi.set_surface_override_material(i, w)
		# Rounded, not cut glass (Fable round 7, #7: "hard-faceted low-poly leaves"): the kit's
		# flat-shaded leaves are rebuilt with smooth normals, so the toon band draws one soft
		# shape per clump. The tangle's silhouette is the kit's own (round balls in rows were
		# PT7's "these look bad").
		if not model.begins_with("log"):
			for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
				if mi.mesh != null:
					mi.mesh = _smoothed(mi.mesh)
		ToonStyler.style(inst, &"foliage")
	return holder


static var _smooth_cache := {}


static func _smoothed(mesh: Mesh) -> Mesh:
	if _smooth_cache.has(mesh):
		return _smooth_cache[mesh]
	var out := ArrayMesh.new()
	for i in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(i)
		arrays[Mesh.ARRAY_NORMAL] = null
		arrays[Mesh.ARRAY_TANGENT] = null
		var bare := ArrayMesh.new()
		bare.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var st := SurfaceTool.new()
		st.create_from(bare, 0)
		st.index()
		st.generate_normals()
		st.commit(out)
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(i))
	_smooth_cache[mesh] = out
	return out


const WILD_GREEN := Color(0.40, 0.62, 0.28)
const WILD_WOOD := Color(0.45, 0.31, 0.19)


## The signpost: a post standing up out of the middle of the thicket, a board on top, and
## the price painted on BOTH faces of the board, so whichever side of the plot she walks up
## from (two of ranch.tscn's slots are turned 180 degrees) she reads it the right way round.
## Tall enough to clear the tallest clump.
const SIGN_BOARD_Y := 2.05
## The board's height (PlaceSign.build's).
const SIGN_BOARD_H := 0.72


func _make_sign() -> Node3D:
	var sign := Node3D.new()
	sign.name = "Sign"
	var wood := _solid(SIGN_WOOD, 0.95)
	# THE POST HOLDS THE BOARD FROM BELOW (PS4 item 26): it used to run up through the board's
	# middle and stood in front of the price on both faces ("…5 bits"); it stops at the
	# board's bottom edge, just into it.
	var post_h := SIGN_BOARD_Y - SIGN_BOARD_H * 0.5 + 0.04
	var post := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.16, post_h, 0.16)
	pm.material = wood
	post.mesh = pm
	post.position = Vector3(0.0, post_h * 0.5, 0.0)
	sign.add_child(post)
	# A PAPER FACED BOARD LIKE EVERY OTHER SIGN (PT7; playtest 2026-11-05: "signs dont have
	# white bg", dark paint on dark wood, and paint 5 mm off the board that flickered): the
	# coin and the price, both faces, on the same PlaceSign the fingerposts use.
	var board: Node3D = (load("res://world/place_sign.gd") as GDScript).new()
	board.name = "Board"
	sign.add_child(board)
	# A COIN AND A NUMBER, BIG (Fable AAA round 4: "115 bits" was squeezed to 6 px on screen):
	# the coin says bits, so the word goes and the number fills the board.
	board.call("build", "%d" % _clear_cost, PlaceSign.Icon.COIN, 1.7, SIGN_BOARD_H, 0.0, true)
	board.position = Vector3(0.0, SIGN_BOARD_Y, 0.0)
	board.rotation = Vector3(0.0, PI * 0.5, 0.0)
	# OF WHAT (2026-12-31, three strangers: a number on a board, and nopony knew what it bought).
	var what: Node3D = (load("res://world/place_sign.gd") as GDScript).new()
	what.name = "What"
	sign.add_child(what)
	what.call("build", "Plot", PlaceSign.Icon.FENCE, 1.7, 0.6, 0.0, true)
	what.position = Vector3(0.0, SIGN_BOARD_Y + 0.76, 0.0)
	what.rotation = board.rotation
	return sign


func _solid(colour: Color, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = roughness
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return mat
