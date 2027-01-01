extends SceneTree
## THE CHORES OF HOME, one by one, with real keys, by somebody who does not know them: late, from the wrong side, twice, and off again
## halfway.   -- --people [--only=lamp,bed,upgrade,market,pen,feed,gems,edge]
##   CHORE {name} | {what was done} | {what came of it, with numbers}      CHORES_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const Generator := preload("res://systems/pony_generator.gd")
const R := preload("res://test_input/real_input.gd")
var ranch: Node3D
var player: CharacterBody3D
var hud: Node
var world: Object
var eco: Object
var gs: Object
var pen: Node3D
var slot: Node3D
var only: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _say(name: String, did: String, came: String) -> void:
	print("CHORE %s | %s | %s" % [name, did, came])


func _wait(s: float) -> void:
	for i in maxi(1, int(s * 60.0)):
		await physics_frame


func _tap(a: StringName = &"interact", hold := 0.08) -> void:
	R.press(a)
	await _wait(hold)
	R.release(a)
	await _wait(0.05)


func _stand(at: Vector3) -> void:
	player.global_position = ranch.call("_ground_point", at) + Vector3(0, 0.15, 0)
	player.velocity = Vector3.ZERO
	await _wait(0.7)


func _prompt() -> String:
	return String(hud.call("prompt_text"))


func _menu() -> String:
	return String(ranch.call("blocking_menu"))


func _bits() -> int:
	return int(eco.get("bits"))


func _shut() -> void:
	for i in 6:
		if _menu() == "" and not paused:
			return
		R.key(KEY_ESCAPE, true)
		await process_frame
		R.key(KEY_ESCAPE, false)
		for k in 12:
			await process_frame
	paused = false


func _clock(day: int, s: float) -> void:
	world.call("set_elapsed", 1200.0 * day + s)
	await _wait(1.5)


func _pony(i: int) -> PonyInstance:
	var inst := PonyInstance.create([&"stock_shy", &"stock_bold", &"stock_curious"][i % 3])
	inst.stock = Generator.generate(700 + i * 7).to_dict()
	Generator.bloom(PonyLook.from_dict(inst.stock))
	gs.call("add_pony", inst)
	return inst


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7).split(",")
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	hud = ranch.get_node(^"HUD")
	world = ranch.get("_world")
	eco = ranch.get("_economy")
	gs = ranch.get("_game_state")
	gs.set("autosave_enabled", false)
	for f in ["has_scoop", "met_fennel", "met_bramble", "met_pip", "depot_explained", "tumble_joined", "first_bloomed_delivery"]:
		(ranch.call("get_story") as Object).call("set_flag", f)
	for s: Node3D in ranch.call("_plot_slots"):
		if s.call("get_built") != null:
			slot = s
			pen = s.call("get_built")
			break
	print("CHORES pen %s at %s holds %d" % [slot.name, pen.global_position, pen.get("capacity")])
	pen.call("add_pony", _pony(1))
	ranch.set("_interactive", true)
	await _clock(2, 300.0)
	for name: String in ["lamp", "bed", "upgrade", "market", "pen", "feed", "gems", "edge", "pass", "slumber", "slumber1", "slumber7", "beds"]:
		if only.is_empty() and not name in ["slumber1", "slumber7"] or only.has(name):
			Cinematic.shared(self).skip()
			await _shut()
			await call("_" + name)
	print("CHORES_DONE")
	quit(0)


func _dirs() -> Dictionary:
	var out := ((pen.call("gate_point") as Vector3) - pen.global_position) * Vector3(1, 0, 1)
	out = out.normalized()
	return {"gate": out, "back": -out, "left": Vector3(-out.z, 0, out.x), "right": Vector3(out.z, 0, -out.x)}


## At the gate after dusk: what does E do, going by what is written?
func _lamp() -> void:
	await _clock(2, 700.0)
	await _wait(4.0)
	var hook: Vector3 = (ranch.call("home_lamps") as Node).call("hook", pen)
	var out: Vector3 = _dirs().gate
	for far: float in [0.35, 0.8, 1.3, 1.9]:
		await _stand(hook + out * far)
		var before := _prompt()
		await _tap()
		var l: Dictionary = (ranch.get("_home_lamps").get("lamps") as Dictionary).values()[0] if not (ranch.get("_home_lamps").get("lamps") as Dictionary).is_empty() else {}
		_say("lamp", "E %.2f m before it" % far, "'%s', lit after %s" % [before, l.get("lit", "no lamp")])
		await _shut()
		if not l.is_empty():
			l.lit = true


