extends "res://world/valley_place.gd"
## THE FAR END OF THE WOOD (docs/AREA_EVERFREE.md): behind the two thrones, the stand where the Elements of Harmony were. "Friendship is
## Magic, part 2" (wiki gallery "Castle of the Two Sisters" 2, 3, 10 and 18, looked at 2027-01-01): a round stone stand, five stone
## balls on brackets, a great one over them under a hood of ivy. The book says a spark does the rest.
##
## E: she makes a spark. The stones answer one after another: an apple, a butterfly, a balloon, a diamond, a bolt, each in its color with
## a note of its own. All five, and the star in the great one comes out; and so does the hen who had thought it was a nest.
## The one whose pony you SENT stays stone. Then there is no star. Nopony says why. Nothing is paid and nothing is kept.

const StageActorScript := preload("res://encounters/stage_actor.gd")
const Critters := preload("res://encounters/critters.gd")
const SoundsScript := preload("res://world/wild_sounds.gd")
const PiecePace := preload("res://world/piece_pace.gd")
const AT := Vector2(-2.0, 180.5)
const WHO: Array[StringName] = [&"applejack", &"fluttershy", &"pinkiepie", &"rarity", &"rainbowdash"]
const HUES: Array[Color] = [Color(1.0, 0.56, 0.18), Color(1.0, 0.55, 0.78), Color(0.35, 0.76, 1.0), Color(0.72, 0.45, 1.0), Color(1.0, 0.26, 0.24)]
const STAR := Color(1.0, 0.42, 0.86)
const STONE := Color(0.56, 0.55, 0.64)
const NEAR := 6.6
const APART := 0.62
const HEARD := "caves/heart caves/stone caves/wake_1 caves/wake_2 caves/wake_3 caves/wake_4 caves/wake_5 strays/knock vegas/zap"

var tale: Node3D
var deep: Node3D
var stand: Node3D
var hen: Node3D
var marks: Array[Node3D] = []
## How much each is lit, and how much it is to be: the five, and the star.
var lit := PackedFloat32Array([0, 0, 0, 0, 0, 0])
var want := PackedFloat32Array([0, 0, 0, 0, 0, 0])
var shine: OmniLight3D
## Counts the showings, so that one that was left is not gone on with.
var _turn := 0
var _said_t := 0.0
var _home := Vector3.ZERO
var _sounds := SoundsScript.new()


func setup(tale_: Node3D) -> void:
	name = "EverfreeStand"
	tale = tale_
	deep = tale.get("deep")
	ranch = tale.get("ranch")
	player = tale.get("player")


## Put up with the castle (deep_everfree.gd _castle).
func lay() -> void:
	stand = small(put(&"ef_elements", deep.call("at", AT.x, AT.y, 0.0), PI, false), 90.0)
	# (Two plain drums, and not the seven thousand corners it is drawn with. The cups hang over the lower one's rim.)
	var body := StaticBody3D.new()
	body.collision_layer = CollisionLayers.PROPS
	body.collision_mask = 0
	for d: Array in [[2.3, 1.1, 0.55], [2.15, 3.6, 2.9]]:
		var cs := CollisionShape3D.new()
		var cy := CylinderShape3D.new()
		cy.radius = d[0]
		cy.height = d[1]
		cs.shape = cy
		cs.position.y = d[2]
		body.add_child(cs)
	stand.add_child(body)
	for i in 6:
		var m := stand.find_child("Mark%d*" % i, true, false) as Node3D
		marks.append(m)
		GameProps.tint(m, STONE)
		_no_shade(m)
	shine = OmniLight3D.new()
	shine.light_color = Color(0.62, 0.76, 1.0)
	shine.omni_range = 9.0
	shine.light_energy = 1.1
	shine.shadow_enabled = false
	shine.distance_fade_enabled = true
	shine.distance_fade_begin = 45.0
	shine.distance_fade_length = 15.0
	stand.add_child(shine)
	shine.position = Vector3(0, 4.2, 3.4)
	if not bool((tale.get("after") as Node3D).call("sold")):
		hen = Critters.chicken()
		stand.add_child(hen)
		hen.scale = Vector3.ONE * 1.7
		_home = Vector3(0.05, 4.68, 0.1)
		hen.position = _home
		small(hen, 24.0)
		_no_shade(hen)
	_sounds.ask(HEARD)


