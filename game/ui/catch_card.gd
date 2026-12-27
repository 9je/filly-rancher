class_name CatchCard
extends Control
## THE CARD THAT SLIDES IN WHEN YOU CATCH A PONY. Owner playtest 2026-10-25: "i think the
## text and traits on catch can be better maybe icons and stuff instead of basic text on the
## top". The catch used to be one toast line at the top of the screen ("Caught Fluttershy!
## Skittish, loves apples."), the same pill every other passing remark uses, for the one
## moment in the loop that is a reward.
##
## WHAT IT SHOWS, all of it pictures first and a word second:
##   - HER PORTRAIT, rendered from her own body in a little SubViewport of its own (the
##     same model, paint and toon shading she wears in the field), in a round frame ringed
##     in her coat colour. Not a swatch standing in for her: her.
##   - HER NAME, in the display face.
##   - HER RARITY as stars (one to four), gold on the card, with the tier's word beside them.
##   - HER TRAITS as chips: an icon drawn here from simple shapes and a word or two. Her
##     race, her quirk (game/systems/pony_traits.gd) and her favourite food. (Not how hard she is to
##     hold in the old Scoop: nopony is caught with it. Owner 2026-12-24.)
##
## A RARE OR LEGENDARY PONY COMES HOME (owner playtest 2026-12-24: "Legendary pony catch animation
## seems weird", and the full-screen ones "all laggy"). It was a full-screen burst (a dim, turning rays,
## a shock ring, "CAUGHT!") that landed on top of whatever was going on and then flew to a corner. Now
## her own ending in the world is seen first, and any scene that follows it; then, once, her card comes
## up softly at the top of the screen in her own light: "Trixie is coming home!", and a crown over it for
## a legendary. It holds, and it fades. It never dims the world, moves twice or eats a click.
##
## WHAT IT COSTS: her portrait is taken a step a frame while the card waits, drawn once and kept (it was
## a second 3D world drawn every frame). The light, the crown and the sparkles are nodes that are drawn
## once and faded; nothing the size of the screen is drawn from script.
##
## WHERE THE OTHERS SETTLE: the top right corner, which nothing else on the HUD uses. Never over the
## crosshair (centre) or the saddlebag (bottom left); game/test_input/test_catch_card.gd
## measures both once it has settled. It holds there, then slides back out. A second catch
## while it is up replaces it rather than queueing behind it: the newest pony is news.
##
## Built in code, like the rest of the HUD's v1 dressing (hud.gd _restyle()), so there is no
## scene to keep in step with this file. No external art: every icon is drawn by CatchIcon.

const PonyTraitsScript := preload("res://systems/pony_traits.gd")
const PonyDataScript := preload("res://systems/pony_data.gd")
const PonyLookScript := preload("res://systems/pony_look.gd")
const MenuStyleScript := preload("res://ui/menu_style.gd")
const CatchIconScript := preload("res://ui/catch_icon.gd")
const RarityGlyphScript := preload("res://ui/rarity_glyph.gd")

## 1920x1080 base units, like everything else on the HUD.
const CARD_WIDTH := 600.0
const MARGIN := 44.0
const TOP := 44.0
const PORTRAIT := 168.0
const RING := 6.0

const SLIDE_IN := 0.38
const HOLD := 4.6
const SLIDE_OUT := 0.32

## A RARE ONE'S CARD: wider, at the top of the screen. It comes up over RISE_IN, is there till MOMENT, and
## fades over FADE_OUT. The stars come up STAR_GAP apart from STAR_FIRST.
const WIDE := 820.0
const WIDE_TOP := 92.0
const RISE := 26.0
const RISE_IN := 0.55
const MOMENT := 4.0
const FADE_OUT := 0.6
const STAR_FIRST := 0.45
const STAR_GAP := 0.16
const STAR_POP := 0.35
## Cut off by a scene sooner than this, she has not been read: it comes again after it.
const READ := 1.2
const HOME := "%s is coming home!"
const NAME_PX := 40
## Her light's colour per rarity, mixed into her own coat's.
const BURST := {
	PonyDataScript.Rarity.RARE: Color(0.55, 0.75, 1.0),
	PonyDataScript.Rarity.LEGENDARY: Color(1.0, 0.78, 0.22),
}

