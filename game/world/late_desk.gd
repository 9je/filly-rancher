extends Node3D
## THE CARDS (late_shift.gd). The postcards that come "from her new home" are all in one hoofwriting, and here is whose. He has a list and no
## ideas. E, and you stand at his table: he reads out how it begins, you give him the word for it, twice; the stamp comes down. Three a night.
## The names are of ponies you sent. With none sent the cards are ready all the same, and the name is left open.

const Cards := preload("res://ui/tale_cards.gd")
const Shift := preload("res://world/late_shift.gd")
const GameProps := preload("res://world/game_props.gd")
const BarkScript := preload("res://ui/bark.gd")
const Crusaders := preload("res://world/crusaders.gd")

## [where, which way its front looks]
const SPOTS: Array[Array] = [[Vector2(-38.0, -44.0), 0.57], [Vector2(-57.0, 18.0), -1.22], [Vector2(34.0, 12.0), -1.57], [Vector2(112.0, -40.0), 0.98], [Vector2(32.0, -82.0), -0.98], [Vector2(14.0, 54.0), 0.43], [Vector2(18.0, -41.0), -0.18], [Vector2(-72.0, -21.0), -1.64], [Vector2(-105.0, -3.0), 1.83], [Vector2(-86.0, 51.0), -0.33], [Vector2(-65.0, -44.0), 0.28]]
const A_NIGHT := 3
const WRITES := "beach/write.wav"
const PAYS := 10
## How it begins, and what you may put: [picture, word].
const ASKS := {
	"a": ["\"Having a wonderful...\"", [[["sleep", "nap"], ["soup", "soup"], ["spa", "bath"]], [["cake", "birthday"], ["crowd", "crowd"], ["train", "trip"]]]],
	"b": ["\"I found my...\"", [[["hat", "hat"], ["smile", "smile"], ["duck", "duck"]], [["bed", "bed"], ["jar", "jar"], ["knee", "knees"]]]],
	"c": ["\"Everypony here is so...\"", [[["round", "round"], ["sleep", "quiet"], ["crowd", "close"]], [["olden", "old"], ["smile", "smiley"], ["pie", "sweet"]]]],
}
const PLAIN := {"a": "time", "b": "talent", "c": "nice"}
const AFTER: Array[String] = ["That's her to a T.", "I'd write home too.", "Oh, that's lovely.", "She'd have said that.", "Mm. Real."]
const CALLS: Array[String] = ["What rhymes with \"fine\"?", "Forty more by morning.", "Do you spell \"wonderful\"?"]

var shift: Node3D
var up := false
var done := false
var at := Vector3.ZERO
var busy := false
var who: Npc
var cards: Control
var _root: Node3D
var _signed := 0
var _names: Array = []
var _order: Array = []
var _q := 0
var _card := {}
var _name := ""
var _then: Array = []
var _from := Vector3.ZERO
var _k := 0.0
var _back := 0.0
var _call := 5.0
var _wait := 0.0


func new_day(_day: int) -> void:
	done = false
	_signed = 0


func stand(i: int, _day: int) -> void:
	up = true
	at = shift.call("g", SPOTS[i][0].x, SPOTS[i][0].y)
	_root = Node3D.new()
	add_child(_root)
	_root.global_position = at
	_root.rotation.y = SPOTS[i][1]
	var d := GameProps.make(&"late_desk")
	d.name = "Desk"
	_root.add_child(d)
	(load("res://world/appleloosa.gd") as GDScript).call("solid", d, preload("res://world/collision_layers.gd").PROPS)
	# (Low: behind it is his face.)
	Shift.lamp(_root, Vector3(0.56, 1.6, -0.44), Color(1.0, 0.8, 0.45), 6.0, 0.8, 0.22)
	var sack := GameProps.make(&"mail_sack")
	_root.add_child(sack)
	var p := _root.to_global(Vector3(-1.9, 0, -0.7))
	sack.global_position = shift.call("g", p.x, p.z)
	p = _root.to_global(Vector3(0, 0, -1.25))
	who = shift.call("pony", _root, shift.call("g", p.x, p.z), at)
	_root.add_to_group(&"small_thing")
	_names = (shift.call("sent") as Array).duplicate()
	set_process(true)


func down() -> void:
	up = false
	if busy:
		leave()
	set_process(false)
	if is_instance_valid(cards):
		cards.queue_free()
	cards = null
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	who = null


func tick(_phase: int, _day: int) -> void:
	pass


func word(from: Vector3) -> String:
	if busy:
		return "that one" if cards != null and cards.visible else ""
	var front := _root.to_global(Vector3(0, 0, 1.3))
	return "help him write" if not done and Vector2(from.x - front.x, from.z - front.z).length() < 2.0 else ""


func use() -> void:
	if busy:
		pick()
		return
	busy = true
	_k = 0.0
	_back = 0.0
	_from = (shift.get("player") as Node3D).global_position
	if cards == null:
		cards = Cards.new()
		var hud := (shift.get("ranch") as Node).get_node_or_null(^"HUD")
		(hud if hud != null else self as Node).add_child(cards)
		cards.connect("moved", func() -> void: shift.call("snd", "mail/flap.wav", at, -14.0, 1.5))
	set_physics_process(true)
	_next_card(true)


