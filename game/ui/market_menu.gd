class_name MarketMenu
extends CanvasLayer
## THE MARKET. Two tabs: SELL turns the gems in your pouch into bits, BUY turns bits into
## food for the pens or gear for the hunt. Phase 2 slice 1.
##
## Built on the same rules as game/ui/build_menu.gd, and its class comment is the
## reference for all of them: navigable without a mouse on the engine's ui_* actions;
## this node runs PROCESS_MODE_ALWAYS while game/world/ranch.gd pauses the tree and frees
## the cursor; and it never touches the wallet. It reads from a Shop to draw and emits
## `sell_requested` / `sell_all_requested` / `buy_requested`; ranch.gd calls Shop.
##
## Left and right change tab, up and down change row, accept confirms, cancel closes. The
## first row of SELL is "Sell everything", because that is what most visits are for.
##
## TILES, NOT TEXT ROWS (overnight bot review, 2026-10-26). The rows were a dark list of
## words, and at 1280 x 720 the BUY tab ran off the top and the bottom of the screen, so the
## first and last things for sale could not be seen. Every row is now a tile in the casino
## lobby's look (plum, a gold edge, gold when it is the pick), with its own drawn picture
## (game/ui/shop_icon.gd) on a cream disc: SELL is a column of wide tiles, BUY a grid of
## three, both in a scroll area that never grows past SCROLL_MAX. The tabs are buttons. Row
## order, indices, signals and row_price_text() are unchanged.

const ShopRegistryScript := preload("res://systems/shop_registry.gd")
const ShopItemScript := preload("res://systems/shop_item.gd")
const PonyDataScript := preload("res://systems/pony_data.gd")
const MenuStyleScript := preload("res://ui/menu_style.gd")
const MouseRowsScript := preload("res://ui/mouse_rows.gd")
const ShopIconScript := preload("res://ui/shop_icon.gd")
const PaintScript := preload("res://ui/casino_paint.gd")
const TileStyleScript := preload("res://ui/tile_style.gd")
const RarityGlyphScript := preload("res://ui/rarity_glyph.gd")
const HoursIconScript := preload("res://ui/hours_icon.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")
const TileEntranceScript := preload("res://ui/tile_entrance.gd")
const CounterFaceScript := preload("res://ui/counter_face.gd")

## The scroll area's tallest, in 1920 x 1080 base pixels: what is left of the screen once the
## title, the tabs, the footer and the Close button have theirs.
const SCROLL_MAX := 640.0
const SCROLL_MAX_BUY := 540.0
## The detail strip's one height (item 68).
## THE DETAIL IS THE STALL'S SIDE COUNTER, BESIDE THE SHELVES (Fable AAA round 4: the strip
## under the grid covered its third row): a column of its own at the right.
const DETAIL_WIDTH := 330.0
const DETAIL_ICON := 150.0
const BUY_BUTTON := Vector2(0.0, 88.0)
## FOUR ACROSS ON SHELVES (round 4: "admin panels"): each thing stands on a wooden shelf
## with its name under it and its price under that, so a long name never meets a price.
const BUY_COLUMNS := 4
const BUY_TILE := Vector2(176.0, 236.0)
const SELL_TILE := Vector2(1060.0, 92.0)
const ICON_SIZE := 112.0
## Where a Buy card's shelf plank runs, from the card's top: under the picture.
const SHELF_Y := 128.0
const SHELF_H := 14.0
const AWNING_H := 44.0
const STALL_PORTRAIT := "res://assets/ui/portraits/bramble.png"
const SELL_ICON_SIZE := 72.0
const TAB_NAMES: Array[String] = ["Sell", "Buy"]

enum Tab { SELL, BUY }

## Rarity names for the Sell tab, in enum order. Prose, and PonyData.Rarity is the list it
## is prose about: see _rarity_name() for what happens when the two disagree.
const RARITY_NAMES := ["Common", "Uncommon", "Rare", "Legendary"]

@onready var _title: Label = $Centre/Panel/Margin/Column/Title
@onready var _wallet: Label = $Centre/Panel/Margin/Column/Wallet
@onready var _gems: Label = $Centre/Panel/Margin/Column/Gems
@onready var _tabs: HBoxContainer = $Centre/Panel/Margin/Column/Tabs
@onready var _scroll: ScrollContainer = $Centre/Panel/Margin/Column/Scroll
@onready var _rows: GridContainer = $Centre/Panel/Margin/Column/Scroll/Rows
@onready var _footer: Label = $Centre/Panel/Margin/Column/Footer

signal opened()
signal closed()
signal sell_requested(rarity: int, count: int)
signal sell_all_requested()
signal buy_requested(item: ShopItem)
## A buy went through: the Shop took her bits for `item` (PS10, G6). Emitted after
## buy_requested's handler has run, when the wallet shows the price was paid.
signal purchased(item: ShopItem)

## The Shop this menu reads from. Set by ranch.gd before open(); never mutated here.
var shop: Shop = null

## `func() -> bool`. Invalid means "always allowed".
##
## How the ranch says "another menu is up", the same guard pause_menu.gd carries and for
## the same reason: every menu here pauses the tree and unpauses it on close, so a Market
## opened over an already-open pause menu would unpause the world underneath it the moment
## the Market closed. ranch.gd's current_interaction() offers no candidate at all while
## another menu is up, so the key never reaches here in the first place, but a call-site
## guard only protects the call sites that remember it; this is the one the contract lives
## in.
var can_open := Callable()

var _catalogue: Array[ShopItem] = []
## Everything in data/shop; _catalogue is what this shop lists right now (Shop.listed).
var _all_items: Array[ShopItem] = []
var _tab: int = Tab.SELL
var _selected := 0
var _open := false