## The HUD's own paper and ink (hud.gd CARD_FILL / INK), restated so this file stands alone.
const FILL := Color(1.0, 0.97, 0.91, 0.96)
const LINE := Color(0.47, 0.31, 0.64)
const INK := Color(0.24, 0.17, 0.3)
const INK_SOFT := Color(0.42, 0.34, 0.48)
const RIBBON := Color(0.55, 0.36, 0.74)
const STAR_ON := Color(1.0, 0.76, 0.18)
const STAR_OFF := Color(0.86, 0.80, 0.86)

const RARITY_WORDS := {
	PonyDataScript.Rarity.COMMON: "Common",
	PonyDataScript.Rarity.UNCOMMON: "Uncommon",
	PonyDataScript.Rarity.RARE: "Rare",
	PonyDataScript.Rarity.LEGENDARY: "Legendary",
}
const RARITY_INK := {
	PonyDataScript.Rarity.COMMON: Color(0.45, 0.50, 0.45),
	PonyDataScript.Rarity.UNCOMMON: Color(0.24, 0.55, 0.26),
	PonyDataScript.Rarity.RARE: Color(0.20, 0.42, 0.78),
	PonyDataScript.Rarity.LEGENDARY: Color(0.78, 0.52, 0.04),
}
## Chip tints: a pale wash of the icon's own family, so the row reads as a set of badges.
const CHIP_TINT := {
	&"race": Color(0.90, 0.88, 0.98),
	&"quirk": Color(0.98, 0.90, 0.94),
	&"food": Color(0.93, 0.97, 0.88),
}
const NAMED_COAT := Color(0.86, 0.84, 0.90)

var _panel: PanelContainer
var _ring: Panel
var _portrait_clip: Panel
var _portrait: TextureRect
var _fallback: Control
var _ribbon: Label
var _stars: Control
var _rarity_word: Label
var _name: Label
var _chips: HFlowContainer
var _viewport: SubViewport
var _stage: Node3D
var _camera: Camera3D
var _tween: Tween
var _showing := false
var _rarity := 0
var _shown_name := ""
var _shown_traits: Array[String] = []
## Her light behind the card, the crown over it and the sparkles round it, and the moment's clock.
var _halo: TextureRect
var _crown: Control
var _sparks: Array[Control] = []
var _moment_t := 99.0
var _in_moment := false
## What waits to be shown: seconds to go, and her body till her portrait is taken.
var _wait := -1.0
var _body: Node3D = null
var _step := 0
var _pictured := false


func _ready() -> void:
	name = "CatchCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.0
	anchor_bottom = 0.0
	offset_left = -CARD_WIDTH - MARGIN
	offset_right = -MARGIN
	offset_top = TOP
	offset_bottom = TOP + 260.0
	_build()
	visible = false
	set_process(false)


# --- public --------------------------------------------------------------------------------

## Slide the card in for `instance`. `body` is her live body if there still is one this
## frame (MagicBeam.last_captured_body()); it is only read, to take her portrait, and never
## kept. Without one the frame shows a drawn medallion in her coat colour instead.
func show_catch(instance: PonyInstance, body: Node3D = null) -> void:
	if instance == null:
		return
	var data: PonyData = instance.data()
	var who := instance.display_name()
	if who.is_empty():
		who = "A new pony"
	_shown_name = who
	_rarity = int(data.rarity) if data != null else 0
	_wide = not instance.is_stock() and _rarity >= PonyDataScript.Rarity.RARE
	# HER ENDING FIRST, IN THE WORLD: the card waits for the hop she does as she falls in behind you, and
	# for any scene. Her portrait is taken meanwhile, a step a frame (_process).
	_quit()
	_clear_stage()
	_pictured = false
	_body = body
	_step = 0
	_wait = entrance_delay
	set_process(true)
	_who = instance
	if _wait <= 0.0:
		_dress()
		if not Cinematic.is_playing():
			_enter()


var _wide := false
var _who: PonyInstance = null


