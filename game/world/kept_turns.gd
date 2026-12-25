extends RefCounted
## WHOSE TURN IT IS. Nine ponies you may keep have a small story of their own. If all of them stood on the lawn on the
## same morning, none would be one. So at most one new one begins in a morning, and one in an evening.
## One already begun goes on, whatever else there is. One you walk past for two days steps aside for the next.

## The key each keeps its place under: <key>_n is how far it is, <key>_day when that was.
const MORNING: Array[String] = ["sick", "tune", "dead", "tail", "aj", "kite", "thread"]
const EVENING: Array[String] = ["show", "set", "ink"]
const PATIENCE := 2
const CalendarScript := preload("res://systems/story_calendar.gd")


## A probe that is there to look at one of them says which.
static var looked_at := ""


## Asked by a story that could begin or go on today; it takes the turn if there is one to take.
static func may(story: Object, key: String, day: int) -> bool:
	if key == looked_at or _n(story, key) > 0:
		return true
	if CalendarScript.new_today(story, day, MORNING + EVENING) >= CalendarScript.NEW_IN_A_DAY:
		return false
	var half := EVENING if EVENING.has(key) else MORNING
	for k in half:
		if k != key and _n(story, k) == 1 and int(story.call("get_var", k + "_day", -1)) == day:
			return false
	var slot := "kept_eve" if half == EVENING else "kept_turn"
	var who := String(story.call("get_var", slot, ""))
	if who == key:
		return true
	if who == "" or _n(story, who) > 0 or day - int(story.call("get_var", slot + "_day", day)) >= PATIENCE:
		story.call("set_var", slot, key)
		story.call("set_var", slot + "_day", day)
		return true
	return false


static func _n(story: Object, key: String) -> int:
	return int(story.call("get_var", key + "_n", 0))
