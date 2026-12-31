class_name Objective
extends RefCounted
## THE ONE THING THE STORY WANTS FROM HER NOW (owner playtest 2026-10-25: "idk what to do
## anymore"). game/systems/guide.gd points at chores that are waiting on her; this names the
## main path, at every stage of STORY.md, so the HUD's objective card and the guide's trail
## are never silent while there is somewhere to go. A pure function of a small state, like
## Guide.pick, so the whole ladder reads and tests in one place.
##
## State keys: chapter (Story.Chapter), path ("", "factory", "rescue"), ending (non-empty
## once one has played), flags (the story flags set), deliveries, blooms, pens (built), bag
## (ponies carried), drifters (unmarked Drifters penned), ready (Bloomed Drifters penned),
## pylons (cut), contract
## (PathRules.contract: want, kind, got).
##
## Returns {id, goal, icon (PlaceSign.Icon), words} or {} for no objective. goal is a Guide
## goal (&"marigold", &"static", &"catch", &"pens", &"depot", &"bloom" (the pen holding a
## Drifter who can Bloom), &"drifter" (a wild Drifter)) or &"" when the objective is a wait,
## not a place.

## The invitation's gate (data/dialogue_src/act2.txt, marigold_invitation).
const EndingsScript := preload("res://systems/endings.gd")
const TourScript := preload("res://systems/tour.gd")
const INVITE_DELIVERIES := 6
## Mirrors ranch.gd INVITE_DAY: Marigold's invitation waits for Day 5.
const INVITE_DAY := 5
const INVITE_BLOOMS := 2
## The Rescue path's climax opens at this many pylons cut (act3.txt, static_ready).
const CLIMAX_PYLONS := 4


static func current(s: Dictionary) -> Dictionary:
	if s.is_empty() or not s.has("chapter"):
		return {}
	# AFTER AN ENDING, SAY SO (playtest 2026-11-10 item 24: "idk if theres more to do").
	if String(s.get("ending", "")) != "":
		# Owner 2026-11-11: say what is left. Another ending means a new game.
		var seen := int(s.get("endings_seen", 1))
		if seen < 5:
			return _o(&"free_play", &"", PlaceSign.Icon.HOUSE,
				"New game, new ending %d/5" % seen)
		return _o(&"free_play", &"", PlaceSign.Icon.HOUSE, "All five endings found")
	var flags: Array = s.get("flags", [])
	var path := String(s.get("path", ""))
	if not flags.has("has_scoop"):
		return _o(&"meet", &"marigold", PlaceSign.Icon.STAR, "Talk to Marigold")
	var now := _factory_card(s, flags)
	if not now.is_empty():
		return now
	if bool(s.get("friends", false)) and path == "":
		return _friends_loop(s)
	if not flags.has("reveal_done"):
		return _acts_one_two(s, flags)
	match path:
		"factory":
			if flags.has("jubilee_ready"):
				# THE BETTER ENDING, SAID BEFORE (OVERHAUL M4): Gray Gold's count on the card.
				var saved := int((s.get("ending_input", {}) as Dictionary).get("rescued", 0))
				if saved < EndingsScript.GRAY_GOLD_RESCUES:
					return _o(&"jubilee", &"marigold", PlaceSign.Icon.STAR,
						"Jubilee ready: saved %d/%d" % [saved, EndingsScript.GRAY_GOLD_RESCUES])
				return _o(&"jubilee", &"marigold", PlaceSign.Icon.STAR, "Marigold has the Jubilee")
			var c: Dictionary = s.get("contract", {})
			if c.is_empty():
				return _o(&"deliver", &"depot", PlaceSign.Icon.CRATE, "Ship ponies at the Depot")
			return _o(&"contract", &"depot", PlaceSign.Icon.CRATE,
				"Fill the contract %d/%d" % [int(c.get("got", 0)), int(c.get("want", 0))])
		"rescue":
			if not flags.has("static_met"):
				return _o(&"static", &"static", PlaceSign.Icon.STAR, "Find Static by the road")
			var cut := int(s.get("pylons", 0))
			if cut < CLIMAX_PYLONS:
				return _o(&"pylons", &"", PlaceSign.Icon.ARROW,
					"Cut pylons at night %d/%d" % [cut, CLIMAX_PYLONS])
			# Lights Out's two counts on the card before the lever, not only after it.
			var e: Dictionary = s.get("ending_input", {})
			var net := int(e.get("rescued", 0)) - int(e.get("delivered", 0))
			var friends := int(e.get("allies", 0))
			if not e.is_empty() and (net < EndingsScript.LIGHTS_OUT_RESCUES or friends < 3):
				return _o(&"climax", &"static", PlaceSign.Icon.STAR, "Ready: saved %d/%d, friends %d/3" % [
					maxi(net, 0), EndingsScript.LIGHTS_OUT_RESCUES, friends])
			return _o(&"climax", &"static", PlaceSign.Icon.STAR, "Static is ready: go")
	return {}


