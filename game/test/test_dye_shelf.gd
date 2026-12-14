extends GutTest
## OVERHAUL M4: the gift shop's Rainbow Dye jars are the ponies this save delivered.

const FactoryRunScript := preload("res://world/factory_run.gd")
const InteriorScript := preload("res://world/factory_interior.gd")


func test_the_shelf_lists_delivered_ponies_newest_first_in_their_coats() -> void:
	var book := PonyBook.new()
	var a := PonyLook.new()
	a.coat = Color(1, 0.9, 0.4)
	var b := PonyLook.new()
	b.coat = Color(0.4, 0.6, 1)
	book.note_delivery("u1", "Fluttershy", a, 2, false)
	book.note_delivery("u2", "Pinkie Pie", b, 3, false)
	var shades: Array[Dictionary] = FactoryRunScript.dye_shades_from(book)
	assert_eq(shades.size(), 2)
	assert_eq(shades[0]["name"], "Pinkie Pie", "newest first")
	var c: Color = shades[1]["coat"]
	assert_almost_eq(c.g, 0.9, 0.01, "her coat colour (through the saved hex)")


func test_the_gift_shop_shows_a_labelled_jar_per_pony() -> void:
	var interior = InteriorScript.new()
	interior.dye_shades = [{"name": "Fluttershy", "coat": Color.YELLOW}] as Array[Dictionary]
	add_child_autofree(interior)
	var tags := interior.find_children("DyeTag*", "Label3D", true, false)
	assert_eq(tags.size(), 1)
	assert_eq((tags[0] as Label3D).text, "Fluttershy")
