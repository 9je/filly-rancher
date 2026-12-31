extends "res://world/valley_place.gd"
## ZAP APPLES (docs/AREA_EVERFREE.md): why you go back into the wood when everything in it has been found.
##
## "Family Appreciation Day" (mlp.fandom.com gallery, looked at 2026-12-29). Crooked plum-dark trees under a whirling gray sky; round
## heads of near-black leaves; pale teal five-pointed stars all over them; teal lightning crackling round a crown; then broad bands of
## rainbow from tree to tree, and on every tree apples striped red, orange, yellow, green, blue and violet, with a jagged bolt for a
## stem. What is not picked by the end of it is gone in a puff. In the old picture (brown, like a photograph) a filly with a long plait
## and a checked saddlebag finds the first of them in here, a wolf of sticks on both sides of her and one at her tail, and at home she
## bangs two cooking pots together and they flinch. Bunny suits are worn, and hopping is taken very seriously.
## "Spike at Your Service": knock a timberwolf to bits and the bits may come back as one big one.
##
## YOU PRESS E AT THE BASKET, near the way in. For a hundred seconds lightning goes for one tree after another. A rainbow stands from
## that tree to the basket, and gets thinner till the apples are gone: that is the clock. Buck the tree, carry them on your back, and
## only what is in the basket counts. The heaps hear you again: soft and slow, or loud and quick. One is up? The pot. It knocks every
## wolf near you to bits, and half wakes those further off. Caught, you are carried to the last lantern and the wolf keeps the apples.
## WHAT IS DIFFERENT, a day at a time, by how often you have been:
##   PLAIN   as above.
##   BUNNIES ears for everypony. They are all half awake, and none of them hears a pony who hops.
##   BIG     five heaps are one wolf. It goes for the last noise it heard; every tree it shoulders lets go of its apples. The pot only
##           stops it for a moment.
##   STRUCK  the lightning misses, and hits a wolf. Now the wolf has apples, and it is the one running.
## The valley's animals sold (everfree_after.gd): no wolf, nothing at all, and somepony has begun picking before you.
## Ends by itself; or walk out; or E at the basket with nothing on your back.
## In the story: wood_zap_n (days you have been), wood_zap_day, wood_zap_paid, wood_zap_best, wood_zap_in (today's best), flag wood_zap_gray.

const DayPay := preload("res://systems/day_pay.gd")
const Pose := preload("res://encounters/smash_pose.gd")
const WolfScript := preload("res://world/timber_wolf.gd")
const Accessories := preload("res://systems/accessories.gd")
const FolkScript := preload("res://world/gala_folk.gd")
const TuningScript := preload("res://systems/tuning.gd")
const PiecePace := preload("res://world/piece_pace.gd")
const ReaderScript := preload("res://systems/reader.gd")
const MODELS: Array[StringName] = [&"zp_tree", &"zp_apple", &"zp_pot", &"back_basket", &"basket", &"ef_ears"]

const BASKET := Vector2(-1.9, 9.0)
const HOST := Vector2(-3.7, 8.0)
## In the wood's own measure, off the middle of the way, clear of its trunks and its heaps.
const TREES: Array[Vector2] = [Vector2(5.0, 14.0), Vector2(-4.0, 22.5), Vector2(-2.5, 32.5), Vector2(-9.5, 37.5), Vector2(-1.0, 46.5), Vector2(9.5, 59.0)]
## Off the way, where nothing has any business: one that is no color at all.
const GRAY := Vector2(-11.2, 34.4)
const SECS := 100.0
const LAST := 10.0
const WARN := 1.7
const BEARS := 14.0
## Somepony else is picking (the wood is empty).
const PICKED := 9.0
const EACH := 4
const REACH := 2.9
## E at the basket ends it, and full pay is once a day: not for whoever comes running up with four and presses E to put them in.
const MEANS_IT := 2.5
const DROP := 3.0
const POT := 10.0
const POT_WAKES := 18.0
const POT_REST := 5.0
const PAY := 5
const MOST := 100
const AGAIN := 1
## So far in and it is over: you have gone somewhere else.
const FAR := 72.0
## (For so long: whoever ran from the big one that way had her day ended for it.)
const FAR_FOR := 6.0
const HOSTS: Array[StringName] = [&"applebloom", &"applejack"]
const BANDS: Array[Color] = [Color("e8433a"), Color("ff8a2a"), Color("ffd84a"), Color("63c94e"), Color("4aa8f0"), Color("9a62dc")]

enum { OFF, ON }
enum { PLAIN, BUNNIES, BIG, STRUCK }
enum { BARE, WARNING, BEARING }

var tale: Node3D
var deep: Node3D
var state := OFF
var twist := PLAIN
var left := 0.0
var count := 0
var on_you := 0
## {n, at, stars, apples: [Node3D], band, s, t, lean}
var trees: Array[Dictionary] = []
var basket: Node3D
var pot: Node3D
var host: StageActor
var giant: Node3D
var _laid := 0
var _asked := false
var _in_basket: Array[Node3D] = []
var _pack: Node3D
var _packed: Array[Node3D] = []
var _worn: Array[Node] = []
var _gray: Node3D
var _next := 0.0
var _last := -1
var _pot_rest := 0.0
var _hop := 0.0
var _bucking := 0.0
var _rush := false
var _said := {}
var _tick := 0
## The day it was begun: what it pays is that day's, though the sun comes up in the middle of it.
var _day_of := 0
## How long ago the last of them went in the basket.
var _set_down := 0.0
var _away := 0.0
# The big one.
var _big_at := Vector3.ZERO
var _big_to := Vector3.ZERO
var _big_yaw := 0.0
var _big_up := 0.0
var _big_stun := 0.0
var _big_step := 0.0
var _big_idle := 0.0
# The struck one.
var struck: Node3D
var _run_s := 0.0
var _run_t := 0.0
var _hits: Array[float] = []