## Where the pointer is resting, or -1. Not the cursor: see game/ui/table_menu.gd's own
## comment on the same pair of fields.
var _hovered := -1
var _close: Button = null
## THE PICK, IN FULL (overnight review 2026-10-26: the owner found the upgrades unclear, and a
## tile's two lines cut "Six more pockets. Carry eighteen ponies before you" off mid
## sentence). Under the BUY grid: the pick's big icon, its whole description, its price and
## a Buy button. Built once; refresh() fills it.
var _detail: PanelContainer = null
var _stall: HBoxContainer = null
var _awning: Control = null
var _detail_icon: Control = null
var _detail_name: Label = null
var _detail_text: Label = null
var _detail_kind: Label = null
var _detail_buy: Button = null
var _detail_well: Control = null
## The coin and amount drawn on the Buy button's right end.
var _buy_tag: HBoxContainer = null
var _buy_coin: TextureRect = null
var _buy_amount: Label = null
## The permit's ponies (PS9 item 55); hidden for anything that is not a permit.
var _detail_ponies: HFlowContainer = null
## The deal-in clock for the tiles (PS10, G6; game/ui/tile_entrance.gd).
var _entrance = TileEntranceScript.new()
## Where the coins fly and the pops rise (PS10, G6): over the panel, never laid out by it.
var _fx: Control = null
## The coin at the head of the wallet line, which is where the coins land.
var _purse_coin: TextureRect = null
## The process frame the tiles were last built on. A tile built this frame already has its
## minimum size but no place yet (the grid sorts at the end of the frame), so its rect lies.
var _built_frame := -1
## How long a pop over the wallet waits, unseen, for the coin flying to it.
var _pop_delay := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	MenuStyleScript.apply_panel($Centre/Panel as PanelContainer)
	var registry: ShopRegistry = ShopRegistryScript.new()
	registry.load_all(ShopRegistryScript.SHOP_DIR)
	_all_items = registry.all()
	_catalogue = _all_items.duplicate()
	MenuStyleScript.style_label(_title, MenuStyleScript.TITLE_SIZE, MenuStyleScript.COLOR_TITLE)
	MenuStyleScript.style_label(_wallet, MenuStyleScript.ROW_SIZE, MenuStyleScript.COLOR_DIM)
	MenuStyleScript.style_label(_gems, MenuStyleScript.ROW_SIZE, MenuStyleScript.COLOR_DIM)
	# WHAT THE PLACE IS, IN ITS NAME (P8, playtest 2026-11-08 item 68: "not clear the Market is
	# for buying and selling"; Pierre's shop is the reference): whose stall, and both trades.
	_title.text = "Bramble's Market: gems bought, food and gear sold"
	# BRAMBLE AT HER STALL (Fable AAA round 4): her face beside the stall's name.
	var head := HBoxContainer.new()
	head.name = "Head"
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override(&"separation", 16)
	var column := $Centre/Panel/Margin/Column as VBoxContainer
	column.add_child(head)
	column.move_child(head, _title.get_index())
	head.add_child(CounterFaceScript.build(STALL_PORTRAIT, 64.0, Color(0.99, 0.90, 0.66)))
	_title.reparent(head)
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var dim := get_node_or_null(^"Dim") as Control
	if dim != null:
		dim.mouse_filter = Control.MOUSE_FILTER_STOP
		# The world behind, softened rather than blacked out (MenuStyle.soften_dim).
		MenuStyleScript.soften_dim(dim)
	_close = MouseRowsScript.close_button(MouseRowsScript.CLOSE_TEXT,
		func(_index: int) -> void: close())
	_build_detail()
	$Centre/Panel/Margin/Column.add_child(_close)
	_build_purse()
	_fx = MenuStyleScript.effects_layer(self)
	visible = false


## THE WALLET IS A PURSE, NOT A DIM LINE (PS10, G6): the bits coin, her bits in gold, and the
## pouch beside them, so a coin flying from a tile has somewhere to land.
func _build_purse() -> void:
	var column := $Centre/Panel/Margin/Column as VBoxContainer
	var purse := HBoxContainer.new()
	purse.name = "Purse"
	purse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	purse.add_theme_constant_override(&"separation", 10)
	column.add_child(purse)
	column.move_child(purse, _wallet.get_index())
	_purse_coin = MenuStyleScript.coin_icon(34.0)
	purse.add_child(_purse_coin)
	_wallet.reparent(purse)
	_wallet.add_theme_font_override(&"font", MenuStyleScript.numeral_font())
	MenuStyleScript.style_label(_wallet, 26, MenuStyleScript.COLOR_VALUE)
	_wallet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(22, 0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	purse.add_child(gap)
	_gems.reparent(purse)
	_gems.size_flags_vertical = Control.SIZE_SHRINK_CENTER


## Where a coin lands: the middle of the purse's coin, in the menu's canvas.
func wallet_target() -> Vector2:
	if _purse_coin == null:
		return Vector2.ZERO
	return _purse_coin.get_global_rect().get_center()


func _build_detail() -> void:
	var column := $Centre/Panel/Margin/Column as VBoxContainer
	# THE STALL: a striped awning, then the shelves and the side counter side by side.
	_awning = Control.new()
	_awning.name = "Awning"
	_awning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_awning.custom_minimum_size = Vector2(0, AWNING_H)
	_awning.draw.connect(_draw_awning)
	column.add_child(_awning)
	column.move_child(_awning, _scroll.get_index())
	_stall = HBoxContainer.new()
	_stall.name = "Stall"
	_stall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stall.add_theme_constant_override(&"separation", 14)
	column.add_child(_stall)
	column.move_child(_stall, _scroll.get_index())
	_scroll.reparent(_stall)
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# The back of the stall: deep plum boards behind the shelves.
	var back := StyleBoxFlat.new()
	back.bg_color = PaintScript.PLUM_DARK.darkened(0.25)
	back.border_color = Color(PaintScript.GOLD_DIM, 0.7)
	back.set_border_width_all(2)
	back.set_corner_radius_all(14)
	back.set_content_margin_all(10.0)
	_scroll.add_theme_stylebox_override(&"panel", back)
	_rows.draw.connect(_draw_shelves)
	_rows.sort_children.connect(_rows.queue_redraw)
	_detail = PanelContainer.new()
	_detail.name = "Detail"
	_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := TileStyleScript.box(true, false)
	box.bg_color = PaintScript.PLUM.darkened(0.15)
	box.set_content_margin_all(16.0)
	_detail.add_theme_stylebox_override(&"panel", box)
	_stall.add_child(_detail)
	# ONE SIZE, WHATEVER IS PICKED (item 68: "the window resizes as the pony list scrolls"):
	# the counter keeps its width and clips, so the panel never breathes under the cursor.
	_detail.custom_minimum_size = Vector2(DETAIL_WIDTH, 0)
	_detail.clip_contents = true
	var counter := VBoxContainer.new()
	counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	counter.add_theme_constant_override(&"separation", 10)
	_detail.add_child(counter)
	# The words scroll inside the counter (a permit's pony list is long) so the counter never
	# grows past the shelves beside it; the Buy button stays at its foot.
	var info := ScrollContainer.new()
	info.name = "Info"
	info.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	info.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.mouse_filter = Control.MOUSE_FILTER_PASS
	counter.add_child(info)
	var line := VBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_theme_constant_override(&"separation", 8)
	info.add_child(line)
	_detail_well = TileStyleScript.well(DETAIL_ICON, TileStyleScript.WELL_TINTS[&"food"])
	_detail_well.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	line.add_child(_detail_well)
	_detail_icon = ShopIconScript.new()
	_detail_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_detail_icon.offset_left = DETAIL_ICON * 0.08
	_detail_icon.offset_top = DETAIL_ICON * 0.04
	_detail_icon.offset_right = -DETAIL_ICON * 0.08
	_detail_icon.offset_bottom = -DETAIL_ICON * 0.12
	_detail_well.add_child(_detail_icon)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override(&"separation", 6)
	line.add_child(words)
	_detail_name = Label.new()
	_detail_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MenuStyleScript.style_label(_detail_name, 28, MenuStyleScript.COLOR_TITLE)
	_detail_name.add_theme_font_override(&"font", MenuStyleScript.title_font())
	words.add_child(_detail_name)
	_detail_kind = Label.new()
	_detail_kind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MenuStyleScript.style_label(_detail_kind, 16, PaintScript.GOLD)
	words.add_child(_detail_kind)
	_detail_text = Label.new()
	_detail_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MenuStyleScript.style_label(_detail_text, 19, MenuStyleScript.COLOR_NAME)
	words.add_child(_detail_text)
	_detail_ponies = HFlowContainer.new()
	_detail_ponies.name = "Ponies"
	_detail_ponies.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_ponies.add_theme_constant_override(&"h_separation", 8)
	_detail_ponies.add_theme_constant_override(&"v_separation", 6)
	words.add_child(_detail_ponies)
	# THE CONFIRM IS BIG, GOLD AND TACTILE (Fable AAA round 2, #8: "a muted olive slab"): the
	# kit's gold pill with a heavy lip, the price on it as a coin. Out of reach it stays a
	# solid plum pill that says what is missing, never a dead slab.
	_detail_buy = Button.new()
	_detail_buy.name = "Buy"
	_detail_buy.custom_minimum_size = BUY_BUTTON
	_detail_buy.size_flags_vertical = Control.SIZE_SHRINK_END
	_detail_buy.focus_mode = Control.FOCUS_NONE
	_detail_buy.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_detail_buy.add_theme_font_override(&"font", MenuStyleScript.title_font())
	_detail_buy.add_theme_font_size_override(&"font_size", MenuStyle.font_px(30))
	_detail_buy.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		_detail_buy.add_theme_stylebox_override(state, buy_box(state))
	for c: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color",
			&"font_focus_color", &"font_hover_pressed_color"]:
		_detail_buy.add_theme_color_override(c, PaintScript.CARD_INK)
	_detail_buy.add_theme_color_override(&"font_disabled_color", Color(1.0, 0.94, 0.86, 0.85))
	_buy_tag = HBoxContainer.new()
	_buy_tag.name = "Cost"
	_buy_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buy_tag.add_theme_constant_override(&"separation", 6)
	_buy_tag.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_buy_tag.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_buy_tag.offset_right = -24.0
	_buy_tag.offset_top = -22.0
	_buy_tag.offset_bottom = 16.0
	_detail_buy.add_child(_buy_tag)
	_buy_coin = MenuStyleScript.coin_icon(36.0)
	_buy_tag.add_child(_buy_coin)
	_buy_amount = Label.new()
	_buy_amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buy_amount.add_theme_font_override(&"font", MenuStyleScript.numeral_font())
	MenuStyleScript.style_label(_buy_amount, 32, PaintScript.CARD_INK)
	_buy_amount.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_buy_tag.add_child(_buy_amount)
	_detail_buy.pressed.connect(func() -> void: take_row(_selected))
	counter.add_child(_detail_buy)