func leave() -> void:
	busy = false
	set_physics_process(false)
	_then.clear()
	if cards != null:
		cards.call("put_away")
	var you: Node = shift.get("player")
	if is_instance_valid(you):
		you.call("let_go")


func _exit_tree() -> void:
	if busy and is_instance_valid(shift.get("player")):
		(shift.get("player") as Node).call("let_go")


func _say(text: String, secs := 2.2) -> void:
	shift.call("say", who, text, secs)


func _after(secs: float, f: Callable) -> void:
	_then.append([secs, f])


func _next_card(first := false) -> void:
	var n := int(shift.call("value", "late_cards", 0))
	_name = ""
	if not _names.is_empty():
		var data := PonyInstance.create(StringName(_names[n % _names.size()]))
		_name = data.display_name() if data != null else ""
	_card = {}
	# (Two of the three, never the same two running.)
	var keys := ["a", "b", "c"]
	keys.remove_at((n + 1) % 3)
	_order = keys
	_q = 0
	if first and _names.is_empty():
		_say("No names yet. I like to be ahead.", 2.4)
		_after(2.5, _ask)
	elif first:
		_say("I do the cards. I'm out of ideas.", 2.3)
		_after(2.4, func() -> void: _say("Next is %s." % _name, 1.7))
		_after(1.8, _ask)
	else:
		_say("%s." % _name if _name != "" else "Another one with no name.", 1.5)
		_after(1.6, _ask)


func _ask() -> void:
	var a: Array = ASKS[_order[_q]]
	var sets: Array = a[1]
	_say(a[0], 12.0)
	_wait = 0.0
	cards.call("deal", sets[(int(shift.call("value", "late_cards", 0)) / 3) % sets.size()], 1)


func pick() -> void:
	if cards == null or not cards.visible or cards.call("word") == "":
		return
	var w := String(cards.call("word"))
	cards.call("put_away")
	BarkScript.hush(who)
	_card[_order[_q]] = w
	shift.call("say", shift.get("player"), "%s." % w.capitalize(), 1.2)
	shift.call("snd", WRITES, at, -10.0)
	Shift.gait(who, &"talk")
	_q += 1
	_after(1.3, _ask if _q < 2 else _stamp)


func _stamp() -> void:
	Shift.gait(who, &"idle")
	var n := int(shift.call("value", "late_cards", 0)) + 1
	_signed += 1
	var s: Object = shift.call("story")
	s.call("set_var", "late_cards", n)
	var c := PLAIN.duplicate()
	c.merge(_card, true)
	c["pony"] = _name if _name != "" else "__________"
	c["name"] = (shift.get("ranch") as Object).call("_player_name")
	s.call("set_var", "late_next", c)
	var st := _root.get_node_or_null(^"Desk").find_child("Stamp*", true, false) as Node3D
	if st != null:
		var y := st.position.y
		var x := st.position.x
		var t := st.create_tween()
		t.tween_property(st, "position", Vector3(x - 0.62, y + 0.22, st.position.z), 0.22)
		t.tween_property(st, "position:y", y + 0.1, 0.07)
		t.tween_callback(func() -> void: shift.call("snd", "improve/stamp_%d.wav" % (1 + n % 3), at, 0.0))
		t.tween_interval(0.25)
		t.tween_property(st, "position", st.position, 0.3)
	shift.call("pay", PAYS)
	_after(0.7, func() -> void: _say(AFTER[n % AFTER.size()], 1.9))
	if _signed >= A_NIGHT:
		done = true
		shift.call("finished", self)
		_after(2.2, func() -> void: _say("That's the lot. Yours isn't due yet.", 2.8))
		_after(0.6, leave)
	else:
		_after(2.0, _next_card)


## (To the side of him, so that you see him over her shoulder.)
const YOURS := Vector3(-0.95, 0.0, 1.25)


## She stands before his table for as long as she says so herself (player.gd carry_to()).
func _physics_process(delta: float) -> void:
	if not busy or _root == null:
		return
	if Cinematic.is_playing():
		leave()
		return
	var you: CharacterBody3D = shift.get("player")
	_k = minf(1.0, _k + delta / 0.4)
	var p := _root.to_global(YOURS)
	p = shift.call("g", p.x, p.z, 0.03)
	you.call("carry_to", _from.lerp(p, _k), true)
	you.call("carried_facing", atan2(-(at.x - p.x), -(at.z - p.z)), 0.0, &"idle")
	_back = _back + delta if Input.get_axis(&"move_forward", &"move_back") > 0.6 else 0.0
	if _k >= 1.0 and (_back > 0.35 or Input.is_action_just_pressed(&"jump")):
		_say("Leave it with me.", 1.7)
		leave()


func _process(delta: float) -> void:
	if busy:
		Crusaders.quiet(shift.get("ranch"))
		if not _then.is_empty():
			_then[0][0] -= delta
			if float(_then[0][0]) <= 0.0:
				(_then.pop_front()[1] as Callable).call()
		return
	if done or not is_instance_valid(who):
		return
	# Heard from a way off: somepony thinking aloud, and a stamp.
	_call -= delta
	if _call <= 0.0:
		_call = 13.0
		var far: float = shift.call("far", Vector2(at.x, at.z))
		if far < 34.0:
			_wait += 1.0
			shift.call("snd", "improve/stamp_%d.wav" % (1 + int(_wait) % 3), at, -2.0)
			_say(CALLS[int(_wait) % CALLS.size()], 2.8)