## What the HUD's card says when the guide's ring points at `goal` (Guide.pick): the chore
## itself when the guide is pointing at one, the story's step `story` otherwise, so the card
## and the ring never name two places at once.
## WHAT IS BEHIND SUNNY ACRES (docs/REVEAL.md, docs/HEIST.md): said for as long as the trail leads there
## (ranch.gd: `sight` which way in is open now, `heist` what Spike's board wants); {} leaves the day's
## work on the card.
static func _factory_card(s: Dictionary, flags: Array) -> Dictionary:
	if String(s.get("sight", "")).begins_with("card:"):
		return _o(&"sight", &"sight", PlaceSign.Icon.STAR, String(s["sight"]).substr(5))
	match String(s.get("sight", "")):
		"invited":
			return _o(&"sight", &"sight", PlaceSign.Icon.STAR, "You have a gold ticket")
		"broke_in":
			return _o(&"sight", &"sight", PlaceSign.Icon.STAR, "A light at the mail wall")
		"present":
			return _o(&"sight", &"sight", PlaceSign.Icon.STAR, "A present, on your lawn")
		"last":
			return _o(&"sight", &"sight", PlaceSign.Icon.STAR, "One left")
		"tumble":
			return _o(&"sight", &"sight", PlaceSign.Icon.HOUSE, "Tumble has news")
		"sick":
			return _o(&"sight", &"sight", PlaceSign.Icon.STAR, "Fluttershy is in the barn")
		"show":
			return _o(&"sight", &"sight", PlaceSign.Icon.STAR, "Trixie has a show tonight")
		"sour":
			return _o(&"sight", &"sight", PlaceSign.Icon.STAR, "Something is out of tune")
		"cloud":
			return _o(&"sight", &"sight", PlaceSign.Icon.STAR, "A cloud, in the west field")
		"post":
			return _o(&"sight", &"sight", PlaceSign.Icon.SCROLL, "Derpy has some post")
		"twitch":
			return _o(&"sight", &"sight", PlaceSign.Icon.STAR, "Pinkie's tail is twitching")
		"visitor":
			return _o(&"sight", &"sight", PlaceSign.Icon.HOUSE, "Somepony at the mailbox")
		"runaway":
			return _o(&"sight", &"sight", PlaceSign.Icon.STAR, "Somepony got out")
		"easel":
			return _o(&"sight", &"sight", PlaceSign.Icon.STAR, "The Mayor has been painting")
	# (Which of the six it is, by what you are after: "3/6" said nothing. Owner: "none of it's clear".)
	if String(s.get("heist", "")).begins_with("job:"):
		var n := 0
		for j: String in HEIST_JOBS:
			n += int(flags.has("heist_" + j))
		return _o(&"heist", &"barn", PlaceSign.Icon.STAR, "Spike's plan %d/%d: %s" % [n, HEIST_JOBS.size(), HEIST_JOBS[String(s["heist"]).substr(4)]])
	match String(s.get("heist", "")):
		"tea":
			return _o(&"heist", &"barn", PlaceSign.Icon.STAR, "The Mayor is at your table")
		"home":
			return _o(&"heist", &"barn", PlaceSign.Icon.HOUSE, "They are building a house")
		"tonight":
			return _o(&"heist", &"barn", PlaceSign.Icon.STAR, "Get them out tonight. Ask Spike")
		"last":
			return _o(&"heist", &"barn", PlaceSign.Icon.STAR, "Finish the machine tonight. Ask Spike")
		"cover":
			return _o(&"heist", &"barn", PlaceSign.Icon.STAR, "Spike is hiding something")
		"slips", "board":
			return _o(&"heist", &"barn", PlaceSign.Icon.STAR, "Hammering, in your barn")
	return {}


