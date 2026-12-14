extends GutTest
## OVERHAUL M5: the Pony Show at the ranch. E at the stand opens the menu; a show pays once a
## game day; the ribbon is in the story vars (and so in the save).
##
## A detached Ranch, as test_ranch_race.gd builds one: no tree, no boot, only what the show
## touches (a GameState, a wallet, a world clock, one pen with one Bloomed Drifter).

const RanchScript := preload("res://world/ranch.gd")
const GameStateScript := preload("res://systems/game_state.gd")
const PenScript := preload("res://world/pen.gd")
const PlotSlotScript := preload("res://world/plot_slot.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const InteractionScript := preload("res://world/interaction.gd")
const ShowMenuScene := preload("res://ui/show_menu.tscn")
const PonyShowScript := preload("res://systems/pony_show.gd")

const START_BITS := 100


func _ranch() -> Dictionary:
	var ranch: RanchScript = autofree(RanchScript.new())
	ranch._game_state = autofree(GameStateScript.new())
	ranch._economy = preload("res://systems/economy.gd").new(START_BITS)
	ranch._world = WorldStateScript.new(1)
	var pen: Pen = autofree(PenScript.new())
	pen.slot_id = &"slot_1"
	var inst: PonyInstance = PonyInstanceScript.create(&"stock_bold")
	inst.stock = {"v": PonyLook.VERSION, "coat": 0, "mark": {"shape": 0}}
	assert_true(pen.add_pony(inst))
	var slot: PlotSlot = autofree(PlotSlotScript.new())
	slot._built_node = pen
	var plots_root: Node3D = autofree(Node3D.new())
	plots_root.add_child(slot)
	ranch.plots_root = plots_root
	var menu: CanvasLayer = ShowMenuScene.instantiate()
	add_child_autofree(menu)
	ranch.show_menu = menu
	ranch._bind_show_menu()
	# The pause wiring wants a tree this ranch is not in; the show does not need it.
	menu.disconnect("opened", ranch._on_menu_opened_any)
	menu.disconnect("closed", ranch._on_menu_closed)
	return {"ranch": ranch, "inst": inst, "menu": menu}


func test_the_stand_opens_the_show_menu() -> void:
	var b := _ranch()
	var ranch: RanchScript = b["ranch"]
	var menu: CanvasLayer = b["menu"]
	assert_true(ranch.perform_interaction(
		InteractionScript.candidate(InteractionScript.Kind.SHOW, 1.0)))
	assert_true(bool(menu.call("is_open")))
	var rows: Array[Dictionary] = menu.call("rows")
	assert_eq(rows.size(), 1, "her one pony is offered")
	assert_eq(int(rows[0]["score"]), PonyShowScript.COAT_BASE, "Day 1 is Coat: a fresh Bloom")
	assert_eq(InteractionScript.prompt_for(
		InteractionScript.candidate(InteractionScript.Kind.SHOW, 1.0), "E"), "E: enter the Pony Show")


func test_a_show_pays_once_a_day_and_keeps_the_ribbon() -> void:
	var b := _ranch()
	var ranch: RanchScript = b["ranch"]
	var inst: PonyInstance = b["inst"]
	var menu: CanvasLayer = b["menu"]
	menu.call("open")
	menu.call("confirm")
	assert_true(bool(menu.call("showing_result")), "the stand turns to the ribbon")
	var r: Dictionary = menu.call("result")
	assert_eq(int(r["place"]), 1)
	assert_eq(ranch._economy.bits, START_BITS + PonyShowScript.purse(1, 1))
	assert_almost_eq(inst.bond, 1.05, 0.0001, "a lasting bond bump")
	# Again the same day: refused, nothing paid.
	assert_eq(ranch.enter_show(inst.uid), {})
	assert_eq(ranch._economy.bits, START_BITS + PonyShowScript.purse(1, 1))
	# Reopening shows today's result, not the pick.
	menu.call("close")
	menu.call("open")
	assert_true(bool(menu.call("showing_result")))
	# The ribbon is a story var (JSON safe: it survives the save).
	var story: Story = ranch._game_state.story
	assert_eq(int(ranch.show_ribbons().get("1", 0)), 1)
	var back := JSON.parse_string(JSON.stringify(story.vars)) as Dictionary
	assert_eq(int((back["show_ribbons"] as Dictionary)["1"]), 1)
	# Tomorrow: a new show.
	ranch._world.set_elapsed(WorldStateScript.CYCLE_SECONDS + 1.0)
	assert_eq(ranch.show_today(), {})
	assert_false(ranch.enter_show(inst.uid).is_empty(), "Day 2 takes an entry")


func test_a_blank_drifter_is_refused_on_coat_day() -> void:
	var b := _ranch()
	var ranch: RanchScript = b["ranch"]
	var inst: PonyInstance = b["inst"]
	inst.stock.erase("mark")
	assert_eq(ranch.enter_show(inst.uid), {})
	assert_eq(ranch._economy.bits, START_BITS)
	var menu: CanvasLayer = b["menu"]
	menu.call("open")
	assert_false(menu.call("confirm"), "the tile says why; the press does nothing")


func test_no_em_dashes_on_the_menu() -> void:
	var b := _ranch()
	var menu: CanvasLayer = b["menu"]
	menu.call("open")
	for line: String in menu.call("drawn_lines"):
		assert_false(line.contains("—") or line.contains("–"), line)
	menu.call("confirm")
	for line: String in menu.call("drawn_lines"):
		assert_false(line.contains("—") or line.contains("–"), line)
