extends Node3D
## ONCE MORE. Forty ponies have a game of their own, and each was played once: won, she lived in your pen and it was over
## (owner 2026-12-25: "otherwise we're doing a lot of the same again"; 2026-12-26: "a bit boring with the spread out
## ponies"). Now one of yours is out on one of her old fields by day, three stars over her head, and asks for another go:
## the hard round, for bits. A clean one is worth three stars. She never begins it herself: E by her does.
## The one in the pen is away while this one is out (StageActor.put_away). One you sent is never out here.
## Story vars: rm_stars_<id> 0 to 3, rm_day_<id> when she last had a go, rm_yours_<id> the day she was first seen in a pen.

const GameProps := preload("res://world/game_props.gd")
const CharGames := preload("res://char_games/registry.gd")
const OpenGround := preload("res://world/open_ground.gd")
## On her: hunt.gd and encounters.gd know her by it.
const AGAIN := &"plays_again"
## And she has had it: she is asked no more.
const HAD := &"plays_again_had"
const MISSES := &"plays_again_misses"
const FROM_DAY := 2
const PAYS: Array[int] = [0, 20, 40, 80]
const IN_A_DAY := 2
## FEW LEFT TO WIN, MORE OF YOURS COME OUT (days 12 to 14 on one save, 2026-12-30: fifteen in the pens, four about, none or one
## pony's game in a whole day): with fewer than this on ground you can walk to, one more a day for each that is missing.
const PLENTY := 5
const AT_MOST := 5
## YOU WENT PAST HER: so long out and nowhere near, and she goes home for somepony else to come (Bon Bon stood by the road from
## 117 s till dusk, day 13, and kept every other in).
const PASSED_BY := 150.0
const NOT_NEAR := 40.0
var _alone := 0.0
const REST_DAYS := 3
## Not seen to come: this far from you at least, and no farther from home than this.
const FAR := 32.0
const FROM_HOME := 125.0
const HOME := Vector2(-69.6, -1.0)

var ranch: Node3D
var player: Node3D
var pony: Node3D
var id := &""
var uid := &""
var today := -1
var out_today := 0
var _kept: Node3D
var _look := {}
var _data: PonyData
var _stars: Node3D
var _t := 0.0
var _wait := 0.0
var _greeted := false
var _going := false
var _phase := 0


func setup(ranch_: Node3D, player_: Node3D) -> void:
	name = "Rematch"
	ranch = ranch_
	player = player_


func _story() -> Object:
	return ranch.call("get_story")


func _var(key: String, d: Variant) -> Variant:
	return _story().call("get_var", key, d)


func _put(key: String, v: Variant) -> void:
	_story().call("set_var", key, v)


func stars_of(who: StringName) -> int:
	return int(_var("rm_stars_" + String(who), 0))


## A clean round is three; one that had to be made easier, or went wrong more than twice, is one.
static func stars_for(misses: int, eased: bool) -> int:
	return 1 if eased or misses > 2 else 3 if misses == 0 else 2


func tick(phase: int, day: int) -> void:
	_phase = phase
	if day != today:
		today = day
		out_today = 0
	if pony != null and is_instance_valid(pony):
		if (phase >= 3 or _in_pen(id).is_empty() or passed_by()) and not _playing():
			_go_home()
		return
	if phase == 0 or phase >= 3 or day < FROM_DAY or out_today >= in_a_day(_left_to_win()) or not _look.is_empty() or _wait > 0.0:
		return
	_wait = 9.0
	# (She asks nothing of you by being there, so she waits for no pause in things: only not in the middle of a story.)
	if bool(ranch.call("mid_story")):
		return
	var who := pick(day)
	if who != &"":
		_set_out(who)


## Only if another may still come today: the last one out waits for you.
func passed_by() -> bool:
	return _alone > PASSED_BY and out_today < in_a_day(_left_to_win())


static func in_a_day(left: int) -> int:
	return mini(IN_A_DAY + maxi(PLENTY - left, 0), AT_MOST)


