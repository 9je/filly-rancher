extends Node
## CLIPS CUT OFF. FILLY_CLIPS=1 on any probe that boots with ps_boot.gd: notes each time a clip that plays once (rear, hop, nod,
## startle ..) is replaced or begun anew before KEPT of it has been, and how far her bones jumped in that one frame.
##   CUT <metres> <who> <clip> at <how far through> -> <clip>  x<how often>  <distance to the lens>  <who called>
##   POP ..  the same, for a clip that goes round, left in one frame.
##   SHORT x4  the same clip cut short four times by the same hoof, however softly.
##   FLIP x7 in 3 s  one clip, another, the first again.
## A line comes again only when it got worse. Nothing is changed by it.

const KEPT := 0.85
## Metres in one frame, more than her clip does by itself. Below it a blend took care of it.
const JUMP := 0.16
## The same for one that goes round (idle, sit, trot) and is left for another: a snap from one pose to the next.
const POP := 0.25

var _was := {}
var _due: Array[Dictionary] = []
var _worst := {}
var _times := {}
var _flip := {}
var _flip_said := {}
var _t := 0.0
var _short := {}
var _lens := Vector3.INF
var _cut := false


static func on(tree: SceneTree) -> void:
	var w: Node = (load("res://scenes/test/clip_watch.gd") as GDScript).new()
	w.name = "ClipWatch"
	tree.root.add_child(w)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 4000
	get_tree().node_added.connect(_came)
	for n in get_tree().root.find_children("*", "AnimationPlayer", true, false):
		_came(n)


func _came(n: Node) -> void:
	var a := n as AnimationPlayer
	if a == null or a.animation_started.is_connected(_began):
		return
	a.animation_started.connect(_began.bind(a.get_instance_id()))
	_was[a.get_instance_id()] = {}


func _bones(a: AnimationPlayer) -> Skeleton3D:
	var r := a.get_node_or_null(a.root_node)
	if r == null:
		return null
	if r is Skeleton3D:
		return r
	var all := r.find_children("*", "Skeleton3D", true, false)
	return all[0] if not all.is_empty() else null


