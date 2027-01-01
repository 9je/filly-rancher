extends "res://systems/watch/rule.gd"
## PAUSE WORKS IN EVERY STATE (docs/REPEATS.md 11; reported 11-05 and 11-10, ticked in between). Every press of it must be answered: the
## pause menu comes up and the world stands still, or the menu that was open steps back. Then the world has to come back as it was.

## A press is answered within this (a scene waits to see whether it is a tap or a hold: systems/cinematic.gd SKIP_HOLD).
const SOON := 0.5
const SeenScript := preload("res://systems/seen.gd")
var _before := {}
var _pressed := -1.0
var _since := 0.0
var _state := {}
var _held := false
var _paused_at := {}
var _alone := 0.0


func called() -> String:
	return "pause"


func _now() -> Dictionary:
	var pm: Object = ranch.call("get_pause_menu")
	var c := Cinematic.shared(ranch.get_tree()) if Cinematic.is_playing() else null
	var w: Object = ranch.get("_world")
	return {"paused": ranch.get_tree().paused, "menu": String(ranch.call("blocking_menu")), "mine": pm != null and bool(pm.call("is_open")),
		"sheet": _sheet(pm), "scene": c != null, "shot": c.shot_no if c != null else -1, "at": player.global_position if player != null else Vector3.ZERO,
		"clock": float(w.call("elapsed")) if w != null else 0.0, "talk": ranch.get("people") != null and bool(ranch.get("people").call("is_talking"))}


## What the pause menu itself shows: a step back in it is an answer too.
func _sheet(pm: Object) -> String:
	# (A dream ends at any key: ui/dream.gd.)
	for n: Node in ranch.get_children():
		if n is CanvasLayer and "_on" in n and "_t" in n and bool(n.get("_on")):
			return "dream"
	if pm == null or not bool(pm.call("is_open")):
		return ""
	# (In the settings it stops the waiting for a key, or shuts the box that asks: soak bot, 2026-12-31.)
	var sets: Object = pm.call("settings_menu") if pm.has_method("settings_menu") else null
	var asks := sets != null and sets.get("_modal") is CanvasItem and (sets.get("_modal") as CanvasItem).visible
	return "%s %s %s %s %s" % [pm.call("page"), pm.get("_letter_id"), pm.call("settings_menu_open"), sets.get("_capturing") if sets != null else "", asks]


func look(dt: float) -> void:
	var now := _now()
	var down := Input.is_action_pressed(&"pause") or Input.is_action_pressed(&"ui_cancel")
	if Input.is_action_pressed(&"pause") and not _held and _pressed < 0.0 and not _before.is_empty():
		_pressed = 0.0
		_state = _before
		_since = 0.0
	if _pressed >= 0.0:
		_pressed += dt
		_since = 0.0 if down else _since + dt
		if _answered(now):
			_pressed = -1.0
		elif _since > SOON:
			_pressed = -1.0
			watch.bad(self, "a press of pause did nothing (%s)" % _where(_state), Vector3.INF, {"menu": _state.menu})
	_held = Input.is_action_pressed(&"pause")
	# While it is up nothing moves; when it goes all is as it was.
	if bool(now.mine):
		# (Shut and up again within the 0.4 s below: the world ran in between, as it should. Soak bots that mash, 2027-01-01.)
		if _paused_at.is_empty() or _paused_at.has("gone"):
			_paused_at = now
			_paused_at["t"] = 0.0
		_paused_at.t += dt
		if float(_paused_at.t) > 0.3 and not _paused_at.has("looked"):
			_paused_at["looked"] = true
			var on := SeenScript.over(ranch.call("get_pause_menu") as CanvasLayer)
			if on != "":
				watch.bad(self, "the pause menu can not be seen: %s over it" % on)
		if float(_paused_at.t) > 0.3 and not bool(now.paused):
			watch.bad(self, "the pause menu is up and the world runs", Vector3.INF, {}, 0.2)
		if absf(float(now.clock) - float(_paused_at.clock)) > 0.2:
			watch.bad(self, "the clock runs under the pause menu", Vector3.INF, {"s": snappedf(float(now.clock) - float(_paused_at.clock), 0.1)})
		if (now.at as Vector3).distance_to(_paused_at.at) > 0.3:
			watch.bad(self, "the player moves under the pause menu", Vector3.INF, {"m": snappedf((now.at as Vector3).distance_to(_paused_at.at), 0.1)})
		if bool(_paused_at.scene) and (not bool(now.scene) or int(now.shot) != int(_paused_at.shot)):
			watch.bad(self, "the scene goes on under the pause menu")
		if not bool(_paused_at.scene) and bool(now.scene):
			watch.bad(self, "a scene begins under the pause menu")
	elif not _paused_at.is_empty():
		_paused_at["gone"] = float(_paused_at.get("gone", 0.0)) + dt
		if float(_paused_at.gone) > 0.4:
			if bool(now.paused) and String(now.menu) == "":
				watch.bad(self, "the world stays still after the pause menu")
			if bool(_paused_at.talk) and not bool(now.talk):
				watch.bad(self, "the talk is gone after the pause menu")
			elif bool(now.talk) and not (ranch.get("people").get("talk_box") as CanvasLayer).visible and not bool(now.scene):
				watch.bad(self, "the talk is hidden after the pause menu", Vector3.INF, {}, 0.5)
			_paused_at = {}
	_before = now


func _answered(now: Dictionary) -> bool:
	for k: String in ["paused", "mine", "sheet", "menu", "scene"]:
		if now[k] != _state[k]:
			return true
	# (Heard, and it waits for the light: ui/pause_menu.gd.)
	if float(ranch.call("get_pause_menu").get("_want")) > 0.0:
		return true
	# (Not in the ranch's list: a card or a show of its own that steps back at the same key.)
	return false


func _where(s: Dictionary) -> String:
	if bool(s.scene):
		var c := Cinematic.shared(ranch.get_tree())
		return "in the scene %s" % c.by
	if String(s.menu) != "":
		return "in %s" % s.menu
	if bool(ranch.get("_sleeping")):
		return "asleep"
	if bool(ranch.call("_black")):
		return "in the dark of a door"
	return "in the world"
