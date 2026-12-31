extends "res://world/want_it.gd"
## THE MAGIC DUEL (docs/SHOW_MOMENTS.md 16; the show's "Magic Duel"). Day 16, on the meadow before Trixie's stage. What it
## needs to be a day with a film in it is want_it.gd's.
##
## WAITS    Somepony in a black hood stands in the grass with her back to you. She does not turn round till you are close.
## SPELLS   Red eyes, the Alicorn Amulet. Snips and Snails by their horns, Pinkie with no mouth. "Winner stays." You buck her
##          spare spells back at her (duel_play.gd). You win, and she cheats: an age spell. Twilight is out of town, and
##          there is glass over it.
## HAUL     The Great and Powerful Trixie doesn't trust wheels. You pull. Three times into the glass.
## TRICKS   Twilight is back with a much more powerful amulet, and there is no magic in it at all.
## AFTER    It was a doorstop. She is very sorry. And hers is empty; it was full when she bought it. Behind there is a cap to
##          fill it by, and a sun. Two bits back.
## FOR GOOD A white post by Sunny Acres' path, with a hook, and it hangs there. It gets redder with everypony you send.
## Trixie sent: none of it, ever. Twilight sent: Starlight Glimmer stands there. Both: nopony does, and it never begins.
##
## In the story: flags duel_met, duel_done; var duel_n (how many were gone when she handed it in).

const HornGlow := preload("res://systems/horn_glow.gd")
const DuelPlay := preload("res://world/duel_play.gd")
const D_FIRST_DAY := 15
const D_PAY := 180
const HER_ID := &"trixie"
const FOES: Array[StringName] = [&"twilight", &"starlightglimmer"]
const BANDS: Array[StringName] = [&"pinkiepie", &"lyra", &"bonbon", &"minuette", &"carrottop", &"berrypunch", &"caramel", &"cheerilee"]
const STANDS := Vector2(-70.3, -20.8)
const D_MEET := 12.0
const POST := Vector2(-77.6, 3.6)
const FOALS: Array[Dictionary] = [
	{"v": 2, "donor": "pokeypierce", "race": "unicorn", "foal": true, "coat": "93cdd0", "mane": "f08a3c", "mane2": "f08a3c", "tail": "f08a3c", "eyes": "3a2a20"},
	{"v": 2, "donor": "pokeypierce", "race": "unicorn", "foal": true, "coat": "f6b83c", "mane": "52c4ac", "mane2": "52c4ac", "tail": "52c4ac", "eyes": "3a2a20"}]
## Whose bodies those two are painted on: never one of somepony who was sent.
const BODIES: Array[StringName] = [&"pokeypierce", &"minuette", &"lyra"]
const FOAL_SIZE: Array[Vector3] = [Vector3(0.70, 0.56, 0.60), Vector3(0.52, 0.72, 0.56)]
## What two fillies have on to be somepony else, and small.
const DRESSED := {
	"apple_s": {"v": 2, "donor": "applebloom", "race": "earth", "foal": true, "coat": "fbba62", "mane": "fbf0a0", "mane2": "fbf0a0", "tail": "fbf0a0", "eyes": "4fa33c"},
	"gem_s": {"v": 2, "donor": "sweetiebelle", "race": "unicorn", "foal": true, "coat": "f1f2f6", "mane": "5e4fa2", "mane2": "7a5fc0", "tail": "5e4fa2", "eyes": "3f7fd0"}}

var dp: DuelPlay
var _build := 0
var _who := {}
var _list: Array = []
var _post: Node3D
var _off_amulet: Node3D


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "MagicDuel"
	ranch = ranch_
	player = player_
	ground_fn = ground_
	dp = DuelPlay.new()
	play = dp
	add_child(dp)
	dp.setup(ranch, player, ground_fn)
	dp.name = "DuelPlay"
	set_process(false)


func done() -> bool:
	return _flag("duel_done")


func foe_id() -> StringName:
	var l := _left(FOES)
	return l[0] if not l.is_empty() else &""


func sent_off() -> bool:
	return _left([HER_ID] as Array[StringName]).is_empty() or foe_id() == &"" or _left(BANDS).is_empty() or _left(BODIES).is_empty()


func here() -> Vector3:
	return _g(STANDS)


