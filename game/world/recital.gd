extends Node3D
## OCTAVIA'S CANCELED RECITAL (N62 "MORE GAMEPLAY, MORE STORY"; docs/STORY_SPINE.md). A story you
## act in, from Day 5, on the green across from Sunny Acres.
##
## A cello, on the wind. The recital is on again, and her score has blown away: four pages of it
## ride the breeze about the ranch, each playing the bar that is written on it. Run one down in a
## lull, or jump for it in a gust. Every page you bring back, she plays. Then she needs an
## audience, and there are chickens: they run from you, so run them at the chairs. Then you sit
## down (E), and she plays all of it.
## The other chairs are for everypony who could not come: a ribbon on each, in the colors of a
## pony you sent to Sunny Acres. They stay empty. She bows to them, and the applause comes: dozens
## of hooves, from behind Sunny Acres' windowless wall. It stops all at once. A full house.
## AFTER  The stage stays, the chickens keep their seats, and there is a chair more for each pony
##        you send. She plays every dusk, and they never miss an evening.
## If you sent Octavia, the cello stands on the stage alone and the music comes through the wall
## too. Nopony says who is clapping.
##
## State is in the story: rec_pages (bits: whose bar is back), rec_hens (bits: who sits), flags
## rec_met, rec_done, and sent_looks (the colors of those you sent). Everything here is laid out
## again from those.

