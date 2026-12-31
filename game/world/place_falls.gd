extends "res://world/valley_place.gd"
## WINSOME FALLS ("Sleepless in Ponyville", S3E6, "Campfire Tales", S7E21; mlp.fandom.com, looked at 2026-12-30): water in every color
## comes down off the hill where the river goes out of the valley, seen from right across the meadow. Wash in it, and for a
## minute and a half you leave behind you what Rainbow Dash does. The board says where the color is from.

const Wake := preload("res://world/rainbow_wake.gd")
const SHORE := Vector2(126.2, 79.2)
## Down the hill: z, half as wide, how high it starts, how far down the river its foot is.
const FALLS: Array[Vector4] = [Vector4(79.6, 1.15, 13.0, 133.0), Vector4(83.0, 1.7, 17.5, 133.2), Vector4(86.5, 1.0, 11.0, 132.4)]
const TOP_X := 141.0
const ROWS := 26
const POOL := Vector2(131.2, 82.6)
const LINES: Array[String] = ["Twenty percent cooler!", "It tingles.", "It does not wash off. It wears off."]

var _water := 0.95
var _mats: Array[ShaderMaterial] = []
var _roar: AudioStreamPlayer3D
var _t := 0.0
var _wet := 0.0
var _n := 0


func mid() -> Vector2:
	return SHORE


func pieces() -> Array[Callable]:
	return [_fall.bind(0), _fall.bind(1), _fall.bind(2), _pool, _stones_there, _board, _way_there, _sound]


func _rainbow(pool: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/winsome_falls.gdshader")
	m.set_shader_parameter(&"pool", pool)
	_mats.append(m)
	return m


## The hill's face at `z`, from the foot of it up to `high`, a hoof out from it all the way: [out along x, up].
func _face(z: float, high: float, foot: float) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(foot, _water - 0.1)])
	var y := _water
	var x := foot
	while x < TOP_X and y < high:
		x += 0.6
		# (It falls: never in under what it has come over.)
		y = maxf(y + 0.05, minf(high, _on_hill(x, z).y + 0.45))
		out.append(Vector2(x - 0.35, y))
	return out