func lawn() -> Vector2:
	return STANDS


func wants_the_lawn() -> bool:
	return state in [WAIT, BUSY]


func stands_near(at: Vector2) -> bool:
	return state in [WAIT, BUSY] and at.distance_to(STANDS) < 18.0


## By day, and at dusk if nopony has a show on that stage tonight.
func _open() -> bool:
	if _day < D_FIRST_DAY:
		return false
	if _phase == WorldStateScript.Phase.DAY:
		return true
	return _phase == WorldStateScript.Phase.DUSK and not _show_tonight()


func _show_tonight() -> bool:
	for id in ["_show", "_ursa"]:
		var n: Variant = ranch.get(id)
		if n is Node3D and n.has_method("lead") and n.call("lead") != null:
			return true
	return false


func _taken() -> bool:
	var kept: Variant = ranch.get("_kept_stories")
	if not kept is Array:
		return false
	for k: Variant in kept:
		if is_instance_valid(k) and int(k.get("state")) != 0 and (k.call("place") as Vector2).distance_to(STANDS) < 20.0:
			return true
	return false


# --- the clock's word -----------------------------------------------------------------------------------------------

func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or player == null or state == BUSY:
		return
	if done():
		if state == WAIT:
			_send_home()
		_mind_the_post()
		return
	var far := _flat(STANDS)
	match state:
		CLOSED:
			if _open() and far < NEAR and not sent_off() and not _taken():
				_lay()
		WAIT:
			if not _open() or far > FAR:
				_send_home()
				return
			var c := Time.get_ticks_usec()
			while not _stand_up():
				if dp.waits or Time.get_ticks_usec() - c > 2500:
					return
			if far < D_MEET and _free():
				_begin()


## The Pony Show's stand is in the middle of the square: not while she has it (and E at it is not offered).
var _stand_was := Vector3.INF

func _show_stand(on: bool) -> void:
	var st := ranch.get_node_or_null(^"ShowStand") as Node3D if ranch != null else null
	if st == null or on == (_stand_was == Vector3.INF):
		return
	if on:
		st.position = _stand_was
		_stand_was = Vector3.INF
	else:
		_stand_was = st.position
		st.position.x += 900.0
	st.visible = on


func _exit_tree() -> void:
	super()
	_show_stand(true)


func _lay() -> void:
	state = WAIT
	_show_stand(false)
	PlayScript.fair(ranch, _day)
	_t = 0.0
	_build = 0
	_who = {}
	_new_root()
	_list = _cast_list()
	set_process(false)


## [key, whose, at]: in the order they are stood up. The hooded one first: she is what you see.
func _cast_list() -> Array:
	var l: Array = [["her", HER_ID], ["foe", foe_id()], ["f0", _left(BODIES)[0]], ["f1", _left(BODIES)[0]]]
	var here_ := func(id: StringName) -> bool: return not _left([id] as Array[StringName]).is_empty()
	if here_.call(&"applejack") and here_.call(&"applebloom"):
		l.append_array([["apple", &"applejack"], ["apple_s", &"applebloom"]])
	if here_.call(&"rarity") and here_.call(&"sweetiebelle"):
		l.append_array([["gem", &"rarity"], ["gem_s", &"sweetiebelle"]])
	if here_.call(&"rainbowdash"):
		l.append_array([["dash", &"rainbowdash"], ["dash_1", &"rainbowdash"], ["dash_2", &"rainbowdash"]])
	l.append(["band", _left(BANDS)[0]])
	return l


