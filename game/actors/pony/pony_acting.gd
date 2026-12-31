class_name PonyActing
extends Node
## A PONY'S ACTING: her face for cutscenes and encounters, from the show's own expression set.
##
## The PonySFM donors ship the ReVAmped facial flexes (blink, lowered lids, grin, smirk, frown,
## O mouth, cheeks, a dozen brows); tools/export_blend.py --morphs keeps the ones listed in its
## FACE_KEEP as glTF blend shapes. This node drives them:
##   express(&"laugh")       -- a named face, reached pose to pose (fast in, then held, as the
##                              show animates: no floaty blend);
##   blink(), auto blinks    -- the model's own closed lid, not PonyFace's painted disc;
##   say(seconds)            -- a talking mouth that flaps over the current face;
##   gaze(Vector2)           -- the irises slide (PonyFace's eye shader), on top of Derpy's own.
## The flexes' corrective shapes ("JawOpen_MouthGrinL") are driven as the product of their
## parts, as Source does, so mixed faces hold together.
##
## A pony without flexes (the Mane Six's tier-a rig) gets a working no-op: has_face() is false.

## Show timing: a new face lands in about four frames at 30 fps, then holds.
const SNAP := 0.13

## Named faces: base flex name -> weight. A base matches "X" or the rig's stereo "XL".
const FACES := {
	&"neutral": {},
	# (The brows up, not the "delight" ones: they tip up in the middle, and every smile in town was a worried one.)
	&"happy": {&"MouthGrin": 0.55, &"Cheeks": 0.25, &"SurpriseBrows": 0.3},
	&"grin": {&"MouthGrin": 0.85, &"Cheeks": 0.5, &"SurpriseBrows": 0.45},
	&"laugh": {&"CloseEyes": 1.0, &"HappyEyes": 1.0, &"Cheeks": 0.8, &"MouthGrin": 1.0, &"JawOpen": 0.36, &"DelightBrows": 1.0},
	&"deadpan": {&"LidLowerer": 1.0, &"CloseEyes": 0.28, &"MouthPuckerer": 0.2},
	&"deadpan_warm": {&"LidLowerer": 1.0, &"CloseEyes": 0.24, &"MouthSmirk": 0.3},
	# (Owner 2026-12-24, Derpy: "hilariously bad looks like scream". It was JawOpen 0.6, MouthO 1.)
	&"gasp": {&"JawOpen": 0.2, &"MouthO": 0.6, &"SurpriseBrows": 1.0},
	&"worried": {&"MouthWorry": 1.0, &"ConcernBrows": 1.0},
	&"sad": {&"Sad": 1.0, &"MouthFrown": 0.8, &"SadBrows": 1.0, &"LidLowerer": 0.3},
	&"wince": {&"CloseEyes": 1.0, &"Angry": 0.6, &"MouthStretch": 0.9, &"FrownBrows": 0.7},
	&"smug": {&"MouthSmirk": 0.9, &"LidLowerer": 0.45, &"SarcasmBrows": 0.8},
	&"shy": {&"MouthCurve": 0.5, &"LidLowerer": 0.35, &"ConcernBrows": 0.5, &"Cheeks": 0.3},
	&"dazed": {&"LidLowerer": 0.3, &"MouthO": 0.15, &"JawOpen": 0.07, &"MouthWorry": 0.35, &"ConfusedBrows": 0.8},
	# Owner, cinema take 4 ("faces are kinda funny especially the open mouth"): Derpy's knocked
	# silly as a lopsided smile, her surprise as a small "oh", no dark open jaw.
	&"dazed_goofy": {&"LidLowerer": 0.3, &"MouthCurve": 0.55, &"ConfusedBrows": 0.8},
	&"oh": {&"MouthO": 0.45, &"JawOpen": 0.12, &"SurpriseBrows": 1.0},
	&"sing": {&"JawOpen": 0.35, &"MouthO": 0.45, &"SurpriseBrows": 0.6},
	&"angry": {&"Angry": 1.0, &"MouthFrown": 0.6, &"AngryBrows": 1.0},
	## Out in the valley (Pony._field_face): the half-lidded look, and asleep.
	&"coy": {&"LidLowerer": 0.6, &"MouthSmirk": 0.7, &"SarcasmBrows": 0.5},
	&"asleep": {&"CloseEyes": 1.0, &"MouthCurve": 0.3},
	## A dare (Rainbow Dash): the smirk shape lifts one corner only, and is lost from her other side.
	&"cocky": {&"MouthGrin": 0.8, &"LidLowerer": 0.5, &"SarcasmBrows": 0.8, &"FocusedBrows": 0.4},
	&"determined": {&"LidLowerer": 0.25, &"MouthSmirk": 0.5, &"FocusedBrows": 1.0},
}

