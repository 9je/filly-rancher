class_name StoryV1
extends RefCounted
## THE v1 STORY STATE, ON TOP OF Story (game/systems/story.gd). Story already keeps the
## chapter, the flags and the mail; this adds the reveal, the path and the tallies the
## endings read, kept in Story.vars so they survive a save as themselves, and the dread dial
## as a pure function of all of it (STORY.md section 9).
##
## Chapters keep their old names and take v1 meanings: SUNNY is Act One, WEATHER is Act
## Two, CONTACT is Color Day (the reveal), COMPANY is the Factory path, RESISTANCE the
## Rescue path.

const PATH_FACTORY := "factory"
const PATH_RESCUE := "rescue"
const ALLIES: Array[String] = ["ally_pip", "ally_bramble", "ally_fennel"]
const PYLONS := 4


static func path(story: Story) -> String:
	return str(story.get_var("path", "")) if story != null else ""


static func revealed(story: Story) -> bool:
	return path(story) != ""


## The reveal's choice (STORY.md R.6): set the path, move the chapter onto it.
static func choose_path(story: Story, p: String) -> void:
	if story == null or revealed(story) or not (p in [PATH_FACTORY, PATH_RESCUE]):
		return
	story.set_var("path", p)
	story.set_flag("reveal_done")
	story.chapter = Story.Chapter.COMPANY if p == PATH_FACTORY else Story.Chapter.RESISTANCE


static func allies(story: Story) -> int:
	var n := 0
	for f in ALLIES:
		if story.has_flag(f):
			n += 1
	return n


## Ponies delivered since the reveal, read off the Pony Book's delivery log.
static func delivered_after_reveal(book: PonyBook) -> int:
	var n := 0
	if book == null:
		return 0
	for d: Dictionary in book.delivered:
		if bool(d.get("after_reveal", false)):
			n += 1
	return n


## Everything Endings.select() reads.
static func ending_input(story: Story, book: PonyBook) -> Dictionary:
	return {
		"path": path(story),
		"climax": story.has_flag("climax_done"),
		"placed": story.has_flag("placed"),
		"rescued": int(story.get_var("rescued", 0)),
		"delivered": delivered_after_reveal(book),
		"allies": allies(story),
		"clover": story.has_flag("clover_rescued"),
		# THE WHOLE WEEK (OVERHAUL M3 rule 8): every named pony handed over, from Day 1.
		"named_given": story.named_deliveries,
		"taken": int(story.get_var("collectors_took", 0)),
	}


## THE DREAD DIAL (0 cozy, 1 the Works at its worst). Act One is cozy; Act Two creeps a
## little with each delivery; the reveal's own scene drives itself; after it, the Factory
## path greys with every pony delivered and the Rescue path brightens with every pylon cut
## and every pony saved. An ending fixes it where its epilogue wants it.
static func dread(story: Story, book: PonyBook) -> float:
	if story == null:
		return 0.0
	if story.has_flag("ending_free"):
		return 0.0
	match path(story):
		PATH_FACTORY:
			return clampf(0.35 + 0.04 * float(delivered_after_reveal(book)), 0.35, 0.9)
		PATH_RESCUE:
			var cut: int = int(story.get_var("pylons_cut", 0))
			var saved: int = int(story.get_var("rescued", 0))
			return clampf(0.5 - 0.1 * float(cut) - 0.01 * float(saved), 0.05, 0.5)
	# THE ROT RUNS ON THE DAYS (OVERHAUL M6, docs/ROT.md): nothing on Days 1-2, then a little
	# more each dawn to ROT_CAP on Color Day; deliveries add a touch on top, never past it.
	return rot_by_day(story.collection_days + 1, story.deliveries)


## Raised from 0.22 to 0.30 after the M6 renders: at 0.22 Days 4, 6 and 7 looked the same.
## 0.30 is the end of WorldTone's unease segment, so Color Day stands at its edge.
const ROT_CAP := 0.30
const ROT_BY_DAY: Array[float] = [0.0, 0.0, 0.0, 0.06, 0.12, 0.18, 0.24, 0.30]


static func rot_by_day(day: int, deliveries: int) -> float:
	var base: float = ROT_BY_DAY[clampi(day, 0, ROT_BY_DAY.size() - 1)]
	if base <= 0.0:
		return 0.0
	# A small share per delivery (0.0005): at 0.002 a real Day 4 (36 sent) already stood at
	# the cap and Days 4-7 rendered alike (OVERHAUL M6). The day sets the level.
	return minf(ROT_CAP, base + 0.0005 * float(deliveries))