## Another thing a call, till all of it stands.
func _stand_up() -> bool:
	if _who.size() < _list.size():
		var row: Array = _list[_who.size()]
		dp.waits = false
		if not StageActor.may_stand(row[1]):
			dp.waits = true
			return false
		var a := StageActor.spawn(_root, row[1], _g(STANDS))
		var key: String = row[0]
		if key in ["dash_1", "dash_2"]:
			a.twin = true
		else:
			a.only_one()
		a.visible = key == "her"
		if key in ["f0", "f1"]:
			var i := int(key.right(1))
			var of := FOALS[i].duplicate()
			of.donor = String(row[1])
			PonyPaint.apply(a.body, PonyLook.from_dict(of))
			a.scale = FOAL_SIZE[i]
		elif DRESSED.has(key):
			PonyPaint.apply(a.body, PonyLook.from_dict(DRESSED[key]))
			if key == "apple_s":
				GalaFolk.put_on(a.body, &"aj_hat")
		a.set_meta(&"size", 1.0 if key not in ["f0", "f1"] else FOAL_SIZE[int(key.right(1))].x)
		_who[key] = a
		if key == "her":
			her = a
			a.face(_g(STANDS + Vector2(-6, -3)))
			_own_things(false)
			GalaFolk.put_on(a.body, &"du_cloak")
			GalaFolk.put_on(a.body, &"du_hood_back")
		return false
	match _build:
		0:
			var am := GalaFolk.put_on(her.body, &"du_amulet")
			if am != null:
				GameProps.tint(am, DuelPlay.RED, 0.9)
		1:
			dp.trixie = her
			dp.caster = _who.foe
			dp.snips = _who.f0
			dp.snails = _who.f1
			dp.cast_tricks(_who)
		2:
			if not dp.ready_up():
				return false
		3:
			_off_amulet = _put(&"du_amulet_off", _g(STANDS))
			_off_amulet.visible = false
		_:
			return true
	_build += 1
	return false


## Her hat and her cape with the stars: not with the amulet on.
func _own_things(on: bool) -> void:
	for n: String in ["Hat", "Cape"]:
		var m := her.body.find_child(n, true, false) as Node3D
		if m != null:
			m.visible = on


func _send_home() -> void:
	super()
	_show_stand(true)
	_who = {}
	_list = []
	_off_amulet = null
	_post = null


func _process(_delta: float) -> void:
	pass


# --- for good ----------------------------------------------------------------------------------------------------------

## How full it is: with everypony gone up since. (Never quite, and never not at all.)
func fullness() -> float:
	return clampf(0.06 + 0.085 * float(_gone().size() - int(_story().call("get_var", "duel_n", 0))), 0.06, 1.0)


func _mind_the_post() -> void:
	var far := _flat(POST)
	if state == CLOSED and far < 60.0 and _post == null:
		_new_root()
		_stand_post()
	elif _post != null and far > 75.0:
		_root.queue_free()
		_root = null
		_post = null
	if is_instance_valid(_post) and int(_post.get_meta(&"n", -1)) != _gone().size():
		_fill(fullness())


func _stand_post() -> void:
	_post = _put(&"du_refill", _g(POST), PI * 0.5)
	var am := GameProps.make(&"du_amulet_off")
	am.name = "Hung"
	_post.add_child(am)
	am.position = Vector3(0, 0.86, 0.24)
	am.rotation.y = PI
	am.scale = Vector3.ONE * 0.62
	_fill(fullness())


func _fill(k: float) -> void:
	_post.set_meta(&"n", _gone().size())
	GameProps.tint(_post.get_node(^"Hung"), Color(0.86, 0.84, 0.86).lerp(DuelPlay.RED, k), 0.5 * k)


# --- the film -----------------------------------------------------------------------------------------------------------

func line(who: Variant, text: String) -> void:
	if is_instance_valid(who):
		(who as StageActor).speak("%s/duel" % (who as StageActor).id, text, _cin())


func _film(shots: Array, _with_you := false) -> bool:
	var hidden := StageActor.clear_set(ranch, _g(DuelPlay.D_MID), 21.0)
	_dip(true)
	var out: bool = await _cin().play(shots, {"freeze": [player], "host": ranch})
	player.visible = true
	StageActor.restore_set(hidden)
	_dip(false)
	return out


func _begin() -> void:
	state = BUSY
	_story().call("set_flag", "duel_met")
	var shots := _comes_back()
	shots.append(dp.shot_spells())
	shots.append_array(_cheats())
	shots.append(dp.shot_haul())
	shots.append_array(_rematch())
	for i in dp.tricks.size():
		shots.append(dp.shot_trick(i))
		shots.append(_how(i))
	shots.append_array(_doorstop())
	shots.append_array(_two_bits())
	await _film(shots)
	if not is_inside_tree():
		return
	dp.quit_part()
	_story().call("set_flag", "duel_done")
	_story().call("set_var", "duel_n", _gone().size())
	if pay.is_valid():
		pay.call(D_PAY)
	_send_home()
	_stand_player(_g(Vector2(-68.0, -19.0)), _g(Vector2(-60.6, -30.0)))


