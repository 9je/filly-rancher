class_name DecorLayer
extends Node3D
## THE DECORATIONS SHE HAS BOUGHT, STANDING IN THEIR SPOTS (systems/decor.gd). build() stands
## every owned one, each a child named by its id, seated on the ground, in the game's light,
## solid to walk round, fading out far off like any prop. A statue is the pony herself, frozen
## mid-stand, in grey stone on a plinth.

const GameProps := preload("res://world/game_props.gd")
const STONE := Color(0.72, 0.71, 0.74)

## (x, z) -> ground height; unset, 0.
var height_at: Callable


func build(story: Story) -> void:
	for id: String in Decor.owned(story):
		if get_node_or_null(NodePath(id)) != null:
			continue
		var d := Decor.find(StringName(id))
		if d.is_empty():
			continue
		var node := _make(d)
		if node == null:
			continue
		node.name = id
		add_child(node)
		var at: Vector3 = RnlLayout.home(d.at)
		at.y = float(height_at.call(at.x, at.z)) if height_at.is_valid() else 0.0
		node.position = at
		node.rotation.y = deg_to_rad(float(d.get("yaw", 0.0)))
		Props.apply_fade(node)


func _make(d: Dictionary) -> Node3D:
	if d.has("statue"):
		return _statue(StringName(d.statue))
	if d.has("lamp"):
		return (load("res://world/gala_lamp.gd") as GDScript).new()
	var path := String(d.get("scene", ""))
	if path == "" or not ResourceLoader.exists(path):
		return Node3D.new()
	var inst: Node3D = (load(path) as PackedScene).instantiate()
	inst.scale = Vector3.ONE * size_for(d)
	ToonStyler.style(inst, &"prop")
	_solid(inst)
	return inst


## A decoration's size: its own s, else the size the world's layout gives the same model
## (each kit has its own unit), else as modelled.
static func size_for(d: Dictionary) -> float:
	if d.has("s"):
		return float(d.s)
	var file := String(d.get("scene", "")).get_file()
	for e: Dictionary in Props.LAYOUT:
		if e.file == file:
			return Props.scale_for(e)
	return 1.0


## A STATUE (redone 2026-12-21 with N56, the free one: "did he buy it or did it glitch"): the
## pony carved in two tones of marble, her mane the darker, on a plinth with gold bands and a
## plaque. A pegasus with a spread pair rears with her wings out over a stone cloud.
const PLINTH_TOP := 0.72


func _statue(pony: StringName) -> Node3D:
	var root := Node3D.new()
	var plinth := GameProps.make(&"statue_plinth")
	root.add_child(plinth)
	_solid(plinth)
	var path := "res://data/ponies/%s.tres" % pony
	var data: PonyData = load(path) if ResourceLoader.exists(path) else null
	var body := PonyVisuals.build(data) if data != null else null
	if body == null:
		return root
	body.position.y = PLINTH_TOP
	root.add_child(body)
	var flying: bool = pony == &"rainbowdash" and PonyWings.can_spread(body)
	if flying:
		PonyWings.set_spread(body, true)
		var cloud := GameProps.make(&"cloud")
		root.add_child(cloud)
		# Under the hooves she rears on: they come down 0.42 m behind her middle and 0.12 over it. (She hung in the air
		# with the cloud in front of her feet. 2026-12-25.)
		cloud.position = Vector3(0, PLINTH_TOP + 0.05, 0.4)
		cloud.scale = Vector3(1.5, 0.6, 1.7)
		body.position.y += 0.1
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		carve(mi)
	# Posed once she stands in the world (an animation set before that never takes).
	root.ready.connect(_pose.bind(body, flying))
	return root


## Held still: mid-stand, or reared up with her wings out.
static func _pose(body: Node3D, flying: bool) -> void:
	for ap: AnimationPlayer in body.find_children("*", "AnimationPlayer", true, false):
		var clip := &"rear" if flying and ap.has_animation(&"rear") else &"idle"
		if ap.has_animation(clip):
			ap.play(clip, 0.0)
			ap.seek(ap.get_animation(clip).length * 0.45 if clip == &"rear" else 0.0, true)
		ap.pause()
	for m: SkeletonModifier3D in body.find_children("*", "SkeletonModifier3D", true, false):
		m.active = false
	var bounce := body.get_node_or_null(^"RumpBounce")
	if bounce != null:
		bounce.set_process(false)


