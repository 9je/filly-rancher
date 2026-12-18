extends RefCounted
## STAGE HELPER (replay stage only, never the game): builds the first free pen plot, pens the
## ponies named in `ids` there, and prints where a visit at that pen is staged
## (VISIT_STAGE spot=x,z you=x,z) for stage_take.sh's spot= and you= arguments.

const VisitScenesScript := preload("res://actors/player/visit_scenes.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")

static var ids: Array = [&"fluttershy"]


static func run(ranch: Node, _player: Node3D, _spot: Vector3, _you: Vector3) -> void:
	var slots: Array = ranch.call("_plot_slots")
	var pen: Pen = null
	for s: Node in slots:
		var b := s.call("get_built") as Pen
		if b != null:
			pen = b
			break
	if pen == null:
		var free_plot: PlotData = null
		for plot: PlotData in ranch.call("plots_catalogue").all():
			if plot.cost == 0:
				free_plot = plot
				break
		for s: Node in slots:
			if bool(s.call("is_empty")) and not bool(s.call("is_overgrown")) and bool(s.call("build", free_plot)):
				pen = s.call("get_built") as Pen
				break
		for i in 10:
			await ranch.get_tree().physics_frame
	if pen == null:
		print("VISIT_STAGE no pen")
		return
	for id: StringName in ids:
		var has := false
		for inst: PonyInstance in pen.ponies():
			has = has or inst.data_id == id
		if not has:
			pen.add_pony(PonyInstanceScript.create(id))
	# The game's own trigger stays out of the stage's takes.
	var story: Story = (ranch.get("_game_state") as Object).get("story")
	for v: Dictionary in VisitScenesScript.VISITS:
		story.set_flag(VisitScenesScript.flag(v["id"]))
	var st: Array = VisitScenesScript.stage_of(pen)
	var sp: Vector3 = st[0]
	var o: Vector3 = st[1]
	print("VISIT_STAGE spot=%.2f,%.2f you=%.3f,%.3f pen=%s gate=%s" % [sp.x, sp.z, o.x, o.z,
		str(pen.global_position), str(pen.gate_point())])
	for i in 30:
		await ranch.get_tree().process_frame
