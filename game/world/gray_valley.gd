extends Node
## THE STEWARD'S ROUTE (docs/REVEAL.md): sit down to tea with the Mayor, and every pony you send after
## that pays many times over, and takes some of the valley's color with her. The richer you are, the
## grayer it is; nothing on screen says so. Ponies keep theirs, so in the end they are the only color
## there is to be had. shaders/gray.gdshaderinc draws it.
##
## In the story: var gray_sent, how many since you sat down.

const ROUTE := "reveal_route"
const SENT := "gray_sent"
## Her share, by rarity, on top of the ordinary price.
const SHARE: Array[int] = [220, 420, 800, 1500]
## So many ponies take about two thirds of it.
const SPAN := 11.0
## It rolls out from the pump by Sunny Acres over the whole valley, so slowly that you notice when it has happened.
const SPREAD_SECONDS := 18.0
## As in shaders/gray.gdshaderinc.
const FAR := 250.0
const SOFT := 26.0
const CavesCopy := preload("res://world/caves_copy.gd")
const HillShader := preload("res://shaders/hill_gray.gdshader")
## What drinks it (world/pump.gd). It all lies round that, and its tank is as full as the valley is gray.
const PumpScript := preload("res://world/pump.gd")

var ranch: Node
var shown := 0.0
var _from := Vector2.ZERO
var _works := Vector2.ZERO
## Meshes whose painted-by-corners material was changed for one that knows the gray: [mesh, surface, its own].
var _hills: Array = []
var _tween: Tween
## Plain materials (gates, signs, pen timber) that no toon shader draws: material -> [its own color,
## how far it is from Sunny Acres, where it is]. Rebuilt on every send, so new building is caught.
var _plain := {}


func setup(ranch_: Node) -> void:
	name = "GrayValley"
	ranch = ranch_
	_works = Vector2(PumpScript.AT.x, PumpScript.AT.z)
	_from = _works
	if want() > 0.0:
		_middle()
		_find_plain()
	_show(want())


func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func on() -> bool:
	return _story() != null and str(_story().call("get_var", ROUTE, "")) == "steward"


## How much of it is gone for so many sent: a lot at first, never quite all.
static func gone_for(n: int) -> float:
	return 0.0 if n <= 0 else clampf(0.10 + 0.88 * (1.0 - exp(-float(n) / SPAN)), 0.0, 0.98)


## Whoever pulled Spike's sheet off (world/heist_board.gd) gets it back a job at a time, and the last of it
## when the factory stops. Not before: nothing you did is undone by being sorry.
static func left_after(jobs: int, over: bool) -> float:
	return 0.0 if over else 1.0 - 0.13 * clampi(jobs, 0, 6)


func want() -> float:
	var hers := _copy_gray()
	var works := _works_gray()
	# Both: it is one gray place still, and a little larger for her.
	return maxf(hers, works) if hers <= 0.0 or works <= 0.0 else minf(works + hers * 0.5, 0.98)


## The one out of the glass, standing in your pen (world/caves_copy.gd): a little more every morning.
func _copy_gray() -> float:
	if _story() == null or int(_story().call("get_var", "caves_copy", 0)) != CavesCopy.OUT:
		return 0.0
	var world: Object = ranch.get("_world")
	var day := int(world.call("cycle_index")) if world != null else 0
	var days := maxi(day - int(_story().call("get_var", CavesCopy.OUT_DAY, day)), 0)
	# On the first day only once she is standing there.
	return CavesCopy.gone_for(days) if days > 0 or bool(_story().call("get_var", CavesCopy.SEEN_PEN, false)) else 0.0


## Where it lies round: the pump, or her pen when it is only her. Never moved while there is any.
func _middle() -> void:
	if shown > 0.0:
		return
	var at := _works
	if _works_gray() <= 0.0 and _copy_gray() > 0.0 and ranch.has_method("crystal_caves") and ranch.call("crystal_caves") != null:
		var p: Vector3 = ranch.call("crystal_caves").get("story").get("copy").call("pen_spot").origin
		at = Vector2(p.x, p.z)
	if at != _from:
		_from = at
		_plain.clear()


## What the pump has had of it: how full its tank is (0 to 0.98).
func drunk() -> float:
	return _works_gray()


func _works_gray() -> float:
	if _story() == null:
		return 0.0
	var gone := gone_for(int(_story().call("get_var", SENT, 0)))
	if gone > 0.0:
		# What you cranked out of it yourself; and for the rest of a day on which somepony pulled its plug, much less.
		gone = minf(gone + PumpScript.EXTRA * int(_story().call("get_var", PumpScript.CRANKED, 0)), 0.98)
		var world: Object = ranch.get("_world")
		if world != null and PumpScript.spilt(int(_story().call("get_var", PumpScript.JAM_DAY, -1)), int(world.call("cycle_index"))):
			gone *= PumpScript.LEFT_IN
	if on():
		return gone
	if gone <= 0.0 or str(_story().call("get_var", ROUTE, "")) != "heist":
		return 0.0
	return gone * left_after(jobs_done(_story()), bool(_story().call("has_flag", "heist_end")))