func setup(tale_: Node3D) -> void:
	name = "EverfreeZap"
	tale = tale_
	deep = tale.get("deep")
	ranch = tale.get("ranch")
	player = tale.get("player")
	ground_fn = tale.floor_at


func _val(id: String, or_else: Variant) -> Variant:
	var s: Object = tale.call("_story")
	return s.call("get_var", id, or_else) if s != null else or_else


func _keep(id: String, v: Variant) -> void:
	(tale.call("_story") as Object).call("set_var", id, v)


func _today() -> int:
	return int(tale.get("_day"))


## The day after she is found, and never on top of what Angel has come for.
func open() -> bool:
	var after: Node3D = tale.get("after")
	return bool(tale.call("found")) and int(after.call("_since")) >= 1 and String(after.call("calls")) == "" and int(after.get("state")) == OFF


func quiet_wood() -> bool:
	return bool((tale.get("after") as Node3D).call("sold"))


## Which kind of day it is: the same all day, the next one the next day you come.
static func kind(n: int, last_day: int, day_: int) -> int:
	return posmod(n - 1 if last_day == day_ and n > 0 else n, 4)


func today_is() -> int:
	return PLAIN if quiet_wood() else kind(int(_val("wood_zap_n", 0)), int(_val("wood_zap_day", -1)), _today())


## What a basket is worth: once a day in full, after that a bit an apple.
static func worth(apples: int, first: bool) -> int:
	return mini(apples * PAY, MOST) if first else mini(apples * AGAIN, MOST / 5)


func _p(q: Vector2, up := 0.0) -> Vector3:
	return deep.call("at", q.x, q.y, up)


func _q() -> Vector2:
	var o: Vector3 = deep.get("o")
	return Vector2(player.global_position.x - o.x, player.global_position.z - o.z)


# --- laid out ------------------------------------------------------------------------------------------------------

func _lay_one() -> void:
	var from := Time.get_ticks_usec()
	if _laid < TREES.size():
		_lay_tree(_laid)
	elif _laid == TREES.size():
		_lay_basket()
	else:
		_lay_gray()
	_laid += 1
	PiecePace.took(from, _lay_one)


func done_laying() -> bool:
	return _laid > TREES.size() + 1


func _lay_tree(i: int) -> void:
	var at := _p(TREES[i], -0.05)
	var n := small(put(&"zp_tree", at, i * 1.9, false), 95.0)
	var body := StaticBody3D.new()
	body.collision_layer = CollisionLayers.PROPS
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 0.45
	cy.height = 4.0
	cs.shape = cy
	cs.position.y = 2.0
	body.add_child(cs)
	add_child(body)
	body.global_position = at
	var apples: Array[Node3D] = []
	for k in EACH:
		var a := small(GameProps.make(&"zp_apple"), 60.0)
		n.add_child(a)
		var w := TAU * k / EACH + 0.4
		a.position = Vector3(sin(w) * 1.25, 2.35 + 0.2 * (k % 2), cos(w) * 1.25)
		a.scale = Vector3.ONE * 1.9
		a.visible = false
		a.set_meta(&"home", a.transform)
		apples.append(a)
	var band := _band(at, basket_at())
	trees.append({"n": n, "at": at, "stars": n.find_child("Stars", true, false), "apples": apples, "band": band, "s": BARE, "t": 0.0, "lean": 0.0})


func basket_at() -> Vector3:
	return _p(BASKET)


func _lay_basket() -> void:
	basket = small(put(&"basket", basket_at(), 0.4, true, 1.5), 60.0)
	pot = small(put(&"zp_pot", basket_at() + Vector3(1.15, 0.05, 0.1), 0.7, false), 45.0)
	for k in 14:
		var a := small(GameProps.make(&"zp_apple"), 40.0)
		add_child(a)
		var ring := k % 7
		a.global_position = basket_at() + (Vector3(sin(TAU * ring / 6.0) * 0.4, 0.72, cos(TAU * ring / 6.0) * 0.4) if ring < 6 else Vector3(0, 0.76, 0)) + Vector3(0, 0.27 * int(k / 7), 0)
		a.rotation = Vector3(0.5 * sin(k * 2.0), k * 1.3, 0.4 * cos(k * 3.0))
		a.scale = Vector3.ONE * 1.25
		a.visible = false
		_in_basket.append(a)
	_pile(int(_val("wood_zap_in", 0)) if int(_val("wood_zap_day", -1)) == _today() else 0)


func _pile(n: int) -> void:
	for k in _in_basket.size():
		_in_basket[k].visible = k < n


func _lay_gray() -> void:
	_gray = small(put(&"zp_apple", _p(GRAY, 0.2), 0.8, false, 1.5), 40.0)
	for m: MeshInstance3D in _gray.find_children("*", "MeshInstance3D", true, false):
		m.material_override = paint(Color(0.56, 0.56, 0.59), "zap_gray")
	var tag := GameProps.make(&"sun_tag")
	_gray.add_child(tag)
	tag.position = Vector3(0.16, 0.12, 0.05)
	tag.rotation = Vector3(0.3, 0.5, -0.4)


