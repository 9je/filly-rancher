extends SceneTree
## WHAT IS SOLID AGAINST WHAT IS DRAWN, over the whole valley at once (owner 2026-12-24: "there's a lot of things invisible
## to us that we're working around"). Every 0.4 m, at knee and chest: is something solid there with nothing drawn within
## reach of it, or something drawn (no leaves) that nothing stops you at? One line a clump, the largest first.
##   godot --headless --path game -s res://scenes/test/solid_scan.gd -- [--day=5] [--drawn=<ground_dump dir>]
##   SOLID_UNSEEN {what, cells, at, box}     SEEN_NOT_SOLID {what, cells, at}     SCAN_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const Human := preload("res://scenes/test/human_player.gd")
const Days := preload("res://scenes/test/human_days.gd")
const STEP := 0.4
const LO := Vector2(-126, -120)
const HI := Vector2(134, 112)

var _space: PhysicsDirectSpaceState3D
var _live: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var drawn := "/home/admin/Documents/filly-rancher/scratchpad/feel_ground2"
	var day := 4
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--drawn="):
			drawn = a.substr(8)
		elif a.begins_with("--day="):
			day = int(a.substr(6)) - 1
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch := await Boot.boot(self) as Node3D
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	ranch.get("_world").call("set_elapsed", 1200.0 * day + 300.0)
	for i in 240:
		await physics_frame
	print("SEES %d" % Human.stand_up_drawn(drawn, ranch))
	await physics_frame
	await physics_frame
	_space = ranch.get_world_3d().direct_space_state
	# What the game itself has set up since that map was made.
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if m.mesh != null and m.is_visible_in_tree():
			var b := m.global_transform * m.get_aabb()
			if b.size.y > 0.3 and maxf(b.size.x, b.size.z) < 40.0:
				_live.append([b, m])
	var unseen := {}
	var ghost := {}
	var world: int = CollisionLayers.WORLD | CollisionLayers.PROPS
	var go := _reach(ranch)
	print("REACH %d cells" % go.size())
	var nx := int((HI.x - LO.x) / STEP)
	var nz := int((HI.y - LO.y) / STEP)
	for j in nz:
		for i in nx:
			var x := LO.x + i * STEP
			var z := LO.y + j * STEP
			if not _near(go, i, j):
				continue
			var y: float = (ranch.call("_ground_point", Vector3(x, 0, z)) as Vector3).y
			var hit := _at(Vector3(x, y + 0.75, z), 0.12, world)
			if hit != null and not hit is CharacterBody3D and not String(hit.name) in ["Banks", "HillSolid"] and not String(hit.name).begins_with("worldspawn"):
				if _drawn(x, y, z, 0.62) == "":
					_put(unseen, _name(hit), x, y, z, hit)
			elif hit == null:
				var d := _at(Vector3(x, y + 0.75, z), 0.1, Human.DRAWN)
				if d != null and _at(Vector3(x, y + 0.75, z), 0.4, world) == null:
					var n := String(d.get_meta(&"drawn", "?"))
					var soft := false
					for s: String in Days.SOFT:
						soft = soft or n.to_lower().contains(s)
					if not soft:
						_put(ghost, n, x, y, z, null)
	_tell("SOLID_UNSEEN", unseen)
	_tell("SEEN_NOT_SOLID", ghost)
	print("SCAN_DONE")
	quit(0)


## Where she can get to on hoof from the farmhouse, cell by cell (her own width, a knee's step up).
func _reach(ranch: Node3D) -> Dictionary:
	var go := {}
	var y_of := func(c: Vector2i) -> float: return (ranch.call("_ground_point", Vector3(LO.x + c.x * STEP, 0, LO.y + c.y * STEP)) as Vector3).y
	var first := Vector2i(int((-77.0 - LO.x) / STEP), int((-10.0 - LO.y) / STEP))
	var todo: Array[Vector2i] = [first]
	go[first] = y_of.call(first)
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			if go.has(n) or n.x < 0 or n.y < 0 or n.x >= int((HI.x - LO.x) / STEP) or n.y >= int((HI.y - LO.y) / STEP):
				continue
			var y: float = y_of.call(n)
			if absf(y - float(go[c])) > 0.45 or _at(Vector3(LO.x + n.x * STEP, y + 0.85, LO.y + n.y * STEP), 0.38, CollisionLayers.WORLD | CollisionLayers.PROPS) != null:
				continue
			go[n] = y
			todo.append(n)
	return go


func _near(go: Dictionary, i: int, j: int) -> bool:
	for a in range(-2, 3):
		for b in range(-2, 3):
			if go.has(Vector2i(i + a, j + b)):
				return true
	return false


func _at(p: Vector3, r: float, mask: int) -> Node:
	var sh := SphereShape3D.new()
	sh.radius = r
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sh
	q.collision_mask = mask
	q.transform = Transform3D(Basis(), p)
	for h in _space.intersect_shape(q, 4):
		if not h.collider is CharacterBody3D and not String((h.collider as Node).name).to_lower().contains("terrain") and not (r > 0.3 and mask != Human.DRAWN and String((h.collider as Node).name).begins_with("worldspawn")):
			return h.collider
	return null


func _drawn(x: float, y: float, z: float, r: float) -> String:
	for up: float in [0.35, 0.8, 1.4]:
		var d := _at(Vector3(x, y + up, z), r, Human.DRAWN)
		if d != null:
			return String(d.get_meta(&"drawn", "?"))
	for l: Array in _live:
		if (l[0] as AABB).grow(0.3).has_point(Vector3(x, y + 0.75, z)) and is_instance_valid(l[1]):
			return String((l[1] as Node).name)
	return ""


func _name(n: Node) -> String:
	var parts: Array[String] = []
	var p := n
	while p != null and parts.size() < 4 and p != root:
		if not String(p.name).begins_with("@"):
			parts.push_front(String(p.name))
		p = p.get_parent()
	return "/".join(parts)


func _put(to: Dictionary, what: String, x: float, y: float, z: float, n: Node) -> void:
	# Clumps: a cell by the same name within 3 m belongs to the same.
	for k: String in to:
		var c: Dictionary = to[k]
		if c.what == what and Rect2(c.lo, c.hi - c.lo).grow(2.0).has_point(Vector2(x, z)):
			c.n += 1
			c.lo = (c.lo as Vector2).min(Vector2(x, z))
			c.hi = (c.hi as Vector2).max(Vector2(x, z))
			return
	to["%s %.1f %.1f" % [what, x, z]] = {"what": what, "n": 1, "lo": Vector2(x, z), "hi": Vector2(x, z), "y": y, "by": n.get_class() if n != null else ""}


func _tell(word: String, of: Dictionary) -> void:
	var rows := of.values()
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.n > b.n)
	print("%s_TOTAL %d clumps %d cells" % [word, rows.size(), rows.reduce(func(n: int, c: Dictionary) -> int: return n + int(c.n), 0)])
	for c: Dictionary in rows.slice(0, 140):
		print("%s n=%d at %.1f,%.1f .. %.1f,%.1f y=%.1f %s" % [word, c.n, c.lo.x, c.lo.y, c.hi.x, c.hi.y, c.y, c.what])