const HEIST_JOBS := {"key": "the Mayor's key", "hole": "a way in, from below", "lantern": "where the guards walk", "cake": "a cake for the guards",
	"cello": "the wall that claps", "cloud": "a way off the roof"}


## TODAY'S REQUISITION AS A JOB (OVERHAUL M3; optimizer_5 stood idle under "Meet today's
## Requisition": it never learned that a Bloomed pony counts 4 and a blank 1). The progress,
## and the way to make colour, in a few words.
static func _requisition_card(s: Dictionary) -> Dictionary:
	# No Requisition in Act One (Sunny Acres Homes): growing ponies is the job.
	if _sunny(s):
		if int(s.get("drifters", 1)) <= 0:
			if int(s.get("bag", 0)) > 0:
				return _o(&"requisition", &"bloom", PlaceSign.Icon.FENCE, "Bring ponies home")
			return _o(&"requisition", &"bloom", PlaceSign.Icon.ARROW, "Win a pony over")
		return _o(&"requisition", &"bloom", PlaceSign.Icon.FENCE, "Look after your ponies")
	var need := int(s.get("req_need", 0))
	var have := int(s.get("req_have", 0))
	if need <= 0:
		# The words follow the trail (ranch's bloom place): nothing penned to Bloom means pen
		# the ones she carries, or catch one (OVERHAUL M4, skipper_8).
		if int(s.get("drifters", 1)) <= 0:
			if int(s.get("bag", 0)) > 0:
				return _o(&"requisition", &"bloom", PlaceSign.Icon.FENCE, "Bring ponies home")
			return _o(&"requisition", &"bloom", PlaceSign.Icon.ARROW, "Win a pony over")
		return _o(&"requisition", &"bloom", PlaceSign.Icon.FENCE, "Cheer ponies up for tomorrow's color")
	if have >= need:
		return _o(&"requisition", &"", PlaceSign.Icon.HOUSE, "Requisition met: sleep or grow ponies")
	return _o(&"requisition", &"depot", PlaceSign.Icon.CRATE,
		"Color %d/%d: ponies with a cutie mark count more" % [have, need])


## Act One (Days 1 and 2, Sunny Acres Homes): the Depot's words are kind ones.
static func _sunny(s: Dictionary) -> bool:
	return int(s.get("day", 99)) <= ACT_ONE_LAST_DAY


const ACT_ONE_LAST_DAY := 2


static func for_guide(goal: StringName, story: Dictionary, sunny: bool = false) -> Dictionary:
	if not story.is_empty() and goal == StringName(story.get("goal", &"")):
		return story
	match goal:
		&"mail":
			return _o(&"mail", &"mail", PlaceSign.Icon.SCROLL, "Read the letter in your mailbox")
		&"talk":
			return _o(&"talk", &"talk", PlaceSign.Icon.STAR, "Somepony has news")
		&"market":
			return _o(&"market", &"market", PlaceSign.Icon.COIN, "Sell gems at the Market")
		&"pens":
			return _o(&"pen", &"pens", PlaceSign.Icon.FENCE, "Pen the ponies you carry")
		&"catch":
			return _o(&"catch", &"catch", PlaceSign.Icon.STAR, "Win a pony over")
		&"depot":
			# Pens full (owner 2026-12-13): a delivery pays now and counts toward tonight.
			if sunny:
				return _o(&"full", &"depot", PlaceSign.Icon.HOUSE, "Pens full: find some homes")
			return _o(&"full", &"depot", PlaceSign.Icon.CRATE, "Pens full: deliver for bits")
		&"sighting":
			return _o(&"sighting", &"sighting", PlaceSign.Icon.STAR, "Find the pony out in the grass")
		&"bloomed":
			return _o(&"bloomed", &"bloomed", PlaceSign.Icon.FENCE, "Somepony found her mark")
	return story


