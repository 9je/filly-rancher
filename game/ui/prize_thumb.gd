extends SubViewport
## ONE PRIZE ON A TURNTABLE, for the Prize Counter's shelf (game/ui/prize_menu.gd): the prize's
## own model in a little world of its own, lit warm from the front and pink from behind, turning
## slowly. The menu draws this viewport's texture into the tile, so the shelf shows the very
## thing she takes home rather than a picture of it.
##
## Its own world, so nothing of the ranch's light or sky reaches it, and nothing of it reaches
## the ranch. Transparent, so the tile's velvet is the backdrop.

const PonyVisualsScript := preload("res://actors/pony/pony_visuals.gd")

## How fast the turntable sways (radians of phase a second).
const SPIN := 0.8

var _pivot: Node3D
var _camera: Camera3D
var _spin := true


## Build the stage for prize row `p` (systems/prize_counter.gd), `px` pixels square (or `size`).
func setup(p: Dictionary, px: Vector2i) -> void:
	size = px
	transparent_bg = true
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.78, 0.92)
	e.ambient_light_energy = 0.55
	env.environment = e
	add_child(env)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.93, 0.82)
	key.light_energy = 1.25
	key.rotation_degrees = Vector3(-38, 28, 0)
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(1.0, 0.5, 0.8)
	rim.light_energy = 0.7
	rim.rotation_degrees = Vector3(-20, 200, 0)
	add_child(rim)
	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	add_child(_pivot)
	var model := _model(p)
	if model != null:
		_pivot.add_child(model)
	_camera = Camera3D.new()
	_camera.fov = 30.0
	add_child(_camera)
	_frame(model, p)


func _model(p: Dictionary) -> Node3D:
	if p.has("pony"):
		var path := "res://data/ponies/%s.tres" % String(p.pony)
		var data: PonyData = load(path) if ResourceLoader.exists(path) else null
		var body: Node3D = PonyVisualsScript.build(data) if data != null else null
		if body != null:
			var anim := body.get_node_or_null(PonyVisualsScript.ANIMATION_PLAYER_PATH) as AnimationPlayer
			if anim != null and anim.has_animation(&"idle"):
				anim.play(&"idle")
			# She faces -Z; a three-quarter turn toward the lens, and she holds it (a pony
			# spinning on a plinth reads as a toy, not a star).
			body.rotation.y = deg_to_rad(205.0)
			_spin = false
		return body
	var file := String(p.get("model", ""))
	if file == "" or not ResourceLoader.exists(file):
		return null
	# The model's own imported colours, not the world's toon: that shader is tuned to the
	# ranch's sky and sun and comes out washed to pastel in this little world (render 2026-12-09).
	var inst: Node3D = (load(file) as PackedScene).instantiate()
	# A piece to wear is modelled facing her way (-Z); turn it to face the lens.
	if p.has("wear"):
		inst.rotation.y = PI
	return inst


## Point the lens at the model's box, filling the frame, from a little above.
func _frame(model: Node3D, p: Dictionary) -> void:
	var box := AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)
	if model != null:
		var first := true
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null:
				continue
			var b: AABB = _relative(model, mi) * mi.get_aabb()
			box = b if first else box.merge(b)
			first = false
		# Re-centred on the turntable's axis, so it turns in place.
		var c := box.get_center()
		model.position -= model.basis * Vector3(c.x, 0.0, c.z)
		box.position -= Vector3(c.x, 0.0, c.z)
	var radius: float = maxf(box.size.length() * 0.5, 0.05)
	var dist: float = radius / tan(deg_to_rad(_camera.fov * 0.5)) * (0.92 if p.has("pony") else 0.98)
	var look := box.get_center()
	var tilt := deg_to_rad(14.0)
	_camera.position = look + Vector3(0.0, sin(tilt), cos(tilt)) * dist
	_camera.look_at(look, Vector3.UP)


static func _relative(ancestor: Node3D, node: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != ancestor:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


## Sway the table `dt` seconds' worth (the menu calls it while it is up): a slow swing either
## side of the front, so the prize's face always reads (a full turn showed the backs half the time).
var _t := 0.0


func turn(dt: float) -> void:
	_t += dt
	if _spin and _pivot != null:
		_pivot.rotation.y = _base + sin(_t * SPIN) * 0.6


var _base := 0.0


## Set the turntable's angle outright (the renders want the same pose every time).
func set_angle(radians: float) -> void:
	_base = 0.0
	_t = radians
	if _spin and _pivot != null:
		_pivot.rotation.y = sin(_t * SPIN) * 0.6
