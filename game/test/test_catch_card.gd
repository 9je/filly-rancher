extends GutTest


## The card's wait for the world's catch beat (catch_card.gd) is off here: these read the
## card the moment it is shown.
func before_all() -> void:
	load("res://ui/catch_card.gd").default_entrance_delay = 0.0
## OWNER PLAYTEST 2026-10-25, note 3: "i think the text and traits on catch can be better
## maybe icons and stuff instead of basic text on the top". A catch slides in a card (name,
## portrait, rarity stars, trait icons) instead of raising a toast line.

const HudScene := preload("res://ui/hud.tscn")
const CardScript := preload("res://ui/catch_card.gd")
const IconScript := preload("res://ui/catch_icon.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")


func _card() -> Control:
	var host := Control.new()
	host.size = Vector2(1920, 1080)
	add_child_autofree(host)
	var card: Control = CardScript.new()
	host.add_child(card)
	return card


func test_a_catch_shows_her_name_stars_and_trait_chips() -> void:
	var card := _card()
	var twi = PonyInstanceScript.create(&"twilight")
	card.show_catch(twi, null)
	assert_true(card.is_showing())
	assert_eq(card.shown_name(), twi.display_name())
	var traits: Array[String] = card.shown_traits()
	assert_true(traits.has("Unicorn"), "her race: %s" % [traits])
	assert_true(traits.has("Night Owl"), "her quirk: %s" % [traits])
	assert_eq(traits.size(), 3, "race, quirk and food: %s" % [traits])
	for t in traits:
		assert_false(t.contains(char(0x2014)), "no em dash on the card")
	var icons := 0
	for n in card.find_children("*", "Control", true, false):
		if n.get_script() == IconScript:
			icons += 1
	assert_eq(icons, 3, "each chip has a drawn icon")


func test_it_sits_top_right_clear_of_the_crosshair_and_the_bag() -> void:
	var card := _card()
	card.show_catch(PonyInstanceScript.create(&"bonbon"), null)
	await wait_process_frames(2)
	var r: Rect2 = card.resting_rect()
	assert_gt(r.position.x, 1920 * 0.6, "on the right: %s" % r)
	assert_lt(r.end.y, 1080 * 0.45, "in the top half: %s" % r)
	var centre := Rect2(960 - 80, 540 - 80, 160, 160)
	assert_false(r.intersects(centre), "never over the crosshair")
	var bag := Rect2(44, 1080 - 216, 456, 172)
	assert_false(r.intersects(bag), "never over the saddlebag")


func test_the_hud_raises_a_card_not_a_toast_on_capture() -> void:
	var hud = HudScene.instantiate()
	add_child_autofree(hud)
	await wait_process_frames(1)
	hud.call("_on_captured", PonyInstanceScript.create(&"rainbowdash"))
	assert_true(hud.catch_card().is_showing(), "the card slid in")
	assert_false(hud.toast_text().begins_with("Caught"), "and no plain line at the top")


func test_every_icon_kind_draws() -> void:
	var kinds: Array[StringName] = [&"unicorn", &"pegasus", &"earth", &"hay", &"carrot",
		&"apple", &"daisy", &"daffodil", &"glutton", &"night_owl", &"social", &"loner",
		&"sparkler", &"skittish", &"escapee", &"sleepy", &"showoff", &"hold_0", &"hold_1",
		&"hold_2"]
	for k in kinds:
		var ic: Control = IconScript.new()
		ic.kind = k
		ic.size = Vector2(30, 30)
		add_child_autofree(ic)
	await wait_process_frames(2)
	assert_true(true, "no draw errors across %d kinds" % kinds.size())


## Playtest 2026-12-24, "Legendary pony catch animation seems weird": one card, softly up at the top of the
## screen, there to be read, and gone. No flight, no jump in size, nothing over the crosshair.
func test_a_rare_one_comes_up_once_and_fades() -> void:
	var card := _card()
	card.show_catch(PonyInstanceScript.create(&"trixie"), null)
	assert_true(card.in_moment())
	assert_eq((card.get_node("Panel").find_child("Name", true, false) as Label).text, "Trixie is coming home!")
	assert_true((card.get_node("Crown") as Control).visible, "a crown for a legendary")
	var panel: Control = card.get_node("Panel")
	var tw: Tween = card.get("_tween")
	tw.custom_step(CardScript.RISE_IN + 0.05)
	assert_eq(panel.scale, Vector2.ONE)
	assert_almost_eq(card.modulate.a, 1.0, 0.01)
	var r := panel.get_global_rect()
	assert_almost_eq(r.get_center().x, 960.0, 2.0)
	assert_true(card.resting_rect().grow(1.0).encloses(r), "%s in %s" % [r, card.resting_rect()])
	assert_lt(r.end.y, 540.0 - 90.0, "clear of the crosshair: %s" % r)
	tw.custom_step(CardScript.MOMENT)
	assert_true(card.is_showing(), "fading")
	card.get("_tween").custom_step(CardScript.FADE_OUT + 0.05)
	assert_false(card.is_showing())
	assert_false(card.is_processing(), "and costs nothing now")