## THE FRIENDS BUILD'S LOOP (owner 2026-12-18): spot a pony, win her with her game, she follows
## home, pen her, Sunny Acres places her, the pay opens the next gate. One step, four words.
## The goals are the guide's places (ranch._guide_place): the nearest wild pony, a pen with
## room, the Depot's door, the next shut gate.
static func _friends_loop(s: Dictionary) -> Dictionary:
	# THE TOUR FIRST (owner playtest 2026-12-20, D2; systems/tour.gd): after the Mayor's welcome
	# Tumble shows the pens, Sunny Acres and the Market, one at a time, before the first pony.
	var step := TourScript.step(s.get("flags", []))
	if not step.is_empty():
		return _o(step["id"], step["goal"], int(step["icon"]), String(step["words"]))
	if int(s.get("bag", 0)) > 0:
		if int(s.get("pens", 0)) == 0:
			return _o(&"build", &"pens", PlaceSign.Icon.FENCE, "Build a free pen")
		var full := _pens_full(s)
		if not full.is_empty():
			return full
		return _o(&"home", &"pens", PlaceSign.Icon.FENCE, "Walk her to a pen")
	# WHO, AND WHERE (owner 2026-12-24: "none of it's clear"): the oldest story you have open (story_calendar.gd).
	if String(s.get("valley", "")) != "":
		return _o(&"valley", &"valley", PlaceSign.Icon.STAR, String(s["valley"]))
	# WITH SPIKE'S PLAN ON THE WALL NOPONY IS TAKEN UP THERE (owner 2026-12-24: "how are we supposed to get
	# the good ending if we have to kill ponies to move forward"): what is next in it, and when.
	if String(s.get("route", "")) == "heist" and (s.get("flags", []) as Array).has("heist_end"):
		# The machine is still: now it is true, and the ones in your pens can go home.
		if int(s.get("penned", 0)) > 0:
			return _o(&"place", &"depot", PlaceSign.Icon.HOUSE, "Find her a real family")
	elif String(s.get("route", "")) == "heist":
		var next: Array = s.get("ahead", [])
		if next.size() == 3:
			var after := String(HEIST_JOBS.get(next[2], {"last": "finish the machine", "tea": "somepony comes to tea"}.get(next[2], "get them out")))
			return _o(&"heist_wait", &"", PlaceSign.Icon.STAR, "Spike's plan %d/%d, %s: %s" % [next[0], HEIST_JOBS.size(), next[1], after])
		return _o(&"find", &"catch", PlaceSign.Icon.STAR, "Go to a pony with a heart")
	var cost := int(s.get("permit_cost", 0))
	# THE TRAIL NEVER SENDS HER UP THERE FOR NOTHING (owner 2026-12-24: "how are we supposed to get the good ending if
	# we have to kill ponies to move forward"): the gate as soon as you can pay it, and Sunny Acres only while there is
	# one to pay for, or for whoever took the Mayor's side.
	if cost > 0 and int(s.get("bits", 0)) >= cost:
		# To the gate itself: E opens it there (ranch.gd open_gate_here).
		return _o(&"permit", &"gate", PlaceSign.Icon.COIN, "Open the next gate")
	# WHOEVER HAS SEEN THE CART IS NEVER SENT UP THERE AGAIN (playtest 2026-12-25), but for the Mayor's friend: what her
	# ponies make pays for the gate, slower. (heist_board.gd: from then on it is the barn that calls.)
	if String(s.get("route", "")) != "steward" and (s.get("flags", []) as Array).has("preview_end"):
		if cost > 0 and int(s.get("gems", 0)) > 0:
			return _o(&"gems", &"market", PlaceSign.Icon.COIN, "Sell gems for the next gate: %d/%d" % [int(s.get("bits", 0)), cost])
		return _o(&"find", &"catch", PlaceSign.Icon.STAR, "Go to a pony with a heart")
	if int(s.get("penned", 0)) > 0 and (cost > 0 or String(s.get("route", "")) == "steward" or not (s.get("flags", []) as Array).has("tour_done")):
		return _o(&"place", &"depot", PlaceSign.Icon.SUN, "Find her a home at Sunny Acres")
	return _o(&"find", &"catch", PlaceSign.Icon.STAR, "Go to a pony with a heart")


