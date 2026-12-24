extends RefCounted
## WHICH WAY YOU FIND OUT (docs/REVEAL.md, "Three ways in"): by what you did, and once.
##   INVITED   you sent a lot: a gold ticket
##   BROKE_IN  you kept them and looked into it: the hole Derpy leaves in the wall
##   FOLLOWED  everypony else: the door she leaves open behind her
## Whoever is neither gets FOLLOWED, a day after the other two could have begun, and even somepony who
## never sent one does in the end.

const INVITED := "invited"
const BROKE_IN := "broke_in"
const FOLLOWED := "followed"

## Days counted from 0: Day 8, Day 9, Day 11. The middle of the story, not its start (owner 2026-12-24).
const EARLY := 7
const FOLLOW := 8
const LAST := 10
## A lot: as many as the week's quotas can be met with twice over.
const A_LOT := 8
## Things found out. Having sent next to nopony is worth two of them.
const ENOUGH := 4
const KEPT := 2
const KEPT_IS_WORTH := 2

## What there is to find out, by the story's own flags: Derpy's mail slot, the cord in Spike, the painted
## house, the rainbow, the applause behind the wall, the late cart's jar, Trixie's crate.
const CLUES: Array[String] = ["mail_done", "burp_done", "stray_down", "dash_done", "rec_done", "color_jar", "cab_broken"]


## `day` from 0, `sent` ponies sent, `clues` found; `was` is the way this save is already on ("" for none).
## "" while it is too early for any.
static func way(day: int, sent: int, clues: int, was := "") -> String:
	if was != "":
		return was
	if day < EARLY:
		return ""
	if sent >= A_LOT:
		return INVITED
	if clues + (KEPT_IS_WORTH if sent <= KEPT else 0) >= ENOUGH:
		return BROKE_IN
	if day >= LAST or day >= FOLLOW and sent > 0:
		return FOLLOWED
	return ""


static func clues_in(story: Object) -> int:
	return CLUES.filter(func(f: String) -> bool: return bool(story.call("has_flag", f))).size() if story != null else 0


## Everypony who went up, by the story's count or by the ribbons at Octavia's recital, whichever is more.
static func sent_in(story: Object) -> int:
	if story == null:
		return 0
	var n: Variant = story.get("deliveries")
	return maxi(int(n) if n != null else 0, (story.call("get_var", "sent_looks", []) as Array).size())