## The card made out to her: her name, stars, traits and colours. In a frame of its own (the one she is won in
## has enough to do), or at once with no wait.
func _dress() -> void:
	var instance := _who
	_who = null
	if instance == null:
		return
	var data: PonyData = instance.data()
	var who := _shown_name
	var body: Node3D = _body if is_instance_valid(_body) else null
	_rarity_word.text = String(RARITY_WORDS.get(_rarity, "Common"))
	# A Drifter is a Drifter, not "Common" (P8 item 9): the word says what she is to the ranch.
	if instance.is_stock():
		_rarity_word.text = ("Lost pony" if not preload("res://world/spawner.gd").DRIFTERS
			else "Lost pony")
	_rarity_word.add_theme_color_override("font_color", RARITY_INK.get(_rarity, INK_SOFT))
	_stars.queue_redraw()
	var wide := _wide
	_name.text = HOME % who if wide else who
	_ribbon.visible = not wide
	_fit_name((WIDE if wide else CARD_WIDTH) - PORTRAIT - RING * 2.0 - 64.0)

	var coat := _coat_of(instance, body)
	var ring_box := StyleBoxFlat.new()
	ring_box.bg_color = coat.darkened(0.35)
	ring_box.set_corner_radius_all(int(PORTRAIT * 0.5 + RING))
	_ring.add_theme_stylebox_override(&"panel", ring_box)
	var clip_box := StyleBoxFlat.new()
	# The backdrop behind her: a pale, sky-ish wash of her own coat so a white pony and a
	# black one both stand out of it.
	clip_box.bg_color = coat.lightened(0.55).lerp(Color(0.80, 0.90, 1.0), 0.45)
	clip_box.set_corner_radius_all(int(PORTRAIT * 0.5))
	_portrait_clip.add_theme_stylebox_override(&"panel", clip_box)
	var backdrop := _portrait_clip.get_node(^"Backdrop") as Control
	backdrop.set_meta(&"coat", coat)
	backdrop.queue_redraw()
	# A gold line inside the coat ring, the card's own trim.
	ring_box.border_color = Color(1.0, 0.82, 0.36)
	ring_box.set_border_width_all(2)

	_fill_chips(instance, data)
	_portrait.visible = false
	_fallback.visible = true
	_fallback.set_meta(&"coat", coat)
	_fallback.queue_redraw()
	_dress_light(coat)

	_panel.custom_minimum_size.x = WIDE if wide else CARD_WIDTH
	_panel.reset_size()




## Up it comes: a rare or legendary pony's at the top of the screen, anypony else's (a Drifter's too)
## small in its corner. (P9, playtest 2026-11-10 item 28: "full-screen catch animation for every catch is
## too much ... it stops you catching Drifters in a row".)
func _enter() -> void:
	_wait = -1.0
	_whole_again()
	_panel.reset_size()
	if _wide:
		_rise()
	else:
		_slide_light()


## Whatever was showing is put away, with nothing left half way.
func _quit() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_hidden()


## How a Drifter's card sits in its corner: smaller, and gone sooner.
const LIGHT_SCALE := 0.62
const LIGHT_HOLD := 2.2
var _light := false


func is_light() -> bool:
	return _light and visible


func _slide_light() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = true
	_showing = true
	_in_moment = false
	_light = true
	_moment_t = 99.0
	_halo.visible = false
	_crown.visible = false
	modulate.a = 1.0
	_panel.modulate.a = 1.0
	# Scaled about its top right corner, so it stays tucked in the corner.
	_panel.pivot_offset = Vector2(CARD_WIDTH, 0.0)
	_panel.scale = Vector2.ONE * LIGHT_SCALE
	_panel.position = Vector2(CARD_WIDTH * LIGHT_SCALE + MARGIN + 40.0, 0.0)
	_stars.queue_redraw()
	_tween = create_tween()
	_tween.tween_property(_panel, "position", Vector2.ZERO, SLIDE_IN) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(LIGHT_HOLD)
	_tween.tween_property(_panel, "position:x", CARD_WIDTH + MARGIN + 40.0, SLIDE_OUT) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_hidden)


## Seconds between the catch and the card: the hop she does as she falls in behind you (Hunt._juice).
## Tests set 0.
static var default_entrance_delay := 1.1
var entrance_delay := default_entrance_delay


func is_showing() -> bool:
	return _showing and visible


## True while a rare one's card is up.
func in_moment() -> bool:
	return _in_moment and visible


## Away with it now, softly.
func skip_moment() -> void:
	if in_moment():
		_fade(0.25)


## The card's rectangle on screen, in the HUD's canvas units, where it comes to rest.
func resting_rect() -> Rect2:
	if _wide:
		return Rect2(global_position + _wide_spot(), _panel.size)
	return Rect2(global_position, Vector2(CARD_WIDTH, _panel.size.y))


func shown_name() -> String:
	return _shown_name


## The chip words, in order. For the tests: what the icons are labelled.
func shown_traits() -> Array[String]:
	return _shown_traits.duplicate()


func shown_rarity() -> int:
	return _rarity


func has_portrait() -> bool:
	return _portrait.visible and _pictured


# --- building ------------------------------------------------------------------------------

