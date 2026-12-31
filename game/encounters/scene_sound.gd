class_name SceneSound
extends RefCounted
## THE CUTSCENE SOUND KIT. Named one shots, beds and music cues for the staged encounter
## scenes (Derpy's opening, Maud's "Where Is Boulder"; cue sheet: docs/research/scene_audio.md).
##
## WHY NOT THE Sound AUTOLOAD. Sound.LIBRARY is the game's corpus: every entry is a
## tools/sound_manifest.txt row held to the loudness report by test_sound_library.gd, and it
## picks its own pitch and voice. A cutscene wants the opposite: an exact file on an exact
## frame, a bed it can hold and fade, music it can stop on a hit. So this kit stays beside
## it, on the same buses (Effects, Ambient, Music; Master when a bus is missing, as in a bare
## test scene), and the files live under res://assets/audio/scenes/, which the corpus test
## does not walk. Files are made by tools/make_scene_sounds.py.
##
## Every player is a plain, non positional AudioStreamPlayer parented to `parent` (the scene's
## world or an actor), so it inherits the parent's pause mode, dies with the parent, and the
## headless Master mute (AudioSafety) silences it like everything else.
##
##   SceneSound.play(self_node, &"bonk")                       one shot, frees itself
##   var bed := SceneSound.bed(world, &"river", -2.0, 1.5)     loop, fades in over 1.5 s
##   SceneSound.fade(bed, -12.0, 2.0)                          ride it down
##   SceneSound.stop(bed, 1.0)                                 fade out, then free
##   var m := SceneSound.music(world, &"derpy_theme")          music cue (not looped)
##   SceneSound.stop(m, 0.0)                                   cut dead (the stop on the bonk)

const ROOT := "res://assets/audio/scenes/"
const BUS_EFFECTS := &"Effects"
const BUS_AMBIENT := &"Ambient"
const BUS_MUSIC := &"Music"
## What "off" means for a fade (the same floor Sound and Music use: -inf misbehaves).
const SILENT_DB := -60.0