func _fall(k: int) -> void:
	var f := FALLS[k]
	if k == 0 and world != null and world.has_method("surface_at"):
		_water = float(world.call("surface_at", POOL.x, POOL.y))
	var across := 5
	var lines: Array[PackedVector2Array] = []
	for i in across:
		lines.append(_face(f.x + f.y * (i / float(across - 1) * 2.0 - 1.0), f.z, f.w))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in ROWS:
		for i in across:
			var l := lines[i]
			var u := r / float(ROWS - 1) * (l.size() - 1)
			var p := l[int(u)].lerp(l[mini(int(u) + 1, l.size() - 1)], u - int(u))
			var side := i / float(across - 1)
			st.set_uv(Vector2(side, f.z - p.y))
			# (Round in the middle, like a thing with some weight to it.)
			st.add_vertex(Vector3(p.x - 0.30 * sin(PI * side), p.y, f.x + f.y * (side * 2.0 - 1.0) * (1.0 + 0.10 * sin(r * 0.9 + k))))
	for r in ROWS - 1:
		for i in across - 1:
			var a := r * across + i
			for n: int in [a, a + 1, a + across + 1, a, a + across + 1, a + across]:
				st.add_index(n)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _rainbow(0.0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	# Where it comes out of the hill.
	var top := lines[2][lines[2].size() - 1]
	for s: float in [-1.0, 0.0, 1.0]:
		put(&"gg_boulder", Vector3(top.x + (0.9 if s == 0.0 else 0.2), top.y - (0.1 if s == 0.0 else 0.5), f.x + s * (f.y + 0.45)), s * 2.0 + k, false, 0.9 if s == 0.0 else 0.75)


## What has come down spreads out over the river and thins away.
func _pool() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rounds := 7
	var n := 36
	for r in rounds + 1:
		for i in n + 1:
			var a := TAU * i / n
			var k := r / float(rounds)
			var p := Vector2(POOL.x + 1.6 + cos(a) * k * 6.0, POOL.y + sin(a) * k * 6.6)
			st.set_color(Color(1, 1, 1, 1.0 - smoothstep(0.55, 1.0, k + 0.06 * sin(a * 5.0))))
			st.set_uv(Vector2(fposmod(k * 0.98, 1.0), p.y * 0.35 + p.x * 0.2))
			st.add_vertex(Vector3(p.x, _water + 0.03, p.y))
	for r in rounds:
		for i in n:
			var a := r * (n + 1) + i
			for q: int in [a, a + 1, a + n + 2, a, a + n + 2, a + n + 1]:
				st.add_index(q)
	var m := MeshInstance3D.new()
	st.generate_normals()
	m.mesh = st.commit()
	m.material_override = _rainbow(1.0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## Rocks in the foam at the foot of each, and one to stand by on the bank.
func _stones_there() -> void:
	for q: Array in [[132.0, 81.3, 0.9, 1.0], [132.2, 85.0, 1.1, 2.2], [131.6, 78.2, 0.8, 0.4]]:
		put(&"gg_boulder", Vector3(q[0], _water - 0.35, q[1]), q[3], false, q[2])
	put(&"gg_boulder", g(127.0, 76.9) - Vector3(0, 0.2, 0), 0.7, true, 0.9)


func _board() -> void:
	var b := put(&"vp_notice", g(122.3, 80.0), -PI * 0.5 - 0.15, true, 1.15)
	small(b)
	letters(b, "WINSOME FALLS\nFresh color daily.\nCloudsdale Weather Co.", Vector3(0, 0.93, 0.052), 0.098, Color(0.25, 0.15, 0.32), 0.05, 0.0, 0.78)


func _way_there() -> void:
	stones([Vector2(113.6, 73.6), Vector2(118.0, 74.6), Vector2(121.8, 76.0), Vector2(125.6, 78.6)])


func _sound() -> void:
	_roar = AudioStreamPlayer3D.new()
	_roar.stream = load("res://assets/audio/scenes/maud/river.ogg")
	_roar.unit_size = 8.0
	_roar.max_distance = 48.0
	_roar.volume_db = 1.0
	_roar.pitch_scale = 0.85
	if AudioServer.get_bus_index(&"Effects") >= 0:
		_roar.bus = &"Effects"
	add_child(_roar)
	_roar.global_position = Vector3(POOL.x + 2.0, _water + 1.0, POOL.y)
	_roar.finished.connect(func() -> void:
		if near:
			_roar.play())


func offer(p: Vector3) -> String:
	return "wash" if _wet <= 0.0 and Vector2(p.x - SHORE.x, p.z - SHORE.y).length() < 3.4 else ""


func use() -> bool:
	_wet = 3.0
	var at := player.global_position
	snd("beach/splash", at, 2.0)
	snd("gala/shine", at, -4.0, 1.2)
	for c: Color in Wake.BANDS:
		burst(&"puff", at + Vector3(0, 0.4, 0), c, 5, 1.7, 2.2, 1.0, 0.42)
	Wake.on(player, ranch)
	say(player, LINES[_n % LINES.size()], 2.4, 1.5)
	_n += 1
	return true


func _process(delta: float) -> void:
	_wet = maxf(0.0, _wet - delta)
	if _roar != null and not _roar.playing:
		_roar.play()
	# Spray where they come down.
	var was := _t
	_t += delta
	if int(was * 4.0) != int(_t * 4.0) and far(POOL.x, POOL.y) < 38.0:
		var f := FALLS[int(_t * 4.0) % FALLS.size()]
		burst(&"puff", Vector3(f.w - 0.5, _water + 0.2, f.x + randf_range(-1.0, 1.0) * f.y), Color(1, 1, 1, 0.85), 2, 0.9, 1.3, 1.3, 1.1)


func stop() -> void:
	if _roar != null:
		_roar.stop()