## Seconds between blinks, min and max; a blink takes BLINK_TIME.
@export var blink_interval := Vector2(2.4, 5.0)
const BLINK_TIME := 0.15

var face_name: StringName = &"neutral"
var _meshes: Array[MeshInstance3D] = []
## Per mesh: {base name: blend index}, and its correctives [[index, [base, ...]], ...].
var _index: Array[Dictionary] = []
var _correct: Array[Array] = []
var _from := {}
var _to := {}
var _now := {}
var _t := 1.0
var _snap := SNAP
var _blink_left := 3.0
## Off: no auto blinks (an unblinking stare); a blink() still blinks.
var blinks := true
var _blink_phase := -1.0
var _talk_left := 0.0
## How wide her mouth goes when she talks: 1 for most ponies, small for a mumbler (Maud).
var talk_size := 1.0
## Run the weights with no face shapes to write (for a bone-driven face; none yet: the
## ReVAmped jaw bone moves only the tongue, cinema take 6).
var bone_driven := false
## A spoken line's loudness, 0..1 at ENV_RATE a second (say_line): her jaw follows the
## syllables of the real take instead of a made-up rhythm.
const ENV_RATE := 60.0
var _env := PackedFloat32Array()
var _env_t := -1.0
var _talk_t := 0.0
var _rng := RandomNumberGenerator.new()
var _face: PonyFace
## The eye-shader materials and her coat colour: a shut lid also paints the eye in coat, or
## the eyeball's iris ghosts through the closed lid (face_d1 render).
var _eye_mats: Array[ShaderMaterial] = []
var _coat := Color(0.9, 0.9, 0.9)
## The painted lid's color when the coat texture's commonest color is not the coat (Rainbow
## Dash: it sampled gray, cinema take 6). Alpha 0 means sample the texture.
var coat_override := Color(0, 0, 0, 0)
## Off where the model's own lids close (Rainbow Dash's face-key export): the eye shader's
## painted lid then only drew a gray half-lid over a white eye (cinema take 6).
var painted_lid := true
var _eye_lid_written := -1.0
## Leave the painted lid its own color (a dyed pony's coat is not her texture's).
var own_lid_color := false
## What was last written, and how long ago: 90 shapes are set only when the face moves. Set again
## now and then anyway, since her mesh may be swapped for its LOD'd copy (pony_lod.gd).
var _irises: Array[MeshInstance3D] = []
var _irises_hidden := false
## Their eyeballs: lash black behind a shut lid, so the nick the lids leave at the inner corner
## is the end of the lash line (white, it was a chip; gone, a hole through her head).
var _whites: Array[MeshInstance3D] = []
var _white_mats := {}
## The Mane Six's rig shuts her eyes DOWN, asleep; laughing, the show's curve up (owner
## 2026-12-22, "all the laugh eyes are a little weird"). Their export has HappyEyes for that, in
## place of CloseEyes; the PonySFM heads get the same curve from CloseEyes with Cheeks.
var _happy_eyes := false
## Their top teeth, shown on a grin or a laugh only (PonyVisuals hides them on a resting mouth).
var _teeth: Array[MeshInstance3D] = []
var _written := {}
var _written_ago := 0.0
const REWRITE := 0.5


## Find or add the acting node on a built pony body (PonyVisuals.build's root).
static func attach(body: Node) -> PonyActing:
	var have := body.get_node_or_null(^"Acting") as PonyActing
	if have != null:
		return have
	var a := PonyActing.new()
	a.name = "Acting"
	body.add_child(a)
	return a