func _build() -> void:
	# Her light, under the card: one soft round picture, stretched, faded in and out.
	var soft := Gradient.new()
	soft.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	soft.colors = PackedColorArray([Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0.0)])
	var round_ := GradientTexture2D.new()
	round_.gradient = soft
	round_.width = 128
	round_.height = 128
	round_.fill = GradientTexture2D.FILL_RADIAL
	round_.fill_from = Vector2(0.5, 0.5)
	round_.fill_to = Vector2(1.0, 0.5)
	_halo = TextureRect.new()
	_halo.name = "Halo"
	_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_halo.texture = round_
	_halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_halo.visible = false
	add_child(_halo)
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = FILL
	box.border_color = LINE
	box.set_border_width_all(4)
	box.set_corner_radius_all(26)
	box.content_margin_left = 18
	box.content_margin_right = 22
	box.content_margin_top = 16
	box.content_margin_bottom = 16
	box.shadow_color = Color(0.15, 0.05, 0.2, 0.28)
	box.shadow_size = 10
	box.shadow_offset = Vector2(0, 4)
	_panel.add_theme_stylebox_override(&"panel", box)
	_panel.custom_minimum_size = Vector2(CARD_WIDTH, 0)
	add_child(_panel)
	_crown = Control.new()
	_crown.name = "Crown"
	_crown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crown.size = Vector2(76, 60)
	_crown.pivot_offset = _crown.size * 0.5
	_crown.visible = false
	_crown.draw.connect(_draw_crown)
	add_child(_crown)
	for i in SPARKS:
		var sp := Control.new()
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sp.draw.connect(_sparkle.bind(sp, 9.0 + 3.0 * (i % 3)))
		sp.visible = false
		add_child(sp)
		_sparks.append(sp)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 20)
	_panel.add_child(row)

	# The portrait: a ring in her coat colour, and inside it a clipped disc she stands in.
	_ring = Panel.new()
	_ring.name = "Ring"
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.custom_minimum_size = Vector2(PORTRAIT + RING * 2.0, PORTRAIT + RING * 2.0)
	_ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_ring)
	_portrait_clip = Panel.new()
	_portrait_clip.name = "Clip"
	_portrait_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_clip.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_portrait_clip.position = Vector2(RING, RING)
	_portrait_clip.size = Vector2(PORTRAIT, PORTRAIT)
	_ring.add_child(_portrait_clip)
	# Behind her, a soft pool of light in her own coat's colours, so the disc reads as a lit
	# portrait rather than an empty plate round a cut-out.
	var backdrop := Control.new()
	backdrop.name = "Backdrop"
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.size = Vector2(PORTRAIT, PORTRAIT)
	backdrop.draw.connect(func() -> void:
		var coat: Color = backdrop.get_meta(&"coat", NAMED_COAT)
		var edge := coat.lightened(0.25).lerp(Color(0.62, 0.78, 0.95), 0.5)
		var mid := Vector2(PORTRAIT, PORTRAIT) * 0.5
		backdrop.draw_circle(mid, PORTRAIT * 0.5, edge)
		for k in 14:
			var t := float(k) / 14.0
			backdrop.draw_circle(mid + Vector2(0.0, -PORTRAIT * 0.08 * t),
				PORTRAIT * (0.5 - 0.3 * t), Color(edge.lerp(Color(1.0, 0.98, 0.9), t), 0.35)))
	_portrait_clip.add_child(backdrop)
	_portrait = TextureRect.new()
	_portrait.name = "Portrait"
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_SCALE
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_portrait.size = Vector2(PORTRAIT, PORTRAIT)
	_portrait_clip.add_child(_portrait)
	_fallback = Control.new()
	_fallback.name = "Medallion"
	_fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fallback.size = Vector2(PORTRAIT, PORTRAIT)
	_fallback.draw.connect(_draw_medallion)
	_portrait_clip.add_child(_fallback)

	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override(&"separation", 6)
	row.add_child(col)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override(&"separation", 12)
	col.add_child(top)
	_ribbon = Label.new()
	_ribbon.text = "Coming home!"
	var rb := StyleBoxFlat.new()
	rb.bg_color = RIBBON
	rb.set_corner_radius_all(14)
	rb.content_margin_left = 12
	rb.content_margin_right = 12
	rb.content_margin_top = 2
	rb.content_margin_bottom = 2
	_ribbon.add_theme_stylebox_override(&"normal", rb)
	_ribbon.add_theme_font_override(&"font", MenuStyleScript.title_font())
	_ribbon.add_theme_font_size_override(&"font_size", MenuStyle.font_px(18))
	_ribbon.add_theme_color_override(&"font_color", Color(1, 1, 1))
	_ribbon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_ribbon)
	_stars = Control.new()
	_stars.name = "Stars"
	_stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stars.custom_minimum_size = Vector2(4 * 28.0, 28.0)
	_stars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stars.draw.connect(_draw_stars)
	top.add_child(_stars)
	_rarity_word = Label.new()
	_rarity_word.add_theme_font_override(&"font", MenuStyleScript.title_font())
	_rarity_word.add_theme_font_size_override(&"font_size", MenuStyle.font_px(19))
	_rarity_word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_rarity_word)

	_name = Label.new()
	_name.name = "Name"
	_name.add_theme_font_override(&"font", MenuStyleScript.title_font())
	_name.add_theme_font_size_override(&"font_size", MenuStyle.font_px(NAME_PX))
	_name.add_theme_color_override(&"font_color", INK)
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name.clip_text = true
	col.add_child(_name)

	_chips = HFlowContainer.new()
	_chips.name = "Chips"
	_chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chips.add_theme_constant_override(&"h_separation", 8)
	_chips.add_theme_constant_override(&"v_separation", 8)
	col.add_child(_chips)