## (A draw for every part in every shadow map, for a shade nopony can make out.)
static func _no_shade(n: Node3D) -> void:
	for m: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false) + ([n] if n is GeometryInstance3D else []):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _gone(i: int) -> bool:
	return StageActorScript.is_gone(ranch, WHO[i])


func offer(_p: Vector3) -> String:
	if stand == null or busy or Cinematic.is_playing() or not bool(tale.call("found")):
		return ""
	return "make a spark" if Vector2(player.global_position.x - stand.global_position.x, player.global_position.z - stand.global_position.z).length() < NEAR else ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	_spark()
	return true


func _spark() -> void:
	busy = true
	_turn += 1
	var mine := _turn
	for i in 6:
		want[i] = 0.0
	player.call("play_once", &"nod")
	var foot := player.global_position + (stand.global_position - player.global_position).normalized() * 0.9
	snd("vegas/zap", foot, -6.0, 1.4)
	burst(&"star", foot + Vector3(0, 0.3, 0), Color(1.0, 0.95, 0.7), 7, 0.9, 1.0, 0.6, 0.3)
	var all := true
	for i in 5:
		await get_tree().create_timer(APART if i > 0 else 0.7, false).timeout
		if mine != _turn or not is_inside_tree():
			return
		var ball: Vector3 = marks[i].global_position
		if _gone(i):
			# Stone is stone.
			all = false
			snd("strays/knock", ball, -4.0, 0.7)
			burst(&"puff", ball, Color(0.72, 0.71, 0.78), 3, 0.5, 0.2, 0.9, 0.3)
			continue
		want[i] = 1.0
		snd("caves/wake_%d" % (i + 1), ball, 0.0)
		burst(&"star", ball, HUES[i], 5, 0.9, 0.9, 0.9, 0.35)
	await get_tree().create_timer(0.9, false).timeout
	if mine != _turn or not is_inside_tree():
		return
	if all:
		want[5] = 1.0
		snd("caves/heart", marks[5].global_position, -2.0)
		for i in 5:
			burst(&"star", marks[5].global_position, HUES[i], 4, 3.2, 2.2, 1.5, 0.45)
		_up_she_gets()
		await get_tree().create_timer(7.0, false).timeout
	else:
		# One try, and it is out; and then the others, the last first.
		want[5] = 0.25
		await get_tree().create_timer(0.35, false).timeout
		want[5] = 0.0
		snd("caves/stone", marks[5].global_position, -6.0, 0.8)
		for i in 5:
			await get_tree().create_timer(0.5, false).timeout
			if mine != _turn or not is_inside_tree():
				return
			want[4 - i] = 0.0
	if mine == _turn:
		for i in 6:
			want[i] = 0.0
		busy = false


## It was warm, and then it was very warm.
func _up_she_gets() -> void:
	if not is_instance_valid(hen):
		return
	burst(&"puff", hen.global_position, Color(1, 1, 1), 6, 0.9, 0.9, 1.0, 0.3)
	var tw := hen.create_tween()
	tw.tween_property(hen, "position", _home + Vector3(0, 1.1, 0), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(hen, "rotation:y", TAU, 0.5)
	tw.tween_property(hen, "position", _home, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(hen, "rotation:y", 0.0, 0.0)
	for k in 3:
		tw.tween_property(hen, "position", _home + Vector3(0, 0.14, 0), 0.07)
		tw.tween_property(hen, "position", _home, 0.09)


func _process(delta: float) -> void:
	_sounds.hold()
	if stand == null or not bool(deep.get("inside")):
		if busy:
			_turn += 1
			busy = false
			want.fill(0.0)
		return
	var glow := 0.0
	for i in 6:
		if lit[i] == want[i]:
			glow += lit[i]
			continue
		lit[i] = move_toward(lit[i], want[i], delta * 2.2)
		glow += lit[i]
		var hue := STAR if i == 5 else HUES[i]
		GameProps.tint(marks[i], STONE.lerp(hue, lit[i]), 1.5 * lit[i])
		marks[i].scale = Vector3.ONE * (1.0 + 0.10 * sin(PI * lit[i]))
	shine.light_energy = 1.1 + 0.35 * glow