## THE AWNING: red and cream stripes with a scalloped hem, the Market's own colours (its
## icon's canopy), across the top of the stall.
const AWNING_RED := Color(0.86, 0.30, 0.32)
const AWNING_CREAM := Color(1.0, 0.95, 0.84)


func _draw_awning() -> void:
	var w := _awning.size.x
	var h := _awning.size.y
	var stripes := 18
	var sw := w / float(stripes)
	var hem := h * 0.62
	# The shadow it casts on the stall below.
	_awning.draw_rect(Rect2(6.0, hem, w - 12.0, h - hem), Color(0.08, 0.02, 0.10, 0.35))
	for i in stripes:
		var x := float(i) * sw
		var col := AWNING_RED if i % 2 == 0 else AWNING_CREAM
		_awning.draw_rect(Rect2(x, 0.0, sw + 0.5, hem), col)
		# Each stripe ends in a scallop.
		var pts := PackedVector2Array([Vector2(x, hem)])
		for k in 9:
			var a := PI * float(k) / 8.0
			pts.append(Vector2(x + sw * 0.5 - cos(a) * sw * 0.5, hem + sin(a) * sw * 0.42))
		_awning.draw_colored_polygon(pts, col)
	# A shade band under the top rail, and the rail itself in the stall's wood.
	_awning.draw_rect(Rect2(0.0, 6.0, w, 5.0), Color(0.0, 0.0, 0.0, 0.12))
	PaintScript.rounded(_awning, Rect2(-4.0, -2.0, w + 8.0, 8.0), 4.0, Color(0.55, 0.34, 0.20),
		Color(0.36, 0.21, 0.12), 1.5)


## THE SHELVES: a wooden plank across the back of the stall under each row of things for
## sale, drawn behind the cards so every picture stands on one.
const PLANK := Color(0.66, 0.43, 0.25)


func _draw_shelves() -> void:
	if _tab != Tab.BUY:
		return
	var w := _rows.size.x
	var seen := {}
	for c in _rows.get_children():
		var card := c as Control
		if card == null or card.is_queued_for_deletion():
			continue
		var y := card.position.y + SHELF_Y
		if seen.has(int(y)):
			continue
		seen[int(y)] = true
		var top := Rect2(-6.0, y, w + 12.0, SHELF_H)
		_rows.draw_rect(Rect2(top.position + Vector2(0.0, SHELF_H), Vector2(top.size.x, 10.0)),
			Color(0.05, 0.01, 0.06, 0.45))
		_rows.draw_rect(top, PLANK)
		_rows.draw_rect(Rect2(top.position, Vector2(top.size.x, 3.0)), PLANK.lightened(0.3))
		_rows.draw_rect(Rect2(top.position + Vector2(0.0, SHELF_H - 3.0), Vector2(top.size.x,
			3.0)), PLANK.darkened(0.35))
		# The brackets under it.
		for bx: float in [w * 0.08, w * 0.5, w * 0.92]:
			_rows.draw_colored_polygon(PackedVector2Array([Vector2(bx - 7.0, y + SHELF_H),
				Vector2(bx + 7.0, y + SHELF_H), Vector2(bx, y + SHELF_H + 16.0)]),
				PLANK.darkened(0.3))


## A Buy card's frame: nothing at rest (the shelf and the thing on it are the tile), a soft
## gold glow under the pointer, a gold frame for the pick.
static func shelf_box(picked: bool, hovered: bool) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(PaintScript.GOLD, 0.16) if picked \
		else (Color(1.0, 0.96, 0.86, 0.08) if hovered else Color(0, 0, 0, 0))
	b.border_color = PaintScript.GOLD if picked else Color(PaintScript.GOLD, 0.6 if hovered else 0.0)
	b.set_border_width_all(3 if picked else 2)
	b.set_corner_radius_all(16)
	b.content_margin_left = 8.0
	b.content_margin_right = 8.0
	b.content_margin_top = 10.0
	b.content_margin_bottom = 8.0
	b.anti_aliasing = true
	return b


## The Buy button's face in `state`: gold with a deep amber lip that sinks when pressed, or a
## plum pill when the pick is out of reach.
static func buy_box(state: StringName) -> StyleBox:
	if state == &"focus":
		return StyleBoxEmpty.new()
	var b := StyleBoxFlat.new()
	b.set_corner_radius_all(26)
	b.set_border_width_all(3)
	b.border_width_bottom = 4 if state == &"pressed" else 9
	b.content_margin_left = 30.0
	b.content_margin_right = 30.0
	b.content_margin_top = 8.0 if state != &"pressed" else 13.0
	b.content_margin_bottom = 12.0
	b.anti_aliasing = true
	b.shadow_color = Color(0.1, 0.02, 0.12, 0.45)
	b.shadow_size = 8
	b.shadow_offset = Vector2(0, 4)
	match state:
		&"disabled":
			b.bg_color = PaintScript.PLUM
			b.border_color = Color(PaintScript.GOLD_DIM, 0.8)
			b.shadow_size = 0
		&"hover":
			b.bg_color = Color(1.0, 0.90, 0.52)
			b.border_color = Color(0.62, 0.38, 0.05)
		&"pressed":
			b.bg_color = Color(0.95, 0.78, 0.32)
			b.border_color = Color(0.55, 0.32, 0.04)
		_:
			b.bg_color = PaintScript.GOLD
			b.border_color = Color(0.62, 0.38, 0.05)
	return b