## How many are out there whom you could walk up to and win.
func _left_to_win() -> int:
	var hunt: Variant = ranch.get("hunt")
	if not (hunt is Object) or not is_instance_valid(hunt):
		return PLENTY
	var enc: Object = hunt.get("encounters")
	return (hunt.call("winnable") as Array).filter(func(p: Variant) -> bool:
		return is_instance_valid(p) and (p as Node3D).is_visible_in_tree() and not bool(enc.call("_fenced_off", p))).size()


## She who is out and has not had her go: she may come over to you too (world/coming_over.gd).
func waiting() -> Node3D:
	return pony if pony != null and is_instance_valid(pony) and not _going and not pony.has_meta(HAD) and not _playing() else null


## Everypony of yours who has a game: {id: [instance, body, pen]}.
func _yours() -> Dictionary:
	var out := {}
	for slot: Node in ranch.call("_plot_slots"):
		var pen := slot.call("get_built") as Node3D
		if pen == null or not pen.has_method("body_for"):
			continue
		for inst: Variant in pen.call("ponies"):
			var p := pen.call("body_for", inst.uid) as Node3D
			if p != null and p.call("get_data") != null and CharGames.has_game(StringName(p.call("get_data").id)):
				out[StringName(p.call("get_data").id)] = [inst, p, pen]
	return out


func _in_pen(who: StringName) -> Array:
	return _yours().get(who, [])


## Whose turn: at home since yesterday at least, not lately out, nothing else on; the fewest stars first, then whoever
## has waited longest.
func pick(day: int) -> StringName:
	var may: Array = []
	var yours := _yours()
	for who: StringName in yours:
		var since := int(_var("rm_yours_" + String(who), -1))
		if since < 0:
			_put("rm_yours_" + String(who), day)
			continue
		var last := int(_var("rm_day_" + String(who), -99))
		var p: Node3D = yours[who][1]
		if since >= day or day - last < REST_DAYS or StageActor.out_there(get_tree(), who) or p.has_meta(StageActor.AWAY):
			continue
		if not (p.call("get_data") as PonyData).available(_phase, 0) or bool(p.call("is_following")) or bool(p.call("is_held")):
			continue
		may.append([stars_of(who), last, String(who)])
	may.sort()
	return StringName(may[0][2]) if not may.is_empty() else &""


func _hers(who: StringName) -> bool:
	var hers: Array = _in_pen(who)
	if hers.is_empty():
		return false
	id = who
	uid = hers[0].uid
	_kept = hers[1]
	_data = _kept.call("get_data")
	return true


## This one, there, now: for whoever judges by hand (world/jumps.gd). Null: she is in no pen of yours.
func out_now(who: StringName, at: Vector3) -> Node3D:
	_look = {}
	if not _hers(who):
		return null
	stand(at)
	return pony


func _set_out(who: StringName) -> void:
	var spawner: Node = ranch.get("spawner")
	if spawner == null or not _hers(who):
		return
	# One of her own fields, or any there is.
	var own: Array = []
	var any: Array = []
	for m: Node3D in spawner.call("get_markers"):
		if not bool(spawner.call("_is_open", m.get("zone_id"))) or Vector2(m.global_position.x, m.global_position.z).distance_to(HOME) > FROM_HOME:
			continue
		any.append(m)
		if _data.spawn_zones.has(m.get("zone_id")):
			own.append(m)
	var from := own if not own.is_empty() else any
	if from.is_empty():
		return
	from.shuffle()
	_look = spawner.call("_look_for_ground", from[0], 7000 + today * 31 + out_today, spawner.call("_need_of", _data))


func _process(delta: float) -> void:
	_t += delta
	_wait -= delta
	if not _look.is_empty():
		_find()
		return
	if pony == null:
		return
	if not is_instance_valid(pony) or not pony.is_inside_tree():
		_gone()
		return
	_stars_go(delta)
	if _going or _playing() or player == null:
		return
	var far := _flat(pony.global_position, player.global_position)
	_alone = _alone + delta if far > NOT_NEAR else minf(_alone, PASSED_BY - 40.0)
	if far < 11.0 and not _greeted:
		_greeted = true
		pony.call("face", player.global_position - pony.global_position)
		pony.call("play_action", &"hop")
	elif far > 24.0:
		_greeted = false