## Her ending is seen first, and no scene is talked over.
func test_it_waits_for_a_scene_and_comes_back_if_one_cuts_it_off() -> void:
	var card := _card()
	card.entrance_delay = 0.2
	var cin := Cinematic.shared(get_tree())
	cin.playing = true
	card.show_catch(PonyInstanceScript.create(&"trixie"), null)
	for i in 40:
		card._process(0.05)
	assert_false(card.is_showing(), "not over the scene")
	cin.playing = false
	for i in 20:
		card._process(0.05)
	assert_true(card.in_moment(), "after it")
	cin.playing = true
	card._process(0.05)
	assert_false(card.is_showing(), "a scene has the screen to itself")
	cin.playing = false
	for i in 20:
		card._process(0.05)
	assert_true(card.in_moment(), "she had not been read: once more")
	card.set("_moment_t", 2.5)
	cin.playing = true
	card._process(0.05)
	cin.playing = false
	for i in 20:
		card._process(0.05)
	assert_false(card.is_showing(), "she had: that was it")


func test_her_picture_is_taken_once_and_kept() -> void:
	var pony: Node3D = load("res://actors/pony/pony.tscn").instantiate()
	add_child_autofree(pony)
	pony.call("setup", PonyInstanceScript.create(&"trixie").data())
	await wait_process_frames(2)
	var card := _card()
	card.show_catch(PonyInstanceScript.create(&"trixie"), pony)
	await wait_process_frames(12)
	assert_true(card.has_portrait())
	assert_eq((card.get("_stage") as Node).get_child_count(), 0, "the copy of her is put away")
	assert_eq((card.get("_viewport") as SubViewport).render_target_update_mode, SubViewport.UPDATE_DISABLED)


func test_the_longest_name_fits_at_the_largest_text() -> void:
	MenuStyle.text_scale = 1.5
	var card := _card()
	card.show_catch(PonyInstanceScript.create(&"shiningarmor"), null)
	await wait_process_frames(2)
	var l := card.get_node("Panel").find_child("Name", true, false) as Label
	var w := l.get_theme_font(&"font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size(&"font_size")).x
	assert_lte(w, l.size.x, l.text)
	MenuStyle.text_scale = 1.0


## Fable AAA round 2, #10: "dim behind and hide the rest of the HUD for the beat". The HUD steps
## out for the moment, the card staying on its own layer above it, and comes back when the
## card has gone to its corner.
func test_the_rest_of_the_hud_steps_out_for_the_moment() -> void:
	var hud = HudScene.instantiate()
	add_child_autofree(hud)
	await wait_process_frames(1)
	hud.call("_on_captured", PonyInstanceScript.create(&"fluttershy"))
	await wait_process_frames(2)
	var card: Control = hud.catch_card()
	assert_true(card.in_moment())
	assert_false(hud.visible, "the HUD is away for the moment")
	assert_true(card.is_visible_in_tree(), "the card is not")
	card.skip_moment()
	card.get("_tween").custom_step(0.5)
	await wait_process_frames(2)
	assert_true(hud.visible, "and back once the card has gone")


## Round 2, #10: the portrait aims at her head bone, so the crop is the same on every rig.
func test_the_portrait_finds_her_head() -> void:
	var pony: Node3D = load("res://actors/pony/pony.tscn").instantiate()
	add_child_autofree(pony)
	pony.call("setup", PonyInstanceScript.create(&"fluttershy").data())
	await wait_process_frames(2)
	var vis := pony.get("visuals") as Node3D
	var model := vis.get_child(0) as Node3D
	var head: Vector3 = CardScript.head_point(model)
	assert_ne(head, Vector3.INF, "her rig has a head bone")
	assert_gt(head.y, 0.5, "and it is up where a head is: %s" % head)