func _pose(s: Skeleton3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in s.get_bone_count():
		out.append(s.get_bone_global_pose(i).origin)
	return out


func _began(to: StringName, id: int) -> void:
	var was: Dictionary = _was.get(id, {})
	_flips(to, id)
	if was.is_empty() or was.is == to and was.round or not was.round and float(was.at) >= float(was.long) * KEPT:
		return
	var a := instance_from_id(id) as AnimationPlayer
	var s := _bones(a)
	if s == null or not s.is_visible_in_tree():
		return
	var by := ""
	for t in Engine.capture_script_backtraces():
		for i in mini(t.get_frame_count(), 9):
			var f := t.get_frame_file(i).get_file()
			if f != "clip_watch.gd":
				by += " %s:%d" % [f, t.get_frame_line(i)]
	# (Blended or not, graze apart, in which she hardly moves: the same clip cut short over and over is never once seen whole.)
	if not was.round and not was.is in ["halt", "graze"]:
		var again := "%s %s%s" % [a.get_instance_id(), was.is, by]
		_short[again] = int(_short.get(again, 0)) + 1
		if _short[again] in [4, 12, 40]:
			print("SHORT x%d %s %s at %.0f%% -> %s |%s" % [_short[again], a.owner.name if a.owner != null else a.get_path(), was.is, 100.0 * float(was.at) / float(was.long), to, by])
	_due.append({"a": id, "s": s.get_instance_id(), "was": was, "to": to, "pose": _pose(s), "by": by, "t": 0, "hid": a.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL})
	_was[id] = {}


## One clip and another and the first again, more often than legs can follow: somepony asks for one, something else for the other.
func _flips(to: StringName, id: int) -> void:
	var f: Array = _flip.get_or_add(id, [])
	if not f.is_empty() and f[-1][1] == to:
		return
	f.append([_t, to])
	while f[0][0] < _t - 3.0:
		f.pop_front()
	if f.size() < 7 or _t < float(_flip_said.get(id, -99.0)):
		return
	_flip_said[id] = _t + 20.0
	var a := instance_from_id(id) as AnimationPlayer
	var s := _bones(a)
	if s == null or not s.is_visible_in_tree():
		return
	var cam := get_viewport().get_camera_3d()
	var by := ""
	for t in Engine.capture_script_backtraces():
		for i in mini(t.get_frame_count(), 9):
			by += " %s:%d" % [t.get_frame_file(i).get_file(), t.get_frame_line(i)]
	print("FLIP x%d in 3 s %s %s  %.0f m |%s" % [f.size(), a.owner.name if a.owner != null else a.get_path(), ">".join(f.map(func(q: Array) -> String: return q[1])),
		cam.global_position.distance_to(s.global_position) if cam != null else -1.0, by.replace(" clip_watch.gd", "")])


func _process(d: float) -> void:
	_t += d
	# (Behind a cut of the lens nopony sees it.)
	var cam := get_viewport().get_camera_3d()
	var at := cam.global_position if cam != null else Vector3.INF
	var jumped := _lens.is_finite() and at.is_finite() and at.distance_to(_lens) > 1.2
	_cut = jumped or not at.is_finite()
	_lens = at
	for q: Dictionary in _due.duplicate():
		_due.erase(q)
		_look(q)
	for id: int in _was.keys():
		if not is_instance_id_valid(id):
			_was.erase(id)
			continue
		var a := instance_from_id(id) as AnimationPlayer
		var now := {}
		if a.is_playing() and a.current_animation != "":
			var an := a.get_animation(a.current_animation)
			if an.length > 0.2 and a.get_playing_speed() > 0.0:
				now = {"is": a.current_animation, "at": a.current_animation_position, "long": an.length, "round": an.loop_mode != Animation.LOOP_NONE}
		_was[id] = now


func _look(q: Dictionary) -> void:
	if not is_instance_id_valid(q.a) or not is_instance_id_valid(q.s):
		return
	var a := instance_from_id(q.a) as AnimationPlayer
	var s := instance_from_id(q.s) as Skeleton3D
	# (Asked for again while it went on: nothing happened.)
	if a.current_animation == q.was.is and a.current_animation_position >= float(q.was.at):
		return
	var now := _pose(s)
	var far := 0.0
	var size := s.global_basis.get_scale().x
	for i in mini(now.size(), (q.pose as PackedVector3Array).size()):
		far = maxf(far, now[i].distance_to(q.pose[i]) * size)
	if far < (POP if q.was.round else JUMP) or _cut:
		return
	var who := ""
	var p: Node = a
	while p != null and p != get_tree().root:
		if p is StageActor or p is Npc or p is Pony or p is CharacterBody3D:
			who = str(p.get("id")) if p.get("id") != null and str(p.get("id")) != "" else String(p.name)
			break
		p = p.get_parent()
	# (Out of the picture her clip goes on five times a second, a whole blend in one of them: systems/unseen.gd. Nopony sees that.)
	if (q.hid or a.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL) and not p is Pony:
		return
	var key := "%s>%s%s" % [q.was.is, q.to, q.by]
	_times[key] = int(_times.get(key, 0)) + 1
	if far < float(_worst.get(key, 0.0)) * 1.25 and _times[key] not in [5, 20, 80]:
		return
	_worst[key] = maxf(far, float(_worst.get(key, 0.0)))
	var cam := get_viewport().get_camera_3d()
	print(("POP" if q.was.round else "CUT") + " %.2f %s %s at %.0f%% -> %s x%d  %.0f m %s |%s" % [far, who, q.was.is, 100.0 * float(q.was.at) / float(q.was.long), q.to, _times[key],
		cam.global_position.distance_to(s.global_position) if cam != null else -1.0, "film" if Cinematic.is_playing() else "", q.by])