func _ready() -> void:
	_rng.randomize()
	_blink_left = _rng.randf_range(blink_interval.x, blink_interval.y)
	var root := get_parent()
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if (String(mi.name).begins_with("Base_Iris") or String(mi.name).begins_with("Base_EyeH")) and mi.visible:
			_irises.append(mi)
		elif String(mi.name).begins_with("Base_Eye") and mi.mesh != null:
			_whites.append(mi)
		if String(mi.name).begins_with("Base_TeethUpper"):
			_teeth.append(mi)
		if mi.mesh == null or mi.get_blend_shape_count() == 0:
			continue
		var idx := {}
		var corr := []
		for i in mi.get_blend_shape_count():
			var n := _shape_name(mi, i)
			if n.contains("_"):
				var parts: Array[StringName] = []
				for p in n.split("_"):
					parts.append(StringName(_base(p)))
				corr.append([i, parts])
			else:
				idx[StringName(_base(n))] = i
		_happy_eyes = _happy_eyes or idx.has(&"HappyEyes")
		_meshes.append(mi)
		_index.append(idx)
		_correct.append(corr)
	var faces := root.find_children("Face", "SkeletonModifier3D", true, false)
	_face = faces[0] as PonyFace if not faces.is_empty() else null
	if _face != null and has_face():
		# The painted-disc blink and the mood lids give way to the real lids.
		_face.flex_face = true


## Off again: the shapes back to rest and her own small face (blinks, moods) in charge.
func drop() -> void:
	for mi in _meshes:
		for i in mi.get_blend_shape_count():
			mi.set_blend_shape_value(i, 0.0)
	for iris in _irises:
		if _irises_hidden and is_instance_valid(iris):
			iris.visible = true
	_shut_whites(false)
	for t in _teeth:
		if is_instance_valid(t):
			t.visible = false
	if _face != null:
		_face.flex_face = false
	queue_free()


func has_face() -> bool:
	return not _meshes.is_empty()


## Land on a named face (FACES) in `snap` seconds; 0 cuts straight to it.
func express(name: StringName, snap: float = SNAP) -> void:
	if not FACES.has(name):
		push_warning("PonyActing: no face '%s'" % name)
		return
	face_name = name
	set_weights(FACES[name], snap)


## Any mix of base flexes, for a face the presets don't have.
func set_weights(w: Dictionary, snap: float = SNAP) -> void:
	_from = _now.duplicate()
	_to = w.duplicate()
	_snap = maxf(snap, 0.0001)
	_t = 0.0 if snap > 0.0 else 1.0


func blink() -> void:
	_blink_phase = 0.0


## A talking mouth for `seconds`, flapping over whatever face she wears.
func say(seconds: float) -> void:
	_talk_left = seconds


## Talk along with a voice take: `env` is its loudness envelope (see envelope_of()).
func say_line(env: PackedFloat32Array) -> void:
	_env = env
	_env_t = 0.0
	_talk_left = 0.0


func is_talking() -> bool:
	return _talk_left > 0.0 or _env_t >= 0.0


## The loudness envelope of a 16-bit PCM .wav file (any rate, mono or stereo), 0..1 at
## ENV_RATE a second, smoothed so the jaw moves by syllables, not by waveform.
static func envelope_of(path: String) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var bytes := FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()
	if bytes.size() < 44:
		return out
	var channels := bytes.decode_u16(22)
	var rate := bytes.decode_u32(24)
	var bits := bytes.decode_u16(34)
	if bits != 16:
		return out
	# Find the "data" chunk.
	var at := 12
	var data_at := -1
	var data_len := 0
	while at + 8 <= bytes.size():
		var id := bytes.slice(at, at + 4).get_string_from_ascii()
		var n := bytes.decode_u32(at + 4)
		if id == "data":
			data_at = at + 8
			data_len = mini(n, bytes.size() - data_at)
			break
		at += 8 + n + (n & 1)
	if data_at < 0:
		return out
	var frame := 2 * channels
	var per := int(rate / ENV_RATE)
	var frames := data_len / frame
	var peak := 0.0001
	var i := 0
	while i + per <= frames:
		var sum := 0.0
		var k := 0
		while k < per:
			var v := bytes.decode_s16(data_at + (i + k) * frame) / 32768.0
			sum += v * v
			k += 4
		var rms := sqrt(sum / float(per / 4))
		out.append(rms)
		peak = maxf(peak, rms)
		i += per
	# Normalise, then smooth: fast open, slower close, as a mouth moves.
	var prev := 0.0
	for j in out.size():
		var v := clampf(out[j] / peak, 0.0, 1.0)
		v = pow(v, 0.7)
		prev = v if v > prev else lerpf(prev, v, 0.35)
		out[j] = prev
	return out