## What kind of thing an item is, in a word, for its tile and the detail strip.
static func kind_word(item: ShopItem) -> String:
	match item.kind:
		ShopItemScript.Kind.CARE:
			return "FOOD"
		ShopItemScript.Kind.PERMIT:
			return "NEW PLACE"
		ShopItemScript.Kind.BUILD:
			return "BUILDING"
		ShopItemScript.Kind.DECOR:
			return "DECOR"
	return "GEAR"


## Which family colour an item's picture stands in (TileStyle.WELL_TINTS).
static func family_of(item: ShopItem) -> StringName:
	match item.kind:
		ShopItemScript.Kind.CARE:
			return &"food"
		ShopItemScript.Kind.PERMIT:
			return &"place"
		ShopItemScript.Kind.BUILD:
			return &"build"
		ShopItemScript.Kind.DECOR:
			return &"decor"
	return &"gear"


## The detail strip's words, for the suite: {name, text, kind, buy, can}.
func detail_state() -> Dictionary:
	if _detail == null or not _detail.visible:
		return {}
	var ponies: Array = []
	for chip: Control in preview_chips():
		ponies.append(str(chip.get_meta(&"pony")))
	return {"name": _detail_name.text, "text": _detail_text.text, "kind": _detail_kind.text,
		"buy": _detail_buy.text, "can": not _detail_buy.disabled, "ponies": ponies}


## A PERMIT SHOWS ITS PONIES BEFORE YOU BUY IT (PS9, playtest 2026-11-05 item 55: "Each area
## should show its ponies and their times before you buy"). The chips on the detail strip,
## rarest first; each carries metas `pony`, `rarity` and `hours`.
func preview_chips() -> Array[Control]:
	var out: Array[Control] = []
	if _detail_ponies != null and _detail_ponies.visible:
		for c in _detail_ponies.get_children():
			if not c.is_queued_for_deletion():
				out.append(c as Control)
	return out


## The hours a pony keeps, in words, from her PonyData.phases (WorldState.Phase values).
static func hours_word(phases: Array) -> String:
	if phases.is_empty():
		return "any time"
	var names := ["dawn", "day", "dusk", "night"]
	var words: Array[String] = []
	for p in phases:
		if int(p) >= 0 and int(p) < names.size():
			words.append(names[int(p)])
	if words.size() <= 1:
		return "".join(words)
	return ", ".join(words.slice(0, words.size() - 1)) + " and " + words[-1]


func _fill_ponies(item: ShopItem) -> void:
	for c in _detail_ponies.get_children():
		c.queue_free()
	var zone: StringName = item.permit_zone if item.kind == ShopItemScript.Kind.PERMIT else &""
	_detail_ponies.visible = zone != &""
	if zone == &"":
		return
	var ponies := PonyInstanceScript.get_registry().by_zone(zone)
	ponies.sort_custom(func(a: PonyData, b: PonyData) -> bool:
		return a.rarity > b.rarity if a.rarity != b.rarity else a.display_name < b.display_name)
	for data: PonyData in ponies:
		_detail_ponies.add_child(_pony_chip(data))


func _pony_chip(data: PonyData) -> Control:
	var chip := PanelContainer.new()
	chip.name = String(data.id)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hours := hours_word(data.phases)
	chip.set_meta(&"pony", data.display_name)
	chip.set_meta(&"rarity", data.rarity)
	chip.set_meta(&"hours", hours)
	var box := StyleBoxFlat.new()
	box.bg_color = PaintScript.PLUM_DARK
	box.set_corner_radius_all(14)
	box.content_margin_left = 8
	box.content_margin_right = 12
	box.content_margin_top = 3
	box.content_margin_bottom = 3
	if data.rarity >= PonyDataScript.Rarity.RARE:
		box.border_color = PaintScript.GOLD
		box.set_border_width_all(2)
	chip.add_theme_stylebox_override(&"panel", box)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", 6)
	chip.add_child(line)
	var glyph := RarityGlyphScript.new()
	glyph.rarity = data.rarity
	glyph.colour = PaintScript.GOLD if data.rarity >= PonyDataScript.Rarity.RARE \
		else MenuStyleScript.COLOR_NAME
	line.add_child(glyph)
	var name_label := Label.new()
	name_label.text = data.display_name
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	MenuStyleScript.style_label(name_label, 18, MenuStyleScript.COLOR_NAME)
	line.add_child(name_label)
	var when := HoursIconScript.new()
	when.phases = data.phases
	line.add_child(when)
	return chip


func _fill_detail() -> void:
	var item := _selected_item() if _tab == Tab.BUY else null
	_detail.visible = item != null
	if item == null:
		return
	var owned := _owned(item)
	(_detail_icon as Control).set(&"kind", ShopIconScript.kind_for(item))
	_detail_icon.queue_redraw()
	_detail_name.text = item.display_name
	_detail_kind.text = kind_word(item)
	_detail_text.text = item.description
	_fill_ponies(item)
	var why := shop.refusal(item)
	_detail_buy.disabled = owned or not why.is_empty()
	_buy_tag.visible = not owned and item.cost > 0
	_buy_amount.text = str(item.cost)
	var short := item.cost - shop.bits()
	if owned:
		_detail_buy.text = "Owned"
	elif item.cost == 0:
		_detail_buy.text = "Take it"
	elif _detail_buy.disabled and short > 0:
		# Out of reach: what is missing, on the button, rather than a dead slab.
		_detail_buy.text = "Need"
		_buy_amount.text = str(short)
	elif _armed == item:
		_detail_buy.text = "Sure?"
	else:
		_detail_buy.text = "Buy"
	MenuStyleScript.style_label(_buy_amount, 32,
		PaintScript.CARD_INK if not _detail_buy.disabled else Color(1.0, 0.94, 0.86))
	_detail_buy.alignment = HORIZONTAL_ALIGNMENT_LEFT if _buy_tag.visible \
		else HORIZONTAL_ALIGNMENT_CENTER
	# The picture's window takes the item's family colour.
	_detail_well.set_meta(&"tint", TileStyleScript.WELL_TINTS.get(family_of(item),
		TileStyleScript.WELL_TINTS[&"gear"]))
	_detail_well.queue_redraw()


# --- opening and closing ------------------------------------------------------------------

## Returns whether the Market came up. Already open is a refusal, PauseMenu.open()'s rule
## and for the same reason: an open() that "succeeded" on a menu that was already up would
## announce a second `opened`, and ranch.gd pauses the tree on that signal and unpauses on
## the single `closed` that follows.
## Her bits at the last redraw, so a change can pop (-1: none yet this opening).
var _last_bits := -1