func _fill_chips(instance: PonyInstance, _data: PonyData) -> void:
	for c in _chips.get_children():
		_chips.remove_child(c)
		c.queue_free()
	_shown_traits.clear()
	var race: StringName = PonyTraitsScript.race_of(instance)
	_chip(&"race", race, String(race).capitalize())
	var quirk: StringName = PonyTraitsScript.quirk_of(instance)
	if quirk != &"":
		_chip(&"quirk", quirk, PonyTraitsScript.quirk_name(quirk))
	var food: StringName = PonyTraitsScript.favorite_of(instance)
	_chip(&"food", food, "Loves %s" % String(PonyTraitsScript.FOOD_PLURAL.get(food, "hay")))


func _chip(family: StringName, icon: StringName, words: String) -> void:
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = CHIP_TINT.get(family, Color(0.95, 0.93, 0.95))
	sb.border_color = Color(INK_SOFT, 0.25)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 6
	sb.content_margin_right = 14
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	chip.add_theme_stylebox_override(&"panel", sb)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override(&"separation", 6)
	chip.add_child(h)
	var ic: Control = CatchIconScript.new()
	ic.set("kind", icon)
	ic.custom_minimum_size = Vector2(30, 30)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	var l := Label.new()
	l.text = words
	l.add_theme_font_override(&"font", MenuStyleScript.title_font())
	l.add_theme_font_size_override(&"font_size", MenuStyle.font_px(19))
	l.add_theme_color_override(&"font_color", INK)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	_chips.add_child(chip)
	_shown_traits.append(words)


# --- the portrait --------------------------------------------------------------------------

## (`_process` calls this a couple of frames after the catch.) Copy her body's visuals onto a little stage of its own and point a camera at her face.
## A COPY, not her: the body is freed at the end of the capture frame. Shares every mesh and
## material with the original, so this is a handful of nodes, not a model load.
func _take_portrait(body: Node3D) -> bool:
	_clear_stage()
	if body == null or not is_instance_valid(body):
		return false
	var vis := body.get("visuals") as Node3D
	if vis == null or vis.get_child_count() == 0:
		return false
	var source := vis.get_child(0) as Node3D
	if source == null:
		return false
	_ensure_viewport()
	# (She is laughing, or blinking, or in the middle of a word: for her picture she smiles.)
	var acting := source.get_node_or_null(^"Acting") as PonyActing
	var copy := (acting.with_face(&"happy", func() -> Node: return source.duplicate(0)) if acting != null else source.duplicate(0)) as Node3D
	if copy == null:
		return false
	_own_eyes(copy)
	copy.transform = Transform3D(Basis.from_scale(vis.scale), Vector3.ZERO)
	_stage.add_child(copy)
	# Standing, not mid-struggle: the body was copied in whatever pose the beam held her in.
	for sk in copy.find_children("*", "Skeleton3D", true, false):
		(sk as Skeleton3D).reset_bone_poses()
	var anim := copy.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	if anim != null and anim.has_animation(&"idle"):
		anim.play(&"idle")
		anim.seek(0.4, true)
	_frame(copy)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_portrait.texture = _viewport.get_texture()
	return true


