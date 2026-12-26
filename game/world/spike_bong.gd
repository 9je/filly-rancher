class_name SpikeBong
extends RefCounted
## SPIKE'S BONG (owner 2026-12-11: "I want a cutscene where spike pulls out a bong and smokes
## weed"). The first time she asks Spike something after dark, he looks both ways, pulls a
## glass bong from behind his back, lights the bowl with his own green dragonfire, takes a
## long bubbling hit, coughs out a cloud, and asks her not to tell the Princess. Plays once
## (story flag `spike_bong`), through the one Cinematic player, skippable like every scene.

const FLAG := &"spike_bong"
const LINE := "Spike: \"...Don't tell the Princess.\""
## Spike's own space (his model faces +Z, his mouth about 0.66 m up and 0.28 m out): the piece
## comes from behind his back and lands in front of him, bowl turned to his right.
## Spike's mouth is at the very tip of his long snout (found by render, 2026-12-11; owner:
## "still below his mouth and at bottom of chin"). Measured in his Head bone's space so it
## follows whatever pose he is in; LIPS is the standing pose's value, a fallback.
const LIPS := Vector3(0.0, 0.67, 0.43)
const LIPS_IN_HEAD := Vector3(0.091, -0.228, 0.009)
## The rim sits on his lower lip, a touch up and out from the measured point.
const RIM_NUDGE := Vector3(0.0, 0.022, 0.015)
const TURN_DEG := -90.0
const HAND_BONE := "ValveBiped.Bip01_R_Hand"

## Mouthpiece centre in the piece's own units.
const MOUTH_Y := 0.36
## A FLOOR PIECE (owner: "it's floating and not aligned"): it stands on the ground and he bows
## his head onto it, lips on the mouthpiece. His arms reach 15 cm and his mouth is 43 cm out on
## his snout (measured), so no pose puts paws on the glass; they stay up at his chest, the
## lighter in his right one. Degrees forward for [Spine1, Spine2, Head], from a measured search.
const LEAN := Vector3(0.0, 0.0, 32.0)
## Paws up at his chest: [upper arm forward, forearm forward, upper arm inward] degrees.
const PAWS := Vector3(-55.0, -30.0, 30.0)
## Pulling it out from behind his back (owner: "pulls it out from behind him even though he
## doesn't have pockets"): his right arm swings this far back, then round to this far forward.
const REACH_BACK := 75.0
const SWING_TO := -110.0
const REACH_IN := -55.0
## Scale bounds: about half his height whatever his lean leaves.
const SIZE_MIN := 0.95
const SIZE_MAX := 1.45
const RED_EYES := Color(1.0, 0.55, 0.55)
## Default scale of the piece (modelled ~0.37 m tall): about half Spike's height.
const SIZE := 1.15


## Whether the scene should play now: night, and not seen yet.
static func due(story: Object, is_night: bool) -> bool:
	return is_night and story != null and not bool(story.call("has_flag", FLAG))


## Standing on the ground under his lips, upright, tall enough that the mouthpiece meets them.
static func standing(lips: Vector3) -> Transform3D:
	var k := clampf(lips.y / MOUTH_Y, SIZE_MIN, SIZE_MAX)
	var b := Basis(Vector3.UP, deg_to_rad(TURN_DEG)).scaled(Vector3.ONE * k)
	return Transform3D(b, Vector3(lips.x, 0.0, lips.z))


## A long wand lighter (his arms are short): red handle in his paw, a steel nozzle `reach`
## metres long, built along +Y with the flame at the tip, hidden till flicked.
static func lighter(reach: float = 0.25) -> Node3D:
	var root := Node3D.new()
	root.name = "Lighter"
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.85, 0.12, 0.1)
	red.roughness = 0.4
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.75, 0.76, 0.8)
	steel.metallic = 0.8
	steel.roughness = 0.3
	var handle := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.022, 0.08, 0.03)
	handle.mesh = hm
	handle.material_override = red
	handle.position.y = 0.02
	root.add_child(handle)
	var nozzle := MeshInstance3D.new()
	var nm := CylinderMesh.new()
	nm.top_radius = 0.005
	nm.bottom_radius = 0.007
	nm.height = maxf(0.02, reach - 0.06)
	nozzle.mesh = nm
	nozzle.material_override = steel
	nozzle.position.y = 0.06 + nm.height * 0.5
	root.add_child(nozzle)
	var tip := 0.06 + nm.height
	var flame := MeshInstance3D.new()
	flame.name = "Flame"
	var fm := SphereMesh.new()
	fm.radius = 0.01
	fm.height = 0.035
	flame.mesh = fm
	var fire := StandardMaterial3D.new()
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire.albedo_color = Color(1.0, 0.72, 0.25)
	fire.emission_enabled = true
	fire.emission = Color(1.0, 0.55, 0.1)
	fire.emission_energy_multiplier = 3.0
	flame.material_override = fire
	flame.position.y = tip + 0.012
	flame.visible = false
	root.add_child(flame)
	var glow := OmniLight3D.new()
	glow.name = "Glow"
	glow.light_color = Color(1.0, 0.6, 0.25)
	glow.light_energy = 0.0
	glow.omni_range = 0.35
	glow.position.y = tip + 0.02
	root.add_child(glow)
	return root


