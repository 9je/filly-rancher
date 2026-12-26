extends Node
## EVERY LINE SAID, AND WHEN, in the game's own clock (so --fixed-fps faster than life is fine): FILLY_VOICE_BOOK names a file,
## systems/cinematic.gd wakes this in place of stage_watch.gd, and whatever probe plays, each thing heard or read is one line of
## JSON in it. tools/voice_pace.py runs the probes, makes the list and says what a person would call odd.
##   scene / shot / end    a film begins, cuts, is over
##   lens                  where the camera stands (six frames into a shot, and at its end): from, the way it looks, fov
##   voice                 a take starts: whose, how long, how long till her mouth moves (null: it never did)
##   hush                  and stops: `short` seconds before its end (0: it was said whole)
##   cap / capoff          a caption in the bar            bub / buboff   words over somepony's head
var out := OS.get_environment("FILLY_VOICE_BOOK")
var t := 0.0
var _f: FileAccess
var _by := ""
var _air := {}  # player -> [take, from, length, real ms it began]
var _new: Array[Node] = []
var _mouths: Array[Node] = []
var _cap := ""
var _bub := {}
var _wait := {}  # a voice whose mouth has not moved yet -> since


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000
	_f = FileAccess.open(out, FileAccess.WRITE)
	get_tree().node_added.connect(_came)
	for n in get_tree().root.find_children("*", "Node", true, false):
		_came(n)


func _came(n: Node) -> void:
	if n is AudioStreamPlayer or n is AudioStreamPlayer3D:
		_new.append(n)
	elif n is PonyActing:
		_mouths.append(n)


func _put(what: String, more := {}) -> void:
	var d := {"t": snappedf(t, 0.01), "e": what}
	d.merge(more)
	_f.store_line(JSON.stringify(d))
	_f.flush()


## As stage_watch.gd: what the Cinematic tells it.
func wants_whole() -> bool:
	return true


func scene_starts(by: String) -> void:
	_by = by
	_put("scene", {"by": by})


var _lens_in := -1


func _lens(what: String) -> void:
	var c := get_viewport().get_camera_3d()
	if c == null or _by == "":
		return
	var p := c.global_position
	var f := -c.global_basis.z
	_put("lens", {"at": what, "p": [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)], "f": [snappedf(f.x, 0.001), snappedf(f.y, 0.001), snappedf(f.z, 0.001)], "fov": snappedf(c.fov, 0.1)})


func shot_starts(i: int, s: Dictionary, of := 1) -> void:
	if i > 0:
		_lens("end")
	_lens_in = 6
	_put("shot", {"i": i, "of": of, "time": s.get("time", 2.0), "until": (s.get("until", Callable()) as Callable).is_valid(), "here": s.get("from", "here") is String})


func scene_ends(skipped: bool) -> void:
	_lens("end")
	_put("end", {"by": _by, "skipped": skipped})
	_by = ""


func _process(delta: float) -> void:
	t += delta
	_lens_in -= 1
	if _lens_in == 0:
		_lens("start")
	_new = _new.filter(func(n: Variant) -> bool: return is_instance_valid(n))
	for p: Node in _new.duplicate():
		var s := p.get("stream") as AudioStream
		if s == null or _air.has(p) or not bool(p.get("playing")) or p.is_queued_for_deletion() or not s.resource_path.contains("/voice/"):
			continue
		var take := s.resource_path.get_slice("/voice/", 1).trim_prefix("proof/").get_basename()
		var far := -1.0
		if p is Node3D and get_viewport().get_camera_3d() != null:
			far = (p as Node3D).global_position.distance_to(get_viewport().get_camera_3d().global_position)
		_air[p] = [take, t, s.get_length() / maxf(0.1, float(p.get("pitch_scale"))), Time.get_ticks_msec()]
		_wait[p] = t
		_new.erase(p)
		_put("voice", {"take": take, "len": snappedf(_air[p][2], 0.01), "far": snappedf(far, 0.1), "by": _by})
	var gone: Array = []
	for p: Variant in _air:
		var a: Array = _air[p]
		var on := is_instance_valid(p) and not (p as Node).is_queued_for_deletion() and bool(p.get("playing"))
		var left := float(a[1]) + float(a[2]) - t
		# (The sound itself keeps real time: one that is through before the game's clock says so was heard whole.)
		if left <= 0.0:
			_put("hush", {"take": a[0], "short": 0.0})
			gone.append(p)
		elif not on and (Time.get_ticks_msec() - int(a[3])) / 1000.0 < float(a[2]) - 0.1:
			_put("hush", {"take": a[0], "short": snappedf(left, 0.01)})
			gone.append(p)
	for p: Variant in gone:
		_air.erase(p)
	if not _wait.is_empty():
		_mouths = _mouths.filter(func(n: Variant) -> bool: return is_instance_valid(n))
		var talks := _mouths.any(func(m: Node) -> bool: return bool(m.call("is_talking")))
		for p: Variant in _wait.keys():
			if talks:
				_put("mouth", {"after": snappedf(t - float(_wait[p]), 0.01)})
				_wait.erase(p)
			elif t - float(_wait[p]) > 0.5:
				_put("mouth", {"after": null})
				_wait.erase(p)
	var cin := get_parent()
	var label := cin.get("_caption") as Label
	var shown := label.text.replace("\n", " ") if label != null and bool(cin.get("visible")) and label.modulate.a > 0.05 and float(cin.get("_cap_target")) > 0.0 else ""
	if shown != _cap:
		if _cap != "":
			_put("capoff", {"text": _cap})
		if shown != "":
			_put("cap", {"text": shown, "by": _by})
		_cap = shown
	var now := {}
	for b: Node in get_tree().get_nodes_in_group(&"barks"):
		if b is Label3D and (b as Label3D).visible and not b.is_queued_for_deletion() and (b as Label3D).modulate.a > 0.5:
			var cam := get_viewport().get_camera_3d()
			now[b.get_instance_id()] = [(b as Label3D).text, (b as Label3D).global_position.distance_to(cam.global_position) if cam != null else -1.0]
	for k: int in _bub.keys():
		if not now.has(k):
			_put("buboff", {"text": _bub[k]})
			_bub.erase(k)
	for k: int in now:
		if not _bub.has(k):
			_bub[k] = now[k][0]
			_put("bub", {"text": now[k][0], "far": snappedf(now[k][1], 0.1), "by": _by})
