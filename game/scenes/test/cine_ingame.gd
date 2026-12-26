extends SceneTree
## THE CANON SCENES, IN THE GAME, FROM REAL INPUT (friends build 2026-12-18). Boots a new game
## the way a player does (creator confirmed, welcome letter closed), lets the arrival flyover
## run into Derpy's opening, then walks up to each canon pony at her spot by holding the
## forward key (RealInput) until her scene triggers, and checks the hand-back after it:
##   CHECK <id> control=<player processing> hud=<HUD visible> cine=<still playing>
##       following=<she follows> leftovers=<new world children>
## With --frames, every frame from the walk-up to 3 s after the scene is saved as
## <out>/<id>/f<frame>.png (1280x720) for tools/encode_clip.sh. Run on the GPU with
## --fixed-fps 30:
##   gpu_run.sh cine "<out>/done.txt" --fixed-fps 30 -s res://scenes/test/cine_ingame.gd -- \
##       --out=<out> [--only=fluttershy,rarity] [--frames] [--skip=trixie] [--spot=id:x,z:yx,yz]
## --skip holds Escape 1.2 s, 3 s into that pony's scene (the skip path).
## --probe prints, per pony, how clear the ground round her spot is (no scenes played).

const BootIntentScript := preload("res://world/boot_intent.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const RealInputScript := preload("res://test_input/real_input.gd")
const CanonSpots := preload("res://encounters/canon_spots.gd")
const LayersScript := preload("res://world/collision_layers.gd")

var out := "/tmp/cine_ingame"
var only: Array = []
var frames := false
var every := 1
var skip_ids: Array = []
var probe := false
var search := false
var ascii := Rect2()
var rays: Array = []
## --cands=id:x,z:yx,yz;... : stills of each candidate spot (top-down and from the camera side).
var cands: Array = []
## The way the walk-up comes from, where her talk line runs into a slope or a fence (a player
## can come from anywhere; the scene stands you on her line itself).
const APPROACH := {
	&"fluttershy": Vector3(0, 0, 1), &"octavia": Vector3(-1, 0, 0), &"applejack": Vector3(0, 0, -1),
}
## Where to look for each pony's spot (x0, z0, x1, z1): the place that is hers.
const AREAS := {
	&"fluttershy": Rect2(84, 32, 16, 16), &"applejack": Rect2(-58, 32, 20, 20),
	&"rainbowdash": Rect2(-6, -16, 16, 16), &"octavia": Rect2(72, -46, 16, 14),
	&"trixie": Rect2(6, -10, 18, 18), &"pinkiepie": Rect2(-18, -24, 14, 14),
	&"rarity": Rect2(34, 16, 14, 14),
}
var ranch: Node
var player: Node3D
var saving := ""
## --day=N: start on that day (1-based), so ponies who come out later are there (canon_spots DAYS).
var day := 1


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
		elif a == "--frames":
			frames = true
		elif a.begins_with("--every="):
			frames = true
			every = int(a.trim_prefix("--every="))
		elif a.begins_with("--day="):
			day = int(a.substr(6))
		elif a.begins_with("--skip="):
			skip_ids = Array(a.substr(7).split(","))
		elif a == "--probe":
			probe = true
		elif a == "--search":
			search = true
		elif a.begins_with("--rays="):
			for r in a.substr(7).split(";"):
				var v := r.split(",")
				rays.append([Vector2(float(v[0]), float(v[1])), Vector2(float(v[2]), float(v[3]))])
		elif a.begins_with("--ascii="):
			var r := a.substr(8).split(",")
			ascii = Rect2(float(r[0]), float(r[1]), float(r[2]) - float(r[0]), float(r[3]) - float(r[1]))
		elif a.begins_with("--cands="):
			for c in a.substr(8).split(";"):
				var p := c.split(":")
				var s := p[1].split(",")
				var y := p[2].split(",")
				cands.append([StringName(p[0]), Vector2(float(s[0]), float(s[1])), Vector2(float(y[0]), float(y[1]))])
		elif a.begins_with("--spot="):
			# id:x,z:yx,yz  (her spot, and the way from her to you)
			var p := a.substr(7).split(":")
			var s := p[1].split(",")
			var o := {"spot": Vector2(float(s[0]), float(s[1]))}
			if p.size() > 2:
				var y := p[2].split(",")
				if StringName(p[0]) == &"maudpie":
					o["water"] = Vector2(float(y[0]), float(y[1]))
				else:
					o["you"] = Vector2(float(y[0]), float(y[1]))
			CanonSpots.overrides[StringName(p[0])] = o
	DirAccess.make_dir_recursive_absolute(out)
	process_frame.connect(_grab)
	_run.call_deferred()


func _grab() -> void:
	if saving == "" or not frames:
		return
	if every > 1:
		# --every=N: a small JPG of each Nth frame, to look the scenes over quickly.
		if Engine.get_process_frames() % every == 0:
			var img := preload("res://scenes/test/shot_image.gd").of(root)
			img.resize(640, 360)
			img.save_jpg(saving.path_join("f%08d.jpg" % Engine.get_process_frames()), 0.85)
		return
	preload("res://scenes/test/shot_image.gd").of(root).save_png(
		saving.path_join("f%08d.png" % Engine.get_process_frames()))


func _wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await process_frame
		t += 1.0 / 30.0


func _boot() -> void:
	root.get_window().size = Vector2i(1280, 720)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	for i in 3000:
		await process_frame
		ranch = current_scene
		if ranch != null and ranch.get("people") != null and i > 30:
			break
	for i in 3000:
		await process_frame
		var cs: Node = ranch.get("creation_screen")
		if cs != null and bool(cs.call("is_open")):
			cs.call("confirm")
		var lp: Node = ranch.get("letter_panel")
		if lp != null and bool(lp.call("is_open")):
			lp.call("close")
		if bool(ranch.get("boot_done")) and i > 120:
			break
	paused = false
	var w: Object = ranch.get("_world")
	if w != null and day > 1:
		w.call("set_elapsed", (day - 1) * 1200.0 + 200.0)
		for k in 30:
			await process_frame
		ranch.call("_place_canon_ponies")
		for k in 30:
			await process_frame
	# Every region open (bought), quietly: a big find inside a paid region waits for its gate
	# (canon_scenes.gd tick), and Maud's spot is in the Lake. No reveal shot: fences set direct.
	var gs0: Object = ranch.get("_game_state")
	for fence in ranch.call("get_region_fences"):
		if fence.region() != null:
			gs0.get("unlocks").append(String(fence.region().permit_id()))
			fence.set_open(true)
	if w != null:
		w.call("pin", WorldStateScript.Phase.DAY, WorldStateScript.Weather.CLEAR)
		var sky: Node = ranch.get("sky_rig")
		if sky != null and sky.has_method("apply_immediately"):
			sky.call("apply_immediately", w)
	player = ranch.get("player") as Node3D
	print("CINE_BOOTED %d" % Engine.get_process_frames())


func _story() -> Object:
	return (ranch.get("_game_state") as Object).get("story")


func _run() -> void:
	await _boot()
	if probe:
		_probe()
		_finish()
		return
	if not rays.is_empty():
		var sp := (ranch as Node3D).get_world_3d().direct_space_state
		var tr: Object = ranch.get("terrain")
		for r: Array in rays:
			var a: Vector2 = r[0]
			var b: Vector2 = r[1]
			for hh: float in [0.5, 1.0]:
				var p0 := Vector3(a.x, float(tr.call("height_at", a.x, a.y)) + hh, a.y)
				var p1 := Vector3(b.x, float(tr.call("height_at", b.x, b.y)) + hh, b.y)
				var q := PhysicsRayQueryParameters3D.create(p0, p1)
				q.collision_mask = 0xFFFFFFFF
				var hit := sp.intersect_ray(q)
				var c: Object = hit.get("collider")
				print("RAY %s->%s h%.1f %s %s layer=%d" % [str(a), str(b), hh, str(hit.get("position", "none")),
					(String((c as Node).get_path()) if c is Node else "-"), (c as CollisionObject3D).collision_layer if c is CollisionObject3D else -1])
		if ascii.size == Vector2.ZERO:
			_finish()
			return
	if ascii.size != Vector2.ZERO:
		_space = (ranch as Node3D).get_world_3d().direct_space_state
		_terrain = ranch.get("terrain")
		# One row per metre of z: '#' a prop at knee or chest height, '-' the ground 0.6 m
		# under the row's start (a dip: the river), '.' open.
		var y0 := _gy(ascii.position.x, ascii.position.y)
		for zi in int(ascii.size.y):
			var z := ascii.position.y + zi
			var row := ""
			for xi in int(ascii.size.x):
				var x := ascii.position.x + xi
				var g := _gy(x, z)
				if _solid(Vector3(x, g + 0.5, z)) or _solid(Vector3(x, g + 1.3, z)):
					row += "#"
				elif g < y0 - 0.6:
					row += "-"
				elif g > y0 + 0.6:
					row += "^"
				else:
					row += "."
			print("ASCII %4d %s" % [int(z), row])
		_finish()
		return
	if search:
		_search()
		_finish()
		return
	if not cands.is_empty():
		await _stills()
		_finish()
		return
	# THE ARRIVAL: the flyover (skipped, as a player may) and Derpy's opening after it.
	var cin := Cinematic.shared(self)
	for i in 600:
		await process_frame
		if cin.playing:
			break
	print("CINE_FLYOVER playing=%s %d" % [cin.playing, Engine.get_process_frames()])
	await _wait(1.0)
	# From the flyover's last second (skipped) through the whole of Derpy's opening.
	if only.is_empty() or only.has("derpyhooves"):
		saving = out.path_join("derpyhooves")
		DirAccess.make_dir_recursive_absolute(saving)
	var before := _children()
	cin.skip()
	for i in 600:
		await process_frame
		if bool(ranch.get("_derpy_opening_on")):
			break
	print("CINE_DERPY started=%s %d" % [ranch.get("_derpy_opening_on"), Engine.get_process_frames()])
	while cin.playing or bool(ranch.get("_derpy_opening_on")):
		await process_frame
	print("CINE_DERPY_END %d" % Engine.get_process_frames())
	await _wait(2.5)
	saving = ""
	_check("derpyhooves", before)
	# Past the tutorial: the Scoop in hoof, and room in the line for all of them.
	_story().call("set_flag", "has_scoop")
	# Derpy's crash plays at the first walk past the Market (N10), which is on the way to others.
	if not only.has("derpyfind"):
		_story().call("set_flag", CanonSpots.flag(CanonSpots.DERPY))
	# With --only, the others are just ponies: walking up to Trixie set off Rainbow Dash's scene.
	if not only.is_empty():
		for id: StringName in CanonSpots.ids():
			var other := _pony(id)
			if other != null and not only.has(String(id)):
				other.remove_meta(&"canon_id")
	var beam: Node = player.call("get_magic_beam")
	beam.set("_follow_cap", 20)
	beam.call("_reclamp_follow_cap")
	for id: StringName in CanonSpots.ids():
		if not only.is_empty() and not only.has(String(id)):
			continue
		await _walk_up(id)
	_finish()


func _finish() -> void:
	FileAccess.open(out.path_join("done.txt"), FileAccess.WRITE).store_string("done")
	print("CINE_DONE")
	quit(0)


func _children() -> Dictionary:
	var d := {}
	for c in ranch.get_children():
		d[c.get_instance_id()] = true
	return d


func _pony(id: StringName) -> Node3D:
	for p in (ranch.get("spawner") as Node).call("get_spawned"):
		if p.has_meta(&"canon_id") and StringName(p.get_meta(&"canon_id")) == id:
			return p
	return null


func _rig() -> Node:
	return player.get_node_or_null(^"CameraPivot/CameraRig")


func _aim(at: Vector3) -> void:
	var d := at - player.global_position
	d.y = 0.0
	_rig().call("reset_look", atan2(-d.x, -d.z))


func _walk_up(id: StringName) -> void:
	var pony := _pony(id)
	if pony == null:
		print("CINE_MISSING %s" % id)
		return
	var hunt: Node = ranch.get("hunt")
	# (Nopony passing by with a game of her own: hers comes first, and the scene waits for it.)
	for p: Node in (ranch.get("spawner") as Node).call("get_spawned"):
		if p != pony and is_instance_valid(p):
			(hunt.get("encounters") as Node).call("_char_end", p)
			p.queue_free()
	var canon: Node = hunt.get("canon")
	# Start 13 m out along her talk line, so the walk up is the way the scene faces you.
	var at := pony.global_position
	var from := at + (APPROACH[id] as Vector3 if APPROACH.has(id) else CanonSpots.you_dir(id)) * 13.0
	var terrain: Object = ranch.get("terrain")
	from.y = float(terrain.call("height_at", from.x, from.z)) + 0.6
	player.global_position = from
	(player as CharacterBody3D).velocity = Vector3.ZERO
	player.call("reset_tick_blend")
	_aim(at)
	await _wait(0.6)
	saving = out.path_join(String(id))
	DirAccess.make_dir_recursive_absolute(saving)
	var before := _children()
	print("CINE_WALK %s from %s %d" % [id, str(from), Engine.get_process_frames()])
	RealInputScript.press(&"move_forward")
	var t := 0.0
	while not bool(canon.get("busy")) and t < 12.0:
		await process_frame
		t += 1.0 / 30.0
		if int(t * 30.0) % 15 == 0:
			_aim(pony.global_position)
	RealInputScript.release(&"move_forward")
	if not bool(canon.get("busy")):
		print("CINE_NO_TRIGGER %s dist=%.2f" % [id, Vector2(pony.global_position.x - player.global_position.x, pony.global_position.z - player.global_position.z).length()])
		saving = ""
		return
	var t0 := Engine.get_process_frames()
	if skip_ids.has(String(id)):
		await _wait(3.0)
		RealInputScript.press(&"ui_cancel")
		await _wait(1.2)
		RealInputScript.release(&"ui_cancel")
	while bool(canon.get("busy")):
		await process_frame
	print("CINE_SCENE %s frames=%d" % [id, Engine.get_process_frames() - t0])
	# Control back: turn a quarter and trot off for a second, on the keys.
	await _wait(0.6)
	RealInputScript.press(&"move_right")
	await _wait(1.2)
	RealInputScript.release(&"move_right")
	await _wait(0.8)
	saving = ""
	_check(id, before, pony)


func _check(id: StringName, before: Dictionary, body: Node3D = null) -> void:
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	var left := []
	for c in ranch.get_children():
		if not before.has(c.get_instance_id()) and not (c is CharacterBody3D):
			left.append(String(c.name))
	var pony := _pony(id)
	var following := body != null and is_instance_valid(body) and body.has_method("is_following") \
		and bool(body.call("is_following"))
	for p in (ranch.get("spawner") as Node).call("get_spawned"):
		var data: PonyData = p.call("get_data")
		if data != null and data.id == id:
			pony = p
	for n in ranch.get_children():
		if n is CharacterBody3D and n.has_method("is_following") and n.call("is_following"):
			var data: PonyData = n.call("get_data")
			if data != null and data.id == id:
				following = true
	print("CHECK %s control=%s hud=%s cine=%s following=%s frozen=%s flag=%s leftovers=%s" % [id,
		player.process_mode != Node.PROCESS_MODE_DISABLED, hud != null and hud.visible,
		Cinematic.is_playing(), following, player.process_mode == Node.PROCESS_MODE_DISABLED,
		_story().call("has_flag", CanonSpots.flag(id)), str(left)])


## How clear each spot is: props (physics) within 2, 4 and 7 m round her and round where you
## stand, the ground's rise over 6 m, and whether a ray down 4 m out in eight ways meets water
## (the river's meshes have no collision: read by the ground's own height dip).
func _probe() -> void:
	var space := (ranch as Node3D).get_world_3d().direct_space_state
	var terrain: Object = ranch.get("terrain")
	for id: StringName in CanonSpots.ids():
		if not only.is_empty() and not only.has(String(id)):
			continue
		var g := func(x: float, z: float) -> float: return float(terrain.call("height_at", x, z))
		var at := CanonSpots.spot_of(id, g)
		var you := at + CanonSpots.you_dir(id) * 3.6
		var line := "PROBE %s at=%.1f,%.1f" % [id, at.x, at.z]
		for c: Array in [["her", at], ["you", you]]:
			for r: float in [2.0, 4.0, 7.0]:
				var q := PhysicsShapeQueryParameters3D.new()
				var sph := SphereShape3D.new()
				sph.radius = r
				q.shape = sph
				q.transform = Transform3D(Basis(), (c[1] as Vector3) + Vector3(0, 1.2, 0))
				q.collision_mask = LayersScript.PROPS
				var hits := space.intersect_shape(q, 32)
				var spots := []
				for h in hits:
					var o := h.get("collider") as CollisionObject3D
					if o == null:
						continue
					var sn := o.shape_owner_get_owner(o.shape_find_owner(int(h.get("shape")))) as Node3D
					if sn != null:
						var sp := sn.global_position
						spots.append("%.0f,%.0f" % [sp.x, sp.z])
				line += " %s%d=%d" % [c[0], int(r), hits.size()]
				if r == 7.0 and not spots.is_empty():
					line += "%s" % str(spots.slice(0, 6))
		var lo := INF
		var hi := -INF
		for k in 16:
			var a := TAU * k / 16.0
			for rr: float in [2.0, 4.0, 6.0]:
				var h := float(g.call(at.x + cos(a) * rr, at.z + sin(a) * rr))
				lo = minf(lo, h)
				hi = maxf(hi, h)
		line += " rise=%.2f" % (hi - lo)
		print(line)


var _space: PhysicsDirectSpaceState3D
var _terrain: Object


func _solid(p: Vector3) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p
	q.collision_mask = LayersScript.PROPS
	return not _space.intersect_point(q, 1).is_empty()


func _gy(x: float, z: float) -> float:
	return float(_terrain.call("height_at", x, z))


## Share of points in a disc (radius r round c, heights lo..hi over the ground) inside props.
func _occupied(c: Vector3, r: float, lo := 0.4, hi := 2.4) -> float:
	var n := 0
	var hit := 0
	var step := 0.7
	var x := -r
	while x <= r:
		var z := -r
		while z <= r:
			if x * x + z * z <= r * r:
				var g := _gy(c.x + x, c.z + z)
				for h: float in [lo, (lo + hi) * 0.5, hi]:
					n += 1
					if _solid(Vector3(c.x + x, g + h, c.z + z)):
						hit += 1
			z += step
		x += step
	return float(hit) / maxf(1.0, n)


## Ground rise round c over radius r, and the deepest dip below c (water, a ditch).
func _rise(c: Vector3, r: float) -> Vector2:
	var lo := INF
	var hi := -INF
	for k in 12:
		var a := TAU * k / 12.0
		for rr: float in [r * 0.5, r]:
			var h := _gy(c.x + cos(a) * rr, c.z + sin(a) * rr)
			lo = minf(lo, h)
			hi = maxf(hi, h)
	return Vector2(hi - lo, c.y - lo)


## THE SPOT SEARCH: every 2 m of her area, eight ways to face; the score is what stands round
## her and you (the actors' set), in the cameras' half of the ground (their side of the line,
## 2 to 7 m out) and the ground's rise. Prints the best five per pony.
func _search() -> void:
	_space = (ranch as Node3D).get_world_3d().direct_space_state
	_terrain = ranch.get("terrain")
	# Cameras on her left as she faces you (side hint flipped) for these scenes.
	var flipped := [&"fluttershy", &"applejack", &"pinkiepie", &"rarity"]
	for id: StringName in AREAS:
		if not only.is_empty() and not only.has(String(id)):
			continue
		var area: Rect2 = AREAS[id]
		var best := []
		var x := area.position.x
		while x <= area.end.x:
			var z := area.position.y
			while z <= area.end.y:
				var at := Vector3(x, _gy(x, z), z)
				var set_occ := _occupied(at, 2.8)
				var rr := _rise(at, 6.0)
				if set_occ > 0.0 or rr.x > 1.2 or rr.y > 0.9:
					z += 1.5
					continue
				for k in 8:
					var a := TAU * k / 8.0
					var yd := Vector3(cos(a), 0, sin(a))
					var talk := at + yd * 3.6
					talk.y = _gy(talk.x, talk.z)
					var side := Vector3(yd.z, 0, -yd.x) if flipped.has(id) else Vector3(-yd.z, 0, yd.x)
					var score := _occupied(talk, 1.8) * 40.0 + set_occ * 40.0
					var mid := at.lerp(talk, 0.45)
					for d: float in [2.5, 4.5, 6.5]:
						var c := mid + side * d
						c.y = _gy(c.x, c.z)
						score += _occupied(c, 1.4, 0.6, 2.6) * 10.0
						# A camera over a dip (the river) or into a rise.
						score += absf(c.y - mid.y) * 1.5
					score += rr.x * 2.0
					# The way up to her along the line (the walk that triggers it) is open.
					for kk: float in [5.0, 7.5, 10.0, 12.5]:
						var w := at + yd * kk
						w.y = _gy(w.x, w.z)
						score += _occupied(w, 0.8, 0.4, 1.2) * 15.0
					best.append([score, x, z, yd.x, yd.z])
				z += 1.5
			x += 1.5
		best.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
		for i in mini(6, best.size()):
			var b: Array = best[i]
			print("SEARCH %s %.2f spot=%.0f,%.0f you=%.2f,%.2f" % [id, b[0], b[1], b[2], b[3], b[4]])


func _marker(at: Vector3, col: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.35
	c.bottom_radius = 0.35
	c.height = 2.4
	m.mesh = c
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	ranch.add_child(m)
	m.global_position = at + Vector3(0, 1.2, 0)
	return m


func _stills() -> void:
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	if hud != null:
		hud.visible = false
	var cam := Camera3D.new()
	ranch.add_child(cam)
	cam.make_current()
	_terrain = ranch.get("terrain")
	var flipped := [&"fluttershy", &"applejack", &"pinkiepie", &"rarity"]
	var n := 0
	for c: Array in cands:
		var id: StringName = c[0]
		var s: Vector2 = c[1]
		var yd := Vector3(c[2].x, 0, c[2].y).normalized()
		var at := Vector3(s.x, _gy(s.x, s.y), s.y)
		var talk := at + yd * 3.6
		talk.y = _gy(talk.x, talk.z)
		var side := Vector3(yd.z, 0, -yd.x) if flipped.has(id) else Vector3(-yd.z, 0, yd.x)
		var mk := [_marker(at, Color(1, 0.1, 0.1)), _marker(talk, Color(0.1, 0.3, 1)),
			_marker(at.lerp(talk, 0.45) + side * 5.5, Color(1, 0.9, 0.1))]
		var mid := at.lerp(talk, 0.45)
		cam.fov = 60.0
		cam.global_position = mid + Vector3(0, 34, 0.01)
		cam.look_at(mid, Vector3.FORWARD)
		for i in 4:
			await process_frame
		preload("res://scenes/test/shot_image.gd").of(root).save_png(out.path_join("c%02d_%s_top.png" % [n, id]))
		cam.fov = 50.0
		cam.global_position = mid + side * 7.5 + Vector3(0, 2.2, 0)
		cam.look_at(mid + Vector3(0, 0.9, 0), Vector3.UP)
		for i in 4:
			await process_frame
		preload("res://scenes/test/shot_image.gd").of(root).save_png(out.path_join("c%02d_%s_side.png" % [n, id]))
		print("STILL c%02d %s %s %s" % [n, id, str(s), str(c[2])])
		for m: Node in mk:
			m.queue_free()
		n += 1
