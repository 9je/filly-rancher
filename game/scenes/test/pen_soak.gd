extends SceneTree
## Playtest 2026-12-07: Windows crashed placing ponies into a pen just upgraded to a Grand Pen.
## Builds a small pen on every free plot, then upgrades each to Large and Grand, filling it
## from the saddlebag through the real _move_pony_into_pen() after every step. A line per
## step, so a crash names the step it died in. Run it under `ulimit -s 1024` to give it the
## Windows main-thread stack.
##   -s res://scenes/test/pen_soak.gd
const Boot := preload("res://scenes/test/laneb_boot.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")
const IDS := ["applebloom", "braeburn", "cheerilee", "derpyhooves", "lyra", "minuette",
	"berrypunch", "rarity", "fluttershy", "applejack"]


var fixture := Boot.FIXTURE


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--save="):
			fixture = a.substr(7)
	_run.call_deferred()


func _fill(ranch: Node, slot: PlotSlot, tag: String) -> void:
	var bag: Storage = ranch.get("player").call("get_magic_beam").call("get_storage")
	var pen := slot.get_built() as Pen
	var i := 0
	while pen != null and not pen.is_full() and i < 12:
		if bag.count() == 0:
			bag.store(PonyInstanceScript.create(StringName(IDS[i % IDS.size()])))
		print("PEN %s %s add %d (has %d of %d)" % [tag, slot.slot_id, i, pen.count(), pen.capacity])
		var ok: bool = ranch.call("_move_pony_into_pen", slot)
		for f in 40:
			await process_frame
		print("PEN %s %s added=%s" % [tag, slot.slot_id, ok])
		i += 1


func _run() -> void:
	var ranch: Node = await Boot.boot(self, fixture)
	for slot: PlotSlot in ranch.call("plot_slots"):
		slot.set_overgrown(false)
		if slot.get_built() == null:
			print("PEN build small %s" % slot.slot_id)
			slot.build(load("res://data/plots/pen_small.tres"))
			for f in 30:
				await process_frame
		await _fill(ranch, slot, "small")
		for id in ["pen_large", "pen_grand"]:
			var plot: PlotData = load("res://data/plots/%s.tres" % id)
			ranch.call("_on_upgrade_chosen", plot, slot, 0)
			print("PEN upgrade %s -> %s now=%s" % [slot.slot_id, id,
				slot.contents.id if slot.contents != null else &"-"])
			for f in 30:
				await process_frame
			await _fill(ranch, slot, id)
	print("PEN_SOAK_OK")
	quit(0)
