class_name StyleIconTint
extends RefCounted
## THE CREATOR'S PICTURE CARDS IN HER OWN COLOURS (Fable AAA round 2: "the option thumbnails
## on Markings, Eye shape and Wear show a brown pony rather than the player's colours").
## game/scenes/test/style_icons.gd bakes each card on a pony with two key colours, a ginger
## coat and a green mane, tail and second mane colour, that nothing else on a card uses; this
## swaps each key for her pick, keeping the bake's light and shade (the key's brightness at
## each pixel scales her colour), and leaves the eyes, the markings, the worn pieces and the
## paper behind alone.
##
## Static only. Preload by path.

const KEY_COAT := Color(0.55, 0.36, 0.24)
const KEY_MANE := Color(0.22, 0.78, 0.30)
## How far in hue (0..1 round the wheel) a pixel may sit from a key and still be that key,
## fully inside HUE_IN and fading out to HUE_OUT; and how grey it may be (saturation floor).
const COAT_HUE_IN := 0.025
const COAT_HUE_OUT := 0.05
const MANE_HUE_IN := 0.06
const MANE_HUE_OUT := 0.11
const SAT_FLOOR := 0.28

static var _cache := {}
## "slot|picture" -> the key it shows now. ONE COLOURING PER CARD IS KEPT (owner, 2026-12-24: 14 GB of video
## memory, then crashes). Every shade a drag passed over kept its own set of cards for good.
static var _now := {}


## The baked cards' pixels, read back once each.
static var _pixels := {}

## THE CARDS ARE PAINTED ON WORKER THREADS (lag 1A, 2026-12-22). Forty cards, pixel by pixel in
## script, stopped the creator for 1.4 s as it opened and again at every colour picked. The card is
## handed over at once, still showing its last colours (nothing, the first time), and takes the
## new ones when a worker has them. Headless, where tests read the cards, it is painted here.
static var threaded := DisplayServer.get_name() != "headless"
static var _jobs: Array[Dictionary] = []
## "slot|picture" -> the last painted Image, and the job on its way: a newer pick in the same
## slot calls off the older one, so dragging along the colour wheel does not queue hundreds.
static var _shown := {}
static var _latest := {}


## `source` recoloured for `coat` and `mane`; cached per picture and pair of colours. `slot`
## names the row of cards it is for.
static func tinted(source: Texture2D, coat: Color, mane: Color, slot := "") -> Texture2D:
	if source == null:
		return null
	var key := "%s|%s|%s" % [source.resource_path, coat.to_html(false), mane.to_html(false)]
	if slot != "":
		var at := "%s|%s" % [slot, source.resource_path]
		if _now.get(at, key) != key:
			_cache.erase(_now[at])
		_now[at] = key
	if _cache.has(key):
		_call_off("%s|%s" % [slot, source.resource_path], key)
		return _cache[key]
	var img: Image = _pixels.get(source.resource_path)
	if img == null:
		img = source.get_image()
		if img == null:
			return source
		img = img.duplicate()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		if source.resource_path != "":
			_pixels[source.resource_path] = img
	if not threaded:
		img = img.duplicate()
		recolour(img, coat, mane)
		var done := ImageTexture.create_from_image(img)
		_cache[key] = done
		return done
	var place := "%s|%s" % [slot, source.resource_path]
	_call_off(place, key)
	var was: Image = _shown.get(place)
	if was == null:
		was = Image.create_empty(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	var tex := ImageTexture.create_from_image(was)
	_cache[key] = tex
	var job := {"key": key, "place": place, "tex": tex, "img": img.duplicate(), "off": false}
	job["task"] = WorkerThreadPool.add_task(_paint.bind(job, coat, mane), false, "StyleIconTint")
	_latest[place] = job
	_jobs.append(job)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and not tree.process_frame.is_connected(_poll):
		tree.process_frame.connect(_poll)
	return tex


static func _call_off(place: String, unless_key: String) -> void:
	if place.begins_with("|"):
		return  # no slot: every colouring of it is wanted (the ready-made ponies' cards)
	var job: Dictionary = _latest.get(place, {})
	if not job.is_empty() and job.key != unless_key:
		job["off"] = true
		_cache.erase(job.key)
		_latest.erase(place)


## WORKER THREAD.
static func _paint(job: Dictionary, coat: Color, mane: Color) -> void:
	if not bool(job.off):
		recolour(job.img, coat, mane)


static func _poll() -> void:
	for k in range(_jobs.size() - 1, -1, -1):
		var job := _jobs[k]
		if not WorkerThreadPool.is_task_completed(job.task):
			continue
		WorkerThreadPool.wait_for_task_completion(job.task)
		_jobs.remove_at(k)
		if is_same(_latest.get(job.place), job):
			_latest.erase(job.place)
		if not bool(job.off):
			(job.tex as ImageTexture).update(job.img)
			_shown[job.place] = job.img
	if _jobs.is_empty():
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null and tree.process_frame.is_connected(_poll):
			tree.process_frame.disconnect(_poll)


## Every card finished before going on: on the way out (a script task must not outlive the
## scripts), and for a caller that wants the picture now.
static func drain() -> void:
	for job in _jobs:
		WorkerThreadPool.wait_for_task_completion(job.task)
		if not bool(job.off):
			(job.tex as ImageTexture).update(job.img)
	_jobs.clear()
	_latest.clear()


## Recolour `img` in place.
static func recolour(img: Image, coat: Color, mane: Color) -> void:
	var coat_v := KEY_COAT.v
	var mane_v := KEY_MANE.v
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.02 or c.s < SAT_FLOOR * 0.6:
				continue
			var wc := _weight(c, KEY_COAT.h, COAT_HUE_IN, COAT_HUE_OUT)
			var wm := _weight(c, KEY_MANE.h, MANE_HUE_IN, MANE_HUE_OUT)
			if wc <= 0.0 and wm <= 0.0:
				continue
			var target := coat if wc >= wm else mane
			var w := maxf(wc, wm)
			var shade := clampf(c.v / (coat_v if wc >= wm else mane_v), 0.0, 1.6)
			var lit := Color(target.r * shade, target.g * shade, target.b * shade, c.a)
			# Light parts of a pale coat must not blow out to white blocks: past the key's own
			# brightness the shade lifts her colour toward white instead of multiplying it.
			if shade > 1.0:
				lit = target.lerp(Color(1, 1, 1), (shade - 1.0) * 0.5)
				lit.a = c.a
			img.set_pixel(x, y, c.lerp(lit, w))


static func _weight(c: Color, hue: float, inner: float, outer: float) -> float:
	var d := absf(c.h - hue)
	d = minf(d, 1.0 - d)
	var by_hue := 1.0 - clampf((d - inner) / (outer - inner), 0.0, 1.0)
	var by_sat := clampf((c.s - SAT_FLOOR * 0.6) / (SAT_FLOOR * 0.4), 0.0, 1.0)
	return by_hue * by_sat