const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const Critters := preload("res://encounters/critters.gd")
const CellistScript := preload("res://world/cellist.gd")
const Sheet := preload("res://world/score_sheet.gd")
const ChairSit := preload("res://world/chair_sit.gd")
const OpenGround := preload("res://world/open_ground.gd")
const CanonSpots := preload("res://encounters/canon_spots.gd")
const WorldMarkerScript := preload("res://ui/world_marker.gd")
const BarkScript := preload("res://ui/bark.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const WorldStateScript := preload("res://systems/world_state.gd")

const HER := &"octavia"
const STAGE := Vector2(-79.5, 23.0)
## The stage looks at the back wall of Sunny Acres, over the chairs.
const YAW := -2.8
const DECK := 0.4
## Behind that wall.
const WALL := Vector2(-88.8, 2.5)
const FIRST_DAY := 3
const CAST_FROM := 60.0
const CAST_TILL := 80.0
const SEE_FROM := 10.0
const PAY := 80

## The front row, in the stage's frame: x right as you look out from it, z toward the wall.
const YOURS := Vector3(0, 0, 5.4)
const SIT_FROM := 3.5
const HEN_SEATS: Array[Vector3] = [Vector3(-1.2, 0, 5.4), Vector3(1.2, 0, 5.4), Vector3(-2.4, 0, 5.5)]
const HEN_COLORS: Array[Color] = [Color(0.95, 0.89, 0.79), Color(0.62, 0.34, 0.16), Color(0.93, 0.68, 0.3)]
const HEN_FROM: Array[Vector3] = [Vector3(5.5, 0, 10.0), Vector3(-6.0, 0, 6.5), Vector3(6.5, 0, 5.0)]
const HEN_SIZE := 1.0
const SEAT_UP := 0.54
## A hen keeps this near the stage, this far off what stands about, and hops up from this near her chair.
const HEN_ROAM := 14.0
const HEN_ROOM := 0.35
const HOP_FROM := 3.6
## With nopony after them this long, one goes to her chair by herself; the next this much later.
const HEN_WAITS := 40.0
const HEN_NEXT := 15.0
## Everypony else's. The front row's last one, then two rows behind.
const EMPTY: Array[Vector3] = [Vector3(2.4, 0, 5.5), Vector3(-0.6, 0, 7.0), Vector3(0.6, 0, 7.0), Vector3(-1.8, 0, 7.0), Vector3(1.8, 0, 7.0),
	Vector3(0, 0, 8.5), Vector3(-1.2, 0, 8.5), Vector3(1.2, 0, 8.5), Vector3(-2.4, 0, 8.6), Vector3(2.4, 0, 8.6), Vector3(3.0, 0, 7.1), Vector3(-3.0, 0, 7.1)]
## There are never fewer than this, ribbon or not.
const LEAST := 5

## Where each page rides the wind.
const PAGE_FROM: Array[Vector2] = [Vector2(-90.0, 21.0), Vector2(-69.0, 9.0), Vector2(-93.0, -14.0), Vector2(-100.0, 2.0)]
const PAGE_ROAM := 6.5
const PAGE_SIZE := 1.3
const CATCH_FAR := 1.05
const CATCH_HIGH := 0.85
const PIECE := 35.0
const CLAP := 7.6

enum { CLOSED, READY, BUSY, SEAT, HOME }

## Coat and mane.
const COLORS := {
	"aloeblossom": ["f8b0d0", "78d4f8"], "applebloom": ["edf198", "ed405d"], "applejack": ["fbba64", "f9f38a"], "berrypunch": ["dd95f0", "b93587"],
	"bonbon": ["f0f8c8", "365a93"], "braeburn": ["e5e38b", "f6a432"], "caramel": ["f8c860", "624430"], "carrottop": ["f8fc94", "ffb13d"],
	"cheerilee": ["bb5b8d", "edb3c8"], "cloudchaser": ["bab4ec", "b4e8f8"], "cocopommel": ["f5f1d8", "95e5ef"], "derpyhooves": ["bdc3d0", "f9f9ba"],
	"drwhooves": ["baa878", "524226"], "flitter": ["c4c0ec", "58c8c2"], "fluttershy": ["fdf5a9", "f7b9d4"], "lightningdust": ["83e5d0", "c0700a"],
	"limestonepie": ["9094b4", "c0ccc8"], "lotusblossom": ["78d4f8", "f8b0d0"], "lyra": ["88fcd4", "ade9e9"], "mane_allgood": ["efab7b", "f4eca4"],
	"marblepie": ["bdcbc8", "8c929c"], "maudpie": ["b3b5b8", "9484b2"], "milkyway": ["f7e790", "3d75c5"], "minuette": ["80c4e4", "cfd1ec"], "moondancer": ["f4ecc4", "c4424e"],
	"nightlight": ["6097c3", "22386d"], "octavia": ["b5b5ab", "323433"], "pinkiepie": ["edb5cb", "eb458b"], "pokeypierce": ["6094c4", "99b9dd"],
	"rainbowdash": ["9bdbf5", "ee4144"], "rarity": ["f0f2f5", "5e50a0"], "redheart": ["f8fcf8", "e9adad"], "scootaloo": ["f3b560", "bf5d93"],
	"shiningarmor": ["f8fcf8", "305393"], "soarin": ["d2e4ec", "38abed"], "spitfire": ["f0e860", "e57901"], "starlightglimmer": ["eac4f0", "6a328f"],
	"sunsetshimmer": ["f8c852", "db4547"], "sweetiebelle": ["e7ebe5", "ad8cba"], "trixie": ["68b0e2", "b3ddf3"], "twilight": ["d19fe4", "273873"],
	"vinylscratch": ["f8fcda", "2f67c5"],
}


class Page:
	var i := 0
	var node: Node3D
	var at := Vector3.ZERO
	var home := Vector3.ZERO
	var way := 0.0
	var t := 0.0
	var high := 1.3
	var chased := 0.0
	var sing := 0.0
	var spark := 0.0


class Hen:
	var i := 0
	var node: Node3D
	var home := Vector3.ZERO
	var goal := Vector3.INF
	var wait := 0.0
	var ran := 0.0
	var squawk := 0.0
	## Off to her chair by herself, and for how long.
	var going := false
	var went := 0.0
	## The way round what is in front of her: +1 or -1 till she is clear of it.
	var side := 0.0
	var mark: MeshInstance3D


var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
## Pays `n` bits, with the toast (ranch.gd).
var pay := Callable()
var state := CLOSED
var cellist: CellistScript
var _you_sit: SkeletonModifier3D
var pages: Dictionary = {}
var hens: Array[Hen] = []
## The hens in their seats.
var seated: Array[Node3D] = []

var _day := -1
var _phase := -1
var _laid := ""
var _root: Node3D
var _ring: Decal
var _glow: OmniLight3D
var _alone := false
var _doubles: Array = []
var _cues: Node
## Seconds until she next plays to nopony, and until the song she is on is over.
var _call := 3.0
var _song := 0.0
var _dipped := false
var _dip_t := 0.0
var _greeted := false
var _clapped := true
var _todo := 0.0
## Everything that was laid and seen, to tell if it still is; how many ticks in a row it was not.
var _pieces: Array[Node3D] = []
var _broken := 0
var _idle := 0.0
var _ball: PhysicsShapeQueryParameters3D


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "Recital"
	ranch = ranch_
	player = player_
	ground_fn = ground_


# --- the story ------------------------------------------------------------------------------

func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func _flag(id: String) -> bool:
	return _story() != null and bool(_story().call("has_flag", id))


func _set_flag(id: String) -> void:
	_story().call("set_flag", id)


func got() -> int:
	return int(_story().call("get_var", "rec_pages", 0)) & 15


func all_pages() -> bool:
	return got() == 15


func hen_bits() -> int:
	return int(_story().call("get_var", "rec_hens", 0)) & 7


func hen_in(i: int) -> bool:
	return done() or hen_bits() & (1 << i) != 0


func hens_in() -> int:
	return int(hen_in(0)) + int(hen_in(1)) + int(hen_in(2))


func done() -> bool:
	return _flag("rec_done")


func _sent() -> Array:
	return ranch.call("_delivered_named_ids") if ranch.has_method("_delivered_named_ids") else []


func sent_off() -> bool:
	return _sent().any(func(id: Variant) -> bool: return StringName(str(id)) == HER)


## Her colors, as they go on the ribbon: [coat, mane] in hex. [] if she has none to speak of.
static func colors_of(inst: Object) -> Array:
	var id := String(inst.get("data_id"))
	if COLORS.has(id):
		return COLORS[id]
	var stock: Variant = inst.get("stock")
	if stock is Dictionary and PonyLook.is_look_dict(stock):
		var look := PonyLook.from_dict(stock)
		return [look.coat.to_html(false), look.mane.to_html(false)]
	return []


## One has just gone to Sunny Acres (ranch.gd): there will be a chair for her.
static func note_sent(story: Object, inst: Object) -> void:
	var c := colors_of(inst)
	if story == null or c.is_empty():
		return
	var all: Array = (story.call("get_var", "sent_looks", []) as Array).duplicate()
	if all.size() < EMPTY.size():
		all.append(c)
		story.call("set_var", "sent_looks", all)
		# And all there is to know of how she looked, for a picture of her (world/mail_paper.gd).
		var stock: Variant = inst.get("stock")
		if stock is Dictionary and PonyLook.is_look_dict(stock):
			var kept: Dictionary = (story.call("get_var", "sent_stock", {}) as Dictionary).duplicate()
			var look: Dictionary = (stock as Dictionary).duplicate(true)
			look.erase("mark_png")
			kept["%s %s" % c] = look
			story.call("set_var", "sent_stock", kept)


## "coat mane": the whole look of everypony sent that the save has one of. A game from before they were
## kept still has the first it placed and the latest that were homed.
static func sent_records(story: Object) -> Dictionary:
	var out := {}
	var rows: Array = [story.call("get_var", "first_placed", {})]
	rows.append_array(story.call("get_var", "homed", []))
	for r: Variant in rows:
		var inst: Variant = (r as Dictionary).get("inst") if r is Dictionary else null
		var stock: Variant = (inst as Dictionary).get("stock") if inst is Dictionary else null
		if stock is Dictionary and PonyLook.is_look_dict(stock):
			var look := PonyLook.from_dict(stock)
			out["%s %s" % [look.coat.to_html(false), look.mane.to_html(false)]] = stock
	out.merge(story.call("get_var", "sent_stock", {}), true)
	return out


## The colors of everypony sent, oldest first. A game from before they were kept has the named ones
## and the first pony it placed.
static func sent_colors(story: Object, named: Array) -> Array:
	var out: Array = (story.call("get_var", "sent_looks", []) as Array).duplicate()
	for id: Variant in named:
		var c: Array = COLORS.get(str(id), [])
		if not c.is_empty() and not out.any(func(o: Variant) -> bool: return o is Array and str(o[0]) == c[0] and str(o[1]) == c[1]):
			out.append(c)
	var first: Variant = story.call("get_var", "first_placed", {})
	if out.is_empty() and first is Dictionary and (first as Dictionary).get("inst") is Dictionary and not (first["inst"] as Dictionary).is_empty():
		var inst := PonyInstance.from_dict(first["inst"])
		if inst != null and not colors_of(inst).is_empty():
			out.append(colors_of(inst))
	return out


## The ribbons there are.
func ribbons() -> Array:
	return sent_colors(_story(), _sent()).slice(0, EMPTY.size())


## HER BOW FIRST (owner 2026-12-24: "old cutscene lost bow cutscene played randomly"). Nothing of this is there
## till you have met her by the lake (encounters/scenes/octavia_hi.gd), or she is yours, or went to Sunny Acres.
func known() -> bool:
	if _flag(CanonSpots.flag(HER)) or sent_off():
		return true
	return ranch.has_method("_owned_named_ids") \
		and (ranch.call("_owned_named_ids") as Array).any(func(id: Variant) -> bool: return StringName(str(id)) == HER)


## A save from before that is in the middle of it goes on.
func _begun() -> bool:
	return _flag("rec_met") or got() != 0 or hen_bits() != 0 or done()


## Her cello is out: she can not be anywhere else (actors/player/canon_scenes.gd asks).
func cast_out() -> bool:
	return state != CLOSED


## By daylight, and at dusk; once it is over, at dusk.
func _open() -> bool:
	if _day < FIRST_DAY:
		return false
	if done():
		return _phase == WorldStateScript.Phase.DUSK
	return _phase == WorldStateScript.Phase.DAY or _phase == WorldStateScript.Phase.DUSK


func _free() -> bool:
	if player == null or Cinematic.is_playing() or not player.is_on_floor():
		return false
	if ranch.has_method("_free_for_the_end") and not bool(ranch.call("_free_for_the_end")):
		return false
	return true


## The clock's word, a few times a second: the phase and the day (0-based).
func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or player == null or state == BUSY:
		return
	if day < FIRST_DAY:
		if _root != null:
			_strike()
		return
	if not _begun() and not known():
		if _root != null:
			_strike()
		return
	_alone = sent_off()
	var far := _flat(player.global_position, stage_at())
	var want := "%s %s %d" % [done(), _alone, ribbons().size()]
	if want != _laid or _root == null:
		_send_home()
		_lay(true)
		_laid = want
	_mend()
	# On your way here, or the night before: her body is put together ahead (she took 100 to 150 ms on the spot).
	if state == CLOSED and not _alone and far < CAST_FROM + 30.0:
		StageActor.at_hand(&"octavia")
	if _open() and far < CAST_FROM:
		# Never before her body is ready (the first morning, if you wake up beside it: 65 ms).
		if state == CLOSED and (_alone or StageActor.may_stand(&"octavia")):
			_call_cast()
	elif state != CLOSED and (far > CAST_TILL or not _open() and (far > 34.0 or _phase == WorldStateScript.Phase.NIGHT and far > 20.0)):
		_send_home()
	# Always there, every day it is open.
	if state == READY and (cellist == null or not is_instance_valid(cellist)):
		cellist = null
		_send_home()
		_call_cast()
	_double(state != CLOSED and not _alone, far < 45.0)
	_glow.visible = _phase == WorldStateScript.Phase.DUSK and state != CLOSED
	_glow.light_energy = 1.6
	if state != READY or not _open() or not _free():
		return
	if done():
		state = HOME
	elif not _flag("rec_met"):
		if far < SEE_FROM:
			_intro()


# --- places ---------------------------------------------------------------------------------

func _g(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, float(ground_fn.call(x, z)) + up, z)


func stage_at() -> Vector3:
	return _g(STAGE.x, STAGE.y)


## Where the trail goes (as strays.gd guide_at): a page on the wind, then a hen, then her.
func guide_at() -> Vector3:
	var best := stage_at()
	if done() or not _flag("rec_met"):
		return best
	var near := INF
	for p: Page in pages.values():
		if is_instance_valid(p.node) and _flat(player.global_position, p.node.global_position) < near:
			near = _flat(player.global_position, p.node.global_position)
			best = p.node.global_position
	if near == INF:
		for h: Hen in hens:
			if not h.going and is_instance_valid(h.node) and _flat(player.global_position, h.node.global_position) < near:
				near = _flat(player.global_position, h.node.global_position)
				best = h.node.global_position
	return best


func card() -> String:
	if done() or not _flag("rec_met"):
		return ""
	if not all_pages():
		return "Catch the pages"
	return "Chickens, to their chairs" if hens_in() < 3 else ""


## A point in the stage's frame, on the grass or so far over it.
func _s(at: Vector3) -> Vector3:
	var p := Basis(Vector3.UP, YAW) * at
	return _g(STAGE.x + p.x, STAGE.y + p.z, at.y)


## The same, over the deck, which is level.
func _d(at: Vector3) -> Vector3:
	return stage_at() + Vector3(0, DECK, 0) + Basis(Vector3.UP, YAW) * at


func seat_mark() -> Vector3:
	return _s(YOURS + Vector3(0, 0, -0.9))


func _wall(up := 1.5) -> Vector3:
	return _g(WALL.x, WALL.y, up)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _yaw_to(from: Vector3, to: Vector3) -> float:
	var d := to - from
	return atan2(-d.x, -d.z)


# --- the set --------------------------------------------------------------------------------

func _strike() -> void:
	_send_home()
	if _root != null:
		_root.queue_free()
	_root = null
	_laid = ""


func _put(id: StringName, at: Vector3, size := 1.0, yaw := 0.0) -> Node3D:
	var n := GameProps.make(id)
	_root.add_child(n)
	n.global_position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size
	return n


func _solid(at: Vector3, size: Vector3, yaw := YAW) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.PROPS
	b.collision_mask = 0
	var s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	s.shape = box
	b.add_child(s)
	_root.add_child(b)
	b.global_position = at + Vector3(0, size.y * 0.5, 0)
	b.rotation.y = yaw


## `in_two`: the hens in the frame after (all of it in one was 25 ms and more, on the morning it is first there).
func _lay(in_two := false) -> void:
	if _root != null:
		_root.queue_free()
	seated.clear()
	_root = Node3D.new()
	_root.name = "Set"
	add_child(_root)
	_put(&"band_shell", stage_at(), 1.0, YAW)
	_solid(stage_at(), Vector3(4.6, DECK, 3.4))
	_solid(stage_at(), Vector3(6.0, DECK, 1.6))
	_solid(_s(Vector3(0, 0, 2.15)), Vector3(1.7, 0.22, 0.5))
	_solid(_s(Vector3(0, 0, -2.0)), Vector3(5.4, 3.0, 0.7))
	for s: float in [-1.0, 1.0]:
		_put(&"flower_tub", _s(Vector3(2.9 * s, 0, 2.2)), 0.8)
		_put(&"lantern", _d(Vector3(2.35 * s, 0, 0.75)), 1.0, YAW)
	# Lit when she plays at dusk.
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.78, 0.48)
	_glow.light_energy = 0.0
	_glow.omni_range = 7.5
	_glow.shadow_enabled = false
	_glow.visible = false
	_root.add_child(_glow)
	_glow.global_position = _d(Vector3(0, 1.5, 2.6))
	var st := _put(&"music_stand", _d(Vector3(1.15, 0, 0.75)), 1.0, YAW + PI + 0.5)
	st.name = "Stand"
	_leaves()
	_chair(YOURS, []).name = "Yours"
	for i in HEN_SEATS.size():
		_chair(HEN_SEATS[i], []).name = "HenSeat%d" % i
	var bows := ribbons()
	for i in maxi(LEAST, bows.size()):
		_chair(EMPTY[i], bows[i] if i < bows.size() else []).name = "Empty%d" % i
	_pieces.clear()
	for n: Node3D in _root.find_children("*", "Node3D", true, false):
		if n.visible and n != _glow and not String(_root.get_path_to(n)).contains("Leaf"):
			_pieces.append(n)
	if in_two and not preload("res://systems/reader.gd").no_picture:
		var on := _root
		await get_tree().process_frame
		if not is_instance_valid(on) or _root != on:
			return
	for i in 3:
		if hen_in(i):
			_seat_hen(i)
	_broken = 0