func _at(who: Variant, p: Vector2, to: Vector2, face_ := &"neutral", clip_ := &"idle") -> void:
	if not is_instance_valid(who):
		return
	var a := who as StageActor
	a.visible = true
	a.stop()
	a.rotation = Vector3.ZERO
	a.global_position = _g(p)
	# (Her mane does not have to catch up with her: it flew across her face for half a second.)
	for sp_: Node in a.find_children("*", "SpringBoneSimulator3D", true, false):
		sp_.call("reset")
		_later(0.03, func() -> void:
			if is_instance_valid(sp_):
				sp_.call("reset"))
	a.face(_g(to))
	a.clip(clip_, 0.0)
	a.express(face_, 0.0)


func _hide(keys: Array) -> void:
	for k: String in keys:
		if is_instance_valid(_who.get(k)):
			(_who[k] as StageActor).visible = false


func _hide_all() -> void:
	_hide(_who.keys())
	player.visible = false


## Whoever came to look, in a row behind her opponent.
func _crowd(face_: StringName) -> void:
	var i := 0
	for k: String in ["band", "apple", "gem", "dash"]:
		if _who.has(k):
			_at(_who[k], Vector2(-61.4 + 0.4 * (i % 2), -24.6 + 1.7 * i), DuelPlay.HER, face_)
			i += 1


func _comes_back() -> Array:
	var h := here()
	var me := func() -> StageActor: return her
	var foe: StageActor = _who.foe
	var A := DuelPlay.HER
	var B := DuelPlay.FOE
	var back := (Vector3(6, 0, 3)).normalized()
	var shots: Array = [
		_wide(h + back * 6.2 + Vector3(0, 1.0, 0), h + back * 4.4 + Vector3(0, 1.25, 0), h + Vector3(0, 1.35, 0), 3.4, 42.0, func() -> void:
			player.visible = false
			her.visible = true
			her.clip(&"idle")
			dp.hall("low", -6.0)),
		# She turns her head: all there is under it is a mouth, and then two red lights.
		_close(me, Vector3(-0.5, -0.1, 2.1), 3.6, 36.0, func() -> void:
			GalaFolk.take_off(her.body, &"du_hood_back")
			GalaFolk.put_on(her.body, &"du_hood")
			her.express(&"smug", 0.0)
			line(her, "Well, well, well.")
			_later(1.7, func() -> void:
				DuelPlay.red_eyes(her)
				her.express(&"cocky", 0.05)
				dp.snd("zap", h, -4.0, 0.6)), 0.0),
		_close(me, Vector3(0.9, 0.05, 2.5), 3.6, 40.0, func() -> void:
			GalaFolk.take_off(her.body, &"du_hood")
			dp.snd("poof", h, -4.0)
			line(her, "If it isn't Twilight Sparkle!" if foe.id == &"twilight" else "Trixie is BACK!"), -0.1),
		_close(func() -> StageActor:
				_at(foe, B, A, &"oh")
				_crowd(&"oh")
				_at(her, A, B, &"cocky")
				return foe, Vector3(-2.0, 0.1, 0.9), 2.2, 40.0, func() -> void:
			line(foe, "Trixie?!"), 0.0),
	]
	# Snips and Snails.
	var sp := Vector2(-73.4, -18.8)
	shots.append(_wide(_g(sp, 1.7) + Vector3(1.0, 0, 5.8), _g(sp, 1.7) + Vector3(0.6, 0, 5.2), _g(sp, 1.45), 4.4, 42.0, func() -> void:
		_hide(["foe", "her", "band", "apple", "gem", "dash"])
		_at(_who.f0, sp + Vector2(-0.55, 0), sp + Vector2(-0.2, 5), &"grin")
		_at(_who.f1, sp + Vector2(0.55, 0), sp + Vector2(0.2, 5), &"grin")
		line(_who.f1, "Best. Unicorn. EVER!")
		_later(1.7, func() -> void:
			_cin().line("")
			dp.snd("zap", _g(sp, 1.0), 2.0)
			_cin().kick(0.08)
			dp.smash.dust(_g(sp, 0.9), 1.2, Color(1.0, 0.35, 0.42))
			_stuck(sp))
		_later(2.7, func() -> void: _cin().line("...Still pretty good."))))
	if _who.band.id == &"pinkiepie":
		shots.append(_close(func() -> StageActor:
				_hide(["f0", "f1"])
				(_who.f1 as StageActor).scale = FOAL_SIZE[1]
				_at(_who.band, B + Vector2(1, 3), A, &"angry")
				return _who.band, Vector3(-0.8, 0.0, 1.9), 3.8, 38.0, func() -> void:
			var pk: StageActor = _who.band
			line(pk, "You can't just come back here and--")
			_later(1.8, func() -> void:
				_cin().line("")
				dp.snd("pop", pk.global_position, 2.0)
				pk.express(&"worried", 0.0)
				pk.acting.set_weights({&"SurpriseBrows": 1.0}, 0.0)
				GameProps.tint(GalaFolk.put_on(pk.body, &"du_hush"), coat_of(&"pinkiepie"), 0.2)), 0.0))
	var mid := _g(Vector2(-70.3, -21.4))
	shots.append(_wide(mid + Vector3(0.6, 1.7, 11.0), mid + Vector3(0.3, 1.7, 9.6), mid + Vector3(0, 1.5, 0), 3.0, 40.0, func() -> void:
		_hide(["f0", "f1"])
		_at(her, A + Vector2(1.6, 0), B, &"cocky")
		_at(foe, B + Vector2(-1.6, 0), A, &"determined")
		_crowd(&"worried")
		line(her, "A MAGIC DUEL!")))
	shots.append(_close(me, Vector3(1.9, 0.0, 0.8), 3.4, 34.0, func() -> void:
		her.express(&"cocky", 0.0)
		line(her, "Loser leaves Ponyville. FOREVER!"), 0.0))
	return shots


