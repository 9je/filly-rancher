class_name Encounters
extends Node
## EVERY PONY IS A LITTLE SCENE (docs/ENCOUNTERS.md; owner 2026-12-15: "make encounters more
## unique and personality based"). A wild pony whose quirk has a scene is not won over by the
## trust ring: she is found doing something that says who she is, and won by joining in, her
## way. Hunt (hunt.gd) hands such a pony to tick() instead of its trust rules, and calls back
## `win` when the scene ends well.
##
## THE SCENES SO FAR
##   RACE  (Show-off)      she rears and waves you over; walk up and she points and is off to
##                         a landmark; get there close behind her. Lose and she laughs at you,
##                         then waits for a rematch.
##   SEEK  (Escape Artist) she spots you, giggles and bolts to hide behind something; you find
##                         her by her giggles. Found, she squeals and hides again; the third
##                         time (fourth for a rare pony) she gives up laughing.
##   BUCK  (Glutton)       she is under a tree stretching for apples she cannot reach. Buck
##                         the tree (E at its trunk): apples drop, she eats every one, then
##                         nuzzles you.
## Failing is part of a scene, never a reset to zero: the race waits for a rematch, a hider
## found too late is still found.

const PonyTraitsScript := preload("res://systems/pony_traits.gd")
const PonyDataScript := preload("res://systems/pony_data.gd")
const LayersScript := preload("res://world/collision_layers.gd")

enum Kind { NONE, RACE, SEEK, BUCK }

## Her scene is already playing when you come into view of it (she is FOUND doing it).
const START_RADIUS := 28.0
## The hider spots you and runs off giggling inside this.
const SEEK_SPOT_RADIUS := 12.0
## Past this with nothing done, the scene lets her go back to her day.
const DROP_RADIUS := 45.0

## RACE
const RACE_INVITE_RADIUS := 7.0
const RACE_DISTANCE := 22.0
const RACE_SPEED := 6.4
const RACE_WINDUP := 1.1
const RACE_FINISH_RADIUS := 2.6
## You must get there within this many seconds of her.
const RACE_MARGIN := 1.6
const RACE_RESPITE := 3.0

## SEEK
const SEEK_FINDS := 3
const SEEK_FOUND_RADIUS := 2.4
const SEEK_HIDE_MIN := 9.0
const SEEK_HIDE_MAX := 17.0
const SEEK_SPEED := 6.8
const SEEK_GIGGLE_EVERY := 3.2

## BUCK
const BUCK_TREE_RADIUS := 30.0
const BUCK_REACH := 2.8
const BUCK_APPLES := 4
const BUCK_EAT_SECONDS := 1.4

## (pony: Node3D) -> void: she is won over.
var win: Callable
var player: Node3D
## The valley (RnlWorld) for its trees; null on the old map (no BUCK there).
var world: Node

var _state: Dictionary = {}


static func kind_for(pony: Node3D) -> int:
	var q := StringName(str(pony.get(&"quirk")))
	match q:
		&"showoff":
			return Kind.RACE
		&"escapee":
			return Kind.SEEK
		&"glutton":
			return Kind.BUCK
	return Kind.NONE


## Does this pony get a scene (rather than the trust ring) here?
func handles(pony: Node3D) -> bool:
	var k := kind_for(pony)
	if k == Kind.BUCK:
		return world != null and world.has_method("tree_near") \
			and (world.call("tree_near", pony.global_position, BUCK_TREE_RADIUS) as Vector3) != Vector3.INF
	return k != Kind.NONE


func state_of(pony: Node3D) -> Dictionary:
	var key := pony.get_instance_id()
	if not _state.has(key):
		_state[key] = {"node": pony, "kind": kind_for(pony), "phase": &"", "t": 0.0, "n": 0,
			"spot": Vector3.INF, "giggle": 0.0, "apples": [], "her_t": 0.0}
	return _state[key]


static func _rare(pony: Node3D) -> bool:
	var data: PonyData = pony.get_data() if pony.has_method("get_data") else null
	return data != null and int(data.rarity) >= PonyDataScript.Rarity.RARE


## One tick of her scene. `dist` is flat metres to the player.
func tick(pony: Node3D, dist: float, delta: float) -> void:
	var st := state_of(pony)
	st["t"] = float(st["t"]) + delta
	if StringName(st["phase"]) == &"":
		if dist > START_RADIUS:
			return
		_begin(pony, st)
		return
	if dist > DROP_RADIUS and StringName(st["phase"]) != &"race_run":
		_release(pony)
		return
	match int(st["kind"]):
		Kind.RACE:
			_tick_race(pony, st, dist)
		Kind.SEEK:
			_tick_seek(pony, st, dist, delta)
		Kind.BUCK:
			_tick_buck(pony, st, dist)


