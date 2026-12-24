extends SceneTree
## THE THREE GAMES OF THE URSA BY THEMSELVES (world/ursa_play.gd): no ranch, level ground, a person at the keys.
## A minute of them in a few seconds.   -- [--clumsy] [--dump=<abs file>] (where all of it was, ten times a second)
##   URSA_BENCH_DONE
const Play := preload("res://world/ursa_play.gd")
const Hooves := preload("res://scenes/test/ursa_hooves.gd")
var p: Play
var cam: Camera3D
var log_ := []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	RnlLayout.active = true
	var h := Hooves.new()
	var dump := ""
	for a in OS.get_cmdline_user_args():
		if a == "--clumsy":
			h.clumsy = true
		elif a.begins_with("--dump="):
			dump = a.substr(7)
	var you := CharacterBody3D.new()
	var v := Node3D.new()
	v.name = "Visuals"
	you.add_child(v)
	root.add_child(you)
	cam = Camera3D.new()
	root.add_child(cam)
	cam.current = true
	p = Play.new()
	root.add_child(p)
	p.setup(you, you, func(_x: float, _z: float) -> float: return 3.0)
	while not p.ready_up():
		await process_frame
	p.tower = Node3D.new()
	root.add_child(p.tower)
	h.tree = self
	h.player = you
	h.p = p
	for part: Array in [["run", func() -> void: p.start_run(0)], ["back", func() -> void: p.start_run(1)], ["milk", p.start_lure], ["rock", p.start_rock]]:
		h.let_go()
		(part[1] as Callable).call()
		p.set_process(false)
		var t := 0.0
		var cost := 0
		var worst := 0
		while not p.over and t < 150.0:
			var name_ := String(part[0])
			if name_ == "rock":
				cam.look_at_from_position(Vector3(-72.4, 9.4, -9.2), Vector3(-66, 10.4, -22))
			else:
				cam.look_at_from_position(p.rig.global_position, p.aim.global_position)
			if name_ == "milk":
				h.milk(t)
			elif name_ == "rock":
				h.rock()
			else:
				h.street(t)
			var a := Time.get_ticks_usec()
			# (_process, without a film round it.)
			p._t += 1.0 / 60.0
			match p.mode:
				Play.RUN:
					p._run(1.0 / 60.0)
				Play.LURE:
					p._lure(1.0 / 60.0)
				Play.ROCK:
					p._rock(1.0 / 60.0)
			var us := Time.get_ticks_usec() - a
			cost += us
			worst = maxi(worst, us)
			if int(t * 60.0) % 6 == 0:
				log_.append([name_, snappedf(t, 0.1), _v(you.global_position), _v(p.bear.global_position), snappedf(p.bear.rotation.y, 0.01), p._milk.map(func(m: Dictionary) -> Array: return [snappedf(m.p.x, 0.1), snappedf(m.p.y, 0.1), m.in]),
					p._paws.map(func(d: Dictionary) -> Array: return [_v((d.mark as Node3D).global_position), snappedf(d.t, 0.01)])])
			await process_frame
			t += 1.0 / 60.0
		print("URSA_BENCH %-5s %5.1f s   hits %d trips %d dodged %d milk %d rocked %d/%d   %d us a frame, %d at worst%s" % [part[0], t, p.hits, p.trips, p.dodged, p.loaded, p.good, p.tried,
			cost / maxi(1, int(t * 60.0)), worst, "" if p.over else "   NOT OVER"])
	h.let_go()
	if dump != "":
		var f := FileAccess.open(dump, FileAccess.WRITE)
		f.store_string(JSON.stringify(log_))
		f.close()
	p.strike()
	await process_frame
	print("URSA_BENCH_DONE")
	quit()


func _v(a: Vector3) -> Array:
	return [snappedf(a.x, 0.1), snappedf(a.y, 0.1), snappedf(a.z, 0.1)]
