extends RefCounted
## THE LATER VISITS' SHARED BITS (actors/player/visit_scenes.gd): their own small sounds
## (assets/audio/scenes/visits/, made by tools/make_visit_sfx.py), the score hushed for a scene
## with no music of its own, hopping critters, props built from primitives in the toon style,
## and where the top of your head is (a bunny sits there).

const SFX := "res://assets/audio/scenes/visits/%s.wav"

## Recorders set this: every sound a visit plays is printed as VISIT_SND <frame> <res path>
## <db> <pitch>, so a silent GPU recording can have its sound laid back under it.
static var log_sounds := false


static func _log(path: String, db: float, pitch: float) -> void:
	if log_sounds:
		print("VISIT_SND %d %s %.1f %.2f" % [Engine.get_process_frames(), path, db, pitch])


## SceneSound.play, logged.
static func cue(parent: Node, name: StringName, db := 0.0, pitch := 1.0) -> AudioStreamPlayer:
	if SceneSound.CUES.has(name):
		_log(SceneSound.ROOT + String(SceneSound.CUES[name].path), float(SceneSound.CUES[name].db) + db, pitch)
	return SceneSound.play(parent, name, db, pitch)


## StageActor.speak, logged.
static func say(actor: StageActor, take: String, text: String, cin: Cinematic) -> float:
	if take != "":
		_log("res://assets/audio/voice/proof/%s.wav" % take, 0.0, 1.0)
	return actor.speak(take, text, cin)


## A one-shot from assets/audio/scenes/visits/ on the Effects bus.
static func sfx(parent: Node, name: String, db := 0.0, pitch := 1.0) -> AudioStreamPlayer:
	var path := SFX % name
	if parent == null or not ResourceLoader.exists(path):
		return null
	var p := AudioStreamPlayer.new()
	p.name = "VisitSfx_" + name
	p.stream = load(path)
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	p.volume_db = db
	p.pitch_scale = pitch
	parent.add_child(p)
	_log(path, db, pitch)
	p.finished.connect(p.queue_free)
	p.play()
	return p


## The game's score ducks away while this lives (SceneSound's own hush); free it to bring the
## score back (the visit's sweep frees it too).
static func hush(parent: Node) -> Node:
	var p := AudioStreamPlayer.new()
	p.name = "VisitHush"
	parent.add_child(p)
	SceneSound._hush_score(p)
	return p


## A toon material of one color.
static func mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