## Is a scene under way with her (the Hunt leaves her alone otherwise)?
func active(pony: Node3D) -> bool:
	var key := pony.get_instance_id()
	return _state.has(key) and StringName(_state[key]["phase"]) != &""


func _begin(pony: Node3D, st: Dictionary) -> void:
	pony.set(&"trust_engaged", true)
	pony.set(&"scene_hold", true)
	match int(st["kind"]):
		Kind.RACE:
			# Up on her hind legs, waving you over.
			st["phase"] = &"race_invite"
			pony.call("face", player.global_position - pony.global_position)
			pony.call("play_action", &"rear")
			_sound(&"ui_confirm", pony.global_position)
		Kind.SEEK:
			# Bouncing about on her own until she spots you.
			st["phase"] = &"seek_play"
		Kind.BUCK:
			var tree: Vector3 = world.call("tree_near", pony.global_position, BUCK_TREE_RADIUS)
			st["spot"] = tree
			st["phase"] = &"buck_wait"
			# Under the tree, stretching up at the apples.
			var under := tree + (pony.global_position - tree).normalized() * 1.4
			under.y = pony.global_position.y
			pony.set(&"scene_hold", false)
			pony.call("dash_to", under, 3.0)
			pony.set(&"scene_pose", &"look")


## Back to her day, scene unfinished; it starts afresh when you come back.
func _release(pony: Node3D) -> void:
	var st := state_of(pony)
	for a: Variant in st["apples"]:
		if a != null and is_instance_valid(a):
			(a as Node).queue_free()
	_state.erase(pony.get_instance_id())
	if is_instance_valid(pony):
		pony.set(&"scene_hold", false)
		pony.set(&"scene_pose", &"")
		pony.set(&"trust_engaged", false)


func _won(pony: Node3D) -> void:
	_state.erase(pony.get_instance_id())
	pony.set(&"scene_hold", false)
	pony.set(&"scene_pose", &"")
	if win.is_valid():
		win.call(pony)


# --- RACE -------------------------------------------------------------------------------

func _tick_race(pony: Node3D, st: Dictionary, dist: float) -> void:
	var phase := StringName(st["phase"])
	var t := float(st["t"])
	match phase:
		&"race_invite":
			# Every few seconds another wave until you come close.
			if fmod(t, 3.0) < 0.02 and t > 0.5:
				pony.call("face", player.global_position - pony.global_position)
				pony.call("play_action", &"rear")
			if dist <= RACE_INVITE_RADIUS:
				var finish := _pick_finish(pony)
				if finish == Vector3.INF:
					return
				st["spot"] = finish
				st["phase"] = &"race_set"
				st["t"] = 0.0
				# She points her nose at the finish and stamps: ready, set...
				pony.call("face", finish - pony.global_position)
				pony.call("play_action", &"nod")
				_marker(finish, true)
		&"race_set":
			if t >= RACE_WINDUP:
				st["phase"] = &"race_run"
				st["t"] = 0.0
				pony.set(&"scene_hold", false)
				var finish: Vector3 = st["spot"]
				var run := Vector2(finish.x - pony.global_position.x, finish.z - pony.global_position.z).length()
				var speed := RACE_SPEED * (1.12 if _rare(pony) else 1.0)
				st["her_t"] = run / speed + 0.35
				pony.call("dash_to", finish, speed)
				_sound(&"race_gallop", pony.global_position)
		&"race_run":
			var finish: Vector3 = st["spot"]
			var at := Vector2(player.global_position.x - finish.x,
				player.global_position.z - finish.z).length() <= RACE_FINISH_RADIUS
			var limit := float(st["her_t"]) + RACE_MARGIN
			if at and t <= limit:
				_marker(Vector3.INF, false)
				pony.call("face", player.global_position - pony.global_position)
				pony.call("play_action", &"hop")
				_sound(&"sparkle", pony.global_position)
				_won(pony)
			elif t > limit:
				# She wins: a laugh at you from the finish, then she waits for a rematch.
				_marker(Vector3.INF, false)
				st["phase"] = &"race_gloat"
				st["t"] = 0.0
				pony.set(&"scene_hold", true)
				pony.call("face", player.global_position - pony.global_position)
				pony.call("play_action", &"laugh")
				_sound(&"sparkle", pony.global_position)
		&"race_gloat":
			if t >= RACE_RESPITE:
				st["phase"] = &"race_invite"
				st["t"] = 0.0