func _door() -> Vector3:
	var b := ranch.get_node(^"Buildings/Farmhouse") as Node3D
	return b.global_position + b.global_basis.z * (float(b.get("depth")) * 0.5 + 1.2)


func _bed() -> void:
	await _clock(3, 900.0)
	await _stand(_door())
	var p := _prompt()
	var from := player.global_position
	var t0 := float(world.call("elapsed"))
	R.press(&"interact")
	await _wait(0.08)
	R.release(&"interact")
	# Off again halfway, and E once more.
	R.press(&"move_forward")
	await _wait(0.25)
	await _tap()
	var ran := player.global_position.distance_to(from)
	await _wait(0.3)
	R.release(&"move_forward")
	var s := 0.0
	while bool(ranch.get("_sleeping")) and s < 30.0:
		await _wait(0.1)
		s += 0.1
	_say("bed", "'%s', then walks on and presses E again" % p, "moved %.1f m while the picture went dark, %.1f s till awake, slept %d s, woke %.1f m from the door, menu '%s'" % [
		ran, s + 0.7, int(float(world.call("elapsed")) - t0), player.global_position.distance_to(_door()), _menu()])
	await _shut()
	# Again at once in the morning.
	await _stand(_door())
	_say("bed", "in the morning, at the door", "'%s' at %d s into the day" % [_prompt(), int(fposmod(float(world.call("elapsed")), 1200.0))])


func _upgrade() -> void:
	await _clock(5, 300.0)
	var d := _dirs()
	for have: int in [0, 3000]:
		eco.set("bits", have)
		for side: String in d:
			await _stand(pen.global_position + (d[side] as Vector3) * 4.45)
			_say("upgrade", "%d bits, from the %s" % [have, side], "'%s'" % _prompt())
	await _stand(pen.global_position + (d.gate as Vector3) * 4.45)
	var cap := int(pen.get("capacity"))
	await _tap()
	await _wait(0.05)
	var menu := _menu()
	await _tap()
	await _wait(0.6)
	_say("upgrade", "E and E again at once", "menu '%s' then '%s', bits %d, holds %d then %d" % [menu, _menu(), _bits(), cap, int((slot.call("get_built") as Node).get("capacity"))])
	pen = slot.call("get_built")
	await _shut()


func _market() -> void:
	await _clock(5, 330.0)
	eco.set("bits", 60)
	var b := ranch.get_node(^"Buildings/Market") as Node3D
	await _stand(b.global_position + b.global_basis.z * (float(b.get("depth")) * 0.5 + 1.2))
	(gs.get("gems") as Object).call("add", 0, 5)
	var p := _prompt()
	await _tap()
	await _wait(0.6)
	var m: Object = ranch.get("market_menu")
	_say("market", "'%s' E" % p, "menu '%s' tab %s row %s footer '%s'" % [_menu(), m.call("tab"), m.call("selected_index"), m.call("footer_text")])
	# How many presses to a bale of hay, going by the pictures: E's friend is the space bar.
	var bits := _bits()
	await _tap(&"interact")
	await _wait(0.5)
	_say("market", "E again in the menu", "bits %d then %d, menu '%s'" % [bits, _bits(), _menu()])
	var pantry: Object = gs.get("inventory")
	var had := _food(pantry)
	R.key(KEY_RIGHT, true)
	await process_frame
	R.key(KEY_RIGHT, false)
	await _wait(0.4)
	bits = _bits()
	await _tap(&"ui_accept")
	await _wait(0.5)
	_say("market", "the other tab, Enter", "bits %d then %d, food %d then %d, tab %s, footer '%s'" % [bits, _bits(), had, _food(pantry), m.call("tab"), m.call("footer_text")])
	await _shut()


func _food(pantry: Object) -> int:
	var n := 0
	for id: StringName in pantry.call("ids"):
		if Needs.resolve_food(id) != null:
			n += int(pantry.call("count", id))
	return n