## How much of Spike's plan is done.
static func jobs_done(story: Object) -> int:
	var jobs := 0
	for j: String in ["key", "hole", "lantern", "cake", "cello", "cloud"]:
		jobs += int(bool(story.call("has_flag", "heist_" + j)))
	# (An evening tipped over the valley instead of poured across the sky: cloud_vat.gd.)
	return jobs + int(bool(story.call("has_flag", "cloud_tipped")))


## One more went up. Returns what she is worth to you now.
func sent(rarity: int) -> int:
	if not on():
		return 0
	_story().call("set_var", SENT, int(_story().call("get_var", SENT, 0)) + 1)
	return SHARE[clampi(rarity, 0, SHARE.size() - 1)]


## The color goes when you are out there to see it go, not behind the counter.
func tick() -> void:
	if absf(want() - shown) < 0.001 or _tween != null and _tween.is_running():
		return
	if shown == 0.0 and want() == 0.0 or not bool(ranch.call("scene_free")):
		return
	# The pump is about to show it, or is showing it: it says when.
	if ranch.has_method("pump") and ranch.call("pump") != null and bool(ranch.call("pump").call("shows")):
		return
	go(SPREAD_SECONDS)


## Now, in a scene that shows it.
func go(secs: float) -> void:
	if _tween != null and _tween.is_running():
		_tween.kill()
	_middle()
	var going := want() > shown
	_find_plain()
	_tween = create_tween()
	_tween.tween_method(_show, shown, want(), secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if going:
		SceneSound.play(ranch, &"color_drain", -4.0)


## THE RING OF COLOR over it for a while (world/rainboom_day.gd): x, z of its middle, how far, how much. Nothing about how
## gray the valley is changes by it. Given nothing, it is gone.
var _ring := Vector4.ZERO
func color_ring(r := Vector4.ZERO) -> void:
	_ring = r
	RenderingServer.global_shader_parameter_set(&"color_back", r)
	if shown > 0.0:
		_show(shown)


## How much of the ring's color a thing so far from the gray's own middle has: only the plain ones ask.
func _ringed(at: Vector2) -> float:
	return smoothstep(0.0, 6.5, _ring.z - at.distance_to(Vector2(_ring.x, _ring.y))) * _ring.w if _ring.w > 0.0 else 0.0


func _show(k: float) -> void:
	shown = k
	RenderingServer.global_shader_parameter_set(&"color_gone", k)
	RenderingServer.global_shader_parameter_set(&"color_from", _from)
	for m: StandardMaterial3D in _plain:
		var own: Color = _plain[m][0]
		m.albedo_color = own.lerp(gray_of(own), smoothstep(k * FAR, k * FAR - SOFT, _plain[m][1]) * 0.94 * (1.0 - _ringed(_plain[m][2])) if k > 0.0 else 0.0)


static func gray_of(c: Color) -> Color:
	var v := c.get_luminance() * 0.72 + 0.05
	return Color(v * 0.97, v * 0.99, minf(v * 1.03, 1.0), c.a)


## Solid, painted in one color, and not on anypony: a picture can not be grayed by its color alone.
func _find_plain() -> void:
	for g: GeometryInstance3D in ranch.find_children("*", "GeometryInstance3D", true, false):
		if g.get_parent() is Skeleton3D or g.global_position.y < -60.0:
			continue
		var mats: Array[Material] = []
		if g.material_override != null:
			mats.append(g.material_override)
		elif g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
			for i in (g as MeshInstance3D).mesh.get_surface_count():
				mats.append((g as MeshInstance3D).get_active_material(i))
				_hill((g as MeshInstance3D).mesh, i)
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null \
				and (g as MultiMeshInstance3D).multimesh.mesh != null:
			var mesh := (g as MultiMeshInstance3D).multimesh.mesh
			for i in mesh.get_surface_count():
				mats.append(mesh.surface_get_material(i))
				_hill(mesh, i)
		for m in mats:
			var s := m as StandardMaterial3D
			if s == null or _plain.has(s) or s.vertex_color_use_as_albedo or s.albedo_texture != null or s.emission_enabled \
					or s.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			var p := g.global_position
			_plain[s] = [s.albedo_color, _from.distance_to(Vector2(p.x, p.z)), Vector2(p.x, p.z)]


## Painted corner by corner (the trees on the ridges): no tint grays that, and they used to turn in one frame. The
## same look from a shader that knows the gray.
func _hill(mesh: Mesh, i: int) -> void:
	var s := mesh.surface_get_material(i) as StandardMaterial3D
	if s == null or not s.vertex_color_use_as_albedo or s.albedo_texture != null or s.emission_enabled \
			or s.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or s.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return
	var m := ShaderMaterial.new()
	m.shader = HillShader
	m.set_shader_parameter(&"tint", s.albedo_color)
	m.set_shader_parameter(&"paint_srgb", s.vertex_color_is_srgb)
	m.set_shader_parameter(&"rough", s.roughness)
	m.set_shader_parameter(&"spec", s.metallic_specular)
	m.next_pass = s.next_pass
	_hills.append([mesh, i, s])
	mesh.surface_set_material(i, m)


func _exit_tree() -> void:
	for m: StandardMaterial3D in _plain:
		m.albedo_color = _plain[m][0]
	for h: Array in _hills:
		(h[0] as Mesh).surface_set_material(h[1], h[2])
	RenderingServer.global_shader_parameter_set(&"color_gone", 0.0)
	RenderingServer.global_shader_parameter_set(&"color_back", Vector4.ZERO)