func open() -> bool:
	if _open:
		return false
	if shop == null:
		return false
	if can_open.is_valid() and not bool(can_open.call()):
		return false
	# NOTHING TO SELL, STRAIGHT TO THE SHELVES (PT9; playtest 2026-11-05: the buy screen was
	# easy to miss). With gems in the pouch it opens on Sell, as it always has.
	_tab = Tab.SELL if _pouch_total() > 0 else Tab.BUY
	_selected = 0
	_hovered = -1
	_open = true
	_catalogue.assign(_all_items.filter(func(it: ShopItem) -> bool: return shop.listed(it)))
	_last_bits = -1
	_armed = null
	visible = true
	_entrance.restart()
	_deal = Engine.get_process_frames()
	refresh()
	_want_scroll = 0
	opened.emit()
	MenuStyleScript.tick_open()
	MenuStyleScript.pop_in(get_node_or_null(^"Centre/Panel") as Control)
	return true


func close() -> void:
	if not _open:
		return
	_open = false
	_hovered = -1
	visible = false
	closed.emit()
	MenuStyleScript.tick_back()


func is_open() -> bool:
	return _open


func tab() -> int:
	return _tab


func set_tab(next: int) -> void:
	if next != Tab.SELL and next != Tab.BUY:
		return
	_tab = next
	_selected = 0
	_armed = null
	_entrance.restart()
	_deal = Engine.get_process_frames()
	refresh()
	_want_scroll = 0
	MenuStyleScript.tick_page()


## The Buy shelf with `zone`'s permit picked out, if it is for sale.
func show_permit(zone: StringName) -> void:
	for i in _catalogue.size():
		if _catalogue[i].kind == ShopItemScript.Kind.PERMIT and _catalogue[i].permit_zone == zone:
			_tab = Tab.BUY
			_selected = i
			_armed = null
			_keyed = true
			refresh()
			return


func selected_index() -> int:
	return _selected


func footer_text() -> String:
	return _footer.text


## The tiles on screen, in row order.
func row_nodes() -> Array[Node]:
	return _rows.get_children()


## The button for tab `t`, or null.
func tab_button(t: int) -> Button:
	if _tabs == null or t < 0 or t >= _tabs.get_child_count():
		return null
	return _tabs.get_child(t) as Button


## The Sell tab's rarity rows, in enum order. Row 0 on screen is "Sell everything" and is
## NOT in this list; selected_index() 1..N maps to this list's 0..N-1.
func sell_rows() -> Array[int]:
	var out: Array[int] = []
	for rarity in PonyDataScript.Rarity.values():
		out.append(rarity)
	return out


func buy_rows() -> Array[ShopItem]:
	return _catalogue.duplicate()


## The price drawn on row `index` of whichever tab is up, or "" for a row that is not
## there.
##
## READ OFF THE LIVE LABEL, not recomputed. What a row COSTS is already answerable from the
## Shop; the only thing worth asserting from outside is what this screen actually put in
## front of the player, and a helper that recalculated the string would agree with itself
## while the panel drew something else.
func row_price_text(index: int) -> String:
	if index < 0 or index >= _rows.get_child_count():
		return ""
	return str(_rows.get_child(index).get_meta(&"price", ""))


func _row_count() -> int:
	# Parenthesised because the +1 belongs to the SELL branch (the "Sell everything" row),
	# not to the whole ternary, and GDScript's precedence here is worth nobody's second
	# reading.
	return (sell_rows().size() + 1) if _tab == Tab.SELL else _catalogue.size()


# --- input ----------------------------------------------------------------------------------

func move_selection(step: int) -> void:
	var n := _row_count()
	if n == 0:
		return
	_selected = posmod(_selected + step, n)
	_armed = null
	_keyed = true
	if _rows.get_child_count() == n:
		# (In place, as the pointer does it: every card built anew was 45 ms a press.)
		_footer.text = MenuStyleScript.footer_tabs_and_rows("confirm", "back")
		MenuStyleScript.style_label(_footer, MenuStyleScript.FOOTER_SIZE, MenuStyleScript.COLOR_DIM)
		_restyle_rows()
		_fill_detail()
		_fit_scroll()
	else:
		refresh()
	MenuStyleScript.tick_move()


## Confirm the row under the cursor. Emits a request; returns false and explains in the
## footer when there is nothing to do.
func confirm() -> bool:
	if shop == null:
		return false
	if _tab == Tab.SELL:
		if _selected == 0:
			if _pouch_total() <= 0:
				_refuse("You have no gems to sell.")
				return false
			_paying(func() -> void: sell_all_requested.emit())
			return true
		var rarity: int = sell_rows()[_selected - 1]
		var count := shop.gem_count(rarity)
		if count <= 0:
			_refuse("No %s gems to sell." % _rarity_name(rarity).to_lower())
			return false
		_paying(func() -> void: sell_requested.emit(rarity, count))
		return true
	var item := _selected_item()
	if item == null:
		# An empty BUY catalogue, or a cursor that has fallen off the end of one. Every
		# other dead end on this screen explains itself in the footer; a keypress that
		# vanished without a word would read as a broken button. Shop owns the wording of
		# every refusal, this one included.
		_refuse(shop.refusal(null))
		return false
	var why := shop.refusal(item)
	if not why.is_empty():
		_refuse(why)
		return false
	# A BIG PURCHASE ASKS ONCE (P9, playtest 2026-11-10 item 41: one stray click bought an
	# Apple Tree for 4,025 bits). The first press arms it and the button says so; the second
	# buys. Anything cheaper than CONFIRM_FROM still buys on one press, so hay goes fast.
	if item.cost >= CONFIRM_FROM and _armed != item:
		_armed = item
		_fill_detail()
		MenuStyleScript.tick_confirm()
		return false
	_armed = null
	if _paying(func() -> void: buy_requested.emit(item)) < 0:
		# A PURCHASE IS HEARD (friends build): coins on the counter and the shop bell.
		MenuStyleScript._sound_call(&"play", [&"buy_ching"])
		purchased.emit(item)
	return true


## MONEY THAT MOVES FLIES (PS10, G6). Runs `request` (one of the signals ranch.gd answers by
## calling Shop), and if her bits changed, a coin leaves the picked tile for the purse (a
## sale sends a little shower of them), and the wallet's pop waits for it to land. Returns
## the change in bits; a refusal moves none and flies nothing.
##
## THE COINS LEAVE ON THE NEXT FRAME. The press rebuilds the grid, and picking a tile can
## scroll it into view, so this frame the tile has no place yet; next frame it is where the
## player sees it, and that is where the coins start.
func _paying(request: Callable) -> int:
	var before := shop.bits()
	_pop_delay = MenuStyleScript.COIN_SECONDS
	request.call()
	var moved := shop.bits() - before
	# A SALE IS HEARD (friends build): bits coming in ring like every other payout.
	if moved > 0:
		MenuStyleScript._sound_call(&"play", [&"coins_grant"])
	if moved != 0 and _open:
		_coins_due = {"index": _selected, "count": 1 if moved < 0 else clampi(1 + moved / 60, 1, 4)}
	refresh()
	_pop_delay = 0.0
	return moved


## The pick was moved by the keys this frame, so the list may scroll to show it (item 41).
var _keyed := false
## Bits at and above which a purchase needs a second press (item 41).
const CONFIRM_FROM := 1000
## The big purchase waiting for its second press, or null.
var _armed: ShopItem = null


func armed_item() -> ShopItem:
	return _armed


## Coins waiting for the grid to settle: {index, count}, or empty.
var _coins_due := {}