func _pen() -> void:
	await _clock(5, 400.0)
	var d := _dirs()
	var beam: Object = player.call("get_magic_beam")
	var i := 20
	for side: String in ["gate", "back", "left"]:
		if bool(pen.call("is_full")):
			pen.call("remove_pony", (pen.call("ponies") as Array)[0].uid)
		var inst := _pony(i)
		i += 1
		await _stand(pen.global_position + (d[side] as Vector3) * 10.0)
		(beam.call("get_storage") as Object).call("store", inst)
		await _wait(2.0)
		await _stand(pen.global_position + (d[side] as Vector3) * 4.45)
		var p := _prompt()
		var s := 0.0
		while not bool(pen.call("has_pony", inst.uid)) and s < 6.0:
			await _wait(0.1)
			s += 0.1
		var by_herself := bool(pen.call("has_pony", inst.uid))
		if not by_herself:
			await _tap()
			await _wait(0.4)
		_say("pen", "with one behind you, at the %s" % side, "'%s', %s, in now %s" % [p, "went in by herself after %.1f s" % s if by_herself else "stood 6 s, then E", pen.call("has_pony", inst.uid)])
	# Full: and what then?
	while not bool(pen.call("is_full")):
		pen.call("add_pony", _pony(i))
		i += 1
	var one := _pony(i)
	(beam.call("get_storage") as Object).call("store", one)
	for bits: int in [0, 5000]:
		eco.set("bits", bits)
		await _stand(pen.global_position + (d.gate as Vector3) * 4.45)
		var p := _prompt()
		await _tap()
		await _wait(0.4)
		_say("pen", "it is full, %d bits, E" % bits, "'%s', menu '%s', toast '%s'" % [p, _menu(), hud.call("toast_text")])
		await _shut()
	(beam.call("get_storage") as Object).call("take", one.uid)


## (A jump of the clock lets whoever was hungry run off: the first runs of this fed an empty pen, and "all" of nopony had eaten.)
func _fill(want: int) -> void:
	pen.set("capacity", maxi(want, int(pen.get("capacity"))))
	for inst: Object in pen.call("ponies"):
		inst.set("hunger", 0.0)
	var i := 80
	while (pen.call("ponies") as Array).size() < want and i < 95:
		pen.call("add_pony", _pony(i))
		i += 1
	await _wait(1.0)


func _feed() -> void:
	await _clock(6, 300.0)
	await _fill(3)
	print("CHORE feed | in the pen | %d" % (pen.call("ponies") as Array).size())
	var pantry: Object = gs.get("inventory")
	for id: StringName in pantry.call("ids"):
		pantry.call("remove", id, int(pantry.call("count", id)))
	for inst: Object in pen.call("ponies"):
		inst.set("hunger", 0.8)
	await _stand(pen.global_position + (_dirs().gate as Vector3) * 4.45)
	var asked: Array[String] = []
	for i in 80:
		await _wait(0.1)
		for b: Node in get_nodes_in_group(&"barks"):
			if not asked.has(String((b as Label3D).text)):
				asked.append(String((b as Label3D).text))
	_say("feed", "hungry, nothing in the pantry", "prompt '%s', said in 8 s %s" % [_prompt(), asked])
	pantry.call("add", &"hay", 20)
	var s := 0.0
	var seen := false
	while s < 8.0:
		await _wait(0.1)
		s += 0.1
		seen = seen or get_nodes_in_group(&"ate").size() > 0
		if (pen.call("ponies") as Array).all(func(x: Object) -> bool: return float(x.get("hunger")) < 0.3):
			break
	await _wait(1.0)
	var most := 0
	for i in 60:
		most = maxi(most, get_nodes_in_group(&"ate").size())
		await _wait(0.1)
	seen = seen or most > 0
	print("CHORE feed | at one time | %d eating to be seen" % most)
	_say("feed", "twenty bales come in", "all fed after %.1f s, food left %d, anything to see at the pen: %s" % [s, _food(pantry), seen or get_nodes_in_group(&"ate").size() > 0])


func _gems() -> void:
	await _clock(6, 420.0)
	pen.call("take_gems")
	pen.set("_gems_by_rarity", {0: 6, 1: 2})
	await _stand(pen.global_position + (_dirs().gate as Vector3) * 5.6)
	await _wait(3.0)
	print("CHORE gems | before you are there | %d of them to see" % get_nodes_in_group(&"pen_gems").size())
	await _stand(pen.global_position + (_dirs().gate as Vector3) * 4.45)
	await _wait(1.0)
	var pouch: Object = gs.get("gems")
	_say("gems", "eight lie in the pen, at the gate", "prompt '%s', in the pen %d, in the pouch %d, to see: %s" % [_prompt(), pen.call("gems"), pouch.call("total"), get_nodes_in_group(&"pen_gems").size() > 0])
	await _tap()
	await _wait(1.0)
	await _shut()
	_say("gems", "E there", "in the pen %d, in the pouch %d" % [pen.call("gems"), pouch.call("total")])
	var y: Node = ranch.get("_home_yard")
	if y != null:
		await _stand(y.call("heap", pen))
		_say("gems", "on to the heap", "in the pen %d, in the pouch %d, toast '%s'" % [pen.call("gems"), pouch.call("total"), hud.call("toast_text")])


