extends "res://systems/watch/rule.gd"
## NO TWO PONIES IN ONE ANOTHER, AND NO TWO OF ONE PONY (docs/REPEATS.md 2; "ponies merge into each other", "spawned ponies piling up on
## each other", "two of the same named pony at once"). Everypony drawn, by her bones and not by her collider: a barrel from her rump to
## her chest and the big round head on it. Noses may touch and coats may brush; a hand's breadth deep in one another for `HOLD` is what
## the owner calls merged. Those who are meant to touch say so where they are stood (pony_bodies.gd MEANT).
const Bodies := preload("res://systems/watch/pony_bodies.gd")
const HOLD := 0.7
## Seen from no further than this.
const WITHIN := 70.0
## Half as thick as her barrel is, and her head (measured on the models, 2026-12-31).
const BARREL := 0.23
const HEAD := 0.30
## This deep is still a brush.
const BRUSH := 0.12
## Further apart than this, no part of one reaches the other.
const REACH := 2.9


func called() -> String:
	return "overlap"


func every() -> float:
	return 0.2


func look(_dt: float) -> void:
	if player == null or not player.is_inside_tree():
		return
	var all := Bodies.shown(player.get_tree(), player.global_position, WITHIN)
	var ats := PackedVector3Array()
	var named := {}
	for o in all:
		ats.append(o.body.global_position)
		var id := Bodies.name_of(o)
		# (A Collector is a trade, not a name: several go about the town in the evening.)
		if id != &"" and id != &"collector_visit":
			if named.has(id) and (named[id] as Bodies.One).owner != o.owner:
				var first: Bodies.One = named[id]
				watch.bad(self, "two of %s" % id, ats[-1], {"one": _who(first), "other": _who(o), "apart": snappedf(first.body.global_position.distance_to(ats[-1]), 0.1)}, HOLD)
			else:
				named[id] = o
	for i in all.size():
		var at := ats[i]
		for j in range(i + 1, all.size()):
			if at.distance_squared_to(ats[j]) > REACH * REACH:
				continue
			_pair(all[i], all[j])


func _pair(a: Bodies.One, b: Bodies.One) -> void:
	if a.owner == b.owner or a.owner.is_ancestor_of(b.owner) or b.owner.is_ancestor_of(a.owner) or Bodies.meant(a, b):
		return
	var d := deep(a, b)
	if float(d[0]) <= BRUSH:
		return
	var names := [a.called(), b.called()]
	names.sort()
	watch.bad(self, "%s in %s" % names, d[2], {"deep": snappedf(d[0], 0.01), "part": d[1], "one": _who(a), "other": _who(b)}, HOLD)


static func _who(o: Bodies.One) -> String:
	var s := "%s %s" % [o.kind, o.clip()]
	if o.kind == &"pony":
		s += " " + String(Pony.state_name(int(o.owner.get("state"))))
	if o.owner.is_in_group(&"penned"):
		s += " penned"
	return s + " " + str(o.body.global_position.snapped(Vector3.ONE * 0.1))


## How deep two are in one another, which parts, and where.
static func deep(a: Bodies.One, b: Bodies.One) -> Array:
	var sa := a.size()
	var sb := b.size()
	var a0 := a.at(a.hip, a.rump)
	var a1 := a.at(a.chest)
	var b0 := b.at(b.hip, b.rump)
	var b1 := b.at(b.chest)
	var ah := a.at(a.head, a.skull)
	var bh := b.at(b.head, b.skull)
	var p := Geometry3D.get_closest_points_between_segments(a0, a1, b0, b1)
	var best := [BARREL * (sa + sb) - p[0].distance_to(p[1]), "body in body", p[0]]
	var q := Geometry3D.get_closest_point_to_segment(ah, b0, b1)
	var d := HEAD * sa + BARREL * sb - q.distance_to(ah)
	if d > float(best[0]):
		best = [d, "head in body", ah]
	q = Geometry3D.get_closest_point_to_segment(bh, a0, a1)
	d = HEAD * sb + BARREL * sa - q.distance_to(bh)
	if d > float(best[0]):
		best = [d, "head in body", bh]
	d = HEAD * (sa + sb) - ah.distance_to(bh)
	if d > float(best[0]):
		best = [d, "head in head", ah]
	return best
