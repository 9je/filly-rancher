extends SceneTree
## WHAT THE RAIL AND THE LAMPS COST A FRAME (world/home_knots.gd, world/home_lamps.gd): every call of theirs timed by itself, over an evening
## and a morning with full rails.   COST {who} calls, middle, worst (ms), the worst five and when     COST_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const Generator := preload("res://systems/pony_generator.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	var pens: Array[Node3D] = []
	for s: Node in ranch.call("_plot_slots"):
		if s.call("get_built") == null and pens.size() < 3:
			if s.has_method("set_overgrown"):
				s.call("set_overgrown", false)
			s.call("build", load("res://data/plots/pen_grand.tres"))
		if s.call("get_built") != null:
			pens.append(s.call("get_built"))
	for i in 18:
		var inst := PonyInstance.create([&"stock_shy", &"stock_bold", &"stock_curious"][i % 3])
		inst.stock = Generator.generate(500 + i * 7).to_dict()
		pens[i % pens.size()].call("add_pony", inst)
	for i in 240:
		await physics_frame
	var player: Node3D = ranch.get("player")
	player.global_position = (pens[0].call("gate_point") as Vector3) + Vector3(0, 0.3, 0)
	var who := {"knots": ranch.call("home_knots"), "lamps": ranch.call("home_lamps"), "yard": ranch.call("home_yard"), "pass": ranch.call("home_pass")}
	for n: Node in who.values():
		n.set_process(false)
	var times := {"knots": [], "lamps": [], "yard": [], "pass": []}
	for part: Array in [[1, 5, 1500], [2, 5, 600], [3, 5, 1800], [0, 6, 300]]:
		for n: Node in who.values():
			n.call("tick", part[0], part[1])
		for f in int(part[2]):
			await process_frame
			if part[0] == 3 and f % 400 == 200:
				for l: Dictionary in (who.lamps.get("lamps") as Dictionary).values():
					player.global_position = (l.root as Node3D).global_position + Vector3(0, -1.6, 0)
					who.lamps.call("use")
			if f % 200 == 60:
				# (Gems made, a pen fed.)
				pens[0].set("_gems_by_rarity", {0: 6, 2: 3})
				for inst: Object in pens[0].call("ponies"):
					pens[0].emit_signal("fed", inst.get("uid"), &"hay")
			for k: String in who:
				var c := Time.get_ticks_usec()
				who[k].call("_process", 1.0 / 60.0)
				times[k].append([float(Time.get_ticks_usec() - c) / 1000.0, "phase %d frame %d" % [part[0], f]])
	# THE SLUMBER PARTY, all six of them, and the small things of an evening: each frame's _process and _physics_process together.
	var g: Node3D = ranch.call("home_slumber")
	var ev: Node3D = ranch.call("home_evening")
	for n: Node in [g, ev]:
		n.set_process(false)
		n.set_physics_process(false)
	times["slumber"] = []
	times["evening"] = []
	for n in 6:
		(ranch.call("get_story") as Object).call("set_var", "slumber_day", -9)
		(ranch.call("get_story") as Object).call("set_var", "slumber_n", n)
		for part: Array in [[1, 10], [2, 2400]]:
			for other: String in ["lamps", "pass"]:
				who[other].call("tick", part[0], 10 + n)
			g.call("tick", part[0], 10 + n)
			ev.call("tick", part[0], 10 + n)
			var where := g.call("_where") as Node3D
			player.global_position = (where.call("gate_point") as Vector3) + ((where.call("gate_point") as Vector3) - where.global_position).normalized() * 3.0 + Vector3(0, 0.3, 0)
			# (With no picture StageActor.may_stand does not wait for her body to be put together on other threads; the game does.)
			var waited := 0
			while part[0] == 1 and not StageActor.at_hand(&"twilight") and waited < 1200:
				waited += 1
				await process_frame
			if part[0] == 1:
				print("COST twilight at hand after %d frames: %s" % [waited, waited < 1200])
			for f in int(part[1]):
				await process_frame
				var c := Time.get_ticks_usec()
				g.call("_process", 1.0 / 60.0)
				g.call("_physics_process", 1.0 / 60.0)
				if int(g.get("state")) == 1 and int(g.get("_done_day")) != 10 + n and part[0] == 2:
					g.call("begin")
				elif bool(g.get("busy")) and f % 20 == 0 and String(g.call("offer", player.global_position)) != "":
					g.call("use")
				times.slumber.append([float(Time.get_ticks_usec() - c) / 1000.0, "party %d %s frame %d made %s" % [n, g.get("step"), f, g.get("_made")]])
				c = Time.get_ticks_usec()
				ev.call("_process", 1.0 / 60.0)
				times.evening.append([float(Time.get_ticks_usec() - c) / 1000.0, "frame %d" % f])
	for k: String in times:
		var a: Array = times[k]
		a.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		print("COST %s pens %d calls %d middle %.3f worst %s" % [k, pens.size(), a.size(), a[a.size() / 2][0], a.slice(0, 5)])
	print("COST_DONE")
	quit(0)