## A point RACE_DISTANCE off, roughly away from the player, on open ground with a clear run.
func _pick_finish(pony: Node3D) -> Vector3:
	var away: Vector3 = pony.global_position - player.global_position
	away.y = 0.0
	away = away.normalized() if away.length_squared() > 0.01 else Vector3.FORWARD
	var space := get_viewport().world_3d.direct_space_state if is_inside_tree() else null
	for turn: float in [0.4, -0.4, 0.9, -0.9, 0.0, 1.4, -1.4, 2.0, -2.0]:
		var end: Vector3 = pony.global_position + away.rotated(Vector3.UP, turn) * RACE_DISTANCE
		if space == null:
			return end
		var g := _ground(end)
		if g == Vector3.INF or absf(g.y - pony.global_position.y) > 3.0:
			continue
		if _blocked(pony.global_position + Vector3(0, 0.7, 0), g + Vector3(0, 0.7, 0), [pony.get_rid()]):
			continue
		return g
	return Vector3.INF


# --- SEEK -------------------------------------------------------------------------------

func _tick_seek(pony: Node3D, st: Dictionary, dist: float, delta: float) -> void:
	var phase := StringName(st["phase"])
	match phase:
		&"seek_play":
			if fmod(float(st["t"]), 2.2) < delta and float(st["t"]) > 0.3:
				pony.call("play_action", &"hop")
			if dist <= SEEK_SPOT_RADIUS:
				# A giggle, and she is off to hide.
				pony.call("face", player.global_position - pony.global_position)
				pony.call("play_action", &"laugh")
				_sound(&"sparkle", pony.global_position)
				st["phase"] = &"seek_run"
				_hide(pony, st)
		&"seek_run":
			var spot: Vector3 = st["spot"]
			var arrived := Vector2(pony.global_position.x - spot.x, pony.global_position.z - spot.z).length() < 1.0
			if arrived or not bool(pony.call("is_dashing")) or float(st["t"]) > 6.0:
				pony.call("dash_to", pony.global_position, 1.0)
				st["phase"] = &"seek_hidden"
				st["t"] = 0.0
				st["giggle"] = 1.2
				pony.set(&"scene_hold", true)
				pony.set(&"scene_pose", &"sit")
				pony.call("face", player.global_position - pony.global_position)
		&"seek_hidden":
			st["giggle"] = float(st["giggle"]) - delta
			if float(st["giggle"]) <= 0.0:
				st["giggle"] = SEEK_GIGGLE_EVERY + randf() * 1.2
				pony.call("play_action", &"laugh")
				_sound(&"sparkle", pony.global_position)
				_rustle(pony.global_position)
			if dist <= SEEK_FOUND_RADIUS:
				st["n"] = int(st["n"]) + 1
				var need := SEEK_FINDS + (1 if _rare(pony) else 0)
				pony.set(&"scene_pose", &"")
				pony.call("face", player.global_position - pony.global_position)
				if int(st["n"]) >= need:
					pony.call("play_action", &"laugh")
					_sound(&"sparkle", pony.global_position)
					_won(pony)
					return
				# Found! A squeal and a hop, and she is off again.
				pony.call("play_action", &"hop")
				_sound(&"sparkle", pony.global_position)
				st["phase"] = &"seek_run"
				_hide(pony, st)


## Off to a hiding place: somewhere SEEK_HIDE_MIN..MAX metres away the player cannot see,
## behind a house, a tree, a hedge. The best hidden spot wins; an open one only if none is.
func _hide(pony: Node3D, st: Dictionary) -> void:
	var best := Vector3.INF
	var best_score := -INF
	var eye: Vector3 = player.global_position + Vector3(0, 1.3, 0)
	var base_angle := randf() * TAU
	for i in 14:
		var ang := base_angle + TAU * float(i) / 14.0
		var r := lerpf(SEEK_HIDE_MIN, SEEK_HIDE_MAX, randf())
		var p: Vector3 = pony.global_position + Vector3(cos(ang), 0.0, sin(ang)) * r
		if RnlLayout.active and not RnlLayout.BOUNDS.grow(-10.0).has_point(Vector2(p.x, p.z)):
			continue
		var g := _ground(p)
		if g == Vector3.INF or absf(g.y - pony.global_position.y) > 3.0:
			continue
		if Vector2(g.x - player.global_position.x, g.z - player.global_position.z).length() < 6.0:
			continue
		if _blocked(pony.global_position + Vector3(0, 0.6, 0), g + Vector3(0, 0.6, 0), [pony.get_rid()]):
			continue
		var hidden := _blocked(eye, g + Vector3(0, 0.7, 0), [pony.get_rid(), player.get_rid()])
		var away := Vector2(g.x - player.global_position.x, g.z - player.global_position.z).length()
		var score := (100.0 if hidden else 0.0) + away
		if score > best_score:
			best_score = score
			best = g
	if best == Vector3.INF:
		# Nowhere to hide on this side: she doubles back past you, giggling.
		var back: Vector3 = player.global_position - pony.global_position
		back.y = 0.0
		best = _ground(player.global_position + back.normalized() * 10.0)
		if best == Vector3.INF:
			best = player.global_position + Vector3(8, 0, 0)
	st["spot"] = best
	st["t"] = 0.0
	pony.set(&"scene_hold", false)
	pony.call("dash_to", best, SEEK_SPEED * (1.1 if _rare(pony) else 1.0))