## The same on a worker, for whoever can wait a frame or two. (With no picture: at once.)
static func envelope_soon(path: String, tree: SceneTree) -> PackedFloat32Array:
	if tree == null or preload("res://systems/reader.gd").no_picture:
		return envelope_of(path)
	var out: Array[PackedFloat32Array] = []
	var id := WorkerThreadPool.add_task(func() -> void: out.append(envelope_of(path)), false, "a line's loudness")
	while not WorkerThreadPool.is_task_completed(id):
		await tree.process_frame
	WorkerThreadPool.wait_for_task_completion(id)
	return out[0]


## Slide the irises (eye-shader UV, about -0.08..0.08), on top of her own gaze.
func gaze(offset: Vector2) -> void:
	if _face != null:
		_face.gaze_offset = offset


func _process(delta: float) -> void:
	if _meshes.is_empty() and not bone_driven:
		return
	_t = minf(_t + delta / _snap, 1.0)
	var k := _ease(_t)
	var keys := {}
	for b in _from:
		keys[b] = true
	for b in _to:
		keys[b] = true
	_now.clear()
	for b in keys:
		_now[b] = lerpf(float(_from.get(b, 0.0)), float(_to.get(b, 0.0)), k)
	# Blinks: skipped while the face already has her eyes shut.
	var shut := float(_now.get(&"CloseEyes", 0.0))
	var happy := float(_now.get(&"HappyEyes", 0.0)) if _happy_eyes else 0.0
	if happy > 0.0:
		_now[&"CloseEyes"] = shut * (1.0 - happy)
	if _blink_phase < 0.0:
		_blink_left -= delta
		if _blink_left <= 0.0 and shut < 0.5 and blinks:
			_blink_phase = 0.0
	if _blink_phase >= 0.0:
		_blink_phase += delta / BLINK_TIME
		if _blink_phase >= 1.0:
			_blink_phase = -1.0
			_blink_left = _rng.randf_range(blink_interval.x, blink_interval.y)
		else:
			_now[&"CloseEyes"] = maxf(shut, sin(_blink_phase * PI)) * (1.0 - happy)
	if _env_t >= 0.0:
		_env_t += delta
		var j := int(_env_t * ENV_RATE)
		if j >= _env.size():
			_env_t = -1.0
		else:
			var open := _env[j]
			# Open on the loud syllables, shut between words; the grin gives way as the jaw
			# drops so the mouth makes shapes, not a slot.
			var base := float(_now.get(&"JawOpen", 0.0))
			_now[&"JawOpen"] = clampf(base + open * 0.42 * talk_size, 0.0, 1.0)
			_now[&"MouthO"] = maxf(float(_now.get(&"MouthO", 0.0)), open * 0.3 * talk_size)
			if _now.has(&"MouthGrin"):
				_now[&"MouthGrin"] = float(_now[&"MouthGrin"]) * (1.0 - 0.55 * open)
	elif _talk_left > 0.0:
		_talk_left -= delta
		_talk_t += delta
		# Syllables: an uneven open-close around 7 a second, never fully shut mid word.
		var flap := 0.5 + 0.5 * sin(_talk_t * TAU * 3.6) * sin(_talk_t * TAU * 1.3 + 0.7)
		var base := float(_now.get(&"JawOpen", 0.0))
		_now[&"JawOpen"] = clampf(base + (0.08 + 0.3 * flap) * talk_size, 0.0, 1.0)
		if _now.has(&"MouthGrin"):
			_now[&"MouthGrin"] = float(_now[&"MouthGrin"]) * (1.0 - 0.5 * flap)
		_now[&"MouthO"] = maxf(float(_now.get(&"MouthO", 0.0)), 0.25 * (1.0 - flap) * talk_size)
	_written_ago += delta
	if _written_ago < REWRITE and _now == _written:
		return
	_written_ago = 0.0
	_written = _now.duplicate()
	_write()