## EVERY PEN IS FULL AND SOMEPONY IS WALKING BEHIND YOU: what makes room, not "Walk her to a pen" to a pen that cannot take her
## (human_days.gd day 2, 2026-12-27: ten minutes of it, no game may begin with a full line, and the plot beside it was free).
## `pen_way`: ranch.gd pen_way(). {} while there is room.
static func _pens_full(s: Dictionary) -> Dictionary:
	match StringName(s.get("pen_way", &"room")):
		&"room":
			return {}
		&"free":
			return _o(&"room_free", &"pens", PlaceSign.Icon.FENCE, "Pens full: build a free one")
		&"bigger":
			return _o(&"room_bigger", &"pens", PlaceSign.Icon.FENCE, "Pens full: make one bigger")
		&"clear":
			return _o(&"room_clear", &"pens", PlaceSign.Icon.FENCE, "Pens full: clear a plot")
	# (Whoever has seen the cart is not sent up there, but for the Mayor's friend: see below.)
	var route := String(s.get("route", ""))
	if int(s.get("penned", 0)) > 0 and (route == "steward" or route != "heist" and not (s.get("flags", []) as Array).has("preview_end")):
		return _o(&"room_place", &"depot", PlaceSign.Icon.HOUSE, "Pens full: take one to Sunny Acres")
	var cost := int(s.get("pen_cost", 0))
	if cost <= 0:
		return {}
	var words := "for a bigger pen: %d/%d" % [int(s.get("bits", 0)), cost]
	if int(s.get("gems", 0)) > 0:
		return _o(&"room_gems", &"market", PlaceSign.Icon.COIN, "Sell gems " + words)
	return _o(&"room_save", &"", PlaceSign.Icon.COIN, "Bits " + words)


