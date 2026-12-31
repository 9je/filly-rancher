extends Node
## THEIR SUN, WHEREVER IT TURNS UP. Sunny Acres' smiling sun is on a freight car, a ship's bow, a pipe in the
## sea and a vat in the clouds, and nopony knew whose it was (owner 2026-12-24: "that didn't resonate with my
## friend"). The welcome shows it over the door with five notes; a pony sent plays the five notes; and the
## first time you look at one somewhere else, it plays them too.
##
## AND IN PICTURES (2026-12-25): with the notes comes ui/sun_strip.gd, their front door and every place since.
##
## In the story: var suns_seen, the places it has been noticed in.

## (Which props: game_props.gd SUNS.)
const SAYS: Array[String] = ["That sun again.", "And here.", "It's on everything."]
const NEAR := 26.0
const Strip := preload("res://ui/sun_strip.gd")

var ranch: Node
var player: Node3D


func setup(ranch_: Node, player_: Node3D) -> void:
	name = "SunSigns"
	ranch = ranch_
	player = player_


## Looked at: close enough, and near the middle of the view.
static func looked_at(eye: Transform3D, sun: Vector3, near := NEAR) -> bool:
	var d := sun - eye.origin
	return d.length() < near and d.length() > 0.1 and (-eye.basis.z).dot(d.normalized()) > 0.9


## Not scene_free(): that is never so on the beach, in Appleloosa or in the clouds, and there is nowhere else these
## hang. So until 2026-12-24 nopony was ever told.
## Nor under the card of somepony coming home: both are at the top in the middle (Twilight's name had two suns on it, 2026-12-27).
func free_to_look() -> bool:
	var hud := ranch.get_node_or_null(^"HUD")
	var card: Control = hud.call("catch_card") if hud != null and hud.has_method("catch_card") else null
	if card != null and bool(card.call("is_showing")):
		return false
	return bool(ranch.call("_no_other_menu_open")) and not bool(ranch.call("at_a_game")) and not (ranch.has_method("in_factory") and bool(ranch.call("in_factory")))


func tick(_phase: int, _day: int) -> void:
	var story: Object = ranch.call("get_story")
	var cam := get_viewport().get_camera_3d()
	if story == null or cam == null or Cinematic.is_playing() or not free_to_look():
		return
	var seen: Array = story.call("get_var", "suns_seen", [])
	for n: Node3D in get_tree().get_nodes_in_group(&"acres_suns"):
		var place: String = n.get_meta(&"sun_place")
		if seen.has(place) or not n.is_visible_in_tree() or not looked_at(cam.global_transform, n.global_position + Vector3(0, 2.4, 0)):
			continue
		# (The one on the loading door is behind the house: from the front of it you only look its way.)
		if place == "back" and (cam.global_position - n.global_position).dot(n.global_basis.z) < 0.0:
			continue
		notice(place)
		return


var strip: CanvasLayer


## You have seen it there now.
func notice(place: String) -> void:
	var story: Object = ranch.call("get_story")
	var seen: Array = (story.call("get_var", "suns_seen", []) as Array).duplicate()
	if seen.has(place):
		return
	# (Not on the first day: "That sun again." of a sun nopony had looked at yet, in the minute you wonder what to do next.)
	var world: Object = ranch.get("_world")
	if world != null and int(world.call("cycle_index")) < 1:
		return
	seen.append(place)
	story.call("set_var", "suns_seen", seen)
	SceneSound.play(ranch, &"acres_tune", -4.0)
	ranch.call("_toast", SAYS[mini(seen.size(), SAYS.size()) - 1])
	if strip == null:
		strip = Strip.new()
		add_child(strip)
	strip.call("show_for", seen)