static func ball(parent: Node3D, r: float, m: Material, at: Vector3, s := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 20
	sm.rings = 10
	mi.mesh = sm
	mi.material_override = m
	parent.add_child(mi)
	mi.position = at
	mi.scale = s
	return mi


## One hop from where it is to `to` over `secs`, `height` up at the top of the arc, facing the
## way it goes, a squash as it lands. Appended to `tw` (a sequence).
static func hop(tw: Tween, b: Node3D, from: Vector3, to: Vector3, secs: float, height: float,
		sound := false, world: Node = null, pitch := 1.0) -> void:
	tw.tween_callback(func() -> void:
		var d := to - from
		d.y = 0.0
		if d.length() > 0.01:
			b.rotation.y = atan2(-d.x, -d.z)
		if sound and world != null:
			sfx(world, "bunny_hop", -9.0, pitch))
	tw.tween_method(func(k: float) -> void:
		b.global_position = from.lerp(to, k) + Vector3(0, height * 4.0 * k * (1.0 - k), 0)
		# Stretched up in the air, round on the ground.
		var s := 1.0 + 0.12 * sin(PI * k)
		b.scale = Vector3(b.get_meta(&"size", 1.0) / sqrt(s), b.get_meta(&"size", 1.0) * s,
			b.get_meta(&"size", 1.0) / sqrt(s)), 0.0, 1.0, secs)
	tw.tween_method(func(k: float) -> void:
		var sz: float = b.get_meta(&"size", 1.0)
		var q := 1.0 - 0.18 * sin(PI * k)
		b.scale = Vector3(sz / sqrt(q), sz * q, sz / sqrt(q)), 0.0, 1.0, 0.1)


## Hops along `points` (world, on the ground), a hop at most `step` meters long.
static func hop_path(tw: Tween, b: Node3D, points: Array, step: float, hop_secs: float,
		height: float, world: Node = null, sound_every := 0, pitch := 1.0) -> int:
	var from: Vector3 = b.global_position
	var n := 0
	for p: Vector3 in points:
		var legs := maxi(1, int(ceil(from.distance_to(p) / step)))
		for k in legs:
			var a := from.lerp(p, float(k) / legs)
			var z := from.lerp(p, float(k + 1) / legs)
			hop(tw, b, a, z, hop_secs, height, sound_every > 0 and n % sound_every == 0, world,
				pitch * (1.0 + 0.06 * float(n % 3)))
			n += 1
		from = p
	return n


## The top of the player's head, in the world: her head bone, lifted to the crown.
static func head_top(player: Node3D) -> Vector3:
	var sks := player.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return player.global_position + Vector3(0, 1.6, 0)
	var sk := sks[0] as Skeleton3D
	for k: Node in sks:
		if (k as Skeleton3D).find_bone("Head") >= 0 or (k as Skeleton3D).find_bone("DEF_Head") >= 0:
			sk = k
	var best := -1
	for i in sk.get_bone_count():
		var bn := sk.get_bone_name(i).to_lower()
		if bn == "head" or bn == "def_head" or bn == "def-head":
			best = i
	if best < 0:
		for i in sk.get_bone_count():
			if "head" in sk.get_bone_name(i).to_lower():
				best = i
				break
	if best < 0:
		return player.global_position + Vector3(0, 1.6, 0)
	return sk.global_transform * sk.get_bone_global_pose(best).origin


## White fur reads white in the sun and in shade (toon-shaded white went gray): every pale
## surface under `n` gets a lighter shadow band and a soft rim.
static func brighten(n: Node) -> void:
	# The styler hands each surface an override (set_surface_override_material), not a
	# material_override: read both.
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var mats: Array[ShaderMaterial] = []
		# Kit and critter balls carry their plain material as material_override, which wins
		# over the styler's surface overrides: the bunnies rendered as plain lit white (gray in
		# shade) and never got their toon look. Hand the surfaces the toon material.
		if mi.material_override is StandardMaterial3D and mi.mesh != null \
				and mi.get_surface_override_material(0) is ShaderMaterial:
			mi.material_override = null
		if mi.material_override is ShaderMaterial:
			mats.append(mi.material_override as ShaderMaterial)
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				var o := mi.get_surface_override_material(i) as ShaderMaterial
				if o != null and not mats.has(o):
					mats.append(o)
		for m: ShaderMaterial in mats:
			var c: Color = m.get_shader_parameter(&"albedo")
			if c.v > 0.9 and c.s < 0.1:
				# Shade lift: the shadow side and the cast shadow stay near-white (a warm cream),
				# so the bunnies read white in her shade, not gray.
				m.set_shader_parameter(&"albedo", Color(1.0, 0.98, 0.93))
				m.set_shader_parameter(&"shadow_fill", 0.84)
				m.set_shader_parameter(&"shadow_tint", Color(1.0, 0.95, 0.9))
				m.set_shader_parameter(&"cast_shadow", 0.35)
				m.set_shader_parameter(&"rim_strength", 0.2)
				m.set_shader_parameter(&"emission", Color(1.0, 0.97, 0.9))
				m.set_shader_parameter(&"emission_energy", 0.1)


## The highest point of the player's drawn body (mane, ears, horn) over her head: the top of
## the visual box of every mesh under her Visuals.
static func crown_y(player: Node3D) -> float:
	var top := -INF
	var vis := player.get_node_or_null(^"Visuals")
	for mi: MeshInstance3D in (vis if vis != null else player).find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var b := mi.global_transform * mi.get_aabb()
		top = maxf(top, b.end.y)
	return top
