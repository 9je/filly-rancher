extends RefCounted
## HOW HIGH A PONY IS DRAWN OVER HER OWN BODY: on the ground, or on what she has climbed up on at home (world/pen_habits.gd).
## It is written down here and never read off her picture. A hop used to take the height she had at that moment for the ground:
## greeted again in the middle of one, she came down a little higher each time, and a mare you had pressed E at all day grazed
## six meters up in her pen, for good (the soak bots, 2026-12-31).

const UP := &"stands_at"
const REST := &"stands_rest"
const HOP := &"stands_hop"


## The ground, under this picture of her.
static func rest(vis: Node3D) -> float:
	if not vis.has_meta(REST):
		vis.set_meta(REST, vis.position.y)
	return vis.get_meta(REST)


static func height(vis: Node3D) -> float:
	return rest(vis) + float(vis.get_meta(UP, 0.0))


## Up on something `up` high, or down from it (0). `secs` long.
static func stand(vis: Node3D, up: float, secs: float) -> Tween:
	rest(vis)
	_still(vis)
	vis.set_meta(UP, up)
	var tw := vis.create_tween()
	tw.tween_property(vis, "position:y", height(vis), secs)
	vis.set_meta(HOP, tw)
	return tw


## So many little hops on the spot, each `highs` high; `landed` is called with the height of each.
static func hop(vis: Node3D, highs: Array[float], delay: float, landed: Callable) -> void:
	rest(vis)
	_still(vis)
	var tw := vis.create_tween()
	vis.set_meta(HOP, tw)
	tw.tween_interval(maxf(delay, 0.001))
	for high in highs:
		tw.tween_property(vis, "position:y", height(vis) + high, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(vis, "position:y", height(vis), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(landed.bind(high))


## One at a time: the last one stops where it is, and the next starts from there.
static func _still(vis: Node3D) -> void:
	var was: Variant = vis.get_meta(HOP) if vis.has_meta(HOP) else null
	if was is Tween and (was as Tween).is_valid():
		(was as Tween).kill()
