class_name PonyUniqueness
extends RefCounted
## EVERY GENERATED PONY IS ONE OF A KIND, FOR THE WHOLE SAVE (OVERHAUL.md 5a; audit section 1).
##
## Before this, a Drifter's look was rng.randi() off a stream seeded by the world seed and a
## marker's engine instance id, and the restock counter was not saved, so a reload stood the
## same ponies back in the same fields (one of them already in your pen), and two seeds could
## draw the same coat, mane and body (5% of 400) or the same name (13% of 400).
##
## Now every look comes from here: the seed is the save's own counter mixed with the world seed
## (the counter is saved and only ever goes up, so no seed is used twice), and a look whose
## appearance key or name was ever generated before in this save is thrown away and drawn
## again. Saved in GameState under "uniqueness".
##
## The appearance key is what a player sees as "the same pony": body (donor), race, foal,
## variant, and coat, mane and tail colours to the nearest 1/16. Eyes are left out (two ponies
## that differ only in eye colour read as the same pony).

const GeneratorScript := preload("res://systems/pony_generator.gd")
const MAX_TRIES := 200

var counter := 0
var keys := {}
var names := {}
## Draws thrown away because they matched an earlier pony (for the tests and the audit).
var rejected := 0


static func key_of(look: PonyLook) -> String:
	return "%s|%s|%s|%s|%s|%s|%s" % [look.race, look.donor, look.foal, look.variant,
		_q(look.coat), _q(look.mane), _q(look.tail)]


static func _q(c: Color) -> String:
	return "%d.%d.%d" % [roundi(c.r * 16.0), roundi(c.g * 16.0), roundi(c.b * 16.0)]


func seen_look(look: PonyLook) -> bool:
	return keys.has(key_of(look))


func seen_name(n: String) -> bool:
	return names.has(n)


## Mark a pony made elsewhere (a named character's stock look, a save from before this
## existed) as taken, so nothing generated later can copy her.
func register(look: PonyLook) -> void:
	keys[key_of(look)] = true
	names[GeneratorScript.make_name(look.rng_seed)] = true


## A fresh, never-before-seen look for this save. `opts` are PonyGenerator.generate's.
func next_look(world_seed: int, opts: Dictionary = {}) -> PonyLook:
	var look: PonyLook = null
	for i in MAX_TRIES:
		counter += 1
		var s: int = hash([world_seed, counter, 0x0ff1]) & 0x7fffffff
		if s == 0:
			continue
		look = GeneratorScript.generate(s, opts)
		if seen_look(look) or seen_name(GeneratorScript.make_name(s)):
			rejected += 1
			continue
		register(look)
		return look
	# The look space is far larger than any save will use; if it is ever exhausted, the last
	# draw is still a new seed (a new name is not guaranteed). Say so rather than loop forever.
	push_warning("PonyUniqueness: no unseen look in %d draws (%d generated)" % [MAX_TRIES, keys.size()])
	register(look)
	return look


func to_dict() -> Dictionary:
	return {"counter": counter, "keys": keys.keys(), "names": names.keys(), "rejected": rejected}


static func from_dict(d: Dictionary) -> PonyUniqueness:
	var u := PonyUniqueness.new()
	u.counter = maxi(0, int(d.get("counter", 0)))
	u.rejected = maxi(0, int(d.get("rejected", 0)))
	for k in d.get("keys", []):
		u.keys[str(k)] = true
	for n in d.get("names", []):
		u.names[str(n)] = true
	return u