func _launch_coins() -> void:
	var index := int(_coins_due["index"])
	var count := int(_coins_due["count"])
	_coins_due = {}
	if index < 0 or index >= _rows.get_child_count() or _fx == null:
		return
	var from := (_rows.get_child(index) as Control).get_global_rect().get_center()
	for k in count:
		MenuStyleScript.fly_coin(_fx, from + Vector2(k * 9.0 - 13.0, 0.0), wallet_target(), k * 0.07)


func sell_everything() -> bool:
	if shop == null or _pouch_total() <= 0:
		return false
	_paying(func() -> void: sell_all_requested.emit())
	return true


## The label for one PonyData.Rarity.
##
## RARITY_NAMES is hand-written and the enum is what it describes, so a fifth rarity added
## to PonyData would index past the end of the array and take the whole Sell tab down with
## it. Anything the array does not cover is named from the enum's own key instead: uglier
## than the written word, which is the point, because ugly is a reminder and a crash is a
## lost afternoon.
func _rarity_name(rarity: int) -> String:
	if rarity >= 0 and rarity < RARITY_NAMES.size():
		return String(RARITY_NAMES[rarity])
	var keys: Array = PonyDataScript.Rarity.keys()
	if rarity >= 0 and rarity < keys.size():
		return String(keys[rarity]).capitalize()
	return "Unknown"


func _selected_item() -> ShopItem:
	if _tab != Tab.BUY or _selected < 0 or _selected >= _catalogue.size():
		return null
	return _catalogue[_selected]