static var _band_mat: StandardMaterial3D
## A rainbow as wide as a road, from that tree to the basket. Its own x is its width, so that it can run out.
func _band(from: Vector3, to: Vector3) -> MeshInstance3D:
	if _band_mat == null:
		# (The same kind as the lightning in world/cloud_feel.gd: no new shader for it.)
		_band_mat = StandardMaterial3D.new()
		_band_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_band_mat.vertex_color_use_as_albedo = true
		_band_mat.vertex_color_is_srgb = true
		_band_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var d := to - from
	var flat := Vector2(d.x, d.z).length()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 20
	var high := 5.0 + flat * 0.10
	var spot := func(k: float, x: float) -> Vector3:
		return Vector3(x, 3.6 * (1.0 - k) + k * (d.y + 0.9) + sin(PI * k) * high, flat * k)
	for i in n:
		var a := float(i) / n
		var b := float(i + 1) / n
		for c in BANDS.size():
			var x0 := (float(c) / BANDS.size() - 0.5) * 1.5
			var x1 := (float(c + 1) / BANDS.size() - 0.5) * 1.5
			for v: Vector3 in [spot.call(a, x0), spot.call(a, x1), spot.call(b, x1), spot.call(a, x0), spot.call(b, x1), spot.call(b, x0)]:
				st.set_color(BANDS[c])
				st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _band_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = from
	mi.rotation.y = atan2(d.x, d.z)
	mi.visible = false
	return mi


# --- who is here ---------------------------------------------------------------------------------------------------

func _want_host() -> void:
	if host != null and is_instance_valid(host):
		return
	host = null
	for id in HOSTS:
		if sent(id) or StageActor.out_there(get_tree(), id):
			continue
		if not StageActor.may_stand(id):
			return
		host = StageActor.spawn(self, id, _p(HOST, 0.05))
		host.only_one(false)
		host.face(_p(BASKET + Vector2(3.0, -3.0)))
		host.express(&"happy", 0.0)
		if today_is() == BUNNIES:
			_ears(host.body)
		return


func _host_says(text: String, face := &"happy") -> void:
	if host != null and is_instance_valid(host):
		host.face(player.global_position)
		host.express(face, 0.15)
		say(host, text, 2.8)


## Once a day.
func _hello() -> void:
	if _said.get("hello", -1) == _today() or host == null or not is_instance_valid(host) or far_from(host.global_position) > 7.0:
		return
	_said["hello"] = _today()
	_host_says("It's awful quiet in here." if quiet_wood() else ["Zap apples! Grab 'em quick!", "Bunny day. Only hoppin'!", "Somethin' big's out there.", "Lightnin's in a mood today."][today_is()],
		&"worried" if quiet_wood() or today_is() == BIG else &"happy")


func far_from(p: Vector3) -> float:
	return Vector2(player.global_position.x - p.x, player.global_position.z - p.z).length()


## [piece] on a pony's crown, `up` more than where a tiara would be.
func _on_head(body: Node3D, id: StringName, size: float, up: float) -> Node3D:
	var sk := FolkScript.skeleton(body)
	if sk == null:
		return null
	var n: Node3D = Accessories.put_on(body, {"id": id, "model": "res://assets/models/games/%s.glb" % id, "bone": FolkScript.bone_of(sk, "Head"),
		"at": FolkScript.point(body, "crown") + Vector3(0, up, 0.02), "rot": Vector3.ZERO, "scale": size}, StringName("Zap_" + id))
	if n != null:
		GameProps.dress(n)
	return n


func _ears(body: Node3D) -> Node3D:
	return _on_head(body, &"ef_ears", 1.35, -0.02)


func _your_body() -> Node3D:
	var v := player.get("visuals") as Node3D
	return v.get_child(0) as Node3D if v != null and v.get_child_count() > 0 else null


# --- E -------------------------------------------------------------------------------------------------------------

func offer(p: Vector3) -> String:
	if not done_laying() or busy or not bool(deep.get("inside")) or bool(tale.get("_busy")) or Cinematic.is_playing():
		return ""
	if _gray != null and _gray.visible and p.distance_to(_gray.global_position) < 1.9:
		return "pick it up"
	if state == OFF:
		return "pick zap apples" if open() and p.distance_to(basket.global_position) < 2.6 else ""
	if _bucking > 0.0:
		return ""
	if _tree_by(p) >= 0:
		return "buck it"
	if _pot_rest <= 0.0 and _wolf_up(p, POT + 2.0):
		return "bang the pot"
	if on_you == 0 and p.distance_to(basket.global_position) < 2.2 and left < SECS - 8.0 and _set_down > MEANS_IT:
		return "call it a day"
	return ""


func use() -> bool:
	match offer(player.global_position):
		"pick it up":
			_not_that_one()
		"pick zap apples":
			begin()
		"buck it":
			_buck(_tree_by(player.global_position))
		"bang the pot":
			_bang()
		"call it a day":
			finish(true)
		_:
			return false
	return true


func _tree_by(p: Vector3) -> int:
	for i in trees.size():
		if int(trees[i].s) == BEARING and Vector2(p.x - trees[i].at.x, p.z - trees[i].at.z).length() < REACH:
			return i
	return -1


func _wolf_up(p: Vector3, near_: float) -> bool:
	if giant != null and _big_up > 0.6 and _big_stun <= 0.0 and _big_at.distance_to(p) < near_ + 3.0:
		return true
	return _heaps().any(func(w: Node3D) -> bool: return int(w.get("state")) in [WolfScript.UP, WolfScript.SEEK] and w != struck and w.global_position.distance_to(p) < near_)


## The heaps in the part of the wood where the trees are.
func _heaps() -> Array[Node3D]:
	var out: Array[Node3D] = []
	if quiet_wood():
		return out
	for w: Node3D in tale.get("wolves"):
		if not bool(w.get("dozes")) and w.visible:
			out.append(w)
	return out


# --- a run ---------------------------------------------------------------------------------------------------------