## Her eyes in the picture are not the ones she goes on blinking with.
func _own_eyes(copy: Node3D) -> void:
	var mine := {}
	for mi: MeshInstance3D in copy.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as ShaderMaterial
			if m == null or m.shader != PonyFace.EYE_SHADER:
				continue
			if not mine.has(m):
				mine[m] = m.duplicate()
				(mine[m] as ShaderMaterial).set_shader_parameter(&"lid", 0.0)
			mi.set_surface_override_material(i, mine[m])


func _ensure_viewport() -> void:
	if _viewport != null:
		return
	_viewport = SubViewport.new()
	_viewport.name = "PortraitViewport"
	_viewport.size = Vector2i(512, 512)
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	# (Drawn three times the size it is shown at, and smoothed by that. With an MSAA of its own every
	# material on her was compiled over again for it, in the frame she was won.)
	_viewport.msaa_3d = get_viewport().msaa_3d
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	_stage = Node3D.new()
	_stage.name = "Stage"
	_viewport.add_child(_stage)
	_camera = Camera3D.new()
	_camera.fov = 30.0
	_camera.current = true
	_viewport.add_child(_camera)
	var sun := DirectionalLight3D.new()
	# (From before her, a little over the lens: from the side its edge ran in patches across her cheek and chest.)
	sun.rotation_degrees = Vector3(-24.0, 196.0, 0.0)
	sun.light_energy = 0.85
	_viewport.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.92, 0.90, 1.0)
	e.ambient_light_energy = 0.32
	# The Compendium's studio (portrait_baker.gd): linear at 0.45 ambient burned Pinkie's coat white.
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 4.5
	e.tonemap_exposure = 0.72
	env.environment = e
	_viewport.add_child(env)


## A HEAD-AND-SHOULDERS PORTRAIT, CENTRED IN THE RING (Fable AAA round 2, #10: "off-centre,
## the head cut by the ring and 60% of the circle empty"). Aimed at her head bone where the rig
## has one (her eyes are a little above it), else at the top front of her bounds; the lens
## stands in front of her and a little to her side (the models face -Z), at a distance that
## fits her head, mane and withers inside the disc whatever her size.
const HEAD_BONES := ["DEF_Head", "Head", "head", "DEF-head"]


func _frame(model: Node3D) -> void:
	var box := AABB()
	var first := true
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		var b: AABB = model.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		box = AABB(Vector3(-0.5, 0.0, -0.8), Vector3(1.0, 2.0, 1.6))
	var height := box.size.y
	var head := Vector3(box.get_center().x, box.position.y + height * 0.72,
		box.position.z + box.size.z * 0.12)
	var bone := head_point(model)
	if bone != Vector3.INF:
		head = bone + Vector3.UP * height * 0.06
	# The picture's centre sits a touch under the eyes, so the ears and mane top clear the
	# ring and the withers fill its lower edge.
	var aim := head + Vector3.UP * height * 0.015
	var dist := height * 1.22
	# (From her left: manes fall over the other eye, and she looks toward her own name.)
	var from := aim + Vector3(-0.45, 0.1, -0.89).normalized() * dist
	_camera.look_at_from_position(from, aim, Vector3.UP)
	_camera.set_meta(&"head", aim)


## Her head bone's position in `model`'s space, or Vector3.INF on a rig without one.
static func head_point(model: Node3D) -> Vector3:
	for n in model.find_children("*", "Skeleton3D", true, false):
		var sk := n as Skeleton3D
		for name: String in HEAD_BONES:
			var i := sk.find_bone(name)
			if i >= 0:
				var world: Vector3 = sk.global_transform * sk.get_bone_global_pose(i).origin
				return model.global_transform.affine_inverse() * world
	return Vector3.INF


func _clear_stage() -> void:
	if _stage == null:
		return
	for c in _stage.get_children():
		_stage.remove_child(c)
		c.queue_free()
	if _viewport != null:
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _coat_of(instance: PonyInstance, body: Node3D) -> Color:
	if instance.is_stock():
		var look: PonyLook = PonyLookScript.from_stock(instance.stock)
		if look != null:
			return look.coat
	if body != null and is_instance_valid(body):
		var vis := body.get("visuals") as Node3D
		if vis != null and vis.get_child_count() > 0:
			return ToonStyler.coat_color(vis.get_child(0))
	return NAMED_COAT


# --- motion --------------------------------------------------------------------------------

