extends Node3D
## OCTAVIA AT HER CELLO (world/recital.gd): up on her hind legs behind it, the way she plays in
## the show, one hoof drawing the bow and the other on the neck (world/cello_play.gd). The origin is
## the floor under her, and she faces -Z.
##   play(true)    she takes it up and plays; play(false) she stands beside it
##   bowing        0 to 1, how much she is moving (a held last note, a rest)

const CelloPlay := preload("res://world/cello_play.gd")
## How long she takes to get up to it.
const RISE := 0.55


var her: StageActor
var cello: Node3D
var bow: Node3D
var playing := false
var bowing := 1.0
## Where the bow is on its stroke.
var stroke := 0.0
## Her head, down, when she is not playing (a bow).
var bend := 0.0
var _play: SkeletonModifier3D
var _up := 0.0
var _t := 0.0


## `alone`: only the cello, standing there.
func build(alone := false) -> void:
	var ps := CelloPlay.props(self)
	cello = ps[0]
	bow = ps[1]
	if not alone:
		her = StageActor.spawn(self, &"octavia", global_position)
		her.rotation = Vector3.ZERO
		her.express(&"deadpan", 0.0)
		_play = CelloPlay.attach(her.body, self, cello, bow)
	_lay(0.0)


func play(on: bool) -> void:
	if playing == on:
		return
	playing = on
	if her == null:
		return
	if on:
		her.acting.set_weights({&"CloseEyes": 1.0, &"MouthCurve": 0.35}, 0.5)
	else:
		her.express(&"deadpan_warm", 0.4)


func _process(delta: float) -> void:
	_up = move_toward(_up, 1.0 if playing and her != null else 0.0, delta / RISE)
	if playing:
		_t += delta * bowing
	_lay(delta)


## Everything where it is now.
func _lay(_delta: float) -> void:
	# A long stroke down, a quicker one back, and a sway with it: a bar of her piece (88 a minute).
	stroke = sin(_t * 2.304 + 0.55 * sin(_t * 2.304))
	if _play == null:
		CelloPlay.lay_props(cello, bow, 0.0)
		return
	_play.set("k", smoothstep(0.0, 1.0, _up))
	_play.set("stroke", stroke)
	_play.set("sway", sin(_t * 1.12))
	_play.set("shift", 0.5 + 0.5 * sin(_t * 0.56))
	_play.set("bend", bend)
	_play.call("frame")