## To and fro over the edge of a plot in brambles: how often does the card come and go?
func _edge() -> void:
	await _clock(6, 300.0)
	eco.set("bits", 50)
	for s: Node3D in ranch.call("_plot_slots"):
		if not bool(s.call("is_overgrown")):
			continue
		var x := s.global_position + Vector3(4.77, 0, 0)
		var last := ""
		var flips := 0
		var short := 0
		var since := 0
		for i in 600:
			var at: Vector3 = x + Vector3(0.10 * sin(i * 0.13), 0, 0)
			player.global_position = Vector3(at.x, player.global_position.y if i > 0 else (ranch.call("_ground_point", at) as Vector3).y + 0.1, at.z)
			player.velocity = Vector3.ZERO
			await physics_frame
			since += 1
			var p := _prompt()
			if p != last:
				flips += 1
				if since < 40:
					short += 1
				since = 0
				last = p
		_say("edge", "%s, 0.1 m to and fro over its line for 10 s" % s.name, "the card changed %d times, %d of them within 0.7 s, last '%s'" % [flips, short, last])
		return


## The whispering game, with nothing but keys: sit, three rounds, up. And once more, up in the middle of it.
func _pass() -> void:
	var g: Node = ranch.get("_home_pass")
	if g == null:
		return
	for day: int in [7, 8, 9]:
		await _clock(day, 700.0)
		await _fill(4 if day == 9 else 3)
		if day == 9:
			ranch.call("deliver_pony", (pen.call("ponies") as Array)[0].get("uid"))
			await _wait(2.0)
			Cinematic.shared(self).skip()
			await _shut()
			print("CHORE pass | one was sent today: gap night %s" % ranch.call("home_lamps").call("by_itself", pen))
		await _stand(pen.global_position + (_dirs().gate as Vector3) * 9.0)
		await _wait(5.0)
		await _stand(g.call("seat_at", pen))
		var p := _prompt()
		print("CHORE pass | %d live here" % (pen.call("ponies") as Array).size())
		print("CHORE pass | state seat %s pen %s phase %s day %s quiet %s dark %s offer '%s' at %.1f m" % [g.get("_seat"), g.get("_seat_pen"), g.get("_phase"), g.get("_day"),
			ranch.call("pen_moments").call("_quiet"), ranch.call("home_lamps").call("dark", pen), g.call("offer", player.global_position), player.global_position.distance_to(g.call("seat_at", pen))])
		await _tap()
		var said: Array[String] = []
		var s := 0.0
		var worst := 0.0
		while bool(g.get("busy")) and s < 90.0:
			await _wait(0.2)
			s += 0.2
			for b: Node in get_nodes_in_group(&"barks"):
				var w := String((b as Label3D).text)
				if not said.has(w):
					said.append(w)
			if int(g.get("state")) == 2:
				await _wait(0.8)
				await _tap(&"move_right")
				await _tap()
				if day == 8:
					R.press(&"move_back")
					await _wait(0.6)
					R.release(&"move_back")
		_say("pass", "day %d, '%s'" % [day, p], "sat %.0f s, %s, on her feet %s" % [s, said, player.get("carried") == Vector3.INF])


## Six slumber parties, with nothing but keys: played by somepony who tries, and (the last two) by somepony who stands about.
func _slumber1() -> void:
	await _slumber(1, 2)


func _slumber7() -> void:
	await _slumber(7)