## Softly up into its place at the top of the screen, there long enough to read, and away.
func _rise() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = true
	_showing = true
	_in_moment = true
	_light = false
	_moment_t = 0.0
	modulate.a = 0.0
	var at := _wide_spot()
	_panel.modulate.a = 1.0
	_panel.scale = Vector2.ONE
	_panel.position = at + Vector2(0.0, RISE)
	var mid := at + _panel.size * 0.5
	_halo.size = Vector2(_panel.size.x * 1.75, _panel.size.y * 3.0)
	_halo.position = mid - _halo.size * 0.5
	_halo.modulate.a = 0.0
	_halo.visible = true
	_crown.visible = _rarity >= PonyDataScript.Rarity.LEGENDARY
	_crown.position = Vector2(mid.x, at.y) - Vector2(_crown.size.x * 0.5, _crown.size.y * 0.72)
	_crown.scale = Vector2.ZERO
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "modulate:a", 1.0, RISE_IN * 0.7)
	_tween.tween_property(_panel, "position", at, RISE_IN).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_halo, "modulate:a", 1.0, 0.9)
	if _crown.visible:
		_tween.tween_property(_crown, "scale", Vector2.ONE, 0.45).set_delay(STAR_FIRST + STAR_GAP * 4.0) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in _sparks.size():
		if is_instance_valid(_sparks[i]):
			_twinkle(_sparks[i], i, mid)
	_tween.tween_callback(_fade.bind(FADE_OUT)).set_delay(MOMENT)


## Sparkles about the card's edge, each once, one after another.
const SPARKS := 10


func _twinkle(sp: Control, i: int, mid: Vector2) -> void:
	var a := TAU * (float(i) * 3.0 / SPARKS + 0.03)
	var half := _panel.size * 0.5 + Vector2(34.0, 26.0)
	sp.position = mid + Vector2(clampf(cos(a) * 1.35, -1.0, 1.0) * half.x, clampf(sin(a) * 1.35, -1.0, 1.0) * half.y)
	sp.scale = Vector2.ZERO
	sp.visible = _rarity >= PonyDataScript.Rarity.LEGENDARY or i % 2 == 0
	var from := 0.7 + 0.22 * i
	_tween.tween_property(sp, "scale", Vector2.ONE, 0.35).set_delay(from).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(sp, "scale", Vector2.ZERO, 0.6).set_delay(from + 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)


func _fade(seconds: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_moment_t = 99.0
	_stars.queue_redraw()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, seconds).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(_hidden)


## Where a rare one's card sits, in this control's own space: the middle of the top of the screen.
func _wide_spot() -> Vector2:
	var to_here := get_global_transform().affine_inverse()
	return Vector2((to_here * Vector2(get_viewport_rect().size.x * 0.5, 0.0)).x - _panel.size.x * 0.5,
		(to_here * Vector2(0.0, WIDE_TOP)).y)


func _hidden() -> void:
	_light = false
	_showing = false
	_in_moment = false
	visible = false
	modulate.a = 1.0
	_whole_again()
	if _wait < 0.0:
		_clear_stage()
		set_process(false)


## Somepony is at something with her (hud.gd hush()): as for a scene, it waits, and comes again if it was not read.
var held_back := false


func _process(delta: float) -> void:
	_take_steps()
	if _wait >= 0.0:
		# A scene has the screen (or a menu): she is not announced over it.
		if Cinematic.is_playing() or held_back:
			_wait = maxf(_wait, 0.6)
		elif not get_tree().paused:
			_wait -= minf(delta, 0.1)
			if _wait < 0.0:
				_enter()
		return
	if not visible:
		return
	if _moment_t < 50.0:
		if _moment_t < STAR_FIRST + STAR_GAP * 3.0 + STAR_POP + 0.1:
			_stars.queue_redraw()
		_moment_t += delta
	if _in_moment and (Cinematic.is_playing() or held_back):
		var unread := _moment_t < READ
		_quit()
		if unread:
			_wait = 0.6
			set_process(true)


## HER PORTRAIT, A STEP A FRAME: the stage, then her copied on to it, two frames for it to be drawn, and
## the copy away again. The picture stays.
func _take_steps() -> void:
	if _step > 10:
		return
	_step += 1
	match _step:
		1:
			_dress()
		2:
			_ensure_viewport()
		3:
			_pictured = _take_portrait(_body if is_instance_valid(_body) else null)
			_body = null
			_portrait.visible = _pictured
			_fallback.visible = not _pictured
		6:
			_clear_stage()
		7, 8, 9, 10, 11:
			_draw_ahead(_step - 7)