## One of her meshes in stone: each surface a tone by what it is (coat, mane, eye, line).
static func carve(mi: MeshInstance3D, of := STONE) -> void:
	if mi.mesh == null:
		return
	var part := String(mi.name).to_lower()
	mi.material_override = null
	mi.material_overlay = null
	# Off the white of the eye, which came through the lower rim in bites.
	if part.contains("iris"):
		_lift(mi, 0.012)
	elif part.contains("eyehighlight"):
		_lift(mi, 0.018)
	for i in mi.mesh.get_surface_count():
		var was := mi.mesh.surface_get_material(i)
		var what := (part + " " + (String(was.resource_name) if was != null else "")).to_lower()
		var tone := of.lightened(0.08)
		if what.contains("transparent"):
			mi.set_surface_override_material(i, _clear())
			continue
		elif what.contains("iris") and was is StandardMaterial3D and (was as StandardMaterial3D).albedo_texture != null:
			mi.set_surface_override_material(i, _carved_eye((was as StandardMaterial3D).albedo_texture, of))
			continue
		elif what.contains("outline") or what.contains("lash") or what.contains("black") or what.contains("mouth"):
			tone = of.darkened(0.55)
		elif what.contains("highlight"):
			tone = of.lightened(0.6)
		elif what.contains("hair") or what.contains("mane") or what.contains("tail"):
			# A striped mane keeps its stripes.
			tone = of.darkened(0.2 + 0.14 * (i % 2))
		mi.set_surface_override_material(i, _stone(tone, of != STONE))


## A copy of her mesh, `by` m out along its own normals.
static func _lift(mi: MeshInstance3D, by: float) -> void:
	var out := ArrayMesh.new()
	for i in mi.mesh.get_surface_count():
		var a := mi.mesh.surface_get_arrays(i)
		var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var way: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		if way.size() != at.size():
			return
		for k in at.size():
			at[k] += way[k] * by
		a[Mesh.ARRAY_VERTEX] = at
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(i, mi.mesh.surface_get_material(i))
	mi.mesh = out


## HER IRIS, CUT IN THE STONE (playtest 2026-12-24, "eyes are fucked"). It is a picture with clear corners on a
## cap wider than itself: given one dark tone it was the whole cap, two black holes over both her eyes. The
## picture's own drawing is kept, in two tones: the ring, and the pupil sunk into it.
const EYE_PX := 256
static var _eyes := {}


static func _carved_eye(tex: Texture2D, of := STONE) -> ShaderMaterial:
	var key := [tex, of]
	if not _eyes.has(key):
		var img := tex.get_image()
		if img == null or img.is_empty():
			return _stone(of, of != STONE)
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		img.resize(EYE_PX, EYE_PX, Image.INTERPOLATE_BILINEAR)
		for y in EYE_PX:
			for x in EYE_PX:
				var c := img.get_pixel(x, y)
				var tone := of.darkened(0.24)
				if c.v < 0.12:
					tone = of.darkened(0.58)
				img.set_pixel(x, y, Color(tone, c.a))
		img.generate_mipmaps()
		_eyes[key] = ImageTexture.create_from_image(img)
	var m := _stone(Color.WHITE, of != STONE)
	m.set_shader_parameter(&"use_texture", true)
	m.set_shader_parameter(&"albedo_texture", _eyes[key])
	m.shader = ToonStyler.cut_shader()
	m.set_shader_parameter(&"alpha_scissor", 0.5)
	return m


## `bright`: it does not go gray with the valley (the gold one).
static func _stone(tone: Color, bright := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/toon.gdshader")
	m.set_shader_parameter(&"albedo", tone)
	# Shaded by her own form only, as the living ponies' faces are: her forelock's hard shadow lay across one eye and
	# made it black (playtest 2026-12-24, "eyes are fucked").
	m.set_shader_parameter(&"cast_shadow", 0.0)
	if bright:
		m.set_shader_parameter(&"keeps_color", true)
	return m


static func _clear() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, 1, 1, 0)
	return m


## Solid to walk round: a trimesh body per mesh, on the props' layer.
func _solid(node: Node) -> void:
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for mi: MeshInstance3D in meshes:
		if mi.mesh == null:
			continue
		var body := StaticBody3D.new()
		body.collision_layer = preload("res://world/collision_layers.gd").PROPS
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = mi.mesh.create_trimesh_shape()
		body.add_child(cs)
		mi.add_child(body)