func _slumber(first := 0, end := 8) -> void:
	var g: Node = ranch.get("_home_slumber")
	if g == null:
		return
	pen.set("capacity", 4)
	for n in range(first, end):
		var lazy := n > 5
		var day := 10 + 4 * n
		(ranch.call("get_story") as Object).call("set_var", "slumber_day", -9)
		(ranch.call("get_story") as Object).call("set_var", "slumber_n", n % 6)
		await _clock(day, 700.0)
		await _fill(4)
		await _stand(pen.global_position + (_dirs().gate as Vector3) * 11.0)
		var s := 0.0
		while int(g.get("state")) == 0 and s < 25.0:
			await _wait(0.5)
			s += 0.5
		print("CHORE slumber | party %d, laid after %.1f s, weather %d, lamp says '%s'" % [n, s, world.call("weather"), ranch.call("home_lamps").call("offer", ranch.call("home_lamps").call("hook", pen))])
		if int(g.get("state")) == 0:
			print("CHORE slumber | NEVER LAID: evening %s where %s made %s pen %s phase %s quiet %s" % [g.call("evening", day), g.call("_where"), g.get("_made"), g.get("pen"), g.get("_phase"), g.call("_fine")])
			continue
		await _stand((pen.call("gate_point") as Vector3) + (_dirs().gate as Vector3) * 0.9)
		var said := _prompt()
		await _tap()
		var heard: Array[String] = []
		var steps := {}
		var hits := 0
		var at_once := 0
		var glass := {}
		var hid: Array[String] = []
		var looked := 0
		var cut: Variant = null
		var cut_t := 0.0
		s = 0.0
		while bool(g.get("busy")) and s < 200.0:
			await physics_frame
			s += 1.0 / 60.0
			var st: String = String(g.get("step"))
			steps[st] = snappedf(float(steps.get(st, 0.0)) + 1.0 / 60.0, 0.01)
			for w: String in g.call("on_the_glass"):
				glass[w.get_slice(" ", 0) + " " + w.get_slice(" ", 1)] = "%s in %s" % [w, st]
			for w: String in g.call("worn_alone"):
				glass["worn " + w] = st
			# Her face in every planned close picture of one: a little after the cut, and again later.
			if g.get("_shot_from") != cut:
				cut = g.get("_shot_from")
				cut_t = 0.0
			cut_t += 1.0 / 60.0
			# (NO_CHIN=1: as it was before chin_up.gd, to see that this look finds it.)
			if OS.has_environment("NO_CHIN") and is_instance_valid(g.get("_chin")):
				(g.get("_chin") as SkeletonModifier3D).active = false
				g.get("_chin").set("seen", false)
				if g.get("_of") == g.get("her"):
					var o: Vector3 = g.get("_off")
					g.set("_off", Vector3(o.x, 0.42, o.z))
			# (Not when lag is measured: it goes through every triangle of everypony, 300 ms at each cut, and stood in the lag table as the party's.)
			if not "--hitches" in OS.get_cmdline_user_args() and StringName(g.get("_cut")) in [&"face", &"over"] and (absf(cut_t - 0.5) < 0.009 or absf(cut_t - 1.5) < 0.009):
				var bad: String = await _covered(g)
				looked += 1
				if bad != "":
					hid.append("%s %s %.1f: %s" % [st, g.get("_cut"), cut_t, bad])
			var now := 0
			for b: Node in get_nodes_in_group(&"barks"):
				now += 1 if not b.is_queued_for_deletion() and (b as Label3D).visible else 0
				at_once = maxi(at_once, now)
				var w := String((b as Label3D).text)
				if not heard.has(w):
					heard.append(w)
			var o: Dictionary = g.get("_s")
			hits = maxi(hits, int(o.get("hits", 0)))
			if lazy or Engine.get_physics_frames() % 6 != 0:
				continue
			var cards: Variant = g.get("cards")
			if cards != null and cards.visible:
				await _wait(0.5)
				await _tap(&"move_right")
				await _tap()
				continue
			match st:
				"mud":
					if o.get("go", false):
						await _tap()
				"pillows":
					if o.get("go", false) and float(o.load) <= 0.0:
						R.press(&"move_left" if int(s) % 4 < 2 else &"move_right")
						await _tap()
						R.release(&"move_left")
						R.release(&"move_right")
				"branch":
					if o.get("go", false):
						if float(o.beat) > 0.05:
							await _tap()
				"dare":
					if o.get("go", false) and o.get("kind") == &"hop" and player.call("is_on_floor"):
						await _tap(&"jump")
					elif o.get("go", false) and o.get("kind") == &"fetch":
						await _stand((o.it as Node3D).global_position if not o.has("got") else (pen.call("gate_point") as Vector3) + (_dirs().gate as Vector3) * 0.9)
						await _tap()
		if String(g.get("broke")) != "":
			print("CHORE slumber | party %d BROKE OFF: %s" % [n, g.get("broke")])
		print("CHORE faces | party %d: %d of %d looks have an eye or the mouth covered %s" % [n, hid.size(), looked, hid])
		print("CHORE glass | party %d: %d on the lens %s" % [n, glass.size(), glass])
		_say("slumber", "party %d %s, '%s'" % [n, "standing about" if lazy else "played", said], "%.0f s, %s, hit %d times, still on %s, on her feet %s, masks %d, %d lines at once at most, lamp after '%s', %s" % [s, steps, hits, g.get("busy"),
			player.get("carried") == Vector3.INF, (g.get("masks") as Dictionary).size(), at_once, ranch.call("home_lamps").call("offer", ranch.call("home_lamps").call("hook", pen)), heard])
	print("CHORE slumber | day after: open again %s" % g.call("evening", int(g.get("_day")) + 1))


