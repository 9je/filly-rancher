extends RefCounted
## THE LITTLE ANIMALS, in the show's toon style: Fluttershy's birds that burst out of a hedge,
## her bunnies, the butterflies that follow her about (owner, cinema take 4: "can be more
## epic"; her animals are her power in the show), Caramel's hens and their coop, all modelled
## (see THE MODELS below); and the cartoon smoke and sparks of Trixie's scene, built here.


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m


static func _ball(parent: Node3D, r: float, mat: Material, at: Vector3, s := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 24
	sm.rings = 12
	mi.mesh = sm
	mi.material_override = mat
	parent.add_child(mi)
	mi.position = at
	mi.scale = s
	return mi


## THE MODELS (playtest 2026-12-20, G11, owner: "chickens ... were literally 2 spheres and 2
## rectangles", "those bird models are rudimentary", "the bunny was a terrible model"). Built
## in Blender by tools/blender_props/build_critters.py: soft fused show-style forms, each
## moving part its own node with its origin at its pivot and no rest rotation, so the code
## below (and flap(), and the visits' ear tweens) set rotations absolutely, 0 meaning rest.
const BIRD := preload("res://assets/models/critter_bird.glb")
const BUNNY := preload("res://assets/models/critter_bunny.glb")
const CHICKEN := preload("res://assets/models/critter_chicken.glb")
const COOP := preload("res://assets/models/critter_coop.glb")
const BUTTERFLY := preload("res://assets/models/critter_butterfly.glb")
const Life := preload("res://encounters/critter_life.gd")

## Tinted copies of the models' own materials, one per role and colour, kept so a flock of
## blue birds shares one material.
static var _tints := {}


## A copy of `src` in colour `c` (and a little glow of its own, `glow` > 0: toon-shaded plain
## white otherwise reads grey, f20).
static func _tint(src: Material, c: Color, glow := 0.0) -> Material:
	var key := "%d:%s:%.2f" % [src.get_instance_id(), c.to_html(), glow]
	if _tints.has(key):
		return _tints[key]
	var m := (src as StandardMaterial3D).duplicate() as StandardMaterial3D
	m.albedo_color = c
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	_tints[key] = m
	return m


## The model, its colour roles (the m_<role> materials the Blender script names) retinted
## per `tints` (role -> Color), glow per `glow` (role -> energy), in the show's toon, and
## alive (`kind` picks the idle: critter_life.gd).
static func _model(scene: PackedScene, node_name: String, kind: StringName, tints := {}, glow := {}) -> Node3D:
	var b := scene.instantiate() as Node3D
	b.name = node_name
	# A bunny of a color of its own has its ear tips a shade darker.
	if scene == BUNNY and tints.has("fur") and not tints.has("fur_tip"):
		tints = tints.duplicate()
		tints["fur_tip"] = (tints["fur"] as Color).darkened(0.35)
	for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		# A bunny's two sets of lids wait for a blink or a scene (critter_life.gd, _lids() in the visits).
		if String(mi.name).begins_with("Lids"):
			mi.visible = false
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			if src == null:
				continue
			var role := src.resource_name.trim_prefix("m_")
			if tints.has(role) or glow.has(role):
				var c: Color = tints.get(role, (src as StandardMaterial3D).albedo_color)
				mi.set_surface_override_material(i, _tint(src, c, float(glow.get(role, 0.0))))
	ToonStyler.style(b, &"critter", {})
	if kind != &"none":
		var life := Life.new()
		life.name = "Life"
		life.kind = kind
		b.add_child(life)
	return b


## A round little songbird in the show's style, facing -Z, in colour `c` (a paler breast and
## face, darker wings and tail): parts "Head", "Tail", "WingL", "WingR" (flap() flaps the
## wings). Its origin is at its feet, so it sits ON whatever it is placed on. About 0.17 m
## tall; the scenes scale it up 1.5 to 1.9.
static func bird(c: Color) -> Node3D:
	return _model(BIRD, "Bird", &"bird", {"body": c, "belly": c.lerp(Color(1, 0.98, 0.92), 0.65),
		"wing": c.darkened(0.3), "tail": c.darkened(0.3)})


## A white bunny sitting up, facing -Z, ears up: parts "Head", "EarL", "EarR" (the ears pivot at
## their roots: rotation.x lays them back), "FootR" (it taps), and two hidden sets of eyelids,
## "Head/LidsHalf" and "Head/LidsShut". About 0.6 m to the ear tips.
static func bunny() -> Node3D:
	return _model(BUNNY, "Bunny", &"bunny")


## A plump hen, facing -Z, feet at the origin: parts "Head" (pecks), "Tail", "WingL", "WingR",
## "LegL", "LegR" (her life script runs her legs when she moves). `c` is her feathers: white,
## or a brown or gold hen. About 0.62 m to the top of her comb.
static func chicken(c := Color(0.97, 0.95, 0.9)) -> Node3D:
	var white := c.v > 0.85 and c.s < 0.15
	return _model(CHICKEN, "Chicken", &"chicken", {"body": c, "belly": c.lightened(0.35),
		"wing": c.darkened(0.14), "tail": c.darkened(0.08 if white else 0.25)},
		{"body": 0.18, "belly": 0.18} if white else {})


## Caramel's hen house: 2.2 m wide, 2 m deep, open-fronted along +Z, the ridge 2 m up.
static func coop() -> Node3D:
	var b := COOP.instantiate() as Node3D
	b.name = "Coop"
	ToonStyler.style(b, &"prop", {})
	return b


## A butterfly (modelled, critters.gd THE MODELS): a slim dark body and antennae, rounded fore-
## and hindwings in colour `c` with a dark border and white spots, facing -Z, wings ("WingL",
## "WingR") spread flat and pivoting at the body for flap(). About 0.12 m across.
static func butterfly(c: Color) -> Node3D:
	return _model(BUTTERFLY, "Butterfly", &"none", {"fly_wing": c})


## Flap a critter's two wings: `angle` up and down, `hz` beats a second, for `secs`.
static func flap(node: Node3D, angle: float, hz: float, secs: float) -> void:
	var l := node.get_node_or_null("WingL") as Node3D
	var r := node.get_node_or_null("WingR") as Node3D
	if l == null or r == null:
		return
	var tw := node.create_tween()
	tw.tween_method(func(t: float) -> void:
		var a := sin(t * TAU * hz) * angle
		l.rotation.z = a
		r.rotation.z = -a, 0.0, secs, secs)
	# Folded again at the end (take 7: perched birds sat with their wings stuck up).
	tw.tween_property(l, "rotation:z", 0.0, 0.08)
	tw.parallel().tween_property(r, "rotation:z", 0.0, 0.08)


## A flock bursts out of `at`: `n` birds fly up and away in a fan centred on `away`, flapping,
## and are freed once out of sight. Returns the birds.
static func burst_birds(world: Node3D, at: Vector3, away: Vector3, n: int, secs := 2.4) -> Array:
	var cols := [Color(0.35, 0.62, 0.95), Color(0.98, 0.82, 0.25), Color(0.95, 0.45, 0.5),
		Color(0.55, 0.85, 0.45)]
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in n:
		var b := bird(cols[i % cols.size()])
		world.add_child(b)
		var side := away.cross(Vector3.UP).normalized()
		var start := at + side * rng.randf_range(-0.7, 0.7) + Vector3(0, rng.randf_range(-0.1, 0.25), 0)
		var dir := (away * rng.randf_range(0.3, 1.0) + side * rng.randf_range(-1.0, 1.0)
			+ Vector3(0, rng.randf_range(1.2, 2.0), 0)).normalized()
		var end := start + dir * rng.randf_range(5.0, 8.0)
		b.global_position = start
		b.look_at(end, Vector3.UP)
		b.scale = Vector3.ONE * rng.randf_range(1.5, 1.9)
		var delay := rng.randf_range(0.0, 0.25)
		var tw := b.create_tween()
		tw.tween_interval(delay)
		# Out fast, the way a startled flock goes (f20: eased in, they seemed to sit on the hedge).
		tw.tween_property(b, "global_position", end, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(b.queue_free)
		flap(b, 1.1, rng.randf_range(5.0, 6.0), secs + delay)  # under a fifth of 30 fps, or it strobes
		out.append(b)
	return out


## Butterflies that flutter round `target` (any Node3D) at about head height, until freed.
static func orbit_butterflies(world: Node3D, target: Node3D, n: int, height := 1.5, radius := 0.7) -> Array:
	# Saturated: the pastels vanished against her coat and the sky (take 5).
	var cols := [Color(1.0, 0.45, 0.7), Color(0.35, 0.65, 1.0), Color(1.0, 0.8, 0.2)]
	var out := []
	for i in n:
		var b := butterfly(cols[i % cols.size()])
		world.add_child(b)
		b.scale = Vector3.ONE * 3.0
		var phase := TAU * float(i) / float(n)
		var speed := 1.1 + 0.25 * float(i)
		var tw := b.create_tween().set_loops()
		tw.tween_method(func(t: float) -> void:
			if not is_instance_valid(target) or b.has_meta(&"released"):
				return
			var a := phase + t * speed
			var c := target.global_position
			var p := c + Vector3(cos(a) * radius, height + sin(t * 2.3 + phase) * 0.18, sin(a) * radius)
			b.look_at_from_position(p, p + Vector3(-sin(a), 0.1, cos(a)), Vector3.UP), 0.0, TAU * 4.0, TAU * 4.0)
		flap(b, 1.0, 4.0, 60.0)
		out.append(b)
	return out


## Let orbiting butterflies go: each leaves its orbit and drifts up and off along `away`,
## fading, then is freed (take 7: once she stood by you, the orbit went through your head).
static func release_butterflies(bs: Array, away: Vector3, secs := 2.2) -> void:
	var i := 0
	for b: Node3D in bs:
		if not is_instance_valid(b):
			continue
		b.set_meta(&"released", true)
		var from := b.global_position
		var side := away.cross(Vector3.UP).normalized() * (float(i) - 1.0) * 0.8
		var to := from + away.normalized() * 2.5 + side + Vector3(0, 2.2 + 0.3 * i, 0)
		b.look_at(to, Vector3.UP)
		var tw := b.create_tween()
		tw.tween_property(b, "global_position", to, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(b, "scale", Vector3.ONE * 0.5, secs).set_delay(secs * 0.4)
		tw.tween_callback(func() -> void: b.visible = false)
		i += 1


## A CARTOON SMOKE PUFF (Trixie, take 8: "the second plume still looks bad"; flat see-through
## gray balls sorted badly and read as blobs). Opaque toon balls with an outline, the show's
## look: they pop out from `at`, billow up and out along `drift`, then shrink to nothing (no
## alpha, so no sorting flicker). Returns the puff's root (freed when done).
static func smoke(world: Node3D, at: Vector3, n: int, size: float, c: Color, drift := Vector3.UP,
		secs := 1.1, seed_ := 1) -> Node3D:
	var root := Node3D.new()
	root.name = "ToonSmoke"
	world.add_child(root)
	root.global_position = at
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var mats: Array[Material] = []
	for k in 2:
		# Two tones: the lit side and a lavender shade, so the cluster has depth.
		var src := _mat(c.lightened(0.18) if k == 0 else c.darkened(0.12))
		mats.append(ToonStyler.to_toon(src, ToonStyler.PRESETS[&"prop"]))
	for i in n:
		var r := size * rng.randf_range(0.7, 1.25)
		var b := _ball(root, r, mats[i % 2], Vector3.ZERO, Vector3.ONE * 0.05)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dir := (Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 0.8), rng.randf_range(-1, 1)).normalized()
			+ drift * 0.6).normalized()
		var to := dir * size * rng.randf_range(1.2, 2.2) + drift * size * 1.5
		var delay := rng.randf_range(0.0, 0.12)
		var tw := b.create_tween()
		tw.tween_interval(delay)
		tw.tween_property(b, "position", to, 0.3).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(b, "scale", Vector3.ONE * rng.randf_range(0.9, 1.15), 0.3) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		# Billow: keep drifting slowly while it hangs, then shrink away.
		var hang := maxf(secs - 0.3 - 0.35 - delay, 0.05)
		tw.tween_property(b, "position", to + drift * size * 1.2, hang + 0.35).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(b, "scale", Vector3.ONE * 0.02, 0.35).set_delay(hang) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	var life := root.create_tween()
	life.tween_interval(secs + 0.2)
	life.tween_callback(root.queue_free)
	return root


## A little firework of stars (Trixie's comeback flourish): gold and blue sparks that fly out
## from `at` and wink out. Emissive, unshaded, opaque.
static func sparks(world: Node3D, at: Vector3, n: int, reach: float, seed_ := 5) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for i in n:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.86, 0.35) if i % 2 == 0 else Color(0.45, 0.8, 1.0)
		var mi := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.17, 0.17, 0.04)
		mi.mesh = pm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mi)
		mi.global_position = at
		var a := TAU * float(i) / float(n) + rng.randf_range(-0.2, 0.2)
		var dir := Vector3(cos(a), sin(a) * 0.8 + 0.5, rng.randf_range(-0.4, 0.4)).normalized()
		var tw := mi.create_tween().set_parallel(true)
		tw.tween_property(mi, "global_position", at + dir * reach * rng.randf_range(0.8, 1.1), 0.55) \
			.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tw.tween_property(mi, "rotation:z", rng.randf_range(-6.0, 6.0), 0.8)
		tw.tween_property(mi, "scale", Vector3.ONE * 0.01, 0.3).set_delay(0.5)
		tw.chain().tween_callback(mi.queue_free)