## Every piece there and seen, and a hen in each chair that has one.
func whole() -> bool:
	if _root == null or not is_instance_valid(_root) or not _root.is_inside_tree() or not _root.visible:
		return false
	for v: Variant in _pieces:
		if not is_instance_valid(v) or not (v as Node3D).is_inside_tree() or not (v as Node3D).visible:
			return false
	for i in 3:
		if hen_in(i) and not seated.any(func(h: Variant) -> bool: return is_instance_valid(h) and h.visible and h.name == StringName("Hen%d" % i)):
			return false
	return true


## THE SET LOOKS AFTER ITSELF (owner 2026-12-24: "chicks still floating sitting but all other props gone").
## Not in the middle of a scene, somepony's shots may have folded a chair away; else, three looks running.
func _mend() -> void:
	if Cinematic.is_playing() or whole():
		_broken = 0
		return
	_broken += 1
	if _broken < 3:
		return
	print("RECITAL_MEND the set was not whole: laid again")
	_lay()


## A chair that looks at the stage. With her colors, her ribbon is on it.
func _chair(at: Vector3, colors: Array) -> Node3D:
	var yaw := YAW + PI + 0.05 * at.x
	var c := _put(&"recital_chair", _s(at), 1.0, yaw)
	var bow := c.get_node(^"Bow") as Node3D
	bow.visible = not colors.is_empty()
	if colors.is_empty():
		GameProps.tint(c.get_node(^"Cushion") as Node3D, Color(0.98, 0.72, 0.8))
	else:
		GameProps.tint(c.get_node(^"Cushion") as Node3D, Color.html(str(colors[0])))
		GameProps.tint(bow, Color.html(str(colors[1])))
	_solid(_s(at), Vector3(0.5, 0.5, 0.5), yaw)
	return c