## PUT TO BED: how far those lying in a full pen are from each other, from the rails, and what each took with her. Every vertex counts (one in a few),
## as her bones carry it, seen from above.
func _beds() -> void:
	var l: Node3D = ranch.get("_home_lamps")
	var sets: Array = [["small", 3, [&"applejack", &"rarity", &"derpyhooves"]],
		["big", 6, [&"applejack", &"octavia", &"vinylscratch", &"derpyhooves", &"twilight", &"scootaloo"]],
		["big", 6, [&"bonbon", &"lyra", &"maudpie", &"pinkiepie", &"spitfire", &"soarin"]],
		["big, not canon", 6, []], ["grand, not canon", 8, []],
		["grand", 8, [&"shiningarmor", &"fluttershy", &"rainbowdash", &"scootaloo", &"trixie", &"starlightglimmer", &"cheerilee", &"milkyway"]]]
	for n in sets.size():
		var row: Array = sets[n]
		for inst: Variant in (pen.call("ponies") as Array).duplicate():
			pen.call("remove_pony", inst.uid)
		await _clock(20 + n, 400.0)
		await _clock(20 + n, 850.0)
		pen.set("capacity", row[1])
		if (row[2] as Array).is_empty():
			await _fill(row[1])
		for id: StringName in row[2]:
			var inst := PonyInstance.create(id)
			(ranch.get("_game_state") as Object).call("add_pony", inst)
			pen.call("add_pony", inst)
		await _stand(pen.global_position + (_dirs().gate as Vector3) * 7.0)
		await _wait(6.0)
		l.call("stirred", pen)
		await _stand(l.call("hook", pen) * Vector3(1, 0, 1) + (_dirs().gate as Vector3) * 0.9 + Vector3(0, pen.global_position.y, 0))
		var used: bool = l.call("use")
		await _stand(pen.global_position + (_dirs().gate as Vector3) * 7.0)
		await _wait(28.0)
		var beds: Array = []
		for s: Dictionary in ((l.get("lamps") as Dictionary).get(pen.get_instance_id(), {"sleepers": []}).sleepers as Array):
			beds.append({"id": s.id, "pose": s.pose, "place": s.place, "like": s.like, "way": s.get("way", 0.0), "hull": _outline(s.p), "has": is_instance_valid(s.get("has")), "p": s.p})
			var f: Variant = s.p.call("_face_ref")
			var ac: Variant = s.p.get("_acting")
			print("CHORE lids | %s painted shut %s, worn %s" % [s.id, f != null and f.eyes_closed, ac.face_name if is_instance_valid(ac) else "none (far)"])
			print("CHORE back | %s %s" % [s.id, _back(s.p)])
		for inst: Variant in pen.call("ponies"):
			var p: Variant = pen.call("body_for", inst.uid)
			if not beds.any(func(b: Dictionary) -> bool: return is_same(b.p, p)):
				print("CHORE beds | UP: %s body %s seen %s hold %s held %s leaving %s" % [inst.data().id, p, p != null and p.is_visible_in_tree(), p != null and p.get(&"scene_hold"), p != null and p.call("is_held"), p != null and p.call("is_leaving")])
		var least := INF
		var who := ""
		var inside := 0
		var rail := INF
		for i in beds.size():
			for v: Vector2 in beds[i].hull:
				rail = minf(rail, 3.9 - maxf(absf(v.x), absf(v.y)))
			for j in range(i + 1, beds.size()):
				if not Geometry2D.intersect_polygons(beds[i].hull, beds[j].hull).is_empty():
					inside += 1
					print("CHORE beds | INSIDE EACH OTHER: %s %s" % [beds[i].id, beds[j].id])
				var d := _apart(beds[i].hull, beds[j].hull)
				if d < least:
					least = d
					who = "%s %s" % [beds[i].id, beds[j].id]
		_say("beds", "%s pen %d/%d, used %s" % [row[0], (pen.call("ponies") as Array).size(), row[1], used], "%d lie, %d pairs overlap, least gap %.2f m (%s), rail %.2f m, badge %s, %s" % [
			beds.size(), inside, least, who, rail, (pen.get_node_or_null(^"PenReadout") != null and pen.get_node(^"PenReadout").call("badge").visible),
			beds.map(func(b: Dictionary) -> String: return "%s:%s@%d%s %.1fs %s" % [b.id, b.pose, b.place, "+thing" if b.has else "", b.way, b.like])])


const Mask := preload("res://world/mud_mask.gd")