## cue -> {path (under ROOT), bus, db (the cue's own mix level), loop}. `db` is the house
## level for the cue in the scene; the volume_db a caller passes is added on top of it.
const CUES := {
	# --- Derpy's opening -------------------------------------------------------------------
	&"homestead_day": {"path": "derpy/homestead_day.ogg", "bus": BUS_AMBIENT, "db": 0.0, "loop": true},
	&"wing_flaps": {"path": "derpy/wing_flaps.ogg", "bus": BUS_EFFECTS, "db": -4.0, "loop": true},
	&"whoosh_by": {"path": "derpy/whoosh_by.wav", "bus": BUS_EFFECTS, "db": -1.0, "loop": false},
	&"bonk": {"path": "derpy/bonk.wav", "bus": BUS_EFFECTS, "db": 0.0, "loop": false},
	&"letters_burst": {"path": "derpy/letters_burst.wav", "bus": BUS_EFFECTS, "db": -2.0, "loop": false},
	&"letters_flutter": {"path": "derpy/letters_flutter.ogg", "bus": BUS_EFFECTS, "db": -6.0, "loop": false},
	&"wall_slide": {"path": "derpy/wall_slide.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"fall_whistle": {"path": "derpy/fall_whistle.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"spin_swish": {"path": "derpy/spin_swish.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"rump_thud": {"path": "derpy/rump_thud.wav", "bus": BUS_EFFECTS, "db": 0.0, "loop": false},
	&"dazed_stars": {"path": "derpy/dazed_stars.ogg", "bus": BUS_EFFECTS, "db": -6.0, "loop": true},
	&"head_shake": {"path": "derpy/head_shake.wav", "bus": BUS_EFFECTS, "db": -2.0, "loop": false},
	&"okay_sparkle": {"path": "derpy/okay_sparkle.wav", "bus": BUS_EFFECTS, "db": -4.0, "loop": false},
	&"derpy_theme": {"path": "derpy/derpy_theme.ogg", "bus": BUS_MUSIC, "db": -3.0, "loop": false},
	&"derpy_tag": {"path": "derpy/derpy_tag.ogg", "bus": BUS_MUSIC, "db": -3.0, "loop": false},
	# --- Maud's "Where Is Boulder" ----------------------------------------------------------
	&"river": {"path": "maud/river.ogg", "bus": BUS_AMBIENT, "db": 0.0, "loop": true},
	&"breeze": {"path": "maud/breeze.ogg", "bus": BUS_AMBIENT, "db": -3.0, "loop": true},
	&"rock_plonk": {"path": "maud/rock_plonk.wav", "bus": BUS_EFFECTS, "db": -2.0, "loop": false},
	&"boulder_plonk": {"path": "maud/boulder_plonk.wav", "bus": BUS_EFFECTS, "db": 0.0, "loop": false},
	&"maud_open": {"path": "maud/maud_open.ogg", "bus": BUS_MUSIC, "db": -4.0, "loop": false},
	&"maud_end": {"path": "maud/maud_end.ogg", "bus": BUS_MUSIC, "db": -4.0, "loop": false},
	# The late cart, heard from bed (ranch.gd _woken_by).
	&"cart_bell": {"path": "apple/dinner_bell.wav", "bus": BUS_EFFECTS, "db": -4.0, "loop": false},
	# The valley losing a patch of its color (world/gray_valley.gd; tools/synth/gray_sfx.py).
	&"color_drain": {"path": "gray/color_drain.wav", "bus": BUS_EFFECTS, "db": -2.0, "loop": false},
	# Sunny Acres' five notes, and the same five when the spring is running down (tools/synth/acres_tune.py).
	&"acres_tune": {"path": "sight/acres_tune.wav", "bus": BUS_EFFECTS, "db": -5.0, "loop": false},
	&"acres_low": {"path": "sight/acres_low.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	# The two other ways into the factory (world/sight_invited.gd, sight_broke_in.gd; tools/synth/sight_sfx.py).
	&"parade": {"path": "sight/parade.ogg", "bus": BUS_MUSIC, "db": -2.0, "loop": true},
	&"fanfare": {"path": "sight/fanfare.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"chute": {"path": "sight/chute.ogg", "bus": BUS_EFFECTS, "db": -5.0, "loop": true},
	# Fluttershy: cartoon chirps, synthesized (FM sweeps, no recordings).
	&"chirps": {"path": "fluttershy/chirps.wav", "bus": BUS_EFFECTS, "db": -6.0, "loop": false},
	# Pinkie Pie (tools/make_scene_sounds.py, synthesised).
	&"hush": {"path": "rainbow/hush.wav", "bus": BUS_EFFECTS, "db": -2.0, "loop": false},
	&"party_horn": {"path": "pinkie/party_horn.wav", "bus": BUS_EFFECTS, "db": -2.0, "loop": false},
	&"party_pop": {"path": "pinkie/party_pop.wav", "bus": BUS_EFFECTS, "db": 2.0, "loop": false},
	&"pop_up": {"path": "pinkie/pop_up.wav", "bus": BUS_EFFECTS, "db": -2.0, "loop": false},
	&"pinkie_tag": {"path": "pinkie/pinkie_tag.ogg", "bus": BUS_MUSIC, "db": -3.0, "loop": false},
	# Pinkie has no voice model yet (take 8: "feels weird with no voice"): cartoon sounds,
	# synthesized by tools/synth/pinkie_sfx.py, no realistic pony vocals.
	&"pinkie_boing": {"path": "pinkie/boing.wav", "bus": BUS_EFFECTS, "db": -6.0, "loop": false},
	&"pinkie_giggle": {"path": "pinkie/giggle.wav", "bus": BUS_EFFECTS, "db": -8.0, "loop": false},
	&"pinkie_squeak": {"path": "pinkie/squeak.wav", "bus": BUS_EFFECTS, "db": -10.0, "loop": false},
	# Her tail knows (world/twitchy_tail.gd; tools/synth/twitch_sfx.py).
	&"tw_piano": {"path": "pinkie/tw_piano.wav", "bus": BUS_EFFECTS, "db": -2.0, "loop": false},
	&"tw_anvil": {"path": "pinkie/tw_anvil.wav", "bus": BUS_EFFECTS, "db": -4.0, "loop": false},
	&"tw_china": {"path": "pinkie/tw_china.wav", "bus": BUS_EFFECTS, "db": -4.0, "loop": false},
	&"tw_under": {"path": "pinkie/tw_under.wav", "bus": BUS_EFFECTS, "db": 0.0, "loop": false},
	&"tw_wiggle": {"path": "pinkie/tw_wiggle.wav", "bus": BUS_EFFECTS, "db": -6.0, "loop": false},
	# The big pony games (char_games/; tools/synth/mane_sfx.py): a fairground bell, the same with a head in it, mud, a rope that goes.
	&"ip_bell": {"path": "mane/bell.wav", "bus": BUS_EFFECTS, "db": -4.0, "loop": false},
	&"ip_dong": {"path": "mane/dong.wav", "bus": BUS_EFFECTS, "db": -2.0, "loop": false},
	&"mud": {"path": "mane/mud.wav", "bus": BUS_EFFECTS, "db": -2.0, "loop": false},
	&"rope_twang": {"path": "mane/twang.wav", "bus": BUS_EFFECTS, "db": -4.0, "loop": false},
	&"rope_strain": {"path": "mane/strain.wav", "bus": BUS_EFFECTS, "db": -8.0, "loop": false},
	&"the_stare": {"path": "mane/stare.wav", "bus": BUS_EFFECTS, "db": -2.0, "loop": false},
	&"to_stone": {"path": "mane/stone.wav", "bus": BUS_EFFECTS, "db": -6.0, "loop": false},
	&"squawk": {"path": "mane/squawk.wav", "bus": BUS_EFFECTS, "db": -4.0, "loop": false},
	# Shared by the catching games: a hen, and a full house nopony can see (Octavia's recital).
	&"cluck": {"path": "recital/cluck.wav", "bus": BUS_EFFECTS, "db": -2.0, "loop": false},
	&"swarm_hic": {"path": "swarm/hic.wav", "bus": BUS_EFFECTS, "db": -2.0, "loop": false},
	&"swarm_honk": {"path": "swarm/honk.wav", "bus": BUS_EFFECTS, "db": -2.0, "loop": false},
	# Her listeners, moved to tears (tools/synth/weep_sfx.py).
	&"sniffle": {"path": "recital/sniffle.wav", "bus": BUS_EFFECTS, "db": -4.0, "loop": false},
	&"nose_blow": {"path": "recital/nose_blow.wav", "bus": BUS_EFFECTS, "db": -6.0, "loop": false},
	&"applause": {"path": "recital/applause.wav", "bus": BUS_EFFECTS, "db": -4.0, "loop": false},
	# Applejack: the APPLE.MOV nod (owner's pick, fan audio, private use). The other voice's line;
	# her reply is her voice take, voice/proof/applejack/applemov.wav.
	&"applemov_cant": {"path": "applejack/applemov_cant.ogg", "bus": BUS_EFFECTS, "db": 0.0, "loop": false},
	# Vinyl's record, Lyra's strings, Cloudchaser's clouds, Lotus's pipes (char_games/; tools/synth/games2_sfx.py).
	&"vs_d0": {"path": "fun/vs_d0.wav", "bus": BUS_MUSIC, "db": -2.0, "loop": false},
	&"vs_c0": {"path": "fun/vs_c0.wav", "bus": BUS_MUSIC, "db": -1.0, "loop": false},
	&"vs_d1": {"path": "fun/vs_d1.wav", "bus": BUS_MUSIC, "db": -2.0, "loop": false},
	&"vs_c1": {"path": "fun/vs_c1.wav", "bus": BUS_MUSIC, "db": -1.0, "loop": false},
	&"vs_d2": {"path": "fun/vs_d2.wav", "bus": BUS_MUSIC, "db": -2.0, "loop": false},
	&"vs_c2": {"path": "fun/vs_c2.wav", "bus": BUS_MUSIC, "db": -1.0, "loop": false},
	&"vs_d3": {"path": "fun/vs_d3.wav", "bus": BUS_MUSIC, "db": -2.0, "loop": false},
	&"vs_c3": {"path": "fun/vs_c3.wav", "bus": BUS_MUSIC, "db": -1.0, "loop": false},
	&"vs_d4": {"path": "fun/vs_d4.wav", "bus": BUS_MUSIC, "db": -2.0, "loop": false},
	&"vs_c4": {"path": "fun/vs_c4.wav", "bus": BUS_MUSIC, "db": -1.0, "loop": false},
	&"vs_d5": {"path": "fun/vs_d5.wav", "bus": BUS_MUSIC, "db": -2.0, "loop": false},
	&"vs_c5": {"path": "fun/vs_c5.wav", "bus": BUS_MUSIC, "db": -1.0, "loop": false},
	&"vs_d6": {"path": "fun/vs_d6.wav", "bus": BUS_MUSIC, "db": -2.0, "loop": false},
	&"vs_c6": {"path": "fun/vs_c6.wav", "bus": BUS_MUSIC, "db": -1.0, "loop": false},
	&"vs_d7": {"path": "fun/vs_d7.wav", "bus": BUS_MUSIC, "db": -2.0, "loop": false},
	&"vs_c7": {"path": "fun/vs_c7.wav", "bus": BUS_MUSIC, "db": -1.0, "loop": false},
	&"vs_mash": {"path": "fun/vs_mash.wav", "bus": BUS_MUSIC, "db": 0.0, "loop": false},
	&"vs_scratch": {"path": "fun/vs_scratch.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"vs_pull": {"path": "fun/vs_pull.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"vs_drop": {"path": "fun/vs_drop.wav", "bus": BUS_EFFECTS, "db": 0.0, "loop": false},
	&"vs_rise": {"path": "fun/vs_rise.wav", "bus": BUS_EFFECTS, "db": -4.0, "loop": false},
	&"vs_pad": {"path": "fun/vs_pad.wav", "bus": BUS_EFFECTS, "db": -2.0, "loop": false},
	&"ly_0": {"path": "fun/ly_0.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"ly_1": {"path": "fun/ly_1.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"ly_2": {"path": "fun/ly_2.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"ly_3": {"path": "fun/ly_3.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"ly_4": {"path": "fun/ly_4.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"ly_5": {"path": "fun/ly_5.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"ly_6": {"path": "fun/ly_6.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"ly_thunk": {"path": "fun/ly_thunk.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"ly_hands": {"path": "fun/ly_hands.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"ly_five": {"path": "fun/ly_five.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"ly_snap": {"path": "fun/ly_snap.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"ly_alarm": {"path": "fun/ly_alarm.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"cc_puff": {"path": "fun/cc_puff.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"cc_poomf": {"path": "fun/cc_poomf.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"cc_spout": {"path": "fun/cc_spout.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"cc_zap": {"path": "fun/cc_zap.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"cc_fizz": {"path": "fun/cc_fizz.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"lb_leak": {"path": "fun/lb_leak.wav", "bus": BUS_EFFECTS, "db": -6.0, "loop": true},
	&"lb_gulp": {"path": "fun/lb_gulp.wav", "bus": BUS_EFFECTS, "db": -4.0, "loop": false},
	&"lb_cork": {"path": "fun/lb_cork.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"lb_groan": {"path": "fun/lb_groan.wav", "bus": BUS_EFFECTS, "db": -3.0, "loop": false},
	&"lb_burst": {"path": "fun/lb_burst.wav", "bus": BUS_EFFECTS, "db": 0.0, "loop": false},
	&"g3_tweet": {"path": "fun/g3_tweet.wav", "bus": BUS_EFFECTS, "db": -7.0, "loop": false},
	&"g3_rocket": {"path": "fun/g3_rocket.wav", "bus": BUS_EFFECTS, "db": -5.0, "loop": false},
	&"g3_raspberry": {"path": "fun/g3_raspberry.wav", "bus": BUS_EFFECTS, "db": -6.0, "loop": false},
	&"g3_crack": {"path": "fun/g3_crack.wav", "bus": BUS_EFFECTS, "db": -5.0, "loop": false},
	&"g3_bless": {"path": "fun/g3_bless.wav", "bus": BUS_EFFECTS, "db": -5.0, "loop": false},
	&"lb_ding": {"path": "fun/lb_ding.wav", "bus": BUS_EFFECTS, "db": -4.0, "loop": false},
}


## True when `cue` is a known name whose file exists.
static func has(cue: StringName) -> bool:
	return CUES.has(cue) and ResourceLoader.exists(ROOT + String(CUES[cue].path))


## The cue's stream, or null (with a warning) for an unknown name or a missing file.
static func stream(cue: StringName) -> AudioStream:
	if not CUES.has(cue):
		push_warning("SceneSound: unknown cue '%s'" % cue)
		return null
	var path := ROOT + String(CUES[cue].path)
	var from := BootClock.now()
	var s := load(path) as AudioStream
	BootClock.lap("sound " + cue if BootClock.on else "", from)
	if s == null:
		push_warning("SceneSound: no file at " + path)
		return null
	if bool(CUES[cue].loop):
		s = _looping(s)
	return s


## Seconds the cue runs (0.0 when it cannot be loaded).
static func length(cue: StringName) -> float:
	var s := stream(cue)
	return s.get_length() if s != null else 0.0


## Fire a one shot. Frees itself when done. Returns the player (null if the cue is missing).
static func play(parent: Node, cue: StringName, volume_db := 0.0, pitch := 1.0) -> AudioStreamPlayer:
	var p := _make(parent, cue, volume_db)
	if p == null:
		return null
	p.pitch_scale = pitch
	p.finished.connect(p.queue_free)
	p.play()
	return p


## Start a looping bed (or any loop cue), fading in over `fade_in` seconds. Keep the returned
## player: fade() it, stop() it. It never frees itself while looping.
static func bed(parent: Node, cue: StringName, volume_db := 0.0, fade_in := 1.0) -> AudioStreamPlayer:
	var p := _make(parent, cue, volume_db)
	if p == null:
		return null
	var target := p.volume_db
	if fade_in > 0.0:
		p.volume_db = SILENT_DB
		p.play()
		p.create_tween().tween_property(p, "volume_db", target, fade_in) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		p.play()
	return p


## Start a music cue (plays once; frees itself at its end). Returns the player so the scene can
## stop() it early, e.g. on a hit.
static func music(parent: Node, cue: StringName, volume_db := 0.0, fade_in := 0.0) -> AudioStreamPlayer:
	var p := bed(parent, cue, volume_db, fade_in)
	if p != null and not bool(CUES[cue].loop):
		p.finished.connect(p.queue_free)
	if p != null:
		_hush_score(p)
	return p


## While a scene's music cue plays, the game's score (autoload `Music`) goes quiet, and comes
## back once the last cue is gone (take 6: Derpy's theme sat on top of the ranch track, two
## layers of music).
static var _live_cues := 0

static func _hush_score(p: AudioStreamPlayer) -> void:
	var score := p.get_tree().root.get_node_or_null(^"Music")
	if score == null or not (&"duck_db" in score):
		return
	_live_cues += 1
	score.create_tween().tween_property(score, ^"duck_db", -60.0, 0.4)
	p.tree_exiting.connect(func() -> void:
		_live_cues = maxi(0, _live_cues - 1)
		if _live_cues == 0 and is_instance_valid(score):
			score.create_tween().tween_property(score, ^"duck_db", 0.0, 1.5))


## Ride a playing cue to `to_db` (absolute) over `seconds`.
static func fade(player: AudioStreamPlayer, to_db: float, seconds := 1.0) -> void:
	if player == null or not is_instance_valid(player) or not player.is_inside_tree():
		return
	player.create_tween().tween_property(player, "volume_db", to_db, maxf(seconds, 0.01)) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Fade a cue out over `seconds` and free it. 0 cuts it dead (the music's stop on the bonk).
static func stop(player: AudioStreamPlayer, seconds := 0.8) -> void:
	if player == null or not is_instance_valid(player):
		return
	if seconds <= 0.0 or not player.is_inside_tree():
		player.stop()
		player.queue_free()
		return
	var tw := player.create_tween()
	tw.tween_property(player, "volume_db", SILENT_DB, seconds) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(player.queue_free)


static func _make(parent: Node, cue: StringName, volume_db: float) -> AudioStreamPlayer:
	if parent == null or not is_instance_valid(parent):
		return null
	var s := stream(cue)
	if s == null:
		return null
	var entry: Dictionary = CUES[cue]
	var p := AudioStreamPlayer.new()
	p.name = "SceneSound_" + String(cue)
	p.stream = s
	var bus := StringName(entry.bus)
	p.bus = bus if AudioServer.get_bus_index(bus) >= 0 else &"Master"
	p.volume_db = float(entry.db) + volume_db
	parent.add_child(p)
	return p


## Loop cues are imported looping (their .import says so); this is the belt to that braces,
## on a copy so the cached resource is never changed under another player.
static func _looping(s: AudioStream) -> AudioStream:
	if s is AudioStreamOggVorbis and not (s as AudioStreamOggVorbis).loop:
		var o := s.duplicate() as AudioStreamOggVorbis
		o.loop = true
		return o
	if s is AudioStreamWAV and (s as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_DISABLED:
		var w := s.duplicate() as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
		return w
	return s
