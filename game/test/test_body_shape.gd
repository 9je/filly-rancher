extends GutTest
## BODY SHAPE (character customization 2026-12-11): size and build on every pony's model.

const PlayerLookScript := preload("res://systems/player_look.gd")
const ScreenScene := preload("res://ui/creation_screen.tscn")


## The creator pauses the world when it opens; never leave the next test file paused
## (a paused tree hung the full suite at test_babble.gd's wait_seconds).
func after_each() -> void:
	get_tree().paused = false

func test_shape_is_size_with_build_across() -> void:
	var l := PonyLook.new()
	assert_eq(PonyPaint.body_shape(l), Vector3.ONE)
	l.size = 1.05
	l.build = 1.1
	assert_almost_eq(PonyPaint.body_shape(l), Vector3(1.05 * 1.1, 1.05, 1.05), Vector3.ONE * 0.0001)
	l.foal = true
	assert_almost_eq(PonyPaint.body_shape(l).y, PonyPaint.FOAL_SCALE * 1.05, 0.0001, "a foal keeps her foal size")


func test_both_saves_keep_it_and_clamp_it() -> void:
	var look: PlayerLook = PlayerLookScript.default_look()
	look.size = 1.04
	look.build = 0.9
	var back: PlayerLook = PlayerLookScript.from_dict(look.to_dict())
	assert_almost_eq(back.size, 1.04, 0.0001)
	assert_almost_eq(back.build, 0.9, 0.0001)
	var pl := back.to_pony_look(StockPalette.load_player())
	assert_almost_eq(PonyLook.from_dict(pl.to_dict()).build, 0.9, 0.001)
	var d := look.to_dict()
	d["size"] = 9.0
	assert_eq(PlayerLookScript.from_dict(d).size, PonyLook.SIZE_RANGE.y)
	var old := look.to_dict()
	old.erase("size")
	old.erase("build")
	assert_eq(PlayerLookScript.from_dict(old).size, 1.0, "an old save is her usual size")


func test_the_sliders_shape_the_turntable() -> void:
	var screen: Node = ScreenScene.instantiate()
	add_child_autofree(screen)
	await get_tree().process_frame
	screen.call("open", PlayerLookScript.default_look())
	await get_tree().process_frame
	var b: HSlider = screen.find_child("BuildSlider", true, false)
	b.value = 1.12
	var model: Node3D = screen.get("_model")
	assert_almost_eq(model.scale.x, 1.12, 0.001)
	assert_almost_eq(screen.get("_look").build, 1.12, 0.001)