static func _acts_one_two(s: Dictionary, flags: Array) -> Dictionary:
	# The first lessons: a pen, ponies in it. After the Depot, a full bag is the guide's to
	# point out (Guide.pick), not the story's.
	if not flags.has("depot_explained"):
		# Catch first: Fennel shows her the pens after her first catches (act1.txt).
		if not flags.has("met_fennel"):
			return _o(&"first_catch", &"catch", PlaceSign.Icon.STAR, "Win a pony over")
		if int(s.get("pens", 0)) == 0:
			return _o(&"build", &"pens", PlaceSign.Icon.FENCE, "Build a free Paddock pen")
		if int(s.get("bag", 0)) > 0:
			return _o(&"pen", &"pens", PlaceSign.Icon.FENCE, "Pen the ponies you carry")
		return _o(&"catch", &"catch", PlaceSign.Icon.STAR, "Win ponies for your pens")
	# THE LESSONS RUN TO THE FIRST BLOOMED DELIVERY (overnight 2026-12-09, A6; owner
	# 2026-12-08: his friend did not get why to keep ponies, or that sleep grows them). One
	# step at a time until a pony that counts has gone through the Depot.
	# A save from before the flag that has Bloomed and delivered is past these lessons.
	var past := flags.has("first_bloomed_delivery") or flags.has("invited") \
			or (int(s.get("blooms", 0)) > 0 and int(s.get("deliveries", 0)) > 0)
	if not past:
		if int(s.get("ready", 0)) > 0:
			if _sunny(s):
				return _o(&"first_bloomed", &"depot", PlaceSign.Icon.HOUSE,
					"She has her mark: find her a home")
			return _o(&"first_bloomed", &"depot", PlaceSign.Icon.CRATE,
				"She has her mark: take her to the Depot")
		if int(s.get("bag", 0)) > 0:
			return _o(&"pen", &"pens", PlaceSign.Icon.FENCE, "Pen the ponies you carry")
		if int(s.get("drifters", 0)) > 0:
			return _o(&"grow", &"bloom", PlaceSign.Icon.FENCE,
				"Look after your ponies")
		return _o(&"first_drifter", &"drifter", PlaceSign.Icon.STAR, "Bring a pony home")
	if not flags.has("old_reveal") or not flags.has("invited"):
		var d := int(s.get("deliveries", 0))
		if d < INVITE_DELIVERIES:
			# NOTHING READY TO SHIP (playtest 2026-11-10 item 2): pens of keepers and blank
			# Drifters, an empty bag, and "Deliver ponies 0/6" said nothing about how. Bloom one
			# first; the trail goes to her pen, where E plays with them.
			if int(s.get("ready", 1)) <= 0 and int(s.get("drifters", 0)) > 0 and int(s.get("bag", 0)) == 0:
				return _o(&"deliver", &"bloom", PlaceSign.Icon.FENCE,
					"Look after your ponies")
			# NOTHING TO SHIP AT ALL (OVERHAUL M4, skipper_5: pens and bag empty, the card sent
			# her to the Depot for minutes with nothing to hand over). Catch first.
			if int(s.get("penned", 1)) <= 0 and int(s.get("bag", 0)) == 0:
				return _o(&"deliver", &"catch", PlaceSign.Icon.STAR,
					"Catch ponies to find homes" if _sunny(s) else "Catch ponies to deliver")
			# The Depot takes ponies from pens only (skipper_6 stood 5 min at it with one in
			# the bag and empty pens): pen her first.
			if int(s.get("penned", 1)) <= 0 and int(s.get("bag", 0)) > 0:
				return _o(&"pen", &"pens", PlaceSign.Icon.FENCE, "Pen the ponies you carry")
			if _sunny(s):
				return _o(&"deliver", &"depot", PlaceSign.Icon.HOUSE,
					"Find ponies homes %d/%d" % [d, INVITE_DELIVERIES])
			return _o(&"deliver", &"depot", PlaceSign.Icon.CRATE,
				"Deliver ponies %d/%d" % [d, INVITE_DELIVERIES])
		var b := int(s.get("blooms", 0))
		if b < INVITE_BLOOMS:
			# ONLY A DRIFTER BLOOMS (PT3; playtest 2026-11-05 item 53): with every Drifter
			# delivered and the named ponies kept, "Help ponies Bloom" pointed at pens where
			# nobody could. Say who, and send her for one when none is penned. The goals are
			# her own, not &"pens" and &"catch": those lead to a pen with ROOM and the nearest
			# wild pony of any kind, so with every pen upgraded and full the trail fell back
			# to the old Paddock and stayed there ("0/2", item 53).
			# PLAIN WORDS (playtest 2026-11-08 item 74: "Feed Drifters to Bloom" meant nothing):
			# what to do and what it gets her. The two terms are explained once, the first time
			# they are on the card (EXPLAIN).
			if int(s.get("drifters", 1)) <= 0:
				return _o(&"bloom", &"drifter", PlaceSign.Icon.STAR,
					"Bring ponies home %d/%d" % [b, INVITE_BLOOMS])
			return _o(&"bloom", &"bloom", PlaceSign.Icon.FENCE,
				"Keep your ponies fed %d/%d" % [b, INVITE_BLOOMS])
		# Not before Day 4 (OVERHAUL M3): till then the week's Requisitions are the job.
		if int(s.get("day", 99)) < INVITE_DAY:
			return _requisition_card(s)
		if not flags.has("old_reveal"):
			return _requisition_card(s)
		return _o(&"invite", &"marigold", PlaceSign.Icon.STAR, "Marigold wants a word")
	if not flags.has("color_day"):
		return _requisition_card(s)
	# At HER, not the Depot (playtest 2026-11-08 item 17): the trail led to the building and
	# E there opened the Depot instead of her lift talk.
	return _o(&"lift", &"marigold", PlaceSign.Icon.STAR, "Meet Marigold at the Depot")


## THE ONE-TIME EXPLAINERS (item 74): the first time a term is on the card, what it means.
## {flag: [term, the explanation]}; the ranch shows each once and sets its flag.
const EXPLAIN := {
	# AS CARDS, NOT SENTENCES (P9 item 33): "Tip[icon]: head | hint", drawn by hud.gd's toast
	# rules with the icon, the head in the pill and the hint on a chip.
	"explained_drifter": ["Lost pony", "Tip[drifter]: A lost pony: no mark yet | Bring her home, look after her"],
	"explained_bloom": ["Bloom", "Tip[drifter_bloom]: Bloom: her cutie mark appears | Play at her pen (E); favorite food and a friend help"],
}


## The explainer due for `words` given the story `flags` set, as {flag, text}, or {}.
static func explainer_for(words: String, flags: Array) -> Dictionary:
	for flag: String in EXPLAIN:
		if flags.has(flag):
			continue
		var row: Array = EXPLAIN[flag]
		if words.contains(String(row[0])):
			return {"flag": flag, "text": String(row[1])}
	return {}


static func _o(id: StringName, goal: StringName, icon: int, words: String) -> Dictionary:
	return {"id": id, "goal": goal, "icon": icon, "words": words}