## THE WIDE CARD IS DRAWN BEFORE IT IS SEEN, a piece a frame: letters are cut the first time they are drawn, and
## the whole card at once was a frame of 30 ms as it came up (owner 2026-12-24: "all laggy"). At a hundredth
## of its strength; less than that and the engine leaves it out.
func _draw_ahead(i: int) -> void:
	if not _wide or _wait < 0.15 or Cinematic.is_playing():
		return
	var parts := _card_parts()
	visible = true
	modulate.a = 0.01
	_panel.modulate.a = 1.0
	_panel.scale = Vector2.ONE
	_panel.position = _wide_spot()
	_halo.visible = i >= parts.size()
	_crown.visible = i >= parts.size()
	_crown.scale = Vector2.ONE
	for k in parts.size():
		parts[k].visible = k <= i


func _card_parts() -> Array[Control]:
	return [_ring, _name, _stars.get_parent() as Control, _chips]


func _whole_again() -> void:
	for c in _card_parts():
		c.visible = true


# --- drawing -------------------------------------------------------------------------------

func _draw_stars() -> void:
	for i in 4:
		var c := Vector2(14.0 + i * 28.0, 14.0)
		var on := i <= _rarity
		# THE STARS COME UP ONE BY ONE on a rare one's card: a dot until their turn.
		var k := star_pop(i)
		if on and k < 0.0:
			on = false
		var r := 12.5
		if on and k < 1.0:
			r *= smoothstep(0.0, 1.0, k)
		# ONLY HER STARS ARE STARS (Fable AAA round 5: the same Common pony read as one star
		# on the big card and four on the small one, the three grey outlines counting as stars
		# at the corner card's size). A slot she has not earned is a small dot, never a star.
		if on:
			CatchIconScript.star(_stars, c, r, STAR_ON, Color(0.62, 0.42, 0.05))
		else:
			_stars.draw_circle(c, 3.5, Color(STAR_OFF, 0.9))


## How far star `i` is through its pop: below 0.0 not yet, 0.0 to 1.0 popping, 1.0 settled.
func star_pop(i: int) -> float:
	var k := (_moment_t - STAR_FIRST - STAR_GAP * float(i)) / STAR_POP
	return -1.0 if k < 0.0 else minf(k, 1.0)


## Her light: her own coat's colour, warmed (or cooled) by what she is.
func _dress_light(coat: Color) -> void:
	var tint: Color = coat.lerp(BURST.get(_rarity, coat), 0.55)
	tint.v = maxf(tint.v, 0.85)
	_halo.self_modulate = tint
	for sp in _sparks:
		if is_instance_valid(sp):
			sp.self_modulate = tint.lightened(0.55)


## A gold crown, sat on the card's top edge.
func _draw_crown() -> void:
	var c := _crown.size * 0.5
	var pts := RarityGlyphScript.outline(PonyDataScript.Rarity.LEGENDARY, c, 27.0)
	var edge := pts.duplicate()
	edge.append(pts[0])
	_crown.draw_polyline(edge, Color(0.45, 0.27, 0.06), 9.0, true)
	for p in pts:
		_crown.draw_circle(p, 4.5, Color(0.45, 0.27, 0.06))
	_crown.draw_colored_polygon(pts, STAR_ON)
	_crown.draw_rect(Rect2(c + Vector2(-27.0, 9.0), Vector2(54.0, 9.0)), Color(1.0, 0.88, 0.45))
	for x: float in [-1.0, 0.0, 1.0]:
		_crown.draw_circle(c + Vector2(27.0 * x, -22.0), 4.5, Color(1.0, 0.93, 0.62))


func _sparkle(on: Control, r: float) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var ang := -PI * 0.5 + TAU * float(i) / 8.0
		pts.append(Vector2(cos(ang), sin(ang)) * (r if i % 2 == 0 else r * 0.26))
	on.draw_colored_polygon(pts, Color.WHITE)


## The longest name there is still fits its line.
func _fit_name(room: float) -> void:
	var font: Font = MenuStyleScript.title_font()
	var px := MenuStyle.font_px(NAME_PX)
	while px > 20 and font.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room - 4.0:
		px -= 2
	_name.add_theme_font_size_override(&"font_size", px)


func _draw_medallion() -> void:
	var coat: Color = _fallback.get_meta(&"coat", NAMED_COAT)
	var c := _fallback.size * 0.5
	_fallback.draw_circle(c, PORTRAIT * 0.36, coat)
	CatchIconScript.horseshoe(_fallback, c, PORTRAIT * 0.2, coat.darkened(0.45))