func begin() -> void:
	twist = today_is()
	_day_of = _today()
	_set_down = 0.0
	_away = 0.0
	if int(_val("wood_zap_day", -1)) != _today():
		_keep("wood_zap_n", int(_val("wood_zap_n", 0)) + 1)
		_keep("wood_zap_day", _today())
		_keep("wood_zap_in", 0)
	state = ON
	left = SECS
	count = 0
	on_you = 0
	_next = 1.2
	_last = -1
	_pot_rest = 0.0
	_rush = false
	_tick = 0
	_big_up = 0.0
	_hits.assign([16.0, 46.0, 76.0] if twist == STRUCK else [])
	_pile(0)
	pot.visible = false
	var b := _your_body()
	if b != null:
		_worn.append(_on_head(b, &"zp_pot", 1.0, 0.0))
		if twist == BUNNIES:
			_worn.append(_on_head(b, &"ef_ears", 1.35, 0.42))
	_pack = GameProps.make(&"back_basket")
	add_child(_pack)
	for k in 8:
		var a := GameProps.make(&"zp_apple")
		_pack.add_child(a)
		a.position = Vector3(sin(k * 2.1) * 0.17, 0.34 + 0.1 * int(k / 4), cos(k * 2.1) * 0.17)
		a.rotation = Vector3(0.3, k, 0.2)
		a.visible = false
		_packed.append(a)
	for w in _heaps():
		w.set("hears", true)
	_bunnies(false)
	tale.set("tune", &"stealth")
	snd("everfree/howl", _p(Vector2(-4.0, 34.0), 2.0), 4.0)
	big("GO!", 0.9)
	_host_says("Hop! Hop! Hop!" if twist == BUNNIES else "Go on, git!")


## The somebunnies who sleep on the heaps: off, or on again.
func _bunnies(on: bool) -> void:
	var all: Array = tale.get("_heap_bunnies")
	var k := 0
	for w: Node3D in tale.get("wolves"):
		if bool(w.get("dozes")):
			continue
		if k < all.size() and is_instance_valid(all[k]):
			var b: Node3D = all[k]
			var home: Vector3 = w.get("home")
			var to: Vector3 = home + (Vector3(0, 0.42, 0) if on else Vector3(sin(k * 2.0 + 1.0), 0.0, cos(k * 2.0 + 1.0)) * 1.9)
			if not on:
				to.y = float(ground_fn.call(to.x, to.z)) + 0.02
			var from := b.global_position
			b.create_tween().tween_method(func(u: float) -> void:
				if is_instance_valid(b):
					b.global_position = from.lerp(to, u) + Vector3(0, sin(PI * u) * 0.8, 0), 0.0, 1.0, 0.4)
		k += 1


## `paid`: it was played, or called a day; not walked out on with the wood unloaded behind you. What is in the basket counts either way.
func finish(here: bool) -> void:
	if state != ON:
		return
	state = OFF
	tale.set("tune", &"")
	WolfScript.underhoof = 0.0
	top_line("")
	for t in trees:
		_poof(t)
	_undress()
	pot.visible = true
	_end_big()
	_end_struck()
	for w in _heaps():
		w.set("hears", false)
		w.call("settle")
	_bunnies(true)
	var best := int(_val("wood_zap_best", 0))
	if count > int(_val("wood_zap_in", 0)):
		_keep("wood_zap_in", count)
	if count > best:
		_keep("wood_zap_best", count)
	var words := "%d zap apple%s" % [count, "" if count == 1 else "s"]
	if count > best and best > 0:
		words += "  Best yet!"
	elif best > 0:
		words += "  Best %d" % best
	if count > 0:
		var bits := DayPay.take(_val, _keep, "wood_zap", _day_of, worth(count, true), worth(count, false))
		ranch.get("_economy").call("grant", bits)
		words += "  +%d bits" % bits
		snd("gorge/cheer", player.global_position, 1.0)
	ranch.call("_toast", words)
	if here and far_from(basket_at()) < 12.0:
		_host_says("Granny's gonna holler!" if count >= 18 else "That'll jar up real nice." if count >= 8 else "That's one pie. A lil' one.")
	on_you = 0


func _undress() -> void:
	for n in _worn:
		if is_instance_valid(n):
			var a := n.get_parent()
			(a if a is BoneAttachment3D else n).queue_free()
	_worn.clear()
	if is_instance_valid(_pack):
		_pack.queue_free()
	_pack = null
	_packed.clear()


## Has you by the scruff: it goes on, from the last lantern. The apples stay with the wolf.
func caught() -> void:
	if state != ON:
		return
	if on_you > 0:
		burst(&"puff", player.global_position + Vector3(0, 1.2, 0), Color(0.75, 0.5, 0.9), 8, 1.4)
	on_you = 0
	_show_pack()
	# It has had you. It goes off well pleased, and hears nothing for a bit: caught once is not caught till the end.
	_big_stun = 1.5
	_big_deaf = 11.0
	_big_idle = 0.0
	_big_to = _p(Vector2(6.0, 60.0)) if _q().y < 38.0 else _p(Vector2(-4.0, 20.0))
	_end_struck()
	_said["caught"] = true


func _process(delta: float) -> void:
	if player == null or deep == null:
		return
	var inside: bool = deep.get("inside")
	if not done_laying():
		if bool(tale.get("_laid")) and bool(deep.get("_built")) and bool(tale.call("found")) and (inside or player.global_position.distance_to(deep.get("MOUTH")) < 60.0) \
				and PiecePace.may() and not Cinematic.is_playing():
			if not _asked:
				_asked = true
				for id in MODELS:
					ReaderScript.ask("res://assets/models/games/%s.glb" % id)
				return
			if MODELS.any(func(id: StringName) -> bool: return ReaderScript.status("res://assets/models/games/%s.glb" % id) == ResourceLoader.THREAD_LOAD_IN_PROGRESS):
				return
			_lay_one()
		return
	if not inside:
		finish(false)
		if host != null and is_instance_valid(host):
			host.queue_free()
		host = null
		return
	# (Not in the middle of it: the first night Angel comes for you again, and the basket went from under her apples.)
	var on := state == ON or open()
	for t in trees:
		(t.stars as Node3D).visible = on
	basket.visible = on
	_gray.visible = on and state == OFF and not bool(tale.call("_flag", "wood_zap_gray")) or _gray.has_meta(&"held")
	if state == OFF:
		pot.visible = on
		if on:
			_want_host()
			_hello()
			_lift_heaps()
		return
	if Cinematic.is_playing() or bool(tale.get("_busy")):
		return
	_run(delta)