## The pages that are back, on her stand.
func _leaves() -> void:
	var st := _root.get_node(^"Stand") as Node3D
	for i in 4:
		var old := st.get_node_or_null("Leaf%d" % i)
		if old != null:
			old.free()
		if got() & (1 << i) == 0:
			continue
		var p := Sheet.make(i)
		st.add_child(p)
		p.name = "Leaf%d" % i
		p.transform = Sheet.on_desk(i)


func _hen(i: int) -> Node3D:
	var h := Critters.chicken(HEN_COLORS[i])
	h.scale = Vector3.ONE * HEN_SIZE
	return h


func _seat_hen(i: int) -> void:
	var h := _hen(i)
	_root.add_child(h)
	h.name = "Hen%d" % i
	h.global_position = _s(HEN_SEATS[i]) + Vector3(0, SEAT_UP, 0)
	h.rotation = Vector3(0, YAW, 0)
	seated.append(h)


# --- the cast -------------------------------------------------------------------------------

func _call_cast() -> void:
	if not Cinematic.is_playing() and not whole():
		_broken = 2
		_mend()
	state = READY
	_call = 2.0
	_song = 0.0
	_todo = 0.0
	_greeted = false
	_clapped = true
	cellist = CellistScript.new()
	add_child(cellist)
	cellist.global_position = _d(Vector3(0, 0, -0.35))
	cellist.rotation.y = YAW + PI
	cellist.build(_alone)
	if done():
		return
	_let_out()


## Whatever is still to be found is out there.
func _let_out() -> void:
	if not _flag("rec_met"):
		return
	for i in 4:
		if got() & (1 << i) == 0 and not pages.has(i):
			var p := Page.new()
			p.i = i
			p.home = _g(PAGE_FROM[i].x, PAGE_FROM[i].y)
			p.at = p.home
			p.way = i * 1.7
			p.t = i * 0.9
			p.sing = 1.0 + i
			p.node = GameProps.make(&"score_page")
			add_child(p.node)
			p.node.scale = Vector3.ONE * PAGE_SIZE
			p.node.global_position = p.at + Vector3(0, p.high, 0)
			pages[i] = p
	if all_pages() and hens.is_empty() and hens_in() < 3:
		_idle = 0.0
		# The day they were let out. From the next on they know their way (and in a save from before this).
		var since := int(_story().call("get_var", "rec_hens_day", -1))
		if since < 0:
			since = _day if hen_bits() == 0 else _day - 1
			_story().call("set_var", "rec_hens_day", since)
		for i in 3:
			if hen_in(i):
				continue
			var h := Hen.new()
			h.i = i
			h.home = _s(HEN_FROM[i])
			h.node = _hen(i)
			add_child(h.node)
			h.node.global_position = h.home
			h.node.rotation.y = i * 2.0
			h.going = _day > since
			h.mark = _hen_mark()
			hens.append(h)


func _send_home() -> void:
	state = CLOSED
	for p: Page in pages.values():
		if is_instance_valid(p.node):
			p.node.queue_free()
	pages.clear()
	for h in hens:
		if is_instance_valid(h.mark):
			h.mark.queue_free()
		if is_instance_valid(h.node) and h.node.get_parent() == self:
			h.node.queue_free()
	hens.clear()
	if _ring != null:
		_ring.queue_free()
		_ring = null
	if cellist != null:
		cellist.queue_free()
		cellist = null
	_new_cues()
	_quiet(false)
	_double(false)


## One of her: while she is on the stage, the one in your pen or on your line is away, if you are `near`; and
## the one at her spot by the lake, however far.
func _double(on: bool, near := true) -> void:
	if on and not near:
		for e: Array in _doubles.duplicate():
			if is_instance_valid(e[0]) and not (e[0] as Node).has_meta(&"canon_id"):
				StageActor.bring_back(e[0])
				_doubles.erase(e)
	if not on:
		for e: Array in _doubles:
			if is_instance_valid(e[0]):
				StageActor.bring_back(e[0])
		_doubles.clear()
		return
	for n: Node in get_tree().get_nodes_in_group(&"pony_body"):
		var p := n as Pony
		if p == null or p.get_data() == null or StringName(p.get_data().id) != HER or p.is_stock():
			continue
		if not near and not p.has_meta(&"canon_id"):
			continue
		if _doubles.any(func(e: Array) -> bool: return is_instance_valid(e[0]) and e[0] == p):
			continue
		_doubles.append([p])
		StageActor.put_away(p)


# --- every frame ----------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _root == null or player == null or _story() == null:
		return
	# Somepony else's scene: she is not in the back of it.
	var out := not Cinematic.is_playing() or state == BUSY
	if cellist != null and cellist.visible != out and state != BUSY:
		cellist.visible = out
	for h in hens:
		_show_mark(h, not Cinematic.is_playing() and state == READY)
	if Cinematic.is_playing() or state == CLOSED or state == BUSY:
		return
	if _dip_t > 0.0:
		_dip_t -= delta
		if _dip_t <= 0.0:
			_quiet(false)
	if _song > 0.0:
		_song -= delta
		if _song <= 0.0 and cellist != null:
			cellist.play(false)
	if state == HOME:
		_evening(delta)
		return
	if done():
		return
	if not _flag("rec_met"):
		_call -= delta
		if _call <= 0.0:
			_call = 9.0
			_phrase(randi() % 4)
		return
	for p: Page in pages.values():
		_ride(p, delta)
	for h in hens.duplicate():
		_run_hen(h, delta)
	_lonely(delta)
	if state == READY and _free():
		_next_up(delta)


## The next thing there is to do, once the last is done.
func _next_up(delta: float) -> void:
	var near := _flat(player.global_position, stage_at()) < 24.0
	if all_pages() and hens.is_empty() and hens_in() < 3:
		# Her last bar first.
		_todo += delta
		if _todo > 3.9 and near:
			_todo = 0.0
			_audience()
	elif all_pages() and hens_in() >= 3:
		_todo += delta
		if _todo > 1.3 and near:
			_todo = 0.0
			_be_seated()


# --- her score ------------------------------------------------------------------------------

## A page on the wind: round and round, up in a gust and down in a lull, and away from you, less
## and less.
func _ride(p: Page, delta: float) -> void:
	p.t += delta
	var gust := 0.5 + 0.5 * sin(p.t * 1.9)
	var d := p.at - player.global_position
	d.y = 0.0
	var far := d.length()
	var turn := 0.9 + 0.5 * sin(p.t * 0.6 + p.i)
	var speed := 1.3
	if far < 7.0:
		p.chased += delta
		speed = lerpf(4.9, 2.2, clampf(p.chased / 13.0, 0.0, 1.0)) * (0.75 + 0.25 * gust)
		var away := atan2(d.x, d.z) + 0.95 * sin(p.t * 1.3)
		if _flat(p.at, p.home) < PAGE_ROAM:
			p.way = lerp_angle(p.way, away, clampf(delta * 4.0, 0.0, 1.0))
	else:
		p.way += turn * delta
	var home := p.home - p.at
	home.y = 0.0
	if home.length() > PAGE_ROAM:
		p.way = lerp_angle(p.way, atan2(home.x, home.z), clampf(delta * 5.0, 0.0, 1.0))
	p.at += Vector3(sin(p.way), 0, cos(p.way)) * speed * delta
	p.high = lerpf(p.high, lerpf(0.75, 2.3, gust), clampf(delta * 3.0, 0.0, 1.0))
	p.at.y = float(ground_fn.call(p.at.x, p.at.z))
	var up := p.at + Vector3(0, p.high, 0)
	p.node.global_position = up
	p.node.rotation = Vector3(0.5 * sin(p.t * 2.3), p.node.rotation.y + delta * (0.8 + speed * 0.35), 0.4 * sin(p.t * 1.7 + 1.0))
	p.spark -= delta
	if p.spark <= 0.0:
		p.spark = 0.35
		_star(up + Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), 0.0), 0.22, Color(1.0, 0.93, 0.65), &"star", 0.9)
	# What is written on it.
	p.sing -= delta
	if p.sing <= 0.0 and far < 40.0:
		p.sing = 7.5
		_snd("page%d" % (p.i + 1), up, -9.0, 9.0, p.node)
		_notes(p.node, 5)
	if far < CATCH_FAR and absf(up.y - player.global_position.y - 0.75) < CATCH_HIGH:
		_catch(p)