# --- BUCK -------------------------------------------------------------------------------

func _tick_buck(pony: Node3D, st: Dictionary, _dist: float) -> void:
	var phase := StringName(st["phase"])
	var t := float(st["t"])
	match phase:
		&"buck_wait":
			if not bool(pony.call("is_dashing")):
				pony.set(&"scene_hold", true)
				pony.call("face", Vector3(st["spot"]) - pony.global_position)
			# Now and then she rears up at the branches, and drops back with a sigh.
			if fmod(t, 4.0) < 0.02 and t > 1.0:
				pony.call("play_action", &"rear")
		&"buck_eat":
			var apples: Array = st["apples"]
			if apples.is_empty():
				pony.set(&"scene_pose", &"")
				pony.call("face", player.global_position - pony.global_position)
				pony.call("play_action", &"hop")
				_sound(&"sparkle", pony.global_position)
				_won(pony)
				return
			var a := apples[0] as Node3D
			if a == null or not is_instance_valid(a):
				apples.pop_front()
				return
			var to := a.global_position - pony.global_position
			to.y = 0.0
			if to.length() > 0.9:
				if not bool(pony.call("is_dashing")):
					pony.set(&"scene_hold", false)
					pony.call("dash_to", a.global_position, 2.6)
				st["t"] = 0.0
			else:
				pony.set(&"scene_hold", true)
				pony.set(&"scene_pose", &"graze")
				if t >= BUCK_EAT_SECONDS:
					apples.pop_front()
					a.queue_free()
					_sound(&"scoop_pop", pony.global_position)
					st["t"] = 0.0


## The interact offer while the player stands at a glutton's tree.
func offer(key: String) -> String:
	var st := _buck_here()
	return "" if st.is_empty() else "%s Buck the tree" % key


func work(fresh: bool) -> void:
	if not fresh:
		return
	var st := _buck_here()
	if st.is_empty():
		return
	var pony: Node3D = st["node"]
	var tree: Vector3 = st["spot"]
	if player.has_method("play_once"):
		player.call("play_once", &"rear")
	_sound(&"delivery_thud", tree)
	_shake_camera(0.35)
	_drop_apples(st, tree, pony)
	st["phase"] = &"buck_eat"
	st["t"] = 0.0
	pony.set(&"scene_pose", &"")
	pony.call("play_action", &"hop")


func _buck_here() -> Dictionary:
	if player == null:
		return {}
	for key in _state:
		var st: Dictionary = _state[key]
		if int(st["kind"]) != Kind.BUCK or StringName(st["phase"]) != &"buck_wait":
			continue
		if not is_instance_valid(st["node"]):
			continue
		var tree: Vector3 = st["spot"]
		if Vector2(player.global_position.x - tree.x, player.global_position.z - tree.z).length() <= BUCK_REACH:
			return st
	return {}