## The heaps lie where the last run left them till you are not looking; then where they belong.
func _lift_heaps() -> void:
	for w in _heaps():
		var home: Vector3 = w.get("home")
		if int(w.get("state")) == WolfScript.HEAP and w.global_position.distance_to(home) > 0.5 and far_from(w.global_position) > 24.0 and far_from(home) > 24.0:
			w.global_position = home


func _run(delta: float) -> void:
	var q := _q()
	_away = _away + delta if q.y > FAR else 0.0
	if _away > FAR_FOR:
		finish(false)
		return
	left -= delta
	_pot_rest = maxf(0.0, _pot_rest - delta)
	_bucking = maxf(0.0, _bucking - delta)
	_set_down += delta
	_hop = 0.5 if not player.is_on_floor() else maxf(0.0, _hop - delta)
	top_line("%d:%02d     %d%s" % [int(ceilf(left)) / 60, int(ceilf(left)) % 60, count, "  + %d" % on_you if on_you > 0 else ""])
	if left <= 5.0 and int(ceilf(left)) != _tick and left > 0.0:
		_tick = int(ceilf(left))
		big(str(_tick), 0.7)
		snd("gorge/tick", player.global_position, 0.0)
	if left <= 0.0:
		finish(true)
		return
	_weather(delta)
	for i in trees.size():
		_tend(i, delta)
	if on_you > 0 and far_from(basket_at()) < DROP:
		_deliver()
	_carry()
	if twist == BUNNIES:
		for w in _heaps():
			if int(w.get("state")) == WolfScript.HEAP and float(w.get("_rest")) <= 0.0 and float(w.get("wake")) < 0.5:
				w.set("wake", minf(0.5, float(w.get("wake")) + delta * 0.7))
	elif twist == BIG:
		_big_one(delta)
	elif twist == STRUCK:
		_struck_one(delta)


## Nothing hears a bunny (everfree_story.gd _listen asks).
func hushed() -> bool:
	return state == ON and twist == BUNNIES and _hop > 0.0


# --- the lightning -------------------------------------------------------------------------------------------------

func _weather(delta: float) -> void:
	_next -= delta
	if left <= LAST and not _rush:
		# The rainbow goes over, and it is every tree there is.
		_rush = true
		big("ALL OF THEM!", 1.2)
		snd("everfree/howl", _p(Vector2(-5.0, 40.0), 2.0), 3.0)
		for i in trees.size():
			if int(trees[i].s) == BARE:
				trees[i].s = WARNING
				trees[i].t = 0.4 + 0.35 * i
		return
	if _rush or _next > 0.0:
		return
	var i := _pick()
	if i < 0:
		_next = 0.5
		return
	_last = i
	trees[i].s = WARNING
	trees[i].t = WARN
	snd("cloud/spark", trees[i].at + Vector3(0, 3.5, 0), 4.0)
	_next = lerpf(5.5, 9.0, clampf(left / SECS, 0.0, 1.0)) * (1.6 if twist == BIG and giant != null else 1.0)


## Not the one before, and not the one you stand at.
func _pick() -> int:
	var from: Array[int] = []
	for i in trees.size():
		if int(trees[i].s) == BARE and i != _last and far_from(trees[i].at) > 7.0:
			from.append(i)
	return from.pick_random() if not from.is_empty() else -1


func _tend(i: int, delta: float) -> void:
	var t := trees[i]
	t.lean = move_toward(float(t.lean), 0.0, delta * 0.35)
	(t.n as Node3D).rotation.x = float(t.lean) * sin(left * 14.0)
	match int(t.s):
		WARNING:
			var was := float(t.t)
			t.t = was - delta
			if int(was * 6.0) != int(float(t.t) * 6.0):
				var a := randf() * TAU
				var c: Vector3 = t.at + Vector3(sin(a) * 2.0, 3.4 + randf() * 1.4, cos(a) * 2.0)
				_bolt(c, t.at + Vector3(sin(a + 1.4) * 2.0, 3.0 + randf() * 1.8, cos(a + 1.4) * 2.0), 0.05, 0.16)
			if float(t.t) <= 0.0:
				_bolt(t.at + Vector3(randf_range(-3, 3), 26.0, randf_range(-3, 3)), t.at + Vector3(0, 4.4, 0), 0.32, 0.5)
				snd("cloud/thunder", t.at + Vector3(0, 4, 0), 3.0)
				if far_from(t.at) < 18.0:
					_kick(0.3)
				_bear(i)
		BEARING:
			t.t = float(t.t) - delta
			var all := PICKED if quiet_wood() else BEARS
			var k := clampf(float(t.t) / all, 0.0, 1.0)
			(t.band as Node3D).scale = Vector3(maxf(0.04, k), 1, 1)
			var apples: Array = t.apples
			for a: Node3D in apples:
				a.rotation.z = 0.12 * sin(left * (3.0 + 8.0 * (1.0 - k)) + a.position.x * 3.0)
			if quiet_wood():
				# One, and one, and one.
				for n in apples.size():
					if (apples[n] as Node3D).visible and k < 0.62 - 0.2 * n:
						(apples[n] as Node3D).visible = false
						snd("strays/pop", t.at + Vector3(0, 2.4, 0), 0.0, 0.8)
			if float(t.t) <= 0.0 or not apples.any(func(a: Node3D) -> bool: return a.visible):
				_poof(t)