static func coat_of(id: StringName) -> Color:
	return {&"pinkiepie": Color("e6bccb")}.get(id, Color.WHITE)


## One on the other's head, horn to horn, and upside down.
func _stuck(at: Vector2) -> void:
	var under: StageActor = _who.f1
	var over_: StageActor = _who.f0
	_at(under, at, at + Vector2(0.4, 5), &"deadpan")
	over_.express(&"oh", 0.0)
	over_.clip(&"struggle", 0.0)
	var tip := HornGlow.tip_of(under)
	over_.global_position = _g(at)
	over_.rotation = Vector3(0, under.rotation.y + PI, PI)
	var off := HornGlow.tip_of(over_) - over_.global_position
	over_.global_position = tip - off


# --- she cheats ----------------------------------------------------------------------------------------------------------

func _cheats() -> Array:
	var foe: StageActor = _who.foe
	var me := func() -> StageActor: return her
	var A := DuelPlay.HER
	var B := DuelPlay.FOE
	var sp := Vector2(-70.8, -19.4)
	return [
		_close(func() -> StageActor:
				_cin().call("_bars", 1.0)
				dp.quit_part()
				_hide_all()
				_at(her, A, B, &"deadpan")
				# (However it ended, that is what she has on her face.)
				GalaFolk.take_off(her.body, &"ga_mustache")
				GalaFolk.take_off(her.body, &"vg_wig")
				GalaFolk.put_on(her.body, &"ga_mustache")
				return her, Vector3(1.9, 0.0, 0.9), 3.2, 36.0, func() -> void:
			_later(1.3, func() -> void:
				GalaFolk.take_off(her.body, &"ga_mustache")
				dp.snd("pop", her.global_position, 0.0)
				her.express(&"angry", 0.05)
				line(her, "Snips! Snails! Step forward!")), 0.0),
		_wide(_g(sp, 1.4) + Vector3(0.8, 0, 5.0), _g(sp, 1.3) + Vector3(0.5, 0, 4.0), _g(sp, 0.9), 4.2, 42.0, func() -> void:
			_cin().line("")
			_at(_who.f0, sp + Vector2(-0.7, 0), sp + Vector2(-0.2, 5), &"worried")
			_at(_who.f1, sp + Vector2(0.7, 0), sp + Vector2(0.2, 5), &"worried")
			_later(0.9, func() -> void:
				dp.snd("zap", _g(sp, 1.0), 2.0, 0.8)
				_cin().kick(0.10)
				for i in 2:
					dp.smash.dust(_g(sp + Vector2(i * 1.4 - 0.7, 0), 0.8), 0.9, Color(1.0, 0.35, 0.42))
				_ages(true))
			_later(2.2, func() -> void: _cin().line("An AGE spell.", her.id))),
		_close(func() -> StageActor:
				_hide(["f0", "f1"])
				_at(foe, B, A, &"worried")
				_crowd(&"worried")
				return foe, Vector3(-1.9, 0.1, 0.9), 3.0, 38.0, func() -> void:
			line(foe, "Nopony can DO an age spell!"), 0.0),
		_close(me, Vector3(1.5, -0.25, 0.75), 3.0, 36.0, func() -> void:
			_ages(false)
			her.express(&"laugh", 0.0)
			line(her, "Trixie is the highest level unicorn!"), 0.05),
		# Out. And the lid on.
		_wide(_g(Vector2(-65.4, -13.4), 4.4), _g(Vector2(-64.8, -12.4), 5.8), _g(Vector2(-74.5, -21.4), 3.0), 2.2, 62.0, func() -> void:
			_cin().line("FOREVER!", her.id, 1.3)
			_at(her, Vector2(-70, -21.4), Vector2(-80, -21.4), &"cocky", &"rear")
			_at(foe, Vector2(-74, -20.6), Vector2(-60, -21), &"oh", &"struggle")
			dp.snd("small", _g(B), 0.0, 0.6)
			var tw := foe.create_tween()
			tw.tween_property(foe, "global_position", _g(Vector2(-90.0, -20.0), 3.4), 1.0).set_trans(Tween.TRANS_QUAD)
			tw.parallel().tween_property(foe, "rotation:z", 5.0, 1.0)
			tw.tween_callback(func() -> void: foe.visible = false)
			pass),
		# From over the hill: all of the town, and it comes down over it.
		_wide(_g(DuelPlay.DOME + Vector2(-74.0, 88.0), 46.0), _g(DuelPlay.DOME + Vector2(-66.0, 80.0), 38.0), _g(DuelPlay.DOME, 12.0), 4.6, 46.0, func() -> void:
			_cin().line("")
			_hide_all()
			dp.dome_on(1.5)
			dp.glass(1.5)
			_later(1.45, func() -> void: _cin().kick(0.2))),
		# Wheels.
		_wide(_g(Vector2(-73.2, -13.7), 2.3), _g(Vector2(-72.6, -14.3), 2.0), _g(Vector2(-68.5, -18.4), 1.0), 4.4, 42.0, func() -> void:
			_cin().line("")
			foe.rotation = Vector3.ZERO
			_hide_all()
			dp.chariot.visible = true
			dp.chariot.global_position = _g(Vector2(-67.6, -18.4))
			dp.chariot.rotation = Vector3(0, PI * 0.5, 0)
			her.visible = true
			her.stop()
			her.global_position = dp.chariot.to_global(Vector3(0, 0.36, 0.30))
			her.rotation = Vector3(0, PI * 0.5 + 0.5, 0)
			her.clip(&"sit", 0.0)
			her.express(&"deadpan", 0.0)
			for i in 2:
				_at(_who["f%d" % i], Vector2(-69.4, -18.4 + (0.42 if i == 0 else -0.42)), Vector2(-80, -18.4), &"worried")
			player.visible = true
			_stand_player(_g(Vector2(-75.5, -18.4)), _g(Vector2(-80, -18.4)))
			_later(0.5, func() -> void: line(her, "The Great and Powerful Trixie doesn't trust WHEELS."))),
	]


