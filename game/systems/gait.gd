class_name Gait
extends RefCounted
## HOW FAST EACH OF HER GAITS GOES OVER THE GROUND, which one she goes at this speed by, and how fast to play it so that
## a hoof on the ground stays where it was put. Static only; preload it by path.
##
## THE LADDER (redrawn 2026-12-24: "make sure the walking and running animation stays show style accurate they were moving
## kinda funny"). Measured before, at the speeds the game is played at: every clip took the same 27 cm step, so at her
## everyday 7.8 m/s her legs went round 4.7 times a second. The steps are 28 to 54 cm now and each speed has a gait
## drawn for it (scenes/test/bake_gaits.gd, which reads CLIPS below; systems/gait_clips.gd puts them on her):
##
##   0.33 - 0.85   amble      a wild pony about her field: the walk in small steps
##   0.85 - 1.5    walk       four beats, a nod with each step
##   1.5  - 3.3    trot       two beats, a little air
##   3.3  - 6.0    fast_trot  the everyday way to get about: long steps, a hang between them
##   6.0  -        sprint     gather and stretch
## HURRIED (a pony bolting, a race): she gallops where others trot, and sprints from 5.5.
##
## speed = step / (seconds * stance): a hoof goes back under her by `step` meters while it is down, for `stance` of a
## stride. Change CLIPS and the clips must be baked again (test_gait_clips.gd says so).
const CLIPS := {
	&"amble": {"seconds": 0.80, "step": 0.28, "stance": 0.64},
	&"walk": {"seconds": 0.667, "step": 0.40, "stance": 0.60},
	&"trot": {"seconds": 0.52, "step": 0.46, "stance": 0.36},
	&"fast_trot": {"seconds": 0.42, "step": 0.54, "stance": 0.27},
	&"gallop": {"seconds": 0.46, "step": 0.40, "stance": 0.24},
	&"sprint": {"seconds": 0.40, "step": 0.52, "stance": 0.18},
}
const WALK_CYCLE_SECONDS := 0.667
const GALLOP_CYCLE_SECONDS := 0.46
const AMBLE_CLIP_SPEED := 0.28 / (0.80 * 0.64)
const WALK_CLIP_SPEED := 0.40 / (0.667 * 0.60)
const TROT_CLIP_SPEED := 0.46 / (0.52 * 0.36)
const FAST_TROT_CLIP_SPEED := 0.54 / (0.42 * 0.27)
const GALLOP_CLIP_SPEED := 0.40 / (0.46 * 0.24)
const SPRINT_CLIP_SPEED := 0.52 / (0.40 * 0.18)
## The way she pulls up from a run (GaitClips' `halt`).
const HALT_SECONDS := 0.46

## Slower than this she stands.
const IDLE_SPEED := 0.33
const WALK_HANDOVER_SPEED := 0.85
const TROT_HANDOVER_SPEED := 1.5
const FAST_TROT_HANDOVER_SPEED := 3.3
const SPRINT_HANDOVER_SPEED := 6.0
## No pony bolts slower than this (pony.gd).
const GALLOP_HANDOVER_SPEED := 1.98
## Hurried.
const HURRIED_GALLOP_SPEED := 1.7
const HURRIED_SPRINT_SPEED := 5.5

## Slower than this her legs would hang in the air; faster than MAX_STRIDES a second they are a blur, and past that she
## slides a little instead (only a long hop chain or a foal at a dead run gets there).
const MIN_PLAYBACK := 0.45
const MAX_STRIDES := 4.0
## The fastest she goes with no slide at all.
const TOP_SKATE_FREE_SPEED := MAX_STRIDES * 0.40 * SPRINT_CLIP_SPEED

const MOVING: Array[StringName] = [&"amble", &"walk", &"trot", &"fast_trot", &"gallop", &"sprint"]


## `speed` is for a grown pony: a foal's is hers over her size.
static func clip_for_speed(speed: float, hurried: bool = false) -> StringName:
	var s := absf(speed)
	if s < IDLE_SPEED:
		return &"idle"
	if hurried and s >= HURRIED_GALLOP_SPEED:
		return &"gallop" if s < HURRIED_SPRINT_SPEED else &"sprint"
	if hurried or s < TROT_HANDOVER_SPEED:
		return &"walk" if s >= WALK_HANDOVER_SPEED else &"amble"
	if s < FAST_TROT_HANDOVER_SPEED:
		return &"trot"
	return &"fast_trot" if s < SPRINT_HANDOVER_SPEED else &"sprint"


## Ground speed the clip goes at, played at 1. Zero for one that goes nowhere.
static func clip_speed(clip: StringName) -> float:
	match clip:
		&"amble": return AMBLE_CLIP_SPEED
		&"walk": return WALK_CLIP_SPEED
		&"trot": return TROT_CLIP_SPEED
		&"fast_trot": return FAST_TROT_CLIP_SPEED
		&"gallop": return GALLOP_CLIP_SPEED
		&"sprint": return SPRINT_CLIP_SPEED
	return 0.0


## AnimationPlayer.speed_scale for `clip` at this ground speed.
static func playback_scale_for_clip(clip: StringName, speed: float) -> float:
	var goes := clip_speed(clip)
	if goes <= 0.0:
		return 1.0
	return clampf(absf(speed) / goes, MIN_PLAYBACK, MAX_STRIDES * float(CLIPS[clip].seconds))


## Ground speed over the speed her legs show: 1 with her hooves planted; over about 1.25 it is seen, at 2 she slides.
static func skate_ratio(speed: float, hurried: bool = false) -> float:
	var clip := clip_for_speed(speed, hurried)
	if clip == &"idle":
		return 1.0
	return absf(speed) / (playback_scale_for_clip(clip, speed) * clip_speed(clip))
