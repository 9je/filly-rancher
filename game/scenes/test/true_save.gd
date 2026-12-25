extends RefCounted
## A save as somebody would have it by the last stretch: days gone by, some ponies sent the real way, some in the
## pens, the stories met on the way there. For the probes from the discovery on.
##   var story = TrueSave.make(ranch, {"day": 9, "at": 300.0, "sent": [..], "kept": [..], "flags": [..], "vars": {..}})
## day from 0, at in seconds of that day (dawn 40, day 300, dusk 700, night 860).
const MET: Array[String] = ["has_scoop", "met_fennel", "depot_explained", "first_bloomed_delivery", "stray_met", "stray_told", "stray_down",
	"cab_intro", "cab_broken", "rec_met", "rec_done", "mail_met", "mail_flown", "mail_dent", "mail_done", "burp_met", "burp_caught", "burp_done",
	"color_jar", "gray_whole", "lz_met", "lz_done", "saw_met", "saw_done", "beach_met", "arrival_flyover"]
const VARS := {"cab_items": 3, "rec_pages": 15, "rec_hens": 7, "mail_posted": 3}


static func make(ranch: Node, o: Dictionary) -> Object:
	var story: Object = ranch.call("get_story")
	var gs: Object = ranch.get("_game_state")
	for f: String in MET + (o.get("flags", []) as Array):
		story.call("set_flag", f)
	for d: Dictionary in [VARS, o.get("vars", {})]:
		for k: String in d:
			story.call("set_var", k, d[k])
	for id: Variant in (o.get("sent", []) as Array) + (o.get("kept", []) as Array):
		story.call("set_flag", "cine_%s" % id)
	# (The day first: up to Day 2 every one sent is a film of her own.)
	ranch.get("_world").call("set_elapsed", float(o.get("day", 9)) * 1200.0 + float(o.get("at", 300.0)))
	for id: Variant in o.get("sent", []):
		if not _put(ranch, gs, StringName(str(id)), true):
			print("SAVE could not send %s" % id)
	for id: Variant in o.get("kept", []):
		_put(ranch, gs, StringName(str(id)), false)
	print("SAVE day %d, sent %s, kept %s" % [int(o.get("day", 9)) + 1, ranch.call("_delivered_named_ids"), ranch.call("_owned_named_ids")])
	return story


static func _put(ranch: Node, gs: Object, id: StringName, send: bool) -> bool:
	var inst := PonyInstance.create(id)
	gs.call("add_pony", inst)
	for s: Node in ranch.call("_plot_slots"):
		var pen: Object = s.call("get_built")
		if pen == null or not pen.has_method("is_full") or bool(pen.call("is_full")):
			continue
		pen.call("add_pony", inst)
		return not send or bool((ranch.call("deliver_pony", inst.uid) as Dictionary).get("ok", false))
	return false


## The words after `--name=` in the command line, or `d`.
static func arg(name: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return a.substr(name.length() + 3)
	return d


## Is your own body drawn? What hides it, if not.
static func you(player: Node3D) -> String:
	var v := player.get_node_or_null(^"Visuals") as Node3D if player != null else null
	if v == null or v.get_child_count() == 0:
		return "NO BODY"
	var at := []
	var drawn := 0
	var faint := {}
	for m: GeometryInstance3D in v.find_children("*", "GeometryInstance3D", true, false):
		if m.is_visible_in_tree() and m.layers != 0 and m.transparency < 1.0:
			drawn += 1
			var d: Variant = m.get_instance_shader_parameter(&"dither_fade")
			faint[-1.0 if d == null else snappedf(float(d), 0.01)] = m.name
	print("YOU at %s, body %s scale %s, fades %s" % [player.global_position, (v.get_child(0) as Node3D).global_position, (v.get_child(0) as Node3D).global_basis.get_scale(), faint])
	for n: Node in [player, v, v.get_child(0)]:
		if not (n as Node3D).visible:
			at.append(n.name)
	return "%d parts drawn%s" % [drawn, ", hidden at %s" % [at] if not at.is_empty() else ""]