func _ages(on: bool) -> void:
	var baby: StageActor = _who.f0
	var old: StageActor = _who.f1
	baby.scale = FOAL_SIZE[0] * (0.55 if on else 1.0)
	if on:
		GalaFolk.put_on(old.body, &"du_beard")
		GalaFolk.put_on(old.body, &"ga_glasses")
		baby.express(&"sad", 0.0)
		old.express(&"deadpan", 0.0)
		old.clip(&"sit")
	else:
		GalaFolk.take_off(old.body, &"du_beard")
		GalaFolk.take_off(old.body, &"ga_glasses")


# --- and Twilight has been to see a zebra -----------------------------------------------------------------------------------

func _rematch() -> Array:
	var foe: StageActor = _who.foe
	var w := DuelPlay._wall(DuelPlay.THIN[2])
	return [
		_wide(_g(w + Vector2(7.6, 2.4), 1.5), _g(w + Vector2(6.2, 1.8), 1.5), _g(w + Vector2(1.4, 0), 1.3), 3.4, 42.0, func() -> void:
			_cin().call("_bars", 1.0)
			dp.quit_part()
			_cin().line("")
			_hide_all()
			dp.chariot.visible = false
			if is_instance_valid(_who.band):
				GalaFolk.take_off(_who.band.body, &"du_hush")
			_at(foe, w + Vector2(-0.6, 0), w + Vector2(8, 1), &"determined", &"walk")
			GalaFolk.put_on(foe.body, &"du_doorstop")
			dp.snd("break", _g(w, 1.0), 2.0)
			dp.smash.burst(&"paper", _g(w, 1.6), 24, Vector3(3, 3, 0), 3.6, 0.8)
			foe.glide([_g(w + Vector2(2.6, 0.5))], 1.6)
			_later(1.6, func() -> void:
				foe.clip(&"idle")
				line(foe, "Trixie. Rematch."))),
		_close(func() -> StageActor:
				dp.no_cracks()
				dp.glass(1.7)
				_at(her, w + Vector2(9, 1), w, &"smug")
				return her, Vector3(-1.9, 0.0, 0.9), 2.4, 38.0, func() -> void:
			line(her, "With THAT?"), 0.0),
		_close(func() -> StageActor:
				_at(foe, w + Vector2(4, 0.5), w + Vector2(9, 1), &"smug")
				return foe, Vector3(1.0, -0.1, 1.9), 3.4, 38.0, func() -> void:
			line(foe, "It's WAY more powerful than yours."), -0.15),
		# To you, and only to you.
		_close(func() -> StageActor: return foe, Vector3(0.25, 0.0, 1.25), 3.0, 38.0, func() -> void:
			foe.express(&"worried", 0.05)
			line(foe, "(No magic. Just run REALLY fast.)"), 0.0),
	]