## Fast in, soft landing: most of the move in the first frames, as the show snaps poses.
static func _ease(t: float) -> float:
	return 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 3.0)


func _collect_eyes() -> void:
	var root := get_parent()
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if m is ShaderMaterial and (m as ShaderMaterial).shader == PonyFace.EYE_SHADER:
				if not _eye_mats.has(m):
					_eye_mats.append(m)
			var worn := ToonStyler.worn_coat(mi, i)
			if worn.a > 0.0:
				_coat = worn
	if coat_override.a > 0.0:
		_coat = coat_override
	if own_lid_color:
		return
	for m in _eye_mats:
		m.set_shader_parameter(&"lid_color", _coat)


func _write() -> void:
	if _eye_mats.is_empty():
		_collect_eyes()
	var shut := smoothstep(0.3, 0.75, float(_now.get(&"CloseEyes", 0.0))) if painted_lid else 0.0
	if absf(shut - _eye_lid_written) > 0.002:
		_eye_lid_written = shut
		for m in _eye_mats:
			m.set_shader_parameter(&"lid", shut)
	# The Blender ponies' irises are meshes of their own, floating off the eyeball: a sliver of
	# them, and of the white, showed at the corner of a shut lid.
	var hide := float(_now.get(&"CloseEyes", 0.0)) > 0.7 or (_happy_eyes and float(_now.get(&"HappyEyes", 0.0)) > 0.7)
	for t in _teeth:
		if is_instance_valid(t):
			t.visible = float(_now.get(&"MouthGrin", 0.0)) > 0.6
	if hide != _irises_hidden:
		_irises_hidden = hide
		for iris in _irises:
			if is_instance_valid(iris):
				iris.visible = not hide
		_shut_whites(hide)
	for m in _meshes.size():
		var mi := _meshes[m]
		# (Lashes cut short since, fluttershy_hi.gd: a mesh with no shapes left, and an error a frame.)
		if mi.get_blend_shape_count() == 0:
			continue
		var idx: Dictionary = _index[m]
		for b in idx:
			mi.set_blend_shape_value(idx[b], float(_now.get(b, 0.0)))
		for c: Array in _correct[m]:
			var w := 1.0
			for p: StringName in c[1]:
				w *= float(_now.get(p, 0.0))
				if w <= 0.0:
					break
			mi.set_blend_shape_value(c[0], w)


## A PICTURE OF HER (ui/catch_card.gd): `take` is called with this face on her, whatever she is in the middle of, and she
## goes on where she was. Copied in the middle of a laugh she had black eyeballs, open lids and no irises (owner 2026-12-26,
## Rainbow Dash: "capture picture looked cursed af"; Rarity's too).
func with_face(face: StringName, take: Callable) -> Variant:
	var was := _now
	_now = (FACES[face] as Dictionary).duplicate()
	_write()
	var got: Variant = take.call()
	_now = was
	_write()
	return got


static var _lash_mats: Array[StandardMaterial3D] = []


func _shut_whites(on: bool) -> void:
	if _whites.is_empty() or (not on and _white_mats.is_empty()):
		return
	if _lash_mats.is_empty():
		for c in [ToonStyler.LASH_COLOR, Color(0, 0, 0, 0)]:
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = c
			if c.a < 1.0:
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_lash_mats.append(m)
	for mi in _whites:
		if not is_instance_valid(mi) or mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var key := [mi, i]
			if on:
				if not _white_mats.has(key):
					_white_mats[key] = mi.get_surface_override_material(i)
				# The first surface is the eyeball, the next its glass.
				mi.set_surface_override_material(i, _lash_mats[mini(i, 1)])
			elif _white_mats.has(key):
				mi.set_surface_override_material(i, _white_mats[key])
	if not on:
		_white_mats.clear()


static func _shape_name(mi: MeshInstance3D, i: int) -> String:
	var am := mi.mesh as ArrayMesh
	return String(am.get_blend_shape_name(i)) if am != null else ""


## "CloseEyesL" -> "CloseEyes" (the rig's stereo flexes carry an L and drive both eyes).
static func _base(n: String) -> String:
	return n.substr(0, n.length() - 1) if n.ends_with("L") and n.length() > 1 else n
