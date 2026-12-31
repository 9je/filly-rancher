extends SceneTree
## THE COLLECTOR AT YOUR PENS (playtest 2026-12-24 P51: "it's not clear why he's there"): he comes up the lane, stops at
## the fence, counts your ponies aloud and goes. From beside you, then near, then from beside you again.
##   -- [--ponies=3] --frames=<abs> [--every=1.0]     COLF_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const Generator := preload("res://systems/pony_generator.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var many := 3
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ponies="):
			many = int(a.substr(9))
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var pen: Node3D
	for s: Node in ranch.call("_plot_slots"):
		if s.call("get_built") != null:
			pen = s.call("get_built")
			break
	pen.set("capacity", 4)
	for i in many:
		var inst := PonyInstance.create([&"stock_shy", &"stock_bold", &"stock_curious"][i % 3])
		inst.stock = Generator.generate(100 + i * 7).to_dict()
		(ranch.get("_game_state") as Object).call("add_pony", inst)
		pen.call("add_pony", inst)
	(ranch.get("_world") as Object).call("pin", 1, 0)
	var hap: Node = ranch.get("happenings")
	var way: Array = hap.call("walk_by", pen.global_position)
	var stops: Vector3 = way[1]
	var off := ((stops - pen.global_position) * Vector3(1, 0, 1)).normalized()
	var side := Vector3(-off.z, 0, off.x)
	ranch.call("_place_player", ranch.call("_ground_point", stops + off * 2.0 + side * 7.0) + Vector3.UP * 0.2, 0.0)
	for i in 90:
		await physics_frame
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	hap.call("_collector_visit")
	var him: Node3D
	for c in ranch.get_children():
		if c is Npc and c.def != null and String(c.def.id) == "collector_visit":
			him = c
	print("COLF pen %s from %s stops %s goes %s" % [pen.global_position, way[0], stops, way[2]])
	var player: Node3D = ranch.get("player")
	var rig := ranch.get("_rig") as Node3D
	var mine := root.get_camera_3d()
	var near := Camera3D.new()
	near.fov = 42.0
	ranch.add_child(near)
	var stood := 0.0
	var t := 0.0
	while is_instance_valid(him) and t < 70.0:
		await physics_frame
		t += 1.0 / 60.0
		if not is_instance_valid(him):
			break
		var d := him.global_position - player.global_position
		rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-d.x, -d.z), 0.1)
		if him.global_position.distance_to(stops) < 1.2:
			stood += 1.0 / 60.0
		if stood > 2.4 and stood < 2.42:
			var body := him.get_node(^"Visuals") as Node3D
			var pens := ((pen.global_position - him.global_position) * Vector3(1, 0, 1)).normalized()
			print("COLF he looks %.0f degrees off the pen" % rad_to_deg((-body.global_basis.z).angle_to(pens)))
		if stood > 1.6 and stood < 6.6:
			if not near.current:
				near.global_position = him.global_position + off * 1.2 + side * 3.6 + Vector3.UP * 1.7
				near.look_at(him.global_position + Vector3.UP * 1.15 - off * 0.5)
				near.make_current()
		elif near.current:
			mine.make_current()
	print("COLF stood %.1f s, away after %.0f s" % [stood, t])
	print("COLF_DONE")
	quit()