## And a little less sure of it each time.
func _how(i: int) -> Dictionary:
	var last := i == dp.tricks.size() - 1
	return _close(func() -> StageActor: return her, Vector3(-0.8, 0.0, 1.8) if i % 2 == 0 else Vector3(0.7, 0.05, 1.4), 2.6 if last else 2.1, 36.0, func() -> void:
		_cin().call("_bars", 1.0)
		her.stop()
		her.clip(&"idle")
		her.express(&"oh" if last else (&"deadpan" if i == 0 else &"worried"), 0.05)
		# (When the bars are in: the words stood across the edge of one.)
		_later(0.4, func() -> void: line(her, String(dp.tricks[i].wow))), 0.0)


func _doorstop() -> Array:
	var foe: StageActor = _who.foe
	var me := func() -> StageActor: return her
	var L := Vector2(-70.0, -18.4)
	return [
		_close(func() -> StageActor:
				_cin().call("_bars", 1.0)
				dp.quit_part()
				_hide_all()
				for s in dp.screens:
					s.visible = false
				for gd in dp._goods:
					(gd.n as Node3D).visible = false
				_at(her, L, L + Vector2(3, 0.4), &"oh")
				_at(foe, L + Vector2(3.0, 0.4), L, &"smug")
				return her, Vector3(1.3, 0.0, 1.7), 3.6, 40.0, func() -> void:
			line(her, "Trixie wants THAT one!")
			her.express(&"cocky", 0.4)
			_later(1.7, func() -> void:
				dp.snd("poof", _g(L), 0.0)
				GalaFolk.take_off(her.body, &"du_amulet")
				GalaFolk.take_off(foe.body, &"du_doorstop")
				GalaFolk.put_on(her.body, &"du_doorstop")
				DuelPlay.red_eyes(her, false)
				her.express(&"grin", 0.05)
				_cin().line("And NOW...", her.id)), -0.12),
		# At you.
		_wide(_g(L + Vector2(-0.6, 5.6), 1.6), _g(L + Vector2(-0.8, 5.0), 1.6), _g(L + Vector2(-1.9, 0), 1.1), 3.8, 44.0, func() -> void:
			_cin().line("")
			foe.visible = false
			_at(her, L, L + Vector2(-4, 0), &"angry")
			player.visible = true
			_stand_player(_g(L + Vector2(-3.8, 0)), _g(L))
			HornGlow.cast(her, 1.6)
			_later(0.4, func() -> void:
				dp.hall("tickle", 0.0)
				for i in 8:
					_later(0.12 * i, func() -> void:
						dp.smash.burst(&"paper", _g(L + Vector2(-3.8, 0), 1.1), 3, Vector3(0, 2.4, 0), 1.8, 0.5)))
			_later(1.7, func() -> void:
				her.express(&"oh", 0.05)
				line(her, "It... TICKLES?!"))),
		_close(func() -> StageActor:
				player.visible = false
				_at(foe, L + Vector2(2.6, 0.6), L, &"smug")
				return foe, Vector3(-0.9, 0.0, 1.9), 2.8, 38.0, func() -> void:
			line(foe, "It's a doorstop, Trixie."), 0.0),
		_close(me, Vector3(1.5, 0.05, 1.6), 4.2, 40.0, func() -> void:
			dp.dome_off()
			dp.glass(0.8)
			dp.snd("break", _g(L, 6.0), 0.0, 0.8)
			_at(her, L, L + Vector2(3, 0.6), &"sad")
			GalaFolk.take_off(her.body, &"du_cloak")
			GalaFolk.take_off(her.body, &"du_doorstop")
			_own_things(true)
			_later(0.7, func() -> void: line(her, "The Great and... Apologetic Trixie."))
			_later(2.9, func() -> void: her.express(&"coy", 0.2)), 0.0),
	]


