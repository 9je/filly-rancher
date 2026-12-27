extends SceneTree
## THE GRAY PONY TAKES A GIFT, FILMED (world/gray_pony.gd): the meeting, then the first gift (or `--n=2`, the third).
##   look.sh <tag> gift_film GIFT_DONE 12 [--n=0]
const Boot := preload("res://scenes/test/ps_boot.gd")
const Shot := preload("res://scenes/test/shot_image.gd")
var out := ""
var every := 12
var n := 0
var shots := 0
var f := 0
var _on := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			out = a.substr(9)
		elif a.begins_with("--every="):
			every = int(a.substr(8))
		elif a.begins_with("--n="):
			n = int(a.substr(4))
	_run.call_deferred()


func _tick() -> void:
	f += 1
	if not _on or f % every != 0:
		return
	var img := Shot.of(root)
	img.resize(960, 540)
	img.save_jpg(out.path_join("f_%04d.jpg" % shots), 0.9)
	shots += 1


func _run() -> void:
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	var player: CharacterBody3D = ranch.get("player")
	(ranch.get("_world") as Object).call("set_elapsed", 4.0 * 1200.0 + 300.0)
	var story: Object = ranch.call("get_story")
	story.call("set_var", "gray_gifts", n)
	for i in 30:
		await process_frame
	ranch.call("_refresh_gray")
	var g: Node3D = ranch.call("gray_pony")
	g.set("_busy", false)
	RenderingServer.frame_post_draw.connect(_tick)
	_on = true
	var line: Array = g.get("TRAIL")
	player.global_position = g.call("_at", line[-1]) + Vector3(0, 0.4, 0)
	var t := 0
	while not (int(g.get("state")) == 1 and not bool(g.get("_busy")) and bool(story.call("has_flag", "gray_seen"))) and t < 1500:
		await process_frame
		t += 1
	print("GIFT met after %d frames, card '%s'" % [t, g.call("card")])
	var what: Array = g.call("want")
	var purse := FakeBag.new()
	purse.id = what[1]
	player.global_position = g.call("hollow") + (g.call("_at", line[-1]) - g.call("hollow")).normalized() * 2.6 + Vector3(0, 0.3, 0)
	for i in 40:
		await process_frame
	print("GIFT offer '%s' taken %s" % [g.call("offer", player.global_position, purse), g.call("give", purse, Callable())])
	t = 0
	while bool(g.get("_busy")) and t < 2400:
		await process_frame
		t += 1
	print("GIFT over after %d frames, card '%s'%s" % [t, g.call("card"), "" if t < 2400 else " BAD"])
	for i in 60:
		await process_frame
	_on = false
	print("GIFT_DONE")
	quit()


class FakeBag extends RefCounted:
	var id: StringName
	var had := 1
	func count(w: StringName) -> int:
		return had if w == id else 0
	func remove(w: StringName, k: int) -> bool:
		if count(w) < k:
			return false
		had -= k
		return true