func _bear(i: int) -> void:
	var t := trees[i]
	t.s = BEARING
	t.t = PICKED if quiet_wood() else BEARS
	(t.band as Node3D).visible = true
	(t.band as Node3D).scale = Vector3.ONE
	for a: Node3D in t.apples:
		a.transform = a.get_meta(&"home")
		a.visible = true
		var s := a.scale
		a.scale = s * 0.05
		a.create_tween().tween_property(a, "scale", s, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(randf() * 0.2)
	snd("vegas/ding", t.at + Vector3(0, 2.5, 0), 2.0, 1.2)


func _poof(t: Dictionary) -> void:
	(t.band as Node3D).visible = false
	if int(t.s) == BEARING:
		for a: Node3D in t.apples:
			if a.visible and bool(deep.get("inside")):
				burst(&"puff", a.global_position, Color(0.72, 0.72, 0.78), 2, 0.4, 0.3, 0.6)
			a.visible = false
	t.s = BARE


## Lightning, teal: a crooked line with a white heart (world/cloud_feel.gd draws the yellow kind).
func _bolt(a: Vector3, b: Vector3, thick: float, life: float) -> void:
	var len_ := a.distance_to(b)
	var n := clampi(int(len_ / 1.1), 3, 18)
	var along := (b - a) / maxf(len_, 0.01)
	var cam := get_viewport().get_camera_3d()
	var eye := (cam.global_position - (a + b) * 0.5).normalized() if cam != null else Vector3.BACK
	var side := along.cross(eye).normalized()
	var pts: Array[Vector3] = [a]
	for i in range(1, n):
		pts.append(a.lerp(b, float(i) / n) + side * randf_range(0.2, 0.55) * (1.0 if i % 2 else -1.0) * minf(len_ * 0.15, 1.6))
	pts.append(b)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pass_: Array in [[1.0, Color("5fe0d8"), 0.0], [0.45, Color("f2fffd"), 0.03]]:
		for i in n:
			var w := side * thick * float(pass_[0])
			var up := eye * float(pass_[2])
			for v: Vector3 in [pts[i] - w, pts[i] + w, pts[i + 1] + w, pts[i] - w, pts[i + 1] + w, pts[i + 1] - w]:
				st.set_color(pass_[1])
				st.add_vertex(v - a + up)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _band_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = a
	var tw := mi.create_tween()
	tw.tween_interval(life * 0.35)
	tw.tween_property(mi, "visible", false, 0.0)
	tw.tween_interval(life * 0.15)
	tw.tween_property(mi, "visible", true, 0.0)
	tw.tween_interval(life * 0.5)
	tw.tween_callback(mi.queue_free)


func _kick(amount: float) -> void:
	var r: Object = ranch.get("_rig")
	if r != null and r.has_method("add_trauma"):
		r.call("add_trauma", amount)


# --- you -----------------------------------------------------------------------------------------------------------

func _buck(i: int) -> void:
	if i < 0:
		return
	var t := trees[i]
	_bucking = 0.55
	Pose.kick_at(player, t.at, 1.0)
	var full: Array = t.apples.filter(func(a: Node3D) -> bool: return a.visible)
	var got := full.size()
	t.s = BARE
	# (They are yours at the key; you see it when the hooves are there.)
	var tw := create_tween()
	tw.tween_interval(Pose.HIT)
	tw.tween_callback(func() -> void:
		snd("strays/slam", t.at + Vector3(0, 1, 0), -2.0)
		t.lean = 0.12
		for k in full.size():
			if is_instance_valid(full[k]) and int(t.s) == BARE:
				full[k].visible = false
				_fly(full[k].global_position, k)
		if int(t.s) == BARE:
			(t.band as Node3D).visible = false)
	_take(got)
	if count == 0 and got > 0 and int(_val("wood_zap_best", 0)) == 0 and not _said.has("basket"):
		# (The rainbow that pointed there has just gone out.)
		_said["basket"] = true
		big("TO THE BASKET!", 1.6)
	# It is a loud thing to do.
	for w in _heaps():
		if w.global_position.distance_to(t.at) < 9.0:
			w.call("stir", 0.5)
	if _pack != null:
		_big_to = t.at
		_big_idle = 0.0


func _take(n: int) -> void:
	on_you += n
	_show_pack()


## One of them down on to your back.
func _fly(from: Vector3, k: int) -> void:
	var a := GameProps.make(&"zp_apple")
	add_child(a)
	a.global_position = from
	a.scale = Vector3.ONE * 1.6
	var tw := a.create_tween()
	tw.tween_interval(0.07 * k)
	tw.tween_method(func(u: float) -> void:
		var to := player.global_position + Vector3(0, 1.6, 0)
		a.global_position = from.lerp(to, u) + Vector3(0, sin(PI * u) * 1.1, 0)
		a.rotation.z = u * 7.0, 0.0, 1.0, 0.42)
	tw.tween_callback(func() -> void: snd("strays/pop", a.global_position, -4.0, 1.0 + 0.08 * k))
	tw.tween_callback(a.queue_free)


func _show_pack() -> void:
	for k in _packed.size():
		if is_instance_valid(_packed[k]):
			_packed[k].visible = k < on_you


func _carry() -> void:
	if _pack == null or not is_instance_valid(_pack):
		return
	var v := player.get("visuals") as Node3D
	var f := -v.global_basis.z.normalized()
	_pack.global_position = v.global_position - f * 0.16 + Vector3(0, 1.0, 0)
	_pack.rotation.y = atan2(f.x, f.z)


func _deliver() -> void:
	var n := on_you
	on_you = 0
	_show_pack()
	count += n
	_set_down = 0.0
	_pile(count)
	snd("vegas/ding", basket_at() + Vector3(0, 1, 0), 3.0, 1.0 + minf(0.5, count * 0.02))
	burst(&"star", basket_at() + Vector3(0, 1.1, 0), Color(1.0, 0.86, 0.4), 4 + n, 1.2, 1.4)
	if count >= 8 and not _said.has("nice"):
		_said["nice"] = true
		_host_says("Whoo-ee!")
	elif bool(_said.get("caught", false)):
		_said.erase("caught")
		_host_says("It set ya down real gentle.")


## Every wolf near you is only sticks. Everything further off has heard it.
func _bang() -> void:
	_pot_rest = POT_REST
	snd("vegas/clank", player.global_position + Vector3(0, 1.8, 0), 6.0)
	_kick(0.18)
	burst(&"star", player.global_position + Vector3(0, 2.2, 0), Color(1, 1, 0.8), 7, 1.8, 0.6, 0.5)
	# (It is on her own head.)
	player.call("play_once", &"shake")
	for w in _heaps():
		var d := w.global_position.distance_to(player.global_position)
		if int(w.get("state")) in [WolfScript.UP, WolfScript.SEEK] and w != struck:
			if d < POT + 2.0:
				w.call("settle")
				w.call("_cry", "fall", 2.0)
		elif d > POT and d < POT_WAKES:
			w.call("stir", 0.4)
	if giant != null and _big_at.distance_to(player.global_position) < POT + 5.0:
		_big_stun = 2.6
		snd("everfree/fall", _big_at, 5.0, 0.6)


# --- one big one ---------------------------------------------------------------------------------------------------

var _big_deaf := 0.0
## Near enough to have you: it stops, low, and growls, once each time it comes, as the small ones do before they run (WINDUP).
const NEAR_YOU := 8.0
const GROWLS := 0.7
var _big_growl := 0.0
var _big_told := false
const BIG_SIZE := 2.3
const BIG_FROM := 88.0
const BIG_STAYS := 15.0
func _big_one(delta: float) -> void:
	if giant == null:
		if left > BIG_FROM:
			return
		# Five heaps get up, and lean together.
		_big_at = _p(Vector2(-4.6, 36.0)) if _q().y < 20.0 or _q().y > 50.0 else _p(Vector2(6.0, 58.0))
		_big_to = _big_at
		_big_deaf = 0.0
		_big_growl = 0.0
		_big_told = false
		giant = WolfScript.new()
		add_child(giant)
		giant.call("setup", player, ground_fn, _big_at, 77)
		giant.set("hears", false)
		giant.set_physics_process(false)
		giant.scale = Vector3.ONE * BIG_SIZE
		for w in _heaps():
			w.call("reset")
			burst(&"puff", w.global_position + Vector3(0, 0.5, 0), Color(0.5, 0.4, 0.42), 5, 1.2)
			w.visible = false
			w.set("hears", false)
		snd("everfree/rise", _big_at, 8.0, 0.55)
		_kick(0.4)
		return
	_big_stun = maxf(0.0, _big_stun - delta)
	var was := _big_up
	_big_up = move_toward(_big_up, 0.42 if _big_stun > 0.0 else 1.0, delta * (1.6 if _big_stun > 0.0 else 0.55))
	if was < 1.0 and _big_up >= 1.0:
		snd("everfree/howl", _big_at + Vector3(0, 3, 0), 8.0, 0.55)
	# It hears; it does not see.
	var loud := Vector2(player.velocity.x, player.velocity.z).length() > 0.5 and not bool(player.call("is_sneaking"))
	_big_deaf = maxf(0.0, _big_deaf - delta)
	if loud and _big_deaf <= 0.0:
		_big_to = player.global_position
		_big_idle = 0.0
	# (Not up to the basket, in the light of the first lantern.)
	_big_to.z = maxf(_big_to.z, _p(Vector2(0, BIG_STAYS)).z)
	var d := _big_to - _big_at
	d.y = 0.0
	var speed := 0.0
	if _big_up >= 1.0:
		if d.length() > 1.6:
			speed = TuningScript.f(&"player.run_speed") * (0.95 if d.length() > 22.0 else 0.74)
		else:
			_big_idle += delta
			if _big_idle > 2.2:
				# Nothing. It goes and leans on a tree.
				_big_to = trees[randi() % trees.size()].at
				_big_idle = 0.0
	var close := far_from(_big_at)
	_big_growl = maxf(0.0, _big_growl - delta)
	if close > NEAR_YOU + 5.0:
		_big_told = false
	elif speed > 0.0 and close < NEAR_YOU and not _big_told and _big_deaf <= 0.0 and _big_stun <= 0.0:
		_big_told = true
		_big_growl = GROWLS
		snd("strays/groan", _big_at + Vector3(0, 3, 0), 8.0, 0.5)
		snd("everfree/rise", _big_at + Vector3(0, 2, 0), 3.0, 0.8)
		_kick(0.22)
	if _big_growl > 0.0:
		speed = 0.0
	if speed > 0.0:
		var way := d.normalized()
		_big_yaw = lerp_angle(_big_yaw, atan2(way.x, way.z), clampf(delta * 3.0, 0.0, 1.0))
		_big_at += Vector3(sin(_big_yaw), 0, cos(_big_yaw)) * speed * delta
		_big_at.y = float(ground_fn.call(_big_at.x, _big_at.z))
		_big_step += delta * 2.1
		if _big_step >= 1.0:
			_big_step -= 1.0
			var far_ := far_from(_big_at)
			snd("strays/slam", _big_at, 2.0, 0.6)
			if far_ < 20.0:
				_kick(lerpf(0.32, 0.06, far_ / 20.0))
	giant.call("posed", _big_at, Vector3(0, _big_yaw, 0), speed / BIG_SIZE, _big_up, delta)
	for i in trees.size():
		if int(trees[i].s) == BARE and speed > 0.0 and Vector2(_big_at.x - trees[i].at.x, _big_at.z - trees[i].at.z).length() < 3.4:
			trees[i].lean = 0.3
			snd("strays/groan", trees[i].at + Vector3(0, 2, 0), 0.0)
			_bear(i)
	if _big_up >= 1.0 and _big_stun <= 0.0 and _big_deaf <= 0.0 and speed > 0.0 and far_from(_big_at) < 2.7 and absf(player.global_position.y - _big_at.y) < 3.0:
		_big_stun = 4.0
		tale.call("_caught", giant)


func _end_big() -> void:
	if giant == null:
		return
	var g_ := giant
	giant = null
	_big_up = 0.0
	if is_instance_valid(g_):
		burst(&"puff", g_.global_position + Vector3(0, 1.0, 0), Color(0.5, 0.4, 0.42), 16, 3.4, 1.6)
		snd("everfree/fall", g_.global_position, 6.0, 0.6)
		g_.queue_free()
	for w: Node3D in tale.get("wolves"):
		if not bool(w.get("dozes")) and not quiet_wood():
			w.call("reset")
			w.visible = true


# --- the one with apples -------------------------------------------------------------------------------------------

const RUNS_FOR := 17.0
const GRABS := 2.1
func _struck_one(delta: float) -> void:
	if struck == null:
		if not _hits.is_empty() and SECS - left > _hits[0]:
			_hits.pop_front()
			_strike_wolf()
		return
	_run_t -= delta
	var p := player.global_position
	var here: float = tale.call("_s_at", _q().y)
	var near_ := far_from(struck.global_position)
	var away := 1.0 if _run_s >= here else -1.0
	var from := float(tale.call("_s_at", 12.0))
	var to := float(tale.call("_s_at", 60.0))
	var speed := TuningScript.f(&"player.run_speed") * (1.05 if near_ < 13.0 else 0.35)
	var s := clampf(_run_s + away * speed * delta, from, to)
	# At the end of the way it can only shake.
	speed = absf(s - _run_s) / maxf(delta, 0.0001)
	_run_s = s
	var at: Vector3 = tale.call("along", _run_s)
	at.x += 1.4 * sin(_run_s * 0.35)
	at.y = float(ground_fn.call(at.x, at.z))
	var was := struck.global_position
	var d := at - was
	var yaw := atan2(d.x, d.z) if Vector2(d.x, d.z).length() > 0.01 else atan2(p.x - at.x, p.z - at.z)
	struck.call("posed", was.lerp(at, clampf(delta * 9.0, 0.0, 1.0)), Vector3(0, lerp_angle(struck.rotation.y, yaw, clampf(delta * 8.0, 0.0, 1.0)), 0), minf(speed, 7.0), 1.0, delta)
	if fposmod(_run_t, 0.5) < delta:
		var c := struck.global_position + Vector3(0, 1.4, 0)
		_bolt(c + Vector3(randf_range(-0.8, 0.8), 0.5, randf_range(-0.8, 0.8)), c + Vector3(randf_range(-0.8, 0.8), -0.4, randf_range(-0.8, 0.8)), 0.04, 0.14)
	if near_ < GRABS:
		for k in 5:
			_fly(struck.global_position + Vector3(0, 1.7, 0), k)
		_take(5)
		struck.call("_cry", "fall", 3.0)
		if not _said.has("wolf"):
			_said["wolf"] = true
			say(player, "It was more scared than me.", 2.4)
		_end_struck()
	elif _run_t <= 0.0:
		_end_struck()


func _strike_wolf() -> void:
	var best: Node3D = null
	for w in _heaps():
		if int(w.get("state")) == WolfScript.HEAP and far_from(w.global_position) > 9.0 and (best == null or far_from(w.global_position) < far_from(best.global_position)):
			best = w
	if best == null:
		return
	struck = best
	struck.set_physics_process(false)
	var at := struck.global_position
	_bolt(at + Vector3(1.5, 26.0, -1.0), at + Vector3(0, 0.6, 0), 0.32, 0.5)
	snd("cloud/thunder", at, 4.0)
	struck.call("_cry", "rise", 5.0)
	_run_t = RUNS_FOR
	_run_s = tale.call("_s_at", at.z - (deep.get("o") as Vector3).z)
	var back: Node3D = (struck.get("parts") as Dictionary)["Chest"]
	for k in 5:
		var a := GameProps.make(&"zp_apple")
		back.add_child(a)
		a.add_to_group(&"zap_on_wolf")
		a.global_position = back.global_position + Vector3(0.24 * (k % 3 - 1), 0.42 + 0.1 * (k % 2), 0.22 * (k - 2))
		a.scale = Vector3.ONE * 1.5


## It is only a wolf again, and glad of it.
func _end_struck() -> void:
	if struck == null:
		return
	for a in get_tree().get_nodes_in_group(&"zap_on_wolf"):
		a.queue_free()
	if is_instance_valid(struck):
		struck.set("state", WolfScript.UP)
		struck.set_physics_process(true)
		struck.call("settle")
	struck = null


# --- the gray one --------------------------------------------------------------------------------------------------

## It weighs nothing. For a moment there is no color in the wood, and somewhere a tune. Nopony says a word about what it is.
func _not_that_one() -> void:
	busy = true
	_gray.set_meta(&"held", true)
	(tale.call("_story") as Object).call("set_flag", "wood_zap_gray")
	snd("sight/acres_tune", _gray.global_position, -4.0)
	var tw := create_tween()
	tw.tween_property(deep, "gloom", 0.55, 0.7)
	tw.parallel().tween_property(_gray, "position:y", _gray.position.y + 1.3, 1.2).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_gray, "rotation:y", _gray.rotation.y + 5.0, 2.2)
	tw.tween_interval(0.5)
	tw.tween_callback(func() -> void:
		burst(&"puff", _gray.global_position, Color(0.6, 0.6, 0.63), 12, 0.7, 0.4, 1.2)
		snd("strays/pop", _gray.global_position, 0.0, 0.6)
		_gray.remove_meta(&"held")
		say(player, "It was hollow.", 2.4))
	tw.tween_property(deep, "gloom", 0.0, 0.9)
	tw.tween_callback(func() -> void: busy = false)
