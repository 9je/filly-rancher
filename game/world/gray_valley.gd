extends Node
## THE STEWARD'S ROUTE (docs/REVEAL.md): sit down to tea with the Mayor, and every pony you send after
## that pays many times over, and takes a patch of the valley's color with her. The richer you are, the
## grayer it is; nothing on screen says so. Ponies keep theirs, so in the end they are the only color
## there is to be had. shaders/gray.gdshaderinc draws it.
##
## In the story: var gray_sent, how many since you sat down.

const ROUTE := "reveal_route"
const SENT := "gray_sent"
## Her share, by rarity, on top of the ordinary price.
const SHARE: Array[int] = [220, 420, 800, 1500]
## So many ponies take about two thirds of it.
const SPAN := 11.0
const SPREAD_SECONDS := 4.5

var ranch: Node
var shown := 0.0
var _tween: Tween


func setup(ranch_: Node) -> void:
	name = "GrayValley"
	ranch = ranch_
	_show(want())


func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func on() -> bool:
	return _story() != null and str(_story().call("get_var", ROUTE, "")) == "steward"


## How much of it is gone for so many sent: a lot at first, never quite all.
static func gone_for(n: int) -> float:
	return 0.0 if n <= 0 else clampf(0.10 + 0.88 * (1.0 - exp(-float(n) / SPAN)), 0.0, 0.98)


func want() -> float:
	return gone_for(int(_story().call("get_var", SENT, 0))) if on() else 0.0


## One more went up. Returns what she is worth to you now.
func sent(rarity: int) -> int:
	if not on():
		return 0
	_story().call("set_var", SENT, int(_story().call("get_var", SENT, 0)) + 1)
	return SHARE[clampi(rarity, 0, SHARE.size() - 1)]


## The color goes when you are out there to see it go, not behind the counter.
func tick() -> void:
	if absf(want() - shown) < 0.001 or _tween != null and _tween.is_running():
		return
	if shown == 0.0 and want() == 0.0 or not bool(ranch.call("scene_free")):
		return
	var going := want() > shown
	_tween = create_tween()
	_tween.tween_method(_show, shown, want(), SPREAD_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if going:
		SceneSound.play(ranch, &"color_drain", -4.0)


func _show(k: float) -> void:
	shown = k
	RenderingServer.global_shader_parameter_set(&"color_gone", k)


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(&"color_gone", 0.0)