func _catch(p: Page) -> void:
	pages.erase(p.i)
	_story().call("set_var", "rec_pages", got() | (1 << p.i))
	_snd("flutter", p.node.global_position, 0.0, 9.0)
	SceneSound.play(self, &"party_pop", -14.0)
	_twinkle(p.node.global_position, 9, 0.9, Color(1.0, 0.85, 0.3))
	# Home, to her stand.
	var from := p.node.global_position
	var to := _d(Vector3(1.15, 1.3, 0.75))
	var n := p.node
	var tw := n.create_tween()
	tw.tween_method(func(k: float) -> void:
		n.global_position = from.lerp(to, k) + Vector3(0, sin(PI * k) * 3.0, 0)
		n.scale = Vector3.ONE * lerpf(PAGE_SIZE, 0.62, k), 0.0, 1.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		n.queue_free()
		if _root != null and is_instance_valid(_root):
			_leaves()
		if state == READY:
			_phrase(p.i, 0.0))
	_todo = 0.0


## A bar of it, from the stage; or, if she has gone, from where she is.
func _phrase(i: int, db := -3.0) -> void:
	_quiet(true)
	_dip_t = 4.6
	_from_her("page%d" % (i + 1), db)
	if cellist != null and not _alone:
		cellist.play(true)
		_song = 3.5
		if _flag("rec_met"):
			BarkScript.pop(cellist.her, "Ah. The good part.")


func _from_her(id: String, db: float) -> AudioStreamPlayer3D:
	if _alone:
		return _snd(id + "_in", _wall(), db + 3.0, 16.0)
	return _snd(id, _d(Vector3(0, 1.0, 0.3)), db, 14.0)


