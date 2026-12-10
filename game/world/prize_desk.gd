extends RefCounted
## THE PRIZE COUNTER'S TILL (plan 2026-12-08 C2). systems/prize_counter.gd knows the shelf and
## the rules; this moves the bits and hands the prize over through the system that already owns
## that kind of thing: Decor for a decoration (and the ranch stands it at once), the player's
## look for a piece to wear, the saddlebag and the Compendium for Trixie, a story var for the
## charm. Kept out of ranch.gd so the counter is one small hook there.
##
## SPEND FIRST: the bits come out before anything is granted, and a spend the wallet refuses
## grants nothing. A refusal (owned, short, a charm already waiting, a full saddlebag) changes
## nothing at all.

const PrizeCounterScript := preload("res://systems/prize_counter.gd")
const AccessoriesScript := preload("res://systems/accessories.gd")
const CompendiumScript := preload("res://systems/compendium.gd")

## Refused because the saddlebag has no room for the plinth pony.
const BAG_FULL := "bag_full"

var ranch: Node


func _init(host: Node = null) -> void:
	ranch = host


func _state() -> Node:
	return ranch.get("_game_state") if ranch != null else null


func _story() -> Story:
	var gs := _state()
	return gs.story if gs != null else null


func _economy() -> Economy:
	return ranch.get("_economy") if ranch != null else null


func _today() -> int:
	var world: WorldState = ranch.call("get_world_state") if ranch != null else null
	return world.cycle_index() if world != null else 0


func _bits() -> int:
	var e := _economy()
	return e.bits if e != null else 0


func _bag() -> Storage:
	return ranch.call("_bag") if ranch != null else null


## Whether the plinth pony is hers already (caught or delivered: the book remembers her).
func _pony_owned(p: Dictionary) -> bool:
	var gs := _state()
	if gs == null or not p.has("pony"):
		return false
	return int(gs.compendium.state_of(StringName(p.pony))) >= CompendiumScript.State.CAUGHT


## Whether `id` is hers (a one-off bought, or the plinth pony caught some other way).
func owns(id: StringName) -> bool:
	var p: Dictionary = PrizeCounterScript.find(id)
	if p.is_empty():
		return false
	return PrizeCounterScript.owns(_story(), id) or _pony_owned(p)


## "" when `id` may be bought now, else why not (PrizeCounter's reasons, or BAG_FULL).
func refusal(id: StringName) -> String:
	var p: Dictionary = PrizeCounterScript.find(id)
	if p.is_empty():
		return PrizeCounterScript.UNKNOWN
	if _pony_owned(p):
		return PrizeCounterScript.OWNED
	var why: String = PrizeCounterScript.refusal(_story(), id, _bits(), _today())
	if why != "":
		return why
	if int(p.kind) == PrizeCounterScript.Kind.PONY:
		var bag := _bag()
		if bag == null or bag.is_full():
			return BAG_FULL
	return ""


## BUY `id`. Returns {"ok", "why"}. The bits go first; then the prize is handed over.
func buy(id: StringName) -> Dictionary:
	var why := refusal(id)
	if why != "":
		return {"ok": false, "why": why}
	var p: Dictionary = PrizeCounterScript.find(id)
	var e := _economy()
	if e == null or not e.spend(int(p.cost)):
		return {"ok": false, "why": PrizeCounterScript.SHORT}
	var story := _story()
	PrizeCounterScript.record(story, id, _today())
	match int(p.kind):
		PrizeCounterScript.Kind.DECOR:
			Decor.add(story, StringName(p.decor))
			ranch.call("_build_decor")
			ranch.call("_toast", "%s: standing on your ranch now." % p.name)
		PrizeCounterScript.Kind.WEAR:
			set_worn(id, true)
			ranch.call("_toast", "%s: on!" % p.name)
		PrizeCounterScript.Kind.CHARM:
			ranch.call("_toast", "%s: one more rare pony out there tomorrow." % p.name)
		PrizeCounterScript.Kind.PONY:
			var inst := PonyInstance.create(StringName(p.pony), int(Time.get_unix_time_from_system() * 1000.0))
			var bag := _bag()
			if bag == null or not bag.store(inst):
				# Checked before the spend; a bag that filled in between hands the bits back.
				e.grant(int(p.cost))
				var list: Array = (story.get_var(PrizeCounterScript.VAR, []) as Array).duplicate()
				list.erase(String(id))
				story.set_var(PrizeCounterScript.VAR, list)
				return {"ok": false, "why": BAG_FULL}
			_state().compendium.mark_caught(inst.data_id)
			ranch.call("_toast", "Trixie is in your saddlebag. The Great and Powerful, and yours.")
	return {"ok": true, "why": ""}


## Whether piece `id` (a WEAR prize) is what she has on.
func is_worn(id: StringName) -> bool:
	var p: Dictionary = PrizeCounterScript.find(id)
	var gs := _state()
	if p.is_empty() or not p.has("wear") or gs == null or gs.player == null:
		return false
	return int(gs.player.accessory) == AccessoriesScript.index_of(StringName(p.wear))


## Put WEAR prize `id` on (or take it off). Only a piece she owns. Returns whether it changed.
func set_worn(id: StringName, on: bool) -> bool:
	var p: Dictionary = PrizeCounterScript.find(id)
	var gs := _state()
	if p.is_empty() or not p.has("wear") or gs == null or gs.player == null \
			or not PrizeCounterScript.owns(_story(), id):
		return false
	var index: int = AccessoriesScript.index_of(StringName(p.wear)) if on else -1
	if int(gs.player.accessory) == index:
		return false
	gs.player.accessory = index
	ranch.call("_apply_player_look")
	return true


## The shelf as the menu draws it: one row per prize, in PrizeCounter order.
func rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var story := _story()
	for p: Dictionary in PrizeCounterScript.PRIZES:
		var row := p.duplicate()
		row["owned"] = owns(p.id)
		row["worn"] = is_worn(p.id)
		row["waiting"] = int(p.kind) == PrizeCounterScript.Kind.CHARM \
			and PrizeCounterScript.charm_waiting(story, _today())
		row["why"] = refusal(p.id)
		out.append(row)
	return out
