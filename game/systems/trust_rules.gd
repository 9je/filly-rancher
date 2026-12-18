class_name TrustRules
extends RefCounted
## WIN HER OVER (docs/CORE_LOOP.md, "Catching: find, read, win over"). The beam-hold catch is
## gone from the game: a wild pony is caught by earning her trust, and what earns it is her
## temperament. This file is the whole RULE, pure and static, so every claim below is a unit
## test (game/test/test_trust_rules.gd) rather than something inferred from a run. The live
## side (who is near, the ring, the race, the follow line) is game/actors/player/hunt.gd.
##
## THE SHAPE OF IT. Near a wild pony a trust ring shows round her hooves. It fills while the
## player does what she wants and slowly drains while he does not. Doing the WRONG LOUD thing
## near her (sprinting, hopping, running straight at her) raises her ALARM instead, shown as the
## ring going red; alarm past ALARM_SPOOK and she bolts, and her trust is gone. A beat of alarm
## before the bolt is the warning: the owner's brief is "an adventure, not a forced slowdown",
## and a bolt with no tell reads as a dice roll.
##
## WHAT EACH TEMPERAMENT WANTS (fill seconds are for a common pony doing it right throughout):
##   SHY       still or sneaking (C), within SHY_RADIUS, facing her.             SHY_FILL
##   SKITTISH  her favourite food on the ground by her, and you stood back while she eats.
##   SHOWOFF   a race: she dashes off; get to her finish close behind her. RACE_GAIN a win.
##   SLEEPY    dusk or night only, and a quiet (sneaking) approach.              SLEEPY_FILL
##   SOCIAL    a calm visit, much faster with another pony already following you.
##   DEFAULT   a calm approach and stay near her a few seconds.                  DEFAULT_FILL
## Rarer ponies take longer (RARITY_TIME). With the walk up, a catch is 20 to 60 s of doing
## the thing, never a wait.

const PonyDataScript := preload("res://systems/pony_data.gd")
## Playtest tuning (F9). The consts below stay the defaults (game/test/test_tuning.gd checks
## the table against them); the rules read the live values through the funcs after them.
const TuningScript := preload("res://systems/tuning.gd")

enum Temper { DEFAULT, SHY, SKITTISH, SHOWOFF, SLEEPY, SOCIAL }

## Inside this she is "engaged": her ring shows, the trust rules run, and her old notice
## reactions (bolt on sight) are handed over to them.
const ENGAGE_RADIUS := 12.0
## The loud things only count inside this.
const SPOOK_RADIUS := 8.0
## Faster than the plain run (Player.RUN_SPEED 5.2) is a sprint.
const SPRINT_SPEED := 6.0
## Moving at her faster than a brisk walk counts as running at her.
const CHARGE_SPEED := 3.2
## How straight at her (cosine) a run must be to count as running at her.
const CHARGE_DOT := 0.6
## Calm: slower than this.
const CALM_SPEED := 3.2
## Standing still: slower than this.
const STILL_SPEED := 0.3

## Alarm, in seconds of loud behaviour: it rises 1 a second while it lasts, a hop adds a lump,
## and it bleeds away at ALARM_DECAY when the player behaves. Past ALARM_SPOOK she bolts.
const ALARM_SPOOK := 0.4
const ALARM_HOP := 0.35
const ALARM_DECAY := 0.8
## After a bolt she will not take to anypony for this long.
const WARY_SECONDS := 4.0

## Close enough to count as "near her".
const NEAR_RADIUS := 5.0
const SHY_RADIUS := 4.0
## A skittish pony eats only with you at least this far off, and no further than this.
const STAND_BACK_MIN := 2.5
const STAND_BACK_MAX := 10.0

const DEFAULT_FILL := 9.0
const SHY_FILL := 12.0
const SKITTISH_FILL := 9.0
const SLEEPY_FILL := 10.0
const SOCIAL_FILL := 14.0
## With a friend already following you, a social pony comes round this much faster.
const SOCIAL_FRIEND_MULT := 2.6
## A race won is this much of a common pony's trust.
const RACE_GAIN := 0.5
## A race lost costs this.
const RACE_LOSS := 0.15
## Seconds after her own finish time the player still counts as close behind her.
const RACE_GRACE := 1.4
## How close to her finish counts as there.
const RACE_FINISH_RADIUS := 2.6

## Draining while engaged but not doing her thing, and while out of range.
const DRAIN_NEAR := 0.04
const DRAIN_AWAY := 0.02

## Seconds multiplier per rarity: common, uncommon, rare, legendary.
const RARITY_TIME: Array[float] = [1.0, 1.25, 1.6, 2.0]


## The tuned stand-ins for ENGAGE_RADIUS, SPOOK_RADIUS and ALARM_SPOOK (defaults equal).
static func engage_radius() -> float:
	return TuningScript.f(&"trust.engage_radius")


static func spook_radius() -> float:
	return TuningScript.f(&"trust.spook_radius")


static func alarm_spook() -> float:
	return TuningScript.f(&"trust.alarm_spook")


## Her temperament from her quirk (game/systems/pony_traits.gd) and, failing that, her
## personality. The quirks that carry a hunt win over the personality.
static func temper_for(quirk: StringName, personality: int) -> int:
	match quirk:
		&"skittish":
			return Temper.SKITTISH
		&"showoff":
			return Temper.SHOWOFF
		&"sleepy", &"night_owl":
			return Temper.SLEEPY
		&"social":
			return Temper.SOCIAL
	if personality == PonyDataScript.Personality.SHY:
		return Temper.SHY
	return Temper.DEFAULT


static func rarity_time(rarity: int) -> float:
	return RARITY_TIME[clampi(rarity, 0, RARITY_TIME.size() - 1)]