func _pouch_total() -> int:
	var sum := 0
	for rarity in sell_rows():
		sum += shop.gem_count(rarity)
	return sum


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_down"):
		move_selection(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_up"):
		move_selection(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_right"):
		set_tab(Tab.BUY if _tab == Tab.SELL else Tab.SELL)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_accept"):
		confirm()
		get_viewport().set_input_as_handled()


# --- drawing ----------------------------------------------------------------------------------

## Rebuild the rows for the current tab from the Shop's current numbers. Called on open,
## on every cursor move, and by ranch.gd after a sale or purchase lands, so the counts on
## screen are never a frame behind the pouch.
func refresh() -> void:
	if shop == null:
		return
	# (Asked for twice in the frame it opens in, by itself and by the ranch: filled once.)
	var now_up := [_tab, _selected, _armed, shop.bits(), _pouch_total(), _catalogue.size()]
	if _deal == Engine.get_process_frames() and _built_frame == _deal and now_up == _up:
		return
	_up = now_up
	_footer.text = MenuStyleScript.footer_tabs_and_rows("confirm", "back")
	MenuStyleScript.style_label(_footer, MenuStyleScript.FOOTER_SIZE, MenuStyleScript.COLOR_DIM)
	_wallet.text = "%d bits" % shop.bits()
	# Money moving is a moment (FS6.2): a sale or a purchase pops over the wallet, once the
	# coin flying to it has landed (PS10, G6).
	var now := shop.bits()
	if _last_bits >= 0 and now != _last_bits and _open and _fx != null:
		# Beside the purse line, clear of its words, rising into the empty top right.
		# At the panel's right, where the title's words never reach: it rises from there
		# (P9: in the middle it rose through "gems bought, food and gear sold").
		var panel_rect := (get_node(^"Centre/Panel") as Control).get_global_rect()
		var beside := Vector2(maxf(_gems.get_global_rect().end.x + 110.0, panel_rect.end.x - 170.0),
			wallet_target().y)
		MenuStyleScript.payout_pop(_fx, beside, now - _last_bits, _pop_delay)
	_last_bits = now
	_gems.text = "%d gems in your pouch" % _pouch_total()
	MouseRowsScript.tab_strip(_tabs, TAB_NAMES, _tab, Callable(),
		func(i: int) -> void:
			if i != _tab:
				set_tab(i))
	for i in _tabs.get_child_count():
		var b := _tabs.get_child(i) as Button
		b.add_theme_font_size_override(&"font_size", MenuStyle.font_px(26))
		b.add_theme_font_override(&"font", MenuStyleScript.title_font())
		var on := MenuStyleScript.COLOR_TAB_ON if i == _tab else MenuStyleScript.COLOR_TAB_OFF
		for state in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
			b.add_theme_color_override(state, on)
	_rows.columns = 1 if _tab == Tab.SELL else BUY_COLUMNS
	# remove_child BEFORE queue_free: a queued node is still a child until the end of the
	# frame, so freeing alone would leave the old rows laid out underneath the new ones for
	# one frame every time the cursor moves.
	# THE LIST KEEPS ITS PLACE through a rebuild (item 41: after buying hay the list jumped to
	# the bottom): the scroll it had is put back once the new tiles have their size.
	if _scroll != null and _rows.get_child_count() > 0 and _rows.columns == (1 if _tab == Tab.SELL else BUY_COLUMNS):
		_want_scroll = _scroll.scroll_vertical
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_built_frame = Engine.get_process_frames()
	if _tab == Tab.SELL:
		_add_row(0, "Sell everything", "every gem in your pouch, in one go",
			"%d bits" % _sell_all_value(), _pouch_total() > 0, &"sell_all", "", &"gem")
		for i in range(sell_rows().size()):
			var rarity: int = sell_rows()[i]
			var count := shop.gem_count(rarity)
			_add_row(i + 1, "%s gems" % _rarity_name(rarity), "you have %d" % count,
				"%d bits each" % shop.gem_price(rarity), count > 0,
				StringName("gem_%d" % clampi(rarity, 0, 3)), "", &"gem")
	else:
		# (A row a frame, faster than they are dealt out: all of it at once, and its pictures, were 100 ms of two frames.)
		_more = FIRST_CARDS if Engine.get_process_frames() - _deal <= 1 and not preload("res://systems/reader.gd").no_picture else _catalogue.size()
		for i in range(mini(_more, _catalogue.size())):
			_buy_row(i)
	_fill_detail()
	_entrance.apply(_rows.get_children())
	_fit_scroll.call_deferred()


const FIRST_CARDS := 4
## The frame the shelf was opened in. (Whoever hears of it asks for a refresh in the same one.)
var _deal := -10
var _up := []
## The next card to put on the shelf.
var _more := 0


func _buy_row(i: int) -> void:
	var item := _catalogue[i]
	# A PERMIT ALREADY IN THE UNLOCKS READS OWNED, exactly as held gear does. Shop
	# refuses to sell either of them twice (shop.gd's refusal()), so a permit row
	# still showing its price was a row offering something that could not be
	# bought, on the most expensive line on the screen: 1200 bits displayed next
	# to a gate that is already standing open.
	var owned := _owned(item)
	var price := "OWNED" if owned else ("FREE" if item.cost == 0 else "%d bits" % item.cost)
	_add_row(i, item.display_name, item.description, price, shop.can_buy(item),
		ShopIconScript.kind_for(item), kind_word(item), family_of(item))


func _process(delta: float) -> void:
	if not _open:
		_coins_due = {}
		return
	if _tab == Tab.BUY and _more < _catalogue.size() and _built_frame != Engine.get_process_frames():
		for i in mini(4, _catalogue.size() - _more):
			_buy_row(_more)
			_more += 1
		_entrance.apply(_rows.get_children())
	if _entrance.running(_rows.get_child_count()):
		_entrance.advance(delta, _rows.get_children())
	_apply_scroll()
	if not _coins_due.is_empty() and _built_frame != Engine.get_process_frames():
		_launch_coins()


## Step the tiles' deal-in by `dt` seconds, as a frame would (the suite drives it so).
func advance_entrance(dt: float) -> void:
	_entrance.advance(dt, _rows.get_children())


func _owned(item: ShopItem) -> bool:
	if item.kind == ShopItemScript.Kind.GEAR:
		return shop.owns_gear(item.gear_id)
	if item.kind == ShopItemScript.Kind.PERMIT:
		return shop.owns_permit(item.permit_zone)
	# OWNED DECOR READS OWNED (P9, playtest 2026-11-10 item 42: an Apple Tree she had bought
	# still showed its price in red, the same red as "can't afford").
	if item.kind == ShopItemScript.Kind.DECOR and shop.decor_provider.is_valid():
		return bool(shop.decor_provider.call(item.decor_id))
	return false


func _sell_all_value() -> int:
	var total := 0
	for rarity in sell_rows():
		total += shop.gem_count(rarity) * shop.gem_price(rarity)
	return total


## THE SCROLL AREA IS AS TALL AS ITS TILES, UP TO SCROLL_MAX, and the pick is always in it.
## Deferred: the grid only knows its height once the frame's layout has run.
func _fit_scroll() -> void:
	if _scroll == null or not _open:
		return
	# The BUY tab gives the detail strip its room, so the whole panel fits a 720 p screen.
	var cap := SCROLL_MAX if _tab == Tab.SELL else SCROLL_MAX_BUY
	# Always the cap, never "as tall as its tiles": a panel that grew and shrank with its list
	# read as the window resizing (item 68).
	_scroll.custom_minimum_size.y = cap
	# The first row is the top (PS10 gap G17): ensure_control_visible on a grid whose layout
	# had not settled scrolled the Buy tab 256 px past its pick, Hay out of view.
	# Only when the pick is out of view does the list move (item 41), measured against the
	# place a rebuild is putting it back to.
	var at_now: float = float(_want_scroll if _want_scroll >= 0 else _scroll.scroll_vertical)
	# The pointer's pick is already where the pointer is: only the keys scroll to theirs.
	var follow := _keyed
	_keyed = false
	if follow and _selected >= 0 and _selected < _rows.get_child_count():
		# By the row's place in the grid, not its laid-out rect: the tiles were rebuilt this
		# frame and have not been placed yet.
		var cols: int = maxi(1, _rows.columns)
		var lines: int = ceili(float(_rows.get_child_count()) / float(cols))
		var sep: float = float(_rows.get_theme_constant(&"v_separation"))
		var pitch: float = (_rows.get_combined_minimum_size().y + sep) / float(lines)
		var top: float = float(_selected / cols) * pitch
		var bottom: float = top + pitch - sep
		var pad: float = 20.0
		var view: float = maxf(0.0, cap - pad)
		if top < at_now:
			_want_scroll = int(top)
		elif bottom > at_now + view:
			_want_scroll = int(ceil(bottom - view))
		_apply_scroll()


## Where the scroll should come to rest, or -1. The bar clamps to its old range until the
## rebuilt grid's size reaches it, so the wish is kept and applied again each frame until the
## bar takes it.
var _want_scroll := -1


func _apply_scroll() -> void:
	if _want_scroll < 0 or _scroll == null:
		return
	_scroll.scroll_vertical = _want_scroll
	if _scroll.scroll_vertical == _want_scroll:
		_want_scroll = -1


func _add_row(index: int, row_name: String, blurb: String, price: String, enabled: bool,
		icon_kind: StringName = &"", tag := "", family: StringName = &"gem") -> void:
	var row := MouseRowsScript.row(index, index == _selected, index == _hovered,
		point_at_row, take_row)
	# Leaving a tile restyles it from the LIVE pick (connected after every other exit handler,
	# so it has the last word): tiles are no longer rebuilt when the pick moves (item 41).
	row.tree_entered.connect(func() -> void:
		if not row.mouse_exited.is_connected(_on_tile_exit.bind(index)):
			row.mouse_exited.connect(_on_tile_exit.bind(index)), CONNECT_ONE_SHOT)
	if _tab == Tab.BUY:
		_shelf_card(row, index, row_name, price, enabled, icon_kind)
		return
	TileStyleScript.dress(row, index == _selected, index == _hovered)
	row.custom_minimum_size = SELL_TILE if _tab == Tab.SELL else BUY_TILE
	# What the tile says it costs, in words, for row_price_text(): the tile itself shows a coin.
	row.set_meta(&"price", price)
	var body := HBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override(&"separation", 14)
	row.add_child(body)
	# THE PICTURE, BIG AND IN COLOUR (Fable AAA round 2, #8): the thing itself in a lit window
	# of its family's colour, not a small glyph on a grey disc.
	var side := ICON_SIZE if _tab == Tab.BUY else SELL_ICON_SIZE
	var well := TileStyleScript.well(side, TileStyleScript.WELL_TINTS.get(family,
		TileStyleScript.WELL_TINTS[&"gem"]), not enabled)
	body.add_child(well)
	var icon: Control = ShopIconScript.new()
	icon.kind = icon_kind
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = side * 0.08
	icon.offset_top = side * 0.04
	icon.offset_right = -side * 0.08
	icon.offset_bottom = -side * 0.12
	icon.modulate = Color(1, 1, 1) if enabled else Color(1, 1, 1, 0.6)
	well.add_child(icon)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override(&"separation", 3)
	body.add_child(column)
	var title := Label.new()
	title.text = row_name
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Wraps rather than clipping: "Night Meadow Permit" is among the longest names in the shop.
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.custom_minimum_size = Vector2(140.0, 0.0)
	MenuStyleScript.style_label(title, 23,
		MenuStyleScript.COLOR_TITLE if enabled else MenuStyleScript.COLOR_DIM)
	title.add_theme_font_override(&"font", MenuStyleScript.title_font())
	column.add_child(title)
	# A BUY TILE IS A PICTURE, A NAME AND A PRICE (Fable AAA round 2, #8: "12 px grey text" on
	# every card): the words live once, whole, on the detail strip under the grid. The Sell
	# rows keep their one short line ("you have 3").
	if not blurb.is_empty() and _tab == Tab.SELL:
		var sub := Label.new()
		sub.text = blurb
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub.custom_minimum_size = Vector2(150.0, 0.0)
		MenuStyleScript.style_label(sub, 17, Color(1.0, 0.96, 0.9, 0.78))
		column.add_child(sub)
	# The foot: her family in a small chip at the left, the price as a coin at the right.
	var foot := HBoxContainer.new()
	foot.name = "Foot"
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_theme_constant_override(&"separation", 8)
	column.add_child(foot)
	if not tag.is_empty():
		var chip := Label.new()
		chip.text = tag
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		MenuStyleScript.style_label(chip, 14, Color(1.0, 0.97, 0.9))
		var pill := StyleBoxFlat.new()
		pill.bg_color = Color(TileStyleScript.WELL_TINTS.get(family, PaintScript.GOLD_DIM).darkened(0.25),
			1.0 if enabled else 0.5)
		pill.set_corner_radius_all(9)
		pill.content_margin_left = 8.0
		pill.content_margin_right = 8.0
		pill.content_margin_top = 1.0
		pill.content_margin_bottom = 1.0
		chip.add_theme_stylebox_override(&"normal", pill)
		foot.add_child(chip)
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	foot.visible = _tab == Tab.BUY
	# A Sell row is one long line: its price stands at the row's right end, mid height.
	var price_home: HBoxContainer = foot if _tab == Tab.BUY else body
	price_home.add_child(TileStyleScript.price_tag(_price_amount(price), price, 24, enabled))
	if price.ends_with(" each"):
		var each := Label.new()
		each.text = "each"
		each.mouse_filter = Control.MOUSE_FILTER_IGNORE
		each.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		MenuStyleScript.style_label(each, 16, MenuStyleScript.COLOR_DIM)
		price_home.add_child(each)
	_rows.add_child(row)


## A THING ON THE SHELF (Fable AAA round 4): its picture standing on the plank, its name
## under the plank in up to two centred lines, its price on a line of its own under that.
## The family word lives on the side counter, not on the card.
func _shelf_card(row: PanelContainer, index: int, row_name: String, price: String,
		enabled: bool, icon_kind: StringName) -> void:
	var picked := index == _selected
	row.add_theme_stylebox_override(&"panel", shelf_box(picked, index == _hovered))
	if not picked:
		row.mouse_exited.connect(func() -> void:
			row.add_theme_stylebox_override(&"panel", shelf_box(false, false)))
	row.custom_minimum_size = BUY_TILE
	row.set_meta(&"price", price)
	var body := VBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override(&"separation", 0)
	row.add_child(body)
	var stand := Control.new()
	stand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stand.custom_minimum_size = Vector2(0.0, SHELF_Y - 10.0)
	body.add_child(stand)
	var icon: Control = ShopIconScript.new()
	icon.kind = icon_kind
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Standing on the plank: centred, its foot at the shelf.
	icon.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	icon.offset_left = -ICON_SIZE * 0.5
	icon.offset_right = ICON_SIZE * 0.5
	icon.offset_top = -ICON_SIZE + 4.0
	icon.offset_bottom = 4.0
	# Out of reach, a picture is a shade dimmer but solid: see-through, the plum showed
	# through it and a decoration read as a flat smudge (Fable AAA round 6). The red price
	# says why.
	icon.modulate = Color(1, 1, 1) if enabled else Color(0.8, 0.76, 0.84)
	stand.add_child(icon)
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.custom_minimum_size = Vector2(0.0, SHELF_H + 12.0)
	body.add_child(gap)
	var title := Label.new()
	title.name = "Name"
	title.text = row_name
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Names hang from the plank and the prices stand on one line at the card's foot (P9 item
	# 43: centred, a one-line name sat lower than a two-line one and the prices zigzagged).
	title.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	MenuStyleScript.style_label(title, 21,
		MenuStyleScript.COLOR_TITLE if enabled else MenuStyleScript.COLOR_DIM)
	title.add_theme_font_override(&"font", MenuStyleScript.title_font())
	# THE WHOLE NAME, ALWAYS (owner playtest 2026-12-20, U1: a permit read only "Permit"). At
	# a bigger text size a long name wrapped to three or four lines and only the first showed:
	# the size steps down until it fits two lines, and the label keeps room for both.
	var px := shelf_name_px(row_name, MenuStyleScript.font_px(21))
	title.add_theme_font_size_override(&"font_size", px)
	title.custom_minimum_size = Vector2(0.0,
		MenuStyleScript.title_font().get_height(px) * float(_shelf_name_lines(row_name, px)))
	body.add_child(title)
	var foot := HBoxContainer.new()
	foot.name = "Foot"
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(foot)
	foot.add_child(TileStyleScript.price_tag(_price_amount(price), price, 24, enabled))
	_rows.add_child(row)


## The width a shelf card's name wraps in: the card less its margins and the outline.
const SHELF_NAME_W := BUY_TILE.x - 16.0 - 8.0
## The smallest a shelf name is set, however long it is.
const SHELF_NAME_MIN_PX := 14


## How many lines `text` wraps to on a shelf card at `px`.
static func _shelf_name_lines(text: String, px: int) -> int:
	var font := MenuStyleScript.title_font()
	var h := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, SHELF_NAME_W, px,
		-1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y
	return maxi(1, int(round(h / font.get_height(px))))


## The font size a shelf name is set at: `want`, stepped down until it wraps to two lines.
static func shelf_name_px(text: String, want: int) -> int:
	var key := "%d %s" % [want, text]
	if not _name_px.has(key):
		var px := want
		while px > SHELF_NAME_MIN_PX and _shelf_name_lines(text, px) > 2:
			px -= 1
		_name_px[key] = px
	return _name_px[key]


## (Measured once: 46 names are laid out for this every time the shelves are filled.)
static var _name_px := {}


## The number on a price string ("140 bits", "40 bits each"), or -1 for a word (OWNED, FREE).
static func _price_amount(price: String) -> int:
	var head := price.get_slice(" ", 0)
	return int(head) if head.is_valid_int() else -1


func _refuse(text: String) -> void:
	MenuStyleScript.tick_denied()
	_footer.text = "  " + text
	MenuStyleScript.style_label(_footer, MenuStyleScript.FOOTER_SIZE,
		MenuStyleScript.COLOR_UNAFFORDABLE)


# --- the pointer ----------------------------------------------------------------------------


func hovered_index() -> int:
	return _hovered


func close_button_node() -> Button:
	return _close


## ONE CURSOR, TWO WAYS TO MOVE IT. Absolute where move_selection() is relative, and it makes
## the same sound, because both are the player choosing a row.
func point_at_row(index: int) -> void:
	if index < 0 or index >= _row_count():
		return
	if index == _selected and index == _hovered:
		return
	_hovered = index
	if index != _selected:
		_selected = index
		_armed = null
		MenuStyleScript.tick_move()
	# THE TILES STAY PUT UNDER THE POINTER (P9, playtest 2026-11-10 item 41). This used to call
	# refresh(), which tore down and rebuilt every tile on every hover: for a frame the grid had
	# no height, the scroll clamped, and the list jumped, so the next click landed on another
	# item. Pointing now restyles the tiles where they stand and refills the counter.
	_restyle_rows()
	_fill_detail()


func _on_tile_exit(i: int) -> void:
	if _hovered == i:
		_hovered = -1
	_restyle_row(i)


## Each tile's look from the live pick and hover, in place (no rebuild, no scroll change).
func _restyle_rows() -> void:
	for i in _rows.get_child_count():
		_restyle_row(i)


func _restyle_row(i: int) -> void:
	if i < 0 or i >= _rows.get_child_count():
		return
	var row := _rows.get_child(i) as PanelContainer
	if row == null:
		return
	if _tab == Tab.BUY:
		row.add_theme_stylebox_override(&"panel", shelf_box(i == _selected, i == _hovered))
	else:
		row.add_theme_stylebox_override(&"panel", TileStyleScript.box(i == _selected, i == _hovered))


func take_row(index: int) -> void:
	point_at_row(index)
	if _selected == index:
		confirm()