## Everything drawn of `p`, as posed right now, as triangles in the world.
func _tris(p: Node) -> PackedVector3Array:
	var out := PackedVector3Array()
	for mi: MeshInstance3D in ([p] if p is MeshInstance3D else []) + p.find_children("*", "MeshInstance3D", true, false):
		# (The slices of cucumber are meant to be over her eyes.)
		if not mi.is_visible_in_tree() or mi.mesh == null or _is_slice(p, mi):
			continue
		var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D if mi.skin != null else null
		var bones: Array[Transform3D] = []
		if sk != null:
			for b in mi.skin.get_bind_count():
				var id := mi.skin.get_bind_bone(b)
				if id < 0:
					id = sk.find_bone(mi.skin.get_bind_name(b))
				bones.append(sk.global_transform * sk.get_bone_global_pose(maxi(id, 0)) * mi.skin.get_bind_pose(b))
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var at := PackedVector3Array()
			at.resize(vs.size())
			if sk != null and a[Mesh.ARRAY_BONES] != null:
				var bs: PackedInt32Array = a[Mesh.ARRAY_BONES]
				var ws: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
				var per := bs.size() / maxi(vs.size(), 1)
				for i in vs.size():
					var v := Vector3.ZERO
					for k in per:
						if ws[i * per + k] > 0.0:
							v += bones[bs[i * per + k]] * vs[i] * ws[i * per + k]
					at[i] = v
			else:
				for i in vs.size():
					at[i] = mi.global_transform * vs[i]
			if a[Mesh.ARRAY_INDEX] != null:
				for i: int in a[Mesh.ARRAY_INDEX]:
					out.append(at[i])
			else:
				out.append_array(at)
	return out


func _is_slice(p: Node, mi: Node) -> bool:
	var n := mi
	while n != null and n != p:
		if n.get_script() == Mask:
			return true
		n = n.get_parent()
	return false


func _first_hit(tris: PackedVector3Array, a: Vector3, b: Vector3) -> float:
	var best := INF
	for i in range(0, tris.size() - 2, 3):
		var h: Variant = Geometry3D.segment_intersects_triangle(a, b, tris[i], tris[i + 1], tris[i + 2])
		if h != null:
			best = minf(best, a.distance_to(h))
	return best


## Rays from the lens to both her pupils and her mouth, against her own mesh as she is posed (hair and all) and every prop: what is covered.
func _covered(g: Node) -> String:
	var who: Node3D = g.get("her") if g.get("_cut") == &"over" else g.get("_of")
	if who == null:
		return "nopony"
	var found: Array = Mask.seek(who)
	if found.is_empty():
		return "%s has no face" % who.name
	var sk: Skeleton3D = found[0]
	# (Only while this is being told are her bones where they are drawn: chin_up.gd.)
	await sk.skeleton_updated
	var f: Transform3D = Mask.frame(sk, found[1], found[2], found[3])
	var own := _tris(who)
	var lens: Vector3 = (g.get("_lens") as Node3D).global_position
	var things := PackedVector3Array()
	for n: Node in (g.get("_root") as Node).get_children():
		if n != who and n != g.get("_shadow") and n is Node3D and (n as Node3D).global_position.distance_to(lens) < 4.0:
			things.append_array(_tris(n))
	own = _by_the_way(own, lens, f.origin)
	things = _by_the_way(things, lens, f.origin)
	var skin := _first_hit(own, f * Vector3(0, -0.2, 0.6), f * Vector3(0, -0.2, 0.0))
	# Nine spots on each eye (white and all: the pupils peeped out under a fringe that hid the rest), three on the mouth.
	var spots := {"right eye": [], "left eye": [], "mouth": []}
	for x: float in [0.10, 0.145, 0.19]:
		for y: float in [-0.06, 0.02, 0.10]:
			spots["right eye"].append(f * Vector3(-x, y, 0.11 - 0.35 * maxf(0.0, x - 0.12)))
			spots["left eye"].append(f * Vector3(x, y, 0.11 - 0.35 * maxf(0.0, x - 0.12)))
	for x: float in [-0.04, 0.0, 0.04]:
		spots["mouth"].append(f * Vector3(x, -0.2, 0.6 - (skin if skin < INF else 0.35) + 0.02))
	var to := (lens - f.origin).normalized()
	var out := []
	var told := ""
	for k: String in spots:
		var hers := 0
		var its := 0
		for q: Vector3 in spots[k]:
			hers += 1 if _first_hit(own, lens, q) < INF else 0
			its += 1 if _first_hit(things, lens, q) < INF else 0
		told += " %s %d+%d of %d" % [k, hers, its, spots[k].size()]
		if hers + its > spots[k].size() / 3:
			out.append("%s %d by herself, %d by a thing" % [k, hers, its])
	print("LOOK %s %s %s up %.0f deg, lens %.2f above her eyes, %.2f m off, covered%s" % [g.get("step"), g.get("_cut"), who.name, rad_to_deg(asin(clampf(f.basis.z.y, -1.0, 1.0))), lens.y - f.origin.y, lens.distance_to(f.origin), told])
	return "" if out.is_empty() else "%s: %s, %.0f deg to the side" % [who.name, "; ".join(out), rad_to_deg(f.basis.z.signed_angle_to(to, f.basis.y))]


