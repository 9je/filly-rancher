extends GutTest
## SOMETHING TO SPEND ON LATER (FS7.1; systems/decor.gd). After an ending bits piled up with
## nothing to buy (a bot save finished on 27,000). The Market sells twelve decorations, 200 to
## 20,000 bits, each with its own hand-placed spot round the homestead: buying one stands it
## there. Spots, not free placement, so a decoration can never block a road, a pen gate or a
## townspony (DECISIONS.md 2026-11-05).

const DecorScript := preload("res://systems/decor.gd")
const TerrainScript := preload("res://world/terrain.gd")
const PropsScript := preload("res://world/props.gd")
const PeopleScript := preload("res://world/people.gd")

## The buildings' own rectangles, read off ranch.tscn (PS4 item 29 grew them two to almost
## three times, so a fixed centre and radius no longer described them).
const RanchScene := preload("res://world/ranch.tscn")
const BUILDINGS := ["Farmhouse", "Board", "Market", "Depot", "Barn"]
const SMALL_THINGS := {"Mailbox": Vector2(8, 7), "Spike": Vector2(5.5, 3.5),
	"Signpost": Vector2(4.6, 0.9), "Yard sign": Vector2(-3.4, 12.6)}
const PLOTS := [Vector2(-9.5, 11), Vector2(-9.5, 20), Vector2(-18.5, 11), Vector2(-18.5, 20)]


var _rects := {}


## How far `p` is from the building's shell rectangle (0 inside it), on the ground.
func _gap_to(building: String, p: Vector2) -> float:
	if _rects.is_empty():
		var ranch: Node = RanchScene.instantiate()
		for n: String in BUILDINGS:
			var b: Node3D = ranch.get_node(NodePath("Buildings/" + n))
			_rects[n] = [b.transform, float(b.get("width")) * 0.5, float(b.get("depth")) * 0.5]
		ranch.free()
	var r: Array = _rects[building]
	var local: Vector3 = (r[0] as Transform3D).affine_inverse() * Vector3(p.x, 0.0, p.y)
	var dx := maxf(absf(local.x) - float(r[1]), 0.0)
	var dz := maxf(absf(local.z) - float(r[2]), 0.0)
	return Vector2(dx, dz).length()


func _at(d: Dictionary) -> Vector2:
	return Vector2((d.at as Vector3).x, (d.at as Vector3).z)


func test_there_are_twelve_from_200_to_20000_bits() -> void:
	var costs: Array = DecorScript.CATALOGUE.map(func(d: Dictionary) -> int: return int(d.cost))
	assert_eq(costs.size(), 12)
	assert_eq(costs.min(), 200)
	assert_eq(costs.max(), 20000)


func test_every_spot_keeps_clear_of_the_roads_buildings_pens_and_people() -> void:
	for d: Dictionary in DecorScript.CATALOGUE + DecorScript.PRIZES + DecorScript.GIFTS:
		var p := _at(d)
		var clear := float(d.get("clear", 1.5))
		assert_gt(TerrainScript.path_distance(p), 1.6 + clear, "%s off the road" % d.id)
		for b: String in BUILDINGS:
			assert_gt(_gap_to(b, p), 1.5 + clear, "%s clear of the %s" % [d.id, b])
		for b: String in SMALL_THINGS:
			assert_gt(p.distance_to(SMALL_THINGS[b]), 1.5 + clear, "%s clear of the %s" % [d.id, b])
		for plot: Vector2 in PLOTS:
			assert_gt(p.distance_to(plot), 7.0 + clear, "%s clear of the pen plots" % d.id)
		for who: StringName in PeopleScript.SPOTS:
			var h: Vector3 = PeopleScript.SPOTS[who][0]
			assert_gt(p.distance_to(Vector2(h.x, h.z)), 1.5 + clear, "%s clear of %s's spot" % [d.id, who])
		for e: Dictionary in PropsScript.LAYOUT:
			assert_gt(p.distance_to(e.at), 1.2 + clear, "%s clear of the %s" % [d.id, e.file])
		for o: Dictionary in DecorScript.CATALOGUE + DecorScript.PRIZES + DecorScript.GIFTS:
			if o.id != d.id:
				assert_gt(p.distance_to(_at(o)), clear + float(o.get("clear", 1.5)), "%s clear of %s" % [d.id, o.id])


func test_buying_one_stands_it_and_it_is_not_sold_twice() -> void:
	var story := Story.new()
	assert_false(DecorScript.owns(story, &"well"))
	DecorScript.add(story, &"well")
	assert_true(DecorScript.owns(story, &"well"))
	DecorScript.add(story, &"well")
	assert_eq(DecorScript.owned(story).size(), 1, "one well, not two")


func test_what_she_owns_comes_back_with_the_save() -> void:
	var story := Story.new()
	DecorScript.add(story, &"chicken_coop")
	var back: Story = Story.from_dict(story.to_dict())
	assert_true(DecorScript.owns(back, &"chicken_coop"))


func test_the_layer_stands_what_she_owns_and_only_that() -> void:
	var story := Story.new()
	DecorScript.add(story, &"hay_bales")
	DecorScript.add(story, &"statue_fluttershy")
	var layer: Node3D = preload("res://world/decor_layer.gd").new()
	add_child_autofree(layer)
	layer.call("build", story)
	assert_not_null(layer.get_node_or_null(^"hay_bales"))
	assert_not_null(layer.get_node_or_null(^"statue_fluttershy"))
	assert_null(layer.get_node_or_null(^"well"))


func test_the_market_sells_each_decoration_as_decor() -> void:
	var reg := ShopRegistry.new()
	reg.load_all("res://data/shop")
	var n := 0
	for it: ShopItem in reg.all():
		if it.kind == ShopItem.Kind.DECOR:
			n += 1
			assert_false(DecorScript.find(it.decor_id).is_empty(), "%s is in the catalogue" % it.id)
	assert_eq(n, 12)


## The stone Rainbow Dash's and Fluttershy's eyes (playtest 2026-12-24): an iris is a picture with clear corners on
## a cap wider than itself, and painted one solid tone it was a black hole.
func test_a_statues_irises_keep_their_shape() -> void:
	var layer: Node3D = autofree(DecorLayer.new())
	add_child(layer)
	for id: StringName in [&"statue_rainbowdash", &"statue_fluttershy"]:
		var s: Node3D = layer.call("_make", DecorScript.find(id))
		layer.add_child(s)
		var n := 0
		for mi: MeshInstance3D in s.find_children("*Iris*", "MeshInstance3D", true, false):
			n += 1
			var m := mi.get_surface_override_material(0) as ShaderMaterial
			assert_true(bool(m.get_shader_parameter(&"use_texture")), "%s %s" % [id, mi.name])
			assert_gt(float(m.get_shader_parameter(&"alpha_scissor")), 0.0, "cut out, not a disc")
			var img := (m.get_shader_parameter(&"albedo_texture") as Texture2D).get_image()
			assert_lt(img.get_pixel(2, 2).a, 0.1, "clear corners")
			assert_gt(img.get_pixel(128, 128).v, 0.2, "a pupil in stone, not a hole")
		assert_eq(n, 2, "both her eyes")