# --- ours --------------------------------------------------------------------------------------------------------------------

func _two_bits() -> Array:
	var L := Vector2(-70.0, -18.4)
	var foe: StageActor = _who.foe
	var held := _g(L + Vector2(1.5, 0.4), 1.35)
	var post := _g(POST)
	return [
		# Hers. It had been red.
		_wide(held + Vector3(0.25, 0.15, 2.5), held + Vector3(0.15, 0.1, 2.0), held + Vector3(0, 0.03, 0), 3.8, 36.0, func() -> void:
			_cin().line("")
			_at(her, L + Vector2(-0.7, -0.6), L + Vector2(1.5, 0.6), &"worried")
			_at(foe, L + Vector2(3.6, -0.5), L + Vector2(1.5, 0.4), &"neutral")
			_off_amulet.visible = true
			_off_amulet.global_position = held
			_off_amulet.rotation = Vector3(0, PI, 0)
			GameProps.tint(_off_amulet, Color(0.86, 0.84, 0.86))
			HornGlow.cast(foe, 7.0, [_off_amulet])
			_later(0.8, func() -> void: line(her, "It was FULL when Trixie bought it."))),
		# The back of it.
		_wide(held + Vector3(0.1, 0.08, 1.7), held + Vector3(0.05, 0.04, 1.35), held + Vector3(0, 0.02, 0), 4.6, 36.0, func() -> void:
			_cin().line("")
			var tw := _off_amulet.create_tween()
			tw.tween_property(_off_amulet, "rotation:y", TAU, 1.1).set_trans(Tween.TRANS_SINE)
			_later(1.4, func() -> void: SceneSound.play(ranch, &"acres_tune", -6.0))),
		{"time": 5.4, "fov": 42.0, "dof_amount": 0.0, "sets": false, "as_framed": true, "from": post, "look": post, "setup": func() -> Dictionary:
				_hide_all()
				_off_amulet.visible = false
				HornGlow.stop(foe)
				if _post == null:
					_stand_post()
				_fill(0.0)
				_at(her, POST + Vector2(1.3, -1.5), POST, &"happy")
				return {"from": post + Vector3(4.4, 1.6, 1.5), "to": post + Vector3(2.7, 1.35, 0.7), "look": post + Vector3(0, 1.25, -0.25)},
			"call": func() -> void:
				_later(0.6, func() -> void: line(her, "Two bits back! Such NICE ponies."))
				# Funny. And one drop.
				_later(3.3, func() -> void:
					_cin().line("")
					her.express(&"neutral", 0.3)
					dp.hall("low", -12.0)
					_fill(0.16))},
	]