## The notes go up from whatever is playing.
func _notes(on: Node3D, n: int) -> void:
	for k in n:
		var tw := on.create_tween()
		tw.tween_interval(0.6 * k)
		tw.tween_callback(func() -> void:
			var m := GameProps.make(&"note")
			add_child(m)
			var a := on.global_position + Vector3(randf_range(-0.4, 0.4), 0.45, randf_range(-0.4, 0.4))
			m.global_position = a
			m.scale = Vector3.ONE * 0.05
			var up := m.create_tween()
			up.tween_property(m, "scale", Vector3.ONE * 0.55, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			up.parallel().tween_property(m, "global_position", a + Vector3(randf_range(-0.3, 0.3), 1.1, 0), 1.5)
			up.parallel().tween_property(m, "rotation:y", 2.5, 1.5)
			up.tween_property(m, "scale", Vector3.ONE * 0.02, 0.2)
			up.tween_callback(m.queue_free))


# --- an audience ----------------------------------------------------------------------------

## A hen potters about; near you, she runs, and more and more to the chairs. Left alone long enough, she goes
## there herself.
func _run_hen(h: Hen, delta: float) -> void:
	if h.node.get_parent() != self:
		return
	var at := h.node.global_position
	var seat := _s(HEN_SEATS[h.i])
	var from_you := at - player.global_position
	from_you.y = 0.0
	var far := from_you.length()
	h.squawk -= delta
	var speed := 0.0
	var dir := Vector3.ZERO
	if (far < 6.0 or h.going) and _flat(at, seat) < HOP_FROM:
		_hop_up(h, seat)
		return
	var to := ((seat - at) * Vector3(1, 0, 1)).normalized()
	if far < 4.2:
		h.ran += delta
		var away := from_you.normalized() if far > 0.05 else to
		dir = away + to * (0.75 + 0.12 * h.ran)
		# You are between her and the chairs: round you.
		if dir.length() < 0.5:
			dir = away.cross(Vector3.UP)
		dir = dir.normalized()
		speed = lerpf(5.0, 3.0, clampf((far - 1.5) / 2.7, 0.0, 1.0))
		h.goal = Vector3.INF
		h.wait = 0.6
		if h.squawk <= 0.0:
			h.squawk = randf_range(1.2, 2.0)
			_snd("cluck", at, -2.0, 8.0)
	elif h.going:
		dir = to
		speed = 1.7
	else:
		h.wait -= delta
		if h.wait <= 0.0:
			h.wait = randf_range(1.6, 3.4)
			var c := h.home if _flat(at, h.home) > 5.0 and _flat(at, stage_at()) > HEN_ROAM - 1.5 else at
			h.goal = _g(c.x + randf_range(-1.5, 1.5), c.z + randf_range(-1.5, 1.5))
		if h.goal != Vector3.INF and _flat(at, h.goal) > 0.15:
			dir = ((h.goal - at) * Vector3(1, 0, 1)).normalized()
			speed = 0.7
	# You can hear where she is, the last one most of all.
	if h.squawk <= 0.0:
		h.squawk = randf_range(2.2, 3.0) if hens.size() == 1 else randf_range(3.5, 5.5)
		_snd("cluck", at, -3.0, 14.0)
	if h.going:
		h.went += delta
		# Whatever is in her way: over it.
		if h.went > 25.0:
			_hop_up(h, seat)
			return
	if speed <= 0.0:
		return
	var way := _way_round(h, at, dir)
	if way == Vector3.ZERO:
		return
	var next := at + way * speed * delta
	h.node.global_position = _g(next.x, next.z)
	h.node.rotation.y = lerp_angle(h.node.rotation.y, atan2(-way.x, -way.z), clampf(delta * 10.0, 0.0, 1.0))


## The way nearest to `dir` that she can go: along a wall, a pond or a fence and not through it. Zero if there
## is none.
func _way_round(h: Hen, at: Vector3, dir: Vector3) -> Vector3:
	if _hen_may(at, at + dir * 0.45):
		h.side = 0.0
		return dir
	var sides: Array = [1.0, -1.0] if h.side == 0.0 else [h.side, -h.side]
	for s: float in sides:
		for k in range(1, 8):
			var d := dir.rotated(Vector3.UP, s * k * 0.39)
			if _hen_may(at, at + d * 0.45):
				h.side = s
				return d
	return Vector3.ZERO


## May she step from `at` to `p`? Not through the stage, not far off, not into what is drawn there (OpenGround)
## or what you have built since (the physics). One who is in the wrong place already may go where it is better.
func _hen_may(at: Vector3, p: Vector3) -> bool:
	var d := _flat(p, stage_at())
	if d < 3.4 and d < _flat(at, stage_at()):
		return false
	if d > HEN_ROAM and d > _flat(at, stage_at()):
		return false
	var room := OpenGround.room(p.x, p.z)
	if room < HEN_ROOM and room <= OpenGround.room(at.x, at.z):
		return false
	return not _in_something(p) or _in_something(at)


func _in_something(p: Vector3) -> bool:
	if _ball == null:
		_ball = PhysicsShapeQueryParameters3D.new()
		var s := SphereShape3D.new()
		s.radius = 0.2
		_ball.shape = s
		_ball.collision_mask = LayersScript.PONY_BARRIER
	_ball.transform = Transform3D(Basis.IDENTITY, _g(p.x, p.z, 0.4))
	return not get_world_3d().direct_space_state.intersect_shape(_ball, 1).is_empty()


## Nopony is after them: the one nearest her chair has had enough of waiting.
func _lonely(delta: float) -> void:
	if hens.is_empty() or state != READY:
		return
	for h in hens:
		if h.ran > HEN_WAITS:
			h.going = true
		if h.going or _flat(h.node.global_position, player.global_position) < 4.2:
			_idle = minf(_idle, HEN_WAITS - HEN_NEXT)
			return
	_idle += delta
	if _idle < HEN_WAITS:
		return
	_idle = HEN_WAITS - HEN_NEXT
	var best: Hen = null
	for h in hens:
		if best == null or _flat(h.node.global_position, _s(HEN_SEATS[h.i])) < _flat(best.node.global_position, _s(HEN_SEATS[best.i])):
			best = h
	best.going = true


## Over a hen still to be found, to be seen from anywhere on the green.
func _hen_mark() -> MeshInstance3D:
	var q := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.6
	q.mesh = quad
	q.material_override = WorldMarkerScript.material(IconSet.texture("star", 128, false))
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	q.top_level = true
	return q


func _show_mark(h: Hen, on: bool) -> void:
	if not is_instance_valid(h.mark) or not is_instance_valid(h.node):
		return
	h.mark.visible = on
	var at := h.node.global_position
	var k := clampf(_flat(at, player.global_position) / 9.0, 1.0, 4.0)
	h.mark.scale = Vector3.ONE * k
	h.mark.global_position = at + Vector3(0, 0.8 + 0.3 * k + 0.06 * sin(Time.get_ticks_msec() * 0.004 + h.i), 0)


func _hop_up(h: Hen, seat: Vector3) -> void:
	var i := h.i
	var n := h.node
	hens.erase(h)
	if is_instance_valid(h.mark):
		h.mark.queue_free()
	_story().call("set_var", "rec_hens", hen_bits() | (1 << i))
	n.reparent(_root)
	var from := n.global_position
	var to := seat + Vector3(0, SEAT_UP, 0)
	_snd("cluck", from, 0.0, 9.0)
	var tw := n.create_tween()
	var way := _flat(from, to)
	tw.tween_method(func(k: float) -> void:
		n.global_position = from.lerp(to, k) + Vector3(0, sin(PI * k) * (0.7 + 0.12 * way), 0), 0.0, 1.0, 0.4 + 0.06 * way)
	tw.tween_callback(func() -> void:
		_twinkle(to + Vector3(0, 0.4, 0), 6, 0.5, Color(1.0, 0.9, 0.5))
		n.create_tween().tween_property(n, "rotation:y", YAW, 0.35))
	n.name = "Hen%d" % i
	seated.append(n)
	_todo = 0.0


# --- cameras --------------------------------------------------------------------------------

## The score, under her.
func _quiet(on: bool) -> void:
	if _dipped == on:
		return
	_dipped = on
	if ranch != null and ranch.has_method("_music_dip"):
		ranch.call("_music_dip", on)


## Play `shots` with the set clear; true if it was skipped. `with_you`: you are in it.
func _film(shots: Array, at: Vector3, with_you := false) -> bool:
	var cams: Array[Vector3] = []
	for s: Dictionary in shots:
		for k: String in ["from", "to"]:
			if s.get(k) is Vector3:
				cams.append(s[k])
	var hidden := StageActor.clear_set(ranch, at, 24.0)
	hidden.append_array(StageActor.clear_view(ranch, cams, at + Vector3(0, 0.8, 0), [self, player]))
	_dip_t = 0.0
	_quiet(true)
	var first: Callable = shots[0].get("call", Callable())
	shots[0]["call"] = func() -> void:
		player.visible = with_you
		if first.is_valid():
			first.call()
	var skipped: bool = await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	_new_cues()
	player.visible = true
	StageActor.restore_set(hidden)
	_quiet(false)
	return skipped


func _stand_player(at: Vector3, toward: Vector3, up := 0.05) -> void:
	at.y = float(ground_fn.call(at.x, at.z)) + up
	player.global_position = at
	player.velocity = Vector3.ZERO
	var yaw := _yaw_to(at, toward)
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation.y = yaw
	if player.has_method("reset_tick_blend"):
		player.call("reset_tick_blend")
	var rig := player.get_node_or_null(^"CameraPivot/CameraRig")
	if rig != null and rig.has_method("reset_look"):
		rig.call("reset_look", yaw)


## On something of the set, so a scene that is over takes its cues and its music with it.
func _after(secs: float, f: Callable) -> void:
	var tw := _cues.create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(f)


func _new_cues() -> void:
	if _cues != null and is_instance_valid(_cues):
		_cues.free()
	_cues = Node.new()
	add_child(_cues)


## The hall's own sound, for a scene: the same wherever the camera is.
func _hall(id: String, db := 0.0) -> void:
	var s := _stream(id)
	if s == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	_cues.add_child(p)
	p.play()


## Her voice for it: assets/audio/voice/proof/octavia/rec_<take>.wav.
func _line(take: String, text: String) -> void:
	if cellist != null and cellist.her != null:
		cellist.her.speak("octavia/rec_" + take, text, Cinematic.shared(get_tree()))


## Her face, from a little to one side: `side` right of her as you look at her, `back` away.
func _face_shot(side: float, back: float, secs: float, call: Callable) -> Dictionary:
	return {"time": secs, "fov": 34.0, "dof": "look", "ease": "hold",
		"setup": func() -> Dictionary:
			var f := cellist.her.face_point()
			var b := Basis(Vector3.UP, YAW)
			return {"from": f + b * Vector3(side, 0.08, back), "look": f + b * Vector3(side * -0.06, 0.1, 0)},
		"call": call}


# --- hello ----------------------------------------------------------------------------------

func _intro() -> void:
	state = BUSY
	_set_flag("rec_met")
	_new_cues()
	if cellist != null:
		cellist.play(false)
		_song = 0.0
	var shots: Array = [
		{"from": _s(Vector3(-4.6, 1.7, 10.4)), "to": _s(Vector3(-3.4, 1.5, 8.6)), "look": _s(Vector3(0.2, 1.4, 0)), "time": 3.4, "fov": 44.0,
			"call": func() -> void:
				if _alone:
					_hall("page1_in", 0.0)}]
	if not _alone:
		shots.append(_face_shot(0.8, 2.7, 3.2, func() -> void:
			cellist.her.express(&"deadpan_warm", 0.1)
			_after(0.4, func() -> void: _line("on", "The recital is on again."))))
	# There it goes.
	var fly := _s(Vector3(1.2, 0, 1.6))
	shots.append({"from": _s(Vector3(-1.6, 1.5, 4.6)), "to": _s(Vector3(-1.3, 1.7, 5.4)), "look": _d(Vector3(1.0, 1.2, 0.7)), "look_to": _s(Vector3(5.0, 3.6, 1.0)), "time": 3.4, "fov": 46.0, "ease": "linear",
		"call": func() -> void:
			_snd("flutter", fly, 2.0, 12.0)
			for k in 4:
				_blow(k)})
	if not _alone:
		shots.append(_face_shot(-1.1, 2.6, 3.8, func() -> void:
			cellist.her.express(&"deadpan", 0.1)
			_after(0.7, func() -> void: _line("score", "My score has left without me."))))
	else:
		shots.append({"from": _s(Vector3(0.6, 1.3, 3.4)), "to": _s(Vector3(0.5, 1.3, 3.0)), "look": _d(Vector3(0, 0.95, 0)), "time": 3.4, "fov": 38.0, "dof": "look",
			"call": func() -> void: _after(0.5, func() -> void: _hall("page2_in", 0.0))})
	await _film(shots, stage_at())
	if cellist != null and cellist.her != null:
		cellist.her.express(&"deadpan")
	state = READY
	_let_out()


## A page off the stand and away.
func _blow(k: int) -> void:
	var n := GameProps.make(&"score_page")
	_cues.add_child(n)
	var from := _d(Vector3(1.15, 1.25, 0.75))
	var to := _s(Vector3(7.5 + k, 3.4 + 0.9 * k, 3.0 - 2.2 * k))
	n.global_position = from
	n.scale = Vector3.ONE * 0.7
	var tw := n.create_tween()
	tw.tween_interval(0.25 + 0.4 * k)
	tw.tween_method(func(u: float) -> void:
		n.global_position = from.lerp(to, u * u * 0.6 + u * 0.4) + Vector3(0, sin(u * 7.0 + k) * 0.35 * u, 0)
		n.rotation = Vector3(u * 5.0 + k, u * 7.0, sin(u * 9.0) * 0.8)
		n.scale = Vector3.ONE * lerpf(0.7, 1.0, u), 0.0, 1.0, 2.3)


# --- an audience ----------------------------------------------------------------------------

func _audience() -> void:
	state = BUSY
	_new_cues()
	cellist.play(false)
	_let_out()
	var shots: Array = []
	if not _alone:
		shots.append(_face_shot(0.9, 2.6, 3.6, func() -> void:
			cellist.her.express(&"deadpan_warm", 0.1)
			_after(0.4, func() -> void: _line("audience", "Now we only need an audience."))))
	if not hens.is_empty():
		var h := hens[0].node
		var at := h.global_position
		var way := ((_s(YOURS) - at) * Vector3(1, 0, 1)).normalized()
		shots.append({"from": at + way * 2.6 + Vector3(0, 0.75, 0), "to": at + way * 2.1 + Vector3(0, 0.6, 0), "look": at + Vector3(0, 0.38, 0), "time": 3.0, "fov": 40.0, "dof": "look",
			"call": func() -> void:
				h.rotation.y = _yaw_to(at, at + way) + 0.5
				_after(1.1, func() -> void:
					h.create_tween().tween_property(h, "rotation:y", _yaw_to(at, at + way), 0.15)
					_snd("cluck", at, 2.0, 12.0))})
	await _film(shots, stage_at())
	if cellist != null and cellist.her != null:
		cellist.her.express(&"deadpan")
	state = READY


## They are in their seats. There is one left.
func _be_seated() -> void:
	state = BUSY
	_new_cues()
	cellist.play(false)
	var row := _s(Vector3(-0.8, 0.7, 5.4))
	var shots: Array = [
		{"from": _s(Vector3(0.6, 1.15, 2.7)), "to": _s(Vector3(0.3, 1.05, 3.1)), "look": row, "time": 2.8, "fov": 46.0,
			"call": func() -> void: _after(1.3, func() -> void: _snd("cluck", row, 2.0, 12.0))}]
	if not _alone:
		shots.append(_face_shot(-0.9, 2.6, 3.0, func() -> void:
			cellist.her.express(&"deadpan", 0.0)
			_after(0.7, func() -> void: _line("chickens", "Chickens. Very well."))))
	await _film(shots, stage_at())
	state = SEAT
	if cellist != null and cellist.her != null:
		cellist.her.express(&"deadpan_warm")
		BarkScript.pop(cellist.her, "Please be seated.")
	_ring = GroundCue.make(Color(1.0, 0.8, 0.35), 0.9, 1.1)
	_root.add_child(_ring)
	_ring.global_position = _s(YOURS)


## What E does here: "sit down", or "".
func offer(from: Vector3) -> String:
	if state != SEAT or Cinematic.is_playing():
		return ""
	# (2.8 before: between the chair and the stage you stood at 2.81, and E said nothing. recital_film.gd, 2026-12-27.)
	return "sit down" if _flat(from, _s(YOURS)) < SIT_FROM else ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	_recital()
	return true


# --- the recital ----------------------------------------------------------------------------

func _recital() -> void:
	state = BUSY
	_set_flag("rec_done")
	_story().call("owe", "recital", PAY)
	_new_cues()
	if _ring != null:
		_ring.queue_free()
		_ring = null
	var seat := _s(YOURS)
	_stand_player(seat, stage_at(), 0.0)
	_sit_you()
	var shots: Array = [
		# You, and the rest of the front row.
		{"from": _s(Vector3(2.2, 1.9, 10.6)), "to": _s(Vector3(1.8, 1.8, 9.8)), "look": _s(Vector3(-0.2, 1.3, 1.5)), "time": 3.4, "fov": 44.0}]
	if not _alone:
		shots.append(_face_shot(0.7, 2.7, 4.2, func() -> void:
			cellist.her.express(&"deadpan_warm", 0.1)
			_after(0.5, func() -> void: _line("for", "For everypony who could not come."))))
	shots.append_array(_playing())
	shots.append_array(_clapping())
	await _film(shots, _s(Vector3(0, 0, 3.0)), true)
	_settle()


## Down on your chair, till it is over (2026-12-24: you stood on it).
func _sit_you() -> void:
	_rise_you()
	_you_sit = ChairSit.sit(player, SEAT_UP)


func _rise_you() -> void:
	if _you_sit != null and is_instance_valid(_you_sit):
		_you_sit.call("rise")
	_you_sit = null


## Thirty-five seconds of "Octavia's Overture".
func _playing() -> Array:
	# From behind the last of the ribbons.
	var back := 10.9 if ribbons().size() > 4 else 9.4
	# The bow on the strings, and her over it; or, with nopony at them, where it is coming from.
	var close := {"from": _d(Vector3(1.35, 1.2, 2.3)), "to": _d(Vector3(1.15, 1.25, 2.1)), "look": _d(Vector3(0.0, 1.66, 0.2)), "time": 4.4, "fov": 43.0, "dof": "look"}
	if _alone:
		close = {"from": _s(Vector3(0.7, 1.6, 9.6)), "to": _s(Vector3(0.7, 1.7, 10.4)), "look": _wall(1.9), "time": 4.4, "fov": 44.0, "ease": "linear"}
	return [
		{"from": _s(Vector3(-3.0, 1.7, 4.3)), "to": _s(Vector3(-1.0, 1.8, 4.9)), "look": _d(Vector3(0, 1.42, 0)), "time": 6.0, "fov": 44.0, "ease": "linear",
			"call": func() -> void:
				_hall("piece_in" if _alone else "piece", -1.0)
				if not _alone:
					cellist.play(true)
					_notes(cellist.cello, 9)},
		close,
		# The front row is moved.
		{"from": _s(Vector3(0.9, 1.75, 1.2)), "to": _s(Vector3(-0.4, 1.7, 1.5)), "look": _s(Vector3(-0.45, 1.35, 5.4)), "time": 5.0, "fov": 46.0, "ease": "linear",
			"call": func() -> void:
				for i in seated.size():
					_sway(seated[i], i)},
		# Everypony else's chairs.
		{"from": _s(Vector3(4.4, 1.3, back)), "to": _s(Vector3(1.9, 1.6, back)), "look": _s(Vector3(2.2, 1.05, 6.6)), "look_to": _s(Vector3(0.5, 1.25, 3.0)), "with_you": true, "time": 6.5, "fov": 42.0, "ease": "linear"},
		# What she sees, as the beat drops (21.9 s in: 6 + 4.4 + 5 + 6.5).
		{"from": _d(Vector3(1.3, 1.9, -1.3)), "to": _d(Vector3(1.15, 1.85, -1.0)), "look": _s(Vector3(-0.3, 0.9, 7.0)), "with_you": true, "time": 6.9, "fov": 50.0, "ease": "linear",
			"call": func() -> void: cellist.bowing = 2.0},
		{"from": _d(Vector3(0.2, 1.75, 4.2)), "to": _d(Vector3(-0.3, 1.85, 3.3)), "look": _d(Vector3(-0.02, 1.0 if _alone else 1.72, 0.0)), "time": 6.0, "fov": 38.0,
			"call": func() -> void:
				if not _alone:
					# The last chord, and she lets it ring.
					cellist.create_tween().tween_property(cellist, "bowing", 0.3, 0.6).set_delay(4.0)}]


## The house comes down.
func _clapping() -> Array:
	var shots: Array = [
		# Not a sound. She bows to the chairs.
		{"from": _s(Vector3(-3.5, 1.8, 4.2)), "to": _s(Vector3(-3.1, 1.7, 3.9)), "look": _d(Vector3(0.3, 0.95, 0.1)), "time": 3.6, "fov": 42.0,
			"call": func() -> void:
				if _alone:
					return
				cellist.play(false)
				cellist.bowing = 1.0
				_after(0.8, func() -> void:
					var tw := cellist.create_tween()
					tw.tween_property(cellist, "bend", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
					tw.tween_interval(1.0)
					tw.tween_property(cellist, "bend", 0.0, 0.8).set_trans(Tween.TRANS_SINE))},
		# Then all of it, from over there.
		{"from": _s(Vector3(-0.75, 1.95, 1.7)), "to": _s(Vector3(-0.75, 1.9, 2.2)), "look": _wall(2.1), "time": 3.4, "fov": 48.0, "ease": "linear",
			"call": func() -> void:
				_after(0.5, func() -> void: _hall("applause", -3.0))
				_after(1.3, func() -> void:
					for h in seated:
						if not is_instance_valid(h):
							continue
						var tw := h.create_tween()
						tw.tween_property(h, "rotation:y", YAW + PI, 0.18))},
		{"from": _s(Vector3(0.7, 1.7, 10.4)), "to": _s(Vector3(0.4, 1.8, 12.6)), "look": _wall(1.9), "time": 4.7, "fov": 44.0, "ease": "linear",
			"call": func() -> void: player.visible = false}]
	# It stops as this one starts.
	if not _alone:
		shots.append(_face_shot(0.5, 2.9, 5.4, func() -> void:
			cellist.her.express(&"deadpan_warm", 0.0)
			cellist.her.acting.blinks = false
			_after(1.7, func() -> void: cellist.her.acting.blink())
			_after(2.2, func() -> void:
				cellist.her.express(&"happy", 0.6)
				_line("full", "A full house."))))
	else:
		shots.append({"from": _s(Vector3(1.0, 1.5, 5.0)), "to": _s(Vector3(0.7, 1.5, 4.2)), "look": _d(Vector3(0, 0.95, 0)), "time": 4.6, "fov": 38.0, "ease": "linear"})
	return shots


## A hen, taken with it.
func _sway(h: Node3D, i: int) -> void:
	var tw := _cues.create_tween()
	tw.tween_method(func(k: float) -> void:
		if is_instance_valid(h):
			h.rotation.z = 0.16 * sin(k * 2.1 + i * 0.4) * minf(k, 1.0), 0.0, 24.0, 24.0)


## However it ended: laid out as it will be from now on, and you are up out of your chair.
func _settle() -> void:
	_rise_you()
	_send_home()
	_lay()
	_laid = "%s %s %d" % [done(), _alone, ribbons().size()]
	_stand_player(_s(Vector3(0.0, 0, 4.3)), stage_at())
	if pay.is_valid():
		pay.call(PAY)
	_story().call("owe", "recital", 0)
	# She stays, with her cello, until you go.
	_call_cast()
	if cellist != null and cellist.her != null:
		cellist.her.express(&"happy")


# --- every evening after --------------------------------------------------------------------

## She plays, all of it; they clap; it stops. Then she plays it again.
func _evening(delta: float) -> void:
	var near := _flat(player.global_position, stage_at())
	_quiet(near < 32.0)
	_call -= delta
	if _song <= 0.0 and not _clapped:
		_clapped = true
		_call = CLAP + 7.0
		_snd("applause", _wall(), 2.0, 13.0)
	elif _call <= 0.0 and _open():
		_song = PIECE
		_call = PIECE + 1.0
		_clapped = false
		_from_her("piece", 0.0)
		if cellist != null and not _alone:
			cellist.play(true)
			_notes(cellist.cello, 24)
	if not _greeted and near < 9.0 and _clapped and _call < CLAP + 5.0 and _call > 1.0 and cellist != null and cellist.her != null and _song <= 0.0:
		_greeted = true
		BarkScript.pop(cellist.her, "They never miss an evening.", 3.2)


# --- sounds, sparkle ------------------------------------------------------------------------

static func _stream(id: String) -> AudioStream:
	for ext: String in ["ogg", "wav"]:
		var path := "res://assets/audio/scenes/recital/%s.%s" % [id, ext]
		if ResourceLoader.exists(path):
			return load(path) as AudioStream
	return null


func _snd(id: String, at: Vector3, db := 0.0, reach := 8.0, on: Node3D = null) -> AudioStreamPlayer3D:
	var s := _stream(id)
	if s == null:
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = db
	p.unit_size = reach
	p.max_distance = 90.0
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	# Her songs go when she does.
	(on if on != null else (_cues if _cues != null else self)).add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()
	return p


func _star(at: Vector3, size: float, c: Color, kind := &"star", secs := 0.6) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = GroundCue.picture(kind)
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.transparent = true
	s.modulate = c
	s.pixel_size = size / float(GroundCue.SIZE)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	s.global_position = at
	var tw := s.create_tween()
	tw.tween_interval(secs * 0.6)
	tw.tween_property(s, "scale", Vector3.ONE * 0.05, secs * 0.4)
	tw.tween_callback(s.queue_free)
	return s


func _twinkle(at: Vector3, n: int, reach: float, c: Color) -> void:
	for i in n:
		var a := TAU * i / n
		var s := _star(at, 0.32, c.lightened(0.35 if i % 2 else 0.0))
		s.create_tween().tween_property(s, "global_position", at + Vector3(cos(a), sin(a) * 0.8 + 0.25, sin(a * 2.0) * 0.4) * reach, 0.5) \
			.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