## The ring's colour for a temperament: the read, at a glance.
static func color_for(temper: int) -> Color:
	match temper:
		Temper.SHY:
			return Color(0.68, 0.46, 1.0)
		Temper.SKITTISH:
			return Color(1.0, 0.62, 0.2)
		Temper.SHOWOFF:
			return Color(0.35, 0.8, 1.0)
		Temper.SLEEPY:
			return Color(0.55, 0.6, 1.0)
		Temper.SOCIAL:
			return Color(1.0, 0.5, 0.78)
	return Color(1.0, 0.84, 0.36)


## How loud the player is being at her this tick, in alarm-seconds per second (0 or 1), from
## `ctx` (see step()). A showoff mid race wants you running, so a race is never loud.
static func loud(ctx: Dictionary) -> bool:
	if bool(ctx.get("racing", false)):
		return false
	var dist: float = float(ctx.get("dist", INF))
	if dist > spook_radius():
		return false
	var speed: float = float(ctx.get("speed", 0.0))
	if speed > SPRINT_SPEED:
		return true
	if bool(ctx.get("airborne", false)):
		return true
	return speed > CHARGE_SPEED and float(ctx.get("toward", 0.0)) > CHARGE_DOT


## Whether the player is doing what she wants right now. `ctx` keys:
##   dist (m), speed (m/s), toward (cos of his motion toward her), facing (cos of his body
##   toward her), sneaking, airborne, eating_fav (she is head down over her favourite),
##   dark (dusk or night), followers (how many follow him now), racing.
static func pleased(temper: int, ctx: Dictionary) -> bool:
	var dist: float = float(ctx.get("dist", INF))
	var speed: float = float(ctx.get("speed", 0.0))
	var sneaking: bool = bool(ctx.get("sneaking", false))
	var calm: bool = speed < CALM_SPEED and not bool(ctx.get("airborne", false))
	match temper:
		Temper.SHY:
			var low := sneaking or speed < STILL_SPEED
			return dist <= SHY_RADIUS and low and calm and float(ctx.get("facing", 1.0)) >= 0.3
		Temper.SKITTISH:
			return bool(ctx.get("eating_fav", false)) and calm \
				and dist >= STAND_BACK_MIN and dist <= STAND_BACK_MAX
		Temper.SHOWOFF:
			# Her trust comes from races, not from standing about (see race_won()).
			return false
		Temper.SLEEPY:
			var quiet := sneaking or speed < STILL_SPEED
			return bool(ctx.get("dark", false)) and dist <= NEAR_RADIUS and quiet and calm
	return dist <= NEAR_RADIUS and calm


## Trust gained a second while pleased, for this temperament and rarity.
static func fill_rate(temper: int, rarity: int, followers: int = 0) -> float:
	var seconds := DEFAULT_FILL
	match temper:
		Temper.SHY:
			seconds = SHY_FILL
		Temper.SKITTISH:
			seconds = SKITTISH_FILL
		Temper.SLEEPY:
			seconds = SLEEPY_FILL
		Temper.SOCIAL:
			seconds = SOCIAL_FILL / (SOCIAL_FRIEND_MULT if followers > 0 else 1.0)
		Temper.SHOWOFF:
			return 0.0
	return TuningScript.f(&"trust.fill_mult") / (seconds * rarity_time(rarity))


## Whether she can be won at all right now: a sleepy pony only after dark.
static func open(temper: int, ctx: Dictionary) -> bool:
	if temper == Temper.SLEEPY:
		return bool(ctx.get("dark", false))
	return true


## ONE TICK of her trust and alarm: {"trust", "alarm", "spooked"}. Pure: everything it reads
## is in its arguments. A spook zeroes both and says so; the caller makes her bolt.
static func step(temper: int, rarity: int, trust: float, alarm: float, ctx: Dictionary,
		delta: float) -> Dictionary:
	var dist: float = float(ctx.get("dist", INF))
	if loud(ctx):
		alarm += delta
	else:
		alarm = maxf(0.0, alarm - ALARM_DECAY * delta)
	if bool(ctx.get("hopped", false)) and dist <= spook_radius() and not bool(ctx.get("racing", false)):
		alarm += ALARM_HOP
	if alarm >= alarm_spook():
		return {"trust": 0.0, "alarm": 0.0, "spooked": true}
	var drain := TuningScript.f(&"trust.drain_mult")
	if dist > engage_radius():
		trust -= DRAIN_AWAY * drain * delta
	elif open(temper, ctx) and pleased(temper, ctx):
		trust += fill_rate(temper, rarity, int(ctx.get("followers", 0))) * delta
	elif temper != Temper.SHOWOFF:
		trust -= DRAIN_NEAR * drain * delta
	return {"trust": clampf(trust, 0.0, 1.0), "alarm": alarm, "spooked": false}


## The race: did the player get to her finish close enough behind her? `player_time` is how
## long he took from her start, or INF if he never got there.
static func race_won(player_time: float, her_time: float) -> bool:
	return player_time <= her_time + RACE_GRACE


## Trust after a race, for her rarity.
static func after_race(trust: float, won: bool, rarity: int) -> float:
	if won:
		return clampf(trust + RACE_GAIN / rarity_time(rarity), 0.0, 1.0)
	return clampf(trust - RACE_LOSS, 0.0, 1.0)


## How many ponies can follow you home: two, four with the Bigger Saddlebag.
const FOLLOW_CAP := 2
const FOLLOW_CAP_SADDLEBAG := 4


static func follow_cap(unlocks: Array) -> int:
	return FOLLOW_CAP_SADDLEBAG if unlocks.has("bigger_saddlebag") else FOLLOW_CAP