## Only what comes near the way from the lens to her face.
func _by_the_way(tris: PackedVector3Array, a: Vector3, b: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(0, tris.size() - 2, 3):
		var m := (tris[i] + tris[i + 1] + tris[i + 2]) / 3.0
		if Geometry3D.get_closest_point_to_segment(m, a, b).distance_squared_to(m) < 0.2:
			out.append(tris[i])
			out.append(tris[i + 1])
			out.append(tris[i + 2])
	return out


## Her back as she lies: for slices from her chest to her rump, how high and how wide she is (no head, hair, tail).
func _back(p: Node3D) -> String:
	var vis: Node3D = p.get("visuals")
	var inv := Transform3D(Basis(Vector3.UP, vis.global_rotation.y), p.global_position).affine_inverse()
	var tops := {}
	var wide := {}
	var hips := []
	for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.skin == null or mi.mesh == null:
			continue
		var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		if sk == null:
			continue
		if hips.is_empty():
			for n in ["DEF_Hip", "Pelvis", "DEF_Chest1", "DEF_Chest2", "Chest", "Spine", "Spine1", "Spine2"]:
				if sk.find_bone(n) >= 0:
					hips.append("%s %s" % [n, (inv * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n))).origin).snapped(Vector3.ONE * 0.01)])
		var bones: Array[Transform3D] = []
		var ok: Array[bool] = []
		for b in mi.skin.get_bind_count():
			var id := mi.skin.get_bind_bone(b)
			if id < 0:
				id = sk.find_bone(mi.skin.get_bind_name(b))
			bones.append(inv * sk.global_transform * sk.get_bone_global_pose(maxi(id, 0)) * mi.skin.get_bind_pose(b))
			var nm := sk.get_bone_name(maxi(id, 0)).to_lower()
			ok.append(not (nm.contains("head") or nm.contains("neck") or nm.contains("mane") or nm.contains("hair") or nm.contains("tail") or nm.contains("ear") or nm.contains("jaw") or nm.contains("eye") or nm.contains("lid")))
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if vs.is_empty() or a[Mesh.ARRAY_BONES] == null:
				continue
			var per: int = (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / vs.size()
			for i in vs.size():
				var at := Vector3.ZERO
				var mine := 0.0
				for k in per:
					var w: float = a[Mesh.ARRAY_WEIGHTS][i * per + k]
					if w > 0.0:
						at += bones[a[Mesh.ARRAY_BONES][i * per + k]] * vs[i] * w
						mine += w if ok[a[Mesh.ARRAY_BONES][i * per + k]] else 0.0
				if mine > 0.7:
					var z := snappedf(at.z, 0.2)
					tops[z] = maxf(float(tops.get(z, 0.0)), at.y)
					wide[z] = maxf(float(wide.get(z, 0.0)), absf(at.x))
	var zs := tops.keys()
	zs.sort()
	return "scale %.2f %s | %s" % [vis.scale.y, hips, ", ".join(zs.map(func(z: float) -> String: return "z%.1f h%.2f w%.2f" % [z, tops[z], wide[z]]))]


func _outline(p: Node3D) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.skin == null or mi.mesh == null:
			continue
		var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		if sk == null:
			continue
		var bones: Array[Transform3D] = []
		for b in mi.skin.get_bind_count():
			var id := mi.skin.get_bind_bone(b)
			if id < 0:
				id = sk.find_bone(mi.skin.get_bind_name(b))
			bones.append(sk.global_transform * sk.get_bone_global_pose(maxi(id, 0)) * mi.skin.get_bind_pose(b))
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if vs.is_empty() or a[Mesh.ARRAY_BONES] == null:
				continue
			var per: int = (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / vs.size()
			for i in range(0, vs.size(), 3):
				var at := Vector3.ZERO
				for k in per:
					var w: float = a[Mesh.ARRAY_WEIGHTS][i * per + k]
					if w > 0.0:
						at += bones[a[Mesh.ARRAY_BONES][i * per + k]] * vs[i] * w
				var o := at - pen.global_position
				pts.append(Vector2(o.x, o.z))
	return Geometry2D.convex_hull(pts)


func _apart(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var best := INF
	for i in a.size() - 1:
		for j in b.size() - 1:
			var c := Geometry2D.get_closest_points_between_segments(a[i], a[i + 1], b[j], b[j + 1])
			best = minf(best, c[0].distance_to(c[1]))
	return best
