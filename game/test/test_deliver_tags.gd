extends GutTest
## PLAYTEST 2026-11-05 ITEM 63, in the owner's words: 'Duplicates and everyone tagged "one of
## a kind" in the Deliver list [51].'
##
## [51] shows two Sweetie Belles and two Scootaloos, each tagged "one of a kind: she asks
## before she goes". The duplicates themselves were the spawner's (items 39 and 70, see
## test_no_duplicate_ponies.gd); a save made before that fix still holds them, and nobody
## owned is ever deleted, so the list has to stay honest about them: "one of a kind" only on
## a pony who is, and a pony with a twin in the pens says so.

const DepotLinesScript := preload("res://systems/depot_lines.gd")
const DepotMenuScene := preload("res://ui/depot_menu.tscn")

var _menu: DepotMenu = null


func before_each() -> void:
	_menu = DepotMenuScene.instantiate()
	add_child_autofree(_menu)
	_menu.can_open = func() -> bool: return true
	_menu.bits_provider = func() -> int: return 0
	_menu.statement_provider = func() -> Array[String]: return []
	_menu.rows_provider = func() -> Array[Dictionary]:
		var rows: Array[Dictionary] = []
		rows.append({"uid": &"stock_shy#000001", "name": "Pony", "stock": true, "credit": 200,
			"kind": "stock_shy"})
		rows.append({"uid": &"sweetiebelle#000020", "name": "Sweetie Belle", "stock": false,
			"credit": 480, "kind": "sweetiebelle"})
		rows.append({"uid": &"sweetiebelle#000021", "name": "Sweetie Belle", "stock": false,
			"credit": 480, "kind": "sweetiebelle"})
		rows.append({"uid": &"rarity#000014", "name": "Rarity", "stock": false, "credit": 1200,
			"kind": "rarity"})
		return rows


## The tag under each pony's name, keyed by the name shown, in row order.
func _tags() -> Array:
	var out: Array = []
	for label: Label in _menu.find_children("*", "Label", true, false):
		var t := label.text
		if t == DepotLinesScript.of(&"rarity") or t.begins_with("Lost pony") \
				or t.contains("of her here"):
			out.append(t)
	return out


func test_only_a_pony_who_is_one_of_a_kind_is_tagged_so() -> void:
	assert_true(_menu.open())
	await wait_frames(1)
	var tags := _tags()
	assert_eq(tags.size(), 4, "a tag under each of the four: %s" % [tags])
	var one_of_a_kind := 0
	for t: String in tags:
		if t == DepotLinesScript.of(&"rarity"):
			one_of_a_kind += 1
	assert_eq(one_of_a_kind, 1, "Rarity has her own line; the two Sweetie Belles say there are two: %s" % [tags])
	var twins := 0
	for t: String in tags:
		if t.contains("two of her here"):
			twins += 1
	assert_eq(twins, 2, "each Sweetie Belle says she has a twin here: %s" % [tags])


func test_the_ranch_rows_carry_her_kind() -> void:
	# The Depot reads the kind off the rows the ranch hands it (Ranch._penned_rows()).
	var src := FileAccess.get_file_as_string("res://world/ranch.gd")
	var at := src.find("func _penned_rows()")
	assert_gt(at, -1)
	var body := src.substr(at, src.find("\nfunc ", at + 10) - at)
	assert_true(body.contains("\"kind\""), "each row says which character she is")


## Owner, 2026-12-24: "Every depot pony says one of a kind".
func test_every_named_pony_has_a_line_of_her_own_that_fits() -> void:
	var seen := {}
	for f in DirAccess.get_files_at("res://data/ponies"):
		if not f.ends_with(".tres"):
			continue
		var line: String = DepotLinesScript.of(StringName(f.get_basename()))
		assert_ne(line, "", f)
		assert_lte(line.length(), 40, line)
		seen[line] = int(seen.get(line, 0)) + 1
	for line: String in seen:
		assert_lte(int(seen[line]), 2 if line.begins_with("Sold as a pair") else 1, line)