## The glass piece: a round base with water in it, a tall tube, a downstem and a bowl. In
## metres, about a third of Spike's height.
static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "Bong"
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.82, 1.0, 0.62)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.08
	glass.metallic_specular = 0.9
	glass.rim_enabled = true
	glass.rim = 1.0
	glass.rim_tint = 0.0
	glass.emission_enabled = true
	glass.emission = Color(0.12, 0.2, 0.28)
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.35, 0.6, 0.45, 0.7)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.7, 0.72, 0.76)
	steel.metallic = 0.8
	steel.roughness = 0.3
	var herb := StandardMaterial3D.new()
	herb.albedo_color = Color(0.32, 0.5, 0.18)
	var base := MeshInstance3D.new()
	var bs := SphereMesh.new()
	bs.radius = 0.075
	bs.height = 0.12
	base.mesh = bs
	base.material_override = glass
	base.position.y = 0.06
	root.add_child(base)
	var w := MeshInstance3D.new()
	var ws := SphereMesh.new()
	ws.radius = 0.062
	ws.height = 0.07
	w.mesh = ws
	w.material_override = water
	w.position.y = 0.045
	root.add_child(w)
	var tube := MeshInstance3D.new()
	var ts := CylinderMesh.new()
	ts.top_radius = 0.032
	ts.bottom_radius = 0.028
	ts.height = 0.26
	tube.mesh = ts
	tube.material_override = glass
	tube.position.y = 0.23
	root.add_child(tube)
	var mouth := MeshInstance3D.new()
	var ms := TorusMesh.new()
	ms.inner_radius = 0.028
	ms.outer_radius = 0.038
	mouth.mesh = ms
	mouth.material_override = glass
	mouth.position.y = 0.36
	root.add_child(mouth)
	var stem := MeshInstance3D.new()
	var ss := CylinderMesh.new()
	ss.top_radius = 0.009
	ss.bottom_radius = 0.009
	ss.height = 0.1
	stem.mesh = ss
	stem.material_override = steel
	stem.position = Vector3(0.0, 0.1, 0.07)
	stem.rotation.x = deg_to_rad(45.0)
	root.add_child(stem)
	var bowl := MeshInstance3D.new()
	var bw := CylinderMesh.new()
	bw.top_radius = 0.026
	bw.bottom_radius = 0.01
	bw.height = 0.03
	bowl.mesh = bw
	bowl.material_override = steel
	bowl.position = Vector3(0.0, 0.14, 0.11)
	bowl.name = "Bowl"
	root.add_child(bowl)
	var bud := MeshInstance3D.new()
	var bd := SphereMesh.new()
	bd.radius = 0.02
	bd.height = 0.025
	bud.mesh = bd
	bud.material_override = herb
	bud.name = "Bud"
	bud.position = Vector3(0.0, 0.158, 0.11)
	root.add_child(bud)
	return root


## Smoke: soft grey-green puffs that rise, swell and fade. `burst` is how many at once.
static func smoke(amount: int, push: Vector3, life: float = 2.6) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = push.normalized()
	pm.spread = 40.0
	pm.initial_velocity_min = push.length() * 0.6
	pm.initial_velocity_max = push.length()
	pm.gravity = Vector3(0, 0.35, 0)
	pm.damping_min = 0.8
	pm.damping_max = 1.6
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.4))
	grow.add_point(Vector2(1, 2.6))
	var gc := CurveTexture.new()
	gc.curve = grow
	pm.scale_curve = gc
	var grad := Gradient.new()
	grad.set_color(0, Color(0.9, 0.93, 0.88, 0.0))
	grad.add_point(0.15, Color(0.9, 0.93, 0.88, 0.32))
	grad.set_color(grad.get_point_count() - 1, Color(0.82, 0.86, 0.82, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.16)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = _puff_texture()
	quad.material = mat
	p.draw_pass_1 = quad
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.25
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.03
	# (Last: its shader is written as it is handed over, and once more for each kind of thing changed after.)
	p.process_material = pm
	return p


static var _puff: Texture2D


static func _puff_texture() -> Texture2D:
	if _puff != null:
		return _puff
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 64
	t.height = 64
	_puff = t
	return _puff