## Her ground, a millisecond a frame.
func _find() -> void:
	var spawner: Node = ranch.get("spawner")
	if not bool(spawner.call("_look_on", _look, 1.0)):
		return
	var at: Vector3 = _look["at"]
	_look = {}
	# (A last resort is no place for a game, nor is one in front of you.)
	if at == Vector3.INF or _flat(at, player.global_position) < FAR or OpenGround.room(at.x, at.z) < 1.2 or _in_pen(id).is_empty() \
			or StageActor.out_there(get_tree(), id):
		return
	stand(at)


func stand(at: Vector3) -> void:
	pony = (ranch.get("spawner") as Node).call("spawn_guest", _data, {}, at, 3.0, "", true)
	if pony == null:
		return
	pony.set_meta(AGAIN, true)
	StageActor.put_away(_kept)
	out_today += 1
	_alone = 0.0
	_going = false
	_greeted = false
	_put("rm_day_" + String(id), today)
	_hang_stars()


func _playing() -> bool:
	var hunt: Node = ranch.get("hunt")
	return pony != null and is_instance_valid(pony) and hunt != null and hunt.get("encounters") != null and bool(hunt.get("encounters").call("under_way", pony))


## Her round is won (hunt.gd _scene_won).
func won(her: Node3D) -> void:
	if her != pony or _going:
		return
	var m: Array = pony.get_meta(MISSES, [0, false])
	var n := stars_for(int(m[0]), bool(m[1]))
	var best := stars_of(id)
	_put("rm_stars_" + String(id), maxi(n, best))
	ranch.get("_economy").call("grant", PAYS[n])
	ranch.call("_toast", "%s: %d of 3 stars%s  +%d bits" % [_data.display_name, n, ", her best" if n > best and best > 0 else "", PAYS[n]])
	_light(n)
	_going = true
	pony.set_meta(HAD, true)
	get_tree().create_timer(3.0, false).timeout.connect(_go_home)


func _go_home() -> void:
	_going = true
	if pony != null and is_instance_valid(pony) and not bool(pony.call("is_leaving")):
		pony.set(&"scene_hold", false)
		pony.call("leave")


## Off the map: the one in the pen is there again.
func _gone() -> void:
	pony = null
	_going = false
	if _stars != null and is_instance_valid(_stars):
		_stars.queue_free()
	_stars = null
	if _kept != null and is_instance_valid(_kept):
		StageActor.bring_back(_kept)
	_kept = null
	_wait = 60.0


func _exit_tree() -> void:
	if _kept != null and is_instance_valid(_kept):
		StageActor.bring_back(_kept)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- the three stars over her ------------------------------------------------------------------------------------

const LIT := Color(1.0, 0.80, 0.22)
const UNLIT := Color(0.86, 0.84, 0.93)


func _hang_stars() -> void:
	_stars = Node3D.new()
	add_child(_stars)
	for i in 3:
		var s := GameProps.make(&"star")
		_stars.add_child(s)
		s.scale = Vector3.ONE * (0.62 if i == 1 else 0.5)
		s.position = Vector3((i - 1) * 0.6, 0.1 if i == 1 else 0.0, 0.0)
	_light(stars_of(id))


func _light(n: int) -> void:
	if _stars == null:
		return
	for i in 3:
		GameProps.tint(_stars.get_child(i) as Node3D, LIT if i < n else UNLIT)


func _stars_go(_delta: float) -> void:
	if _stars == null:
		return
	# (Not while she plays: her game has her head.)
	_stars.visible = pony.visible and (not _playing() or _going) and not Cinematic.is_playing()
	_stars.global_position = pony.global_position + Vector3.UP * (2.55 + 0.06 * sin(_t * 2.4))
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var to := cam.global_position - _stars.global_position
		_stars.rotation.y = atan2(to.x, to.z)