## Apples tumble out of the crown and bounce to rest round the trunk.
func _drop_apples(st: Dictionary, tree: Vector3, pony: Node3D) -> void:
	var apples: Array = []
	var toward: Vector3 = pony.global_position - tree
	toward.y = 0.0
	toward = toward.normalized() if toward.length_squared() > 0.01 else Vector3.FORWARD
	for i in BUCK_APPLES:
		var apple := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.14
		sm.height = 0.26
		apple.mesh = sm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.86, 0.12, 0.14)
		m.roughness = 0.45
		apple.material_override = m
		var stem := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.012
		cm.bottom_radius = 0.016
		cm.height = 0.08
		stem.mesh = cm
		var sm2 := StandardMaterial3D.new()
		sm2.albedo_color = Color(0.35, 0.22, 0.1)
		stem.material_override = sm2
		stem.position = Vector3(0, 0.15, 0)
		apple.add_child(stem)
		get_parent().add_child(apple)
		var side := toward.rotated(Vector3.UP, (float(i) - 1.5) * 0.55)
		var land := _ground(tree + side * (1.6 + randf() * 1.6))
		if land == Vector3.INF:
			land = tree + side * 2.0
		land.y += 0.13
		var top := tree + side * 0.8 + Vector3(0, 3.6 + randf() * 0.8, 0)
		apple.global_position = top
		var tw := apple.create_tween()
		tw.tween_interval(randf() * 0.25)
		tw.tween_property(apple, "global_position", land, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(apple, "global_position", land + Vector3(0, 0.25, 0), 0.12).set_ease(Tween.EASE_OUT)
		tw.tween_property(apple, "global_position", land, 0.12).set_ease(Tween.EASE_IN)
		apples.append(apple)
	st["apples"] = apples


# --- bits -------------------------------------------------------------------------------

var _finish_marker: Node3D = null


## The race's finish: a striped post with a pennant at the landmark (gone with `show` false).
func _marker(at: Vector3, show: bool) -> void:
	if _finish_marker != null and is_instance_valid(_finish_marker):
		_finish_marker.queue_free()
	_finish_marker = null
	if not show or not is_inside_tree():
		return
	var root := Node3D.new()
	root.name = "RaceFinish"
	get_parent().add_child(root)
	root.global_position = at
	for side: float in [-1.6, 1.6]:
		var post := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.07
		cm.height = 1.9
		post.mesh = cm
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color(0.98, 0.96, 0.9)
		post.material_override = pm
		post.position = Vector3(side, 0.95, 0)
		root.add_child(post)
		var flag := MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = Vector3(0.5, 0.36, 0.02)
		flag.mesh = pr
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color(0.95, 0.35, 0.6) if side < 0.0 else Color(0.35, 0.65, 0.98)
		fm.cull_mode = BaseMaterial3D.CULL_DISABLED
		flag.material_override = fm
		flag.rotation_degrees = Vector3(0, 0, -90)
		flag.position = Vector3(side + 0.26, 1.7, 0)
		root.add_child(flag)
	var ribbon := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3.2, 0.12, 0.03)
	ribbon.mesh = bm
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(1.0, 0.85, 0.3)
	ribbon.material_override = rm
	ribbon.position = Vector3(0, 1.55, 0)
	root.add_child(ribbon)
	var to: Vector3 = player.global_position - at
	to.y = 0.0
	if to.length_squared() > 0.01:
		root.look_at(at - to, Vector3.UP)
	_finish_marker = root


## A puff of leaves where she is hiding, with each giggle.
func _rustle(at: Vector3) -> void:
	if not is_inside_tree():
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 10
	p.lifetime = 0.9
	p.explosiveness = 0.9
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.2
	p.gravity = Vector3(0, -3.0, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 0.08)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.72, 0.3)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	p.mesh = q
	get_parent().add_child(p)
	p.global_position = at + Vector3(0, 1.0, 0)
	p.emitting = true
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)


func _ground(p: Vector3) -> Vector3:
	if not is_inside_tree():
		return p
	var space := get_viewport().world_3d.direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 5, 0), p + Vector3(0, -8, 0), LayersScript.TERRAIN)
	var hit := space.intersect_ray(q)
	return hit["position"] if not hit.is_empty() else Vector3.INF


func _blocked(a: Vector3, b: Vector3, exclude: Array) -> bool:
	if not is_inside_tree():
		return false
	var space := get_viewport().world_3d.direct_space_state
	var q := PhysicsRayQueryParameters3D.create(a, b, LayersScript.WORLD | LayersScript.PEN_GATE)
	q.exclude = exclude
	return not space.intersect_ray(q).is_empty()


## The camera rig (Hunt passes the beam's aim source), for a nudge on the buck.
var rig: Object = null


func _shake_camera(amount: float) -> void:
	if rig != null and is_instance_valid(rig) and rig.has_method("add_trauma"):
		rig.call("add_trauma", amount)


func _sound(id: StringName, at: Vector3) -> void:
	if not is_inside_tree():
		return
	var node: Node = get_node_or_null(^"/root/Sound")
	if node != null and node.has_method("play_at"):
		node.call("play_at", id, at)
