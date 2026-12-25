extends RefCounted
## WHO TALKS OVER WHOM: with -- --voices, every line a probe hears is printed with its caption, and what is wrong with it.
##   VOICE 12.40 spike/say_so_who_s_left 1.21 s [So. Who's left?]
##   VOICE BAD over: two voices at once.  VOICE BAD cut: gone before it was said.  VOICE BAD stays: the same caption 2.5 s after the voice, or after the film.
## Run it at the real clock (no --fixed-fps): the voices are played at it.
## One line in the probe's _run: (load("res://scenes/test/voice_watch.gd") as Script).call("on", self)


static func on(tree: SceneTree) -> void:
	if not OS.get_cmdline_user_args().has("--voices"):
		return
	var on_air := {}  # instance id -> [name, from, seconds]
	var cap := ["", 0.0, 0.0, false]  # the caption, since, the voice that said it ended at (0: none did), told
	var began := Time.get_ticks_msec()
	tree.process_frame.connect(func() -> void:
		var now := (Time.get_ticks_msec() - began) / 1000.0
		var cin := Cinematic.shared(tree)
		var label := cin.get("_caption") as Label
		var shown := label.text if label != null and label.modulate.a > 0.05 and float(cin.get("_cap_target")) > 0.0 else ""
		if shown != cap[0]:
			if shown != "":
				print("CAPTION %.2f [%s]" % [now, shown.replace("\n", " ")])
			cap[0] = shown
			cap[1] = now
			cap[2] = 0.0
			cap[3] = false
		var heard := {}
		for kind in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
			for p in tree.root.find_children("*", kind, true, false):
				var s := p.get("stream") as AudioStream
				if s == null or not bool(p.get("playing")) or p.is_queued_for_deletion() or not s.resource_path.contains("/voice/proof/"):
					continue
				var id := p.get_instance_id()
				heard[id] = true
				if not on_air.has(id):
					var what := s.resource_path.get_slice("/proof/", 1).get_basename()
					print("VOICE %.2f %s %.2f s [%s]" % [now, what, s.get_length(), shown.replace("\n", " ")])
					for o: Array in on_air.values():
						if now < float(o[1]) + float(o[2]) - 0.1:
							print("VOICE BAD over: %s, and %s has %.2f s to go" % [what, o[0], float(o[1]) + float(o[2]) - now])
					on_air[id] = [what, now, s.get_length()]
		for id: int in on_air.keys():
			if not heard.has(id):
				var o: Array = on_air[id]
				if now < float(o[1]) + float(o[2]) - 0.25:
					print("VOICE BAD cut: %s, %.2f s before its end" % [o[0], float(o[1]) + float(o[2]) - now])
				on_air.erase(id)
				cap[2] = now
		if shown != "" and not cap[3] and on_air.is_empty() and (cap[2] > 0.0 and now > cap[2] + 2.5 or not cin.playing and now > cap[1] + 0.5):
			print("VOICE BAD stays: [%s] at %.2f" % [shown.replace("\n", " "), now])
			cap[3] = true)
