class_name Guide
extends RefCounted
## THE ONE PLACE THE GAME WANTS HER TO GO NEXT (owner playtest 2026-10-25: "idk what to do
## anymore", "i cant find the market", "build area hard to find"). The checklist says what
## to do; this says where, so the world can show it: a trail of motes on the ground and the
## goal's icon lit on the compass (game/world/guide_trail.gd, game/ui/compass.gd).
##
## A pure function of a small state dictionary, so the rules can be read and tested apart
## from the ranch that measures them. It is a guide, not a nag: past the three first lessons
## it speaks only for things that are waiting on her (a full bag, the mail, somebody's news).
##
## State keys: has_scoop, mail, news (somebody shows the gold "!"), bag, bag_full, pen_room
## (free places across the built pens), gems (in the pouch and the pens), tasks (the board's
## tutorial_rows()).
##
## Goals: &"pens", &"mail", &"talk", &"market", &"catch", or the story's own (objective_goal:
## &"depot", &"marigold", &"static"), or &"" for nowhere.


static func pick(s: Dictionary) -> StringName:
	var news := bool(s.get("news", false))
	# Where the story goes next (Objective.current), when nothing is waiting on her.
	var story := StringName(s.get("objective_goal", &""))
	if not bool(s.get("has_scoop", false)):
		# The first minutes are people: whoever hands her the Scoop has the "!".
		return &"talk" if news else story
	# THE TOUR LEADS (owner playtest 2026-12-20, D2; systems/tour.gd): while Tumble is showing
	# the new steward round, the compass goes to the place she is showing, nothing else.
	if bool(s.get("tour", false)) and story != &"":
		return story
	# SOMEPONY IS HAMMERING IN YOUR BARN (world/heist_board.gd): the morning after you walked out of the
	# Mayor's office, nothing else matters yet.
	if bool(s.get("barn", false)):
		return &"barn"
	# IN THE MIDDLE OF A PONY'S GAME she is the only place to be: the mail came at dawn and turned
	# the trail off across the valley from Caramel's chickens (days_film.gd, 2026-12-22).
	if bool(s.get("playing", false)):
		return &"catch"
	var bag := int(s.get("bag", 0))
	# PENS FULL, BAG FULL: THE DEPOT, NOT THE PENS (owner 2026-12-13: "idk what you're supposed
	# to do when you fill your pens and have no money except sleep"). With no room anywhere, the
	# trail went to pens that could not take her; a delivery pays now and counts tonight.
	var full_up := int(s.get("pen_room", 1)) <= 0 and int(s.get("pens", 0)) > 0
	# SOMEPONY IS WALKING BEHIND YOU (friends build): she is taken home before the mail, the news, the
	# stall or another pony. The trail left her trotting round the Market (days_film.gd, 2026-12-22).
	if bag > 0 and story == &"pens" and not full_up and bool(s.get("friends", false)):
		return &"pens"
	# (With every pen full the card knows what makes room: a free plot, a bigger pen, Sunny Acres. The trail goes there too.)
	if bag > 0 and full_up and bool(s.get("friends", false)) and story in [&"pens", &"depot", &"market"]:
		return story
	if bool(s.get("bag_full", false)):
		return &"depot" if full_up else &"pens"
	var open := {}
	for t: Dictionary in s.get("tasks", []):
		if not bool(t.get("done", false)) and not bool(t.get("paid", false)):
			open[String(t.get("id", ""))] = true
	var learning := not open.is_empty()
	if full_up and bag > 0 and not learning:
		return &"depot"
	if learning and bag > 0 and int(s.get("pen_room", 0)) > 0 and open.has("tutorial_pen"):
		return &"pens"
	# A PONY TUMBLE HAS JUST POINTED OUT (PT8; playtest 2026-11-05: "it said octavia to north
	# east and i couldnt find her"). She will not wait, so past the lessons she comes before
	# the mail and the news.
	if not learning and bool(s.get("sighting", false)):
		return &"sighting"
	# A BLOOM CALLS HER OVER (P8; playtest 2026-11-08 item 22: ceremonies happened off-screen
	# while she was away). A Drifter who found her mark with the player far off holds her
	# ceremony until she comes to see it, for a minute or two, lessons or not (it is one).
	if bool(s.get("bloomed", false)):
		return &"bloomed"
	# THE FIRST CATCH FIRST (PS1, playtest 2026-11-05 item 16: "The start doesn't show where to
	# go for a first catch"): the welcome letter and four townsfolk's news are all waiting when
	# she gets the Scoop, and the trail went to each of them before it ever showed a pony.
	if open.has("tutorial_catch"):
		return &"catch"
	# THE LESSON IN HAND BEFORE THE NEWS (OVERHAUL M2: the naive bot built its Paddock and the
	# card turned to "has news" instead of "Pen the ponies you carry"; the card flipped
	# between the two). With ponies in the bag or gems to sell, that lesson comes first.
	if open.has("tutorial_pen") and bag > 0:
		return &"pens"
	if open.has("tutorial_sell") and int(s.get("gems", 0)) > 0:
		return &"market"
	# THE FIRST ROUND WHOLE: found, won, penned, and then Sunny Acres. "Read your new letter" stood there instead the moment the first
	# pony was penned (first_minutes.gd, 2026-12-31).
	if bool(s.get("friends", false)) and bool(s.get("sent_none", false)) and story == &"depot":
		return story
	if bool(s.get("mail", false)):
		return &"mail"
	if news:
		return &"talk"
	if open.has("tutorial_catch"):
		return &"catch"
	if open.has("tutorial_pen"):
		return &"pens" if bag > 0 else &"catch"
	if open.has("tutorial_sell"):
		return &"market" if int(s.get("gems", 0)) > 0 else &"catch"
	return story
