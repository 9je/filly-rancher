class_name PauseMenu
extends CanvasLayer
## ESCAPE OPENS THIS. It used to free the cursor and nothing else; the owner: "i also
## want pause menu instead of losing mouse control with escape". Phase 2 slice 1.
##
## Resume, Compendium, Requests, The ledger, Save, Settings, Quit. The rules are
## game/ui/build_menu.gd's: navigable without a mouse on ui_*, PROCESS_MODE_ALWAYS while
## ranch.gd pauses the tree, and it only emits. ranch.gd saves, quits, applies settings, and
## pauses or unpauses.
##
## `can_open` is how the ranch says "another menu is up": the build and market menus
## close on ui_cancel and this opens on `pause`, both of which are Escape, so without the
## guard one keypress would close one menu and open this one in the same frame.
##
## THE THREE READING PAGES (phase 2 slice 5, and LEDGER in phase 3 slice 1). COMPENDIUM is
## what the player knows of the roster; REQUESTS is what the board is asking for; LEDGER is
## the Company's own statement, repeated rather than re-derived (see ledger_rows()). All
## three are READ ONLY: ui_accept does nothing on any of them, because none is a
## transaction. A request is paid by ranch.gd the moment its progress completes
## (game/world/ranch.gd's _pay_out), never by hand from here, so a "claim" row would be a
## button for something that has already happened; the balance is paid down at the Depot,
## never from this page.
##
## EVERYTHING THESE PAGES DRAW IS INJECTED AND MAY BE NULL. ranch.gd sets `compendium`,
## `registry`, `regions`, `board`, `world_state` and `statement_provider` when it binds this
## menu (game/world/ranch.gd, _bind_pause_menu).
## Nothing here ever loads a registry or reaches for GameState itself: this menu is
## instantiated bare by its own tests and by the boot shutter, neither of which has a ranch
## behind it, and a page that loaded the roster off disk to draw itself would make those two
## pay for a ranch they do not have. A page whose sources are missing says EMPTY_TEXT and
## nothing else.
##
## THE ROSTER ORDER IS PonyRegistry.all()'s, which is the roster sorted by id text. It is
## the registry's one stated total order, and it is the same walk Compendium makes to count
## the book (game/systems/compendium.gd, _all_data), which is what makes the header's counts
## and the list below it agree row for row. It used to be the rarity tiers in enum order,
## unioned by hand here and again in two other files; the tier a character belongs to is
## still on screen, in the colour of her row.

const SettingsScript := preload("res://systems/settings.gd")
const CompendiumScript := preload("res://systems/compendium.gd")
const PonyDataScript := preload("res://systems/pony_data.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const HudScript := preload("res://ui/hud.gd")
const MenuStyleScript := preload("res://ui/menu_style.gd")
const PaperPaintScript := preload("res://ui/paper_paint.gd")
const PaintScript := preload("res://ui/casino_paint.gd")
# THE RESOURCE'S OWN ENUM, so reply_rows() matches on a name rather than on the numbers 1
# and 2. This is a data resource, not game state: the page still never learns what a Story
# is, exactly as it preloads CompendiumScript for State without ever owning a Compendium.
const StoryBeatScript := preload("res://systems/story_beat.gd")
const StoryWordingScript := preload("res://systems/story_wording.gd")
const MouseRowsScript := preload("res://ui/mouse_rows.gd")
const SettingsMenuScene := preload("res://ui/settings_menu.tscn")

## Page.SETTINGS IS NOT DRAWN HERE ANY MORE. It opens game/ui/settings_menu.tscn, the one
## tabbed Settings menu the title screen opens too, over this panel (the playtest note
## "Settings UI is awful and hard to navigate", docs/playtest_fixes/settings.md). The value
## stays in the enum so every other page keeps its number.
enum Page { MAIN, SETTINGS, COMPENDIUM, REQUESTS, MAIL, LEDGER }
enum Row { RESUME, COMPENDIUM, REQUESTS, MAIL, LEDGER, SAVE, LOAD, SETTINGS, UNSTUCK, QUIT }

## THE ROWS, IN THE ENUM'S OWN ORDER, and the words on them.
##
## "Save the ranch" IS GONE. The owner read it, on her first full playtest, as something the
## game was proposing to do to the ranch rather than as a file operation, and she is right:
## every other game in the world calls this Save game. Load game is beside it now, which is
## the row that was missing rather than mislabelled.
##
## "Mail" IS "Saddlebag copies". The letters are read at the mailbox by the door from this
## slice on; this page is the archive of what has already come, and calling it Mail is what
## made the owner ask why her mail was in a menu when the letter said it was by her house.
const MAIN_ROWS := ["Resume", "Compendium", "Requests", "Saddlebag copies", "The ledger",
	"Save game", "Load game", "Settings", "Get unstuck", "Quit to desktop"]

## How many character rows of the compendium are on screen at once. The roster is 43 long
## and the panel is not, so the list is a window over it rather than the whole thing.
const PAGE_ROWS := 10

## The homestead is a zone every bit as much as the catalogued regions are, but it is not a
## RegionData at all, so its row is built by hand and goes first: it is where the player
## starts and where she spends most of her time. See game/systems/region_registry.gd.
##
## THE STRIP IS NOT AN EXCEPTION TO THAT, and its row is deliberate. RegionRegistry used to
## carry only the places you buy a permit for; since phase 3 slice 2 it also carries the
## free paved Strip (permit_cost 0), which is a RegionData like any other and therefore gets
## its zone row here like any other. Nobody is caught there (its spawn list is empty on
## purpose: it is a casino, not a meadow), so the row reads "0 of 0", which is the truth and
## is what a zone with nobody in it should say.
const RANCH_ZONE := &"ranch"
const RANCH_NAME := "Ranch"

## What a page says when the thing it draws was never injected, or is empty. Not an error:
## this menu is instantiated without a ranch by its own tests and by the boot shutter.
const EMPTY_TEXT := "Nothing to show yet."

## THE MAIL PAGE IS DRAWN, NOT PRINTED. The stage is 660 wide: the Panel's 720 minus the
## Margin node's 30 either side, the same arithmetic TableMenu.STAGE_WIDTH does for the
## casino's 1180 wide panels. Every rect on this page is laid out against these numbers.
const MAIL_STAGE_WIDTH := 660.0
const ENVELOPE_HEIGHT := 68.0
const ENVELOPE_GAP := 10.0
const ENVELOPES_ON_SCREEN := 5
## Clear air above the first envelope, shared by _paint_envelopes() and stage_hit_rects() so
## the drawing and the pointer's rects cannot disagree about where the stack starts.
const ENVELOPE_TOP_PAD := 6.0
const LETTER_LINE_HEIGHT := 26.0
const REPLY_ROW_HEIGHT := 34.0
const REPLY_ROW_GAP := 6.0

## What the Mail page says with nothing in the mailbox yet.
const MAIL_EMPTY_TEXT := "Nothing in the mailbox yet."

## THE PAGE IS THE ARCHIVE NOW, AND IT SAYS SO. The originals are read at the mailbox by the
## door from R1 on; this is the drawer she keeps the copies in, which is why the row that
## opens it says "Saddlebag copies" rather than "Mail".
const MAIL_ARCHIVE_NOTE := "Copies of everything the Company has sent you. The originals are in the mailbox by your door."

## Both halves of a character's "when" line when she has no restriction on that half.
## PonyData carries an EMPTY array to mean "any" in each of `phases` and `weathers`
## independently (game/systems/pony_data.gd), so the two are answered separately.
const ANY_TEXT := "any"


## () -> String: the story's next step, in its own few words (ranch.gd current_objective).
var next_provider: Callable
@onready var _title: Label = $Centre/Panel/Margin/Column/Title
@onready var _rows: VBoxContainer = $Centre/Panel/Margin/Column/Rows
@onready var _footer: Label = $Centre/Panel/Margin/Column/Footer
@onready var _stage: Control = get_node_or_null(^"Centre/Panel/Margin/Column/Stage")

signal opened()
signal closed()
signal save_requested()
signal load_requested()
signal quit_requested()
## "Get unstuck" (P8, playtest 2026-11-08 item 26: invisible walls and prop snags): the ranch
## sets her down on open ground in the plaza.
signal unstuck_requested()
signal settings_changed()

## THE MAIL PAGE'S TWO PROVIDERS, injected by ranch.gd exactly as the five above are. This
## menu never loads a StoryBeat, never renders one and never learns what a Story is: it is
## handed rendered rows and the ponies she owns, and it hands back "she opened this" and
## "she answered this". Same split as every other panel in the game.
var mail_provider := Callable()
var mail_ponies_provider := Callable()

signal mail_opened(id: StringName)
signal mail_reply(id: StringName, choice: String)

var settings: Settings = null
## `func() -> bool`. Invalid means "always allowed".
var can_open := Callable()
## MAIN ROWS THIS SCENE DOES NOT OFFER (Row values). The Rainbow Factory has no saddlebag,
## ledger or save slot of its own, so it hides those rows rather than showing dead ones
## (playtest 2026-11-10 item 74: no pause at all up there).
var hidden_rows: Array[int] = []

## Whether there is a save on disk to load. Injected by ranch.gd, like every other provider
## on this menu: game/ui/ may not reach SaveIO any more than it may reach Economy. A menu
## with no provider assumes there is one, which is the answer a test fixture wants.
var has_save_provider := Callable()

## The five things the two reading pages draw, all injected by ranch.gd and all allowed to
## stay null forever. See the class comment.
var compendium: Compendium = null
var registry: PonyRegistry = null
var regions: RegionRegistry = null
var board: RequestBoard = null
var world_state: WorldState = null

## THE LEDGER PAGE (task 9). `statement_provider` is a `func() -> Array[String]` that
## repeats the Depot's own statement rather than re-deriving it here, so the pause menu and
## the Depot counter can never disagree about what she owes. It is injected the same way the
## five above are, and it is the WHOLE of what this page needs: a Ledger and a PlayerLook
## were injected alongside it for a while and never read, because the statement they would
## have been read for arrives already rendered. See ledger_rows().
var statement_provider := Callable()

## WHICH CHAPTER THE BOOK IS BEING READ IN, and who the player named on the Survey. Both are
## pushed by ranch.gd exactly as the five sources above are, and both are allowed to stay at
## their defaults forever: a menu with no ranch behind it reads the book in SUNNY's words,
## which is the state a new game is in anyway.
var story_chapter: int = 0
var employees_choice: StringName = &""

var _page: int = Page.MAIN
var _selected := 0
## First roster index drawn on the COMPENDIUM page. Follows `_selected`; see _sync_scroll().
var _scroll := 0
var _open := false

## The letter currently open on the MAIL page, or &"" while the list is showing.
var _letter_id: StringName = &""

## mail_rows()'s answer, taken once per _refresh() rather than once per call. The Mail
## page's stage redraws every frame it is up (_process()), and every draw call used to walk
## the provider and duplicate(true) every letter ever posted -- O(letters) allocation every
## frame, growing with playtime, for a page nothing had touched since the last _refresh()
## (final review, MINOR 3). _refresh() is the one place anything that could change what
## mail_rows() answers already runs through (open, close, cursor move, a letter arriving),
## so recomputing there and reading the cache everywhere else costs nothing correctness can
## notice.
var _mail_rows_cache: Array[Dictionary] = []
var _mail_rows_dirty := true

## Seconds since this menu opened, advanced in _process while it is up. Read by the stage
## for the focus ring's breath, the same field and the same purpose as TableMenu._anim_t.
var _anim_t := 0.0

## The row the pointer is over, or -1 while nothing on the main page has it. Never the
## compendium/requests/ledger rows: see point_at_row()'s own comment.
var _hovered := -1
var _close: Button = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	MenuStyleScript.apply_panel($Centre/Panel as PanelContainer)
	MenuStyleScript.style_label(_title, MenuStyleScript.TITLE_SIZE, MenuStyleScript.COLOR_TITLE)
	_title.text = "PAUSED"
	visible = false
	var dim := get_node_or_null(^"Dim") as Control
	if dim != null:
		dim.mouse_filter = Control.MOUSE_FILTER_STOP
	if _stage != null:
		_stage.mouse_filter = Control.MOUSE_FILTER_STOP
		_stage.focus_mode = Control.FOCUS_NONE
		_stage.gui_input.connect(_on_stage_input)
		_stage.draw.connect(_paint_stage)
	# M9, final-review.md M1: THE CLOSE BUTTON MIRRORS ESCAPE. back() already does exactly
	# this -- one layer back on a sub-page, close() on MAIN (its own match falls to the `_`
	# case) -- so wiring the button straight to close() was the one place in the game where
	# a click and Escape disagreed about what "leave" means.
	_close = MouseRowsScript.close_button(MouseRowsScript.CLOSE_TEXT,
		func(_index: int) -> void: back())
	$Centre/Panel/Margin/Column.add_child(_close)
	if _rows != null:
		# PASS, not the scene's baked IGNORE: an IGNORE control never receives gui_input,
		# so the wheel handler two lines down was unreachable from a real pointer (the
		# re-review's one blocker). PASS keeps the printed rows' own IGNORE labels
		# transparent while the holder finally hears the wheel.
		_rows.mouse_filter = Control.MOUSE_FILTER_PASS
		_rows.gui_input.connect(_on_rows_input)
		_add_scroll_bar()
	set_process(false)


## A REAL SCROLL BAR (PT5; owner, 2026-11-05: "up down scroll kinda obvious just put a scroll
## bar"). The Compendium shows PAGE_ROWS of its roster at a time; the rows now sit beside a
## bar the pointer can drag, which moves the same window the wheel and the arrows move.
var _bar: VScrollBar = null
var _bar_sync := false


func _add_scroll_bar() -> void:
	var column := _rows.get_parent()
	var at := _rows.get_index()
	var box := HBoxContainer.new()
	box.name = "RowsBox"
	box.add_theme_constant_override(&"separation", 12)
	column.add_child(box)
	column.move_child(box, at)
	_rows.reparent(box)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar = VScrollBar.new()
	_bar.name = "Bar"
	_bar.custom_minimum_size = Vector2(16, 0)
	_bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bar.focus_mode = Control.FOCUS_NONE
	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.06)
	track.set_corner_radius_all(8)
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(0.70, 0.55, 0.88)
	grab.set_corner_radius_all(8)
	var grab_hi := grab.duplicate() as StyleBoxFlat
	grab_hi.bg_color = Color(0.85, 0.72, 1.0)
	_bar.add_theme_stylebox_override(&"scroll", track)
	_bar.add_theme_stylebox_override(&"grabber", grab)
	_bar.add_theme_stylebox_override(&"grabber_highlight", grab_hi)
	_bar.add_theme_stylebox_override(&"grabber_pressed", grab_hi)
	_bar.visible = false
	_bar.value_changed.connect(_on_bar_moved)
	box.add_child(_bar)


func _sync_bar() -> void:
	if _bar == null:
		return
	var n := roster().size() if _page == Page.COMPENDIUM else 0
	_bar.visible = n > PAGE_ROWS
	if not _bar.visible:
		return
	_bar_sync = true
	_bar.max_value = n
	_bar.page = PAGE_ROWS
	_bar.value = clampi(_scroll, 0, n - PAGE_ROWS)
	_bar_sync = false


func _on_bar_moved(v: float) -> void:
	if _bar_sync or _page != Page.COMPENDIUM:
		return
	var n := roster().size()
	_scroll = clampi(int(round(v)), 0, maxi(0, n - PAGE_ROWS))
	_selected = clampi(_selected, _scroll, _scroll + PAGE_ROWS - 1)
	_refresh()


## The bar, for the tests.
func scroll_bar() -> VScrollBar:
	return _bar


## get_node_or_null(), not the bare `Sound` identifier: see game/ui/menu_style.gd's own
## comment, and game/actors/player/magic_beam.gd's _sound_call, on why an autoload's name
## does not resolve under the parse sweep's check-only, script-only pass. This is for the
## two sites that play a world sound directly (open_letter's mail_open, confirm()'s
## mail_stamp) rather than through a MenuStyle tick, exactly as magic_beam.gd's own
## capture sounds do. is_inside_tree() first, so a menu built with .new() and never added
## anywhere (this file's own tests construct it that way) gets a silent no-op rather than
## the engine error get_node() prints on a treeless node.
func _sound_call(method: StringName, args: Array) -> void:
	if not is_inside_tree():
		return
	var node: Node = get_node_or_null(^"/root/Sound")
	if node != null:
		node.callv(method, args)


func open() -> bool:
	if _open:
		return false
	# OVER A SCENE TOO (owner 2026-12-31: "Pause works in every state"). It said no there, so a press of Esc in a scene did nothing at all.
	# (The ranch's own can_open says no to every menu over a scene; what else could be up is asked here.)
	_over_scene = Cinematic.is_playing()
	if _over_scene:
		if not _nothing_up():
			return false
	elif can_open.is_valid() and not bool(can_open.call()):
		return false
	_want = 0.0
	_tap = false
	Cinematic.held = true
	_layer_was = layer
	layer = OVER_ALL
	_step_up()
	if _over_scene:
		_rows_were = hidden_rows
		# (Nor saved, loaded or set free in the middle of one: half of it is on its marks.)
		hidden_rows = hidden_rows + ([Row.SAVE, Row.LOAD, Row.UNSTUCK] as Array[int])
	if settings == null:
		settings = SettingsScript.new()
	_page = Page.MAIN
	_selected = Row.RESUME
	_scroll = 0
	_letter_id = &""
	_anim_t = 0.0
	_hovered = -1
	set_process(true)
	_open = true
	visible = true
	_refresh()
	opened.emit()
	MenuStyleScript.tick_open()
	return true


## Open (if it is not open already) and land straight on `page`. This is how the request
## board's E prompt reaches the REQUESTS page without walking the player through the main
## menu: ranch.gd looks the page number up out of this script's own constant map and calls
## here (game/world/ranch.gd, _open_request_page).
##
## Returns false, and changes nothing, if `can_open` refuses or `page` is not a real Page;
## an unknown page number must not leave the menu on a blank it cannot draw.
##
## THE TICK IS EARNED ONE OF TWO WAYS, NEVER BOTH. When the panel was closed, `open()`
## below already fires tick_open() on its own success path, so this function only adds
## tick_page() for the other case, a page switch inside a panel that was already open. A
## caller reaching this from confirm() (the panel is always open there, by construction)
## always takes the tick_page() branch; ranch.gd's request board shortcut is the one
## caller that can take either branch, depending on whether the panel was already up.
func open_page(page: int) -> bool:
	if not (page in Page.values()):
		return false
	var was_open: bool = _open
	if not _open and not open():
		return false
	if page == Page.SETTINGS:
		_open_settings()
		return true
	_page = page
	_selected = 0
	_scroll = 0
	_letter_id = &""
	# M11, final-review.md M3: open() already clears this; a page switch that skipped it left
	# whichever roster row the pointer was resting on when Compendium was chosen drawn
	# hovered on the page that opened, under a pointer nowhere near it.
	_hovered = -1
	_refresh()
	if was_open:
		MenuStyleScript.tick_page()
	return true


func close() -> void:
	if not _open:
		return
	_open = false
	_hovered = -1
	if settings_menu_open():
		_settings_menu.discard_and_close()
	visible = false
	set_process(false)
	Cinematic.held = false
	layer = _layer_was
	_step_up()
	if _over_scene:
		_over_scene = false
		hidden_rows = _rows_were
	closed.emit()


## A PAUSE IS ALWAYS SEEN: while it is up it is drawn over a scene's bars (90) and over any sheet the ranch or a story goes black with (80 to 91), which
## stands still with the world: Esc while asleep was a black screen with no way out. Loading and the epilogue (120) stay over it.
const OVER_ALL := 96
## It was opened over a scene (without the rows that would pull the set from under it).
var _over_scene := false
var _layer_was := 3
var _rows_were: Array[int] = []
## Esc went down over a scene: let go, it was a tap, and that is a pause; held, it skips (systems/cinematic.gd SKIP_HOLD).
var _tap := false
## A press that found the screen black (a door, a bed): answered as soon as there is something to see.
var _want := 0.0
const WANT := 4.0


func _exit_tree() -> void:
	if _open:
		Cinematic.held = false


func _step_up() -> void:
	if _settings_menu != null and _settings_menu.get_parent() is CanvasLayer:
		(_settings_menu.get_parent() as CanvasLayer).layer = layer + 1


## None of the ranch's other menus (a talk is not one: the pause goes over it).
func _nothing_up() -> bool:
	var r := get_parent()
	return r == null or not r.has_method(&"blocking_menu") or String(r.call(&"blocking_menu")) in ["", "talk"]


func is_open() -> bool:
	return _open


func page() -> int:
	return _page


func selected_index() -> int:
	return _selected


## THE BREATH ON THE FOCUS RING, and nothing else. The stage is redrawn only while the MAIL
## page is actually up, so a paused ranch with the compendium open costs nothing.
func _process(delta: float) -> void:
	_anim_t += delta
	if not _open:
		_want -= delta
		if _want <= 0.0 or open():
			_want = 0.0
			set_process(_open)
		return
	if _open and _page == Page.MAIL and _stage != null:
		_stage.queue_redraw()


func _row_count() -> int:
	match _page:
		Page.COMPENDIUM:
			# compendium_rows(), not roster(): a page that cannot draw shows one line of
			# EMPTY_TEXT, and the cursor has to have exactly that one row to sit on. The two
			# were separately derived and could disagree the moment a registry arrived
			# without a compendium behind it.
			return maxi(1, compendium_rows().size())
		Page.REQUESTS:
			return maxi(1, request_rows().size())
		Page.MAIL:
			# On the list, one row per envelope. Inside a letter, one row per reply option,
			# and a letter with no reply control has exactly one cursor position: nowhere.
			if _letter_id.is_empty():
				return maxi(1, mail_rows().size())
			return maxi(1, reply_rows().size())
		Page.LEDGER:
			# The ledger page draws only notes (_draw_ledger(), _add_note()), never a
			# selectable row, so there is exactly one cursor position on it: nowhere.
			return 1
	return MAIN_ROWS.size()


func move_selection(step: int) -> void:
	_selected = posmod(_selected + step, _row_count())
	if _page == Page.MAIN and step != 0:
		var guard := MAIN_ROWS.size()
		while _selected in hidden_rows and guard > 0:
			_selected = posmod(_selected + signi(step), _row_count())
			guard -= 1
	_sync_scroll()
	_refresh()
	MenuStyleScript.tick_move()


func confirm() -> bool:
	if _page == Page.MAIL:
		if _letter_id.is_empty():
			var rows: Array[Dictionary] = mail_rows()
			if _selected < 0 or _selected >= rows.size():
				MenuStyleScript.tick_denied()
				return false
			var opened_ok: bool = open_letter(StringName(String(rows[_selected].get("id", ""))))
			if opened_ok:
				MenuStyleScript.tick_confirm()
			else:
				MenuStyleScript.tick_denied()
			return opened_ok
		var replies: Array[Dictionary] = reply_rows()
		if _selected < 0 or _selected >= replies.size():
			MenuStyleScript.tick_denied()
			return false
		var answered: StringName = _letter_id
		var choice: String = String(replies[_selected]["choice"])
		close_letter()
		mail_reply.emit(answered, choice)
		# THE ANSWERED STAMP COMING DOWN: a world sound on the Effects bus, not a UI tick,
		# for the same reason open_letter() plays mail_open directly; see _sound_call.
		_sound_call(&"play", [&"mail_stamp"])
		# REFRESH AGAIN, AFTER THE EMIT: close_letter()'s own _refresh() ran BEFORE
		# ranch.gd's answer_mail() had a chance to mark the letter read, so the mail_rows()
		# cache it primed would otherwise hold the pre-reply snapshot (stale wax dot, no
		# "ANSWERED" stamp) until some unrelated interaction happened to refresh the page.
		_refresh()
		return true
	if _page == Page.COMPENDIUM or _page == Page.REQUESTS or _page == Page.LEDGER:
		# Read only pages; see the class comment.
		MenuStyleScript.tick_denied()
		return false
	match _selected:
		Row.RESUME:
			close()
			MenuStyleScript.tick_confirm()
		Row.COMPENDIUM:
			# open_page() is always taking its "already open" branch here (confirm() only
			# runs while the panel is open), so it fires tick_page() on its own; see its
			# own comment.
			open_page(Page.COMPENDIUM)
		Row.REQUESTS:
			open_page(Page.REQUESTS)
		Row.MAIL:
			open_page(Page.MAIL)
		Row.LEDGER:
			open_page(Page.LEDGER)
		Row.SAVE:
			save_requested.emit()
			MenuStyleScript.tick_confirm()
		Row.LOAD:
			# A LOAD ROW ON A MACHINE WITH NO SAVE MUST REFUSE, and say so the way every
			# other refusal in this game says so: one soft tick, no signal, nothing moves.
			var has_save: bool = true
			if has_save_provider.is_valid():
				has_save = bool(has_save_provider.call())
			if not has_save:
				MenuStyleScript.tick_denied()
				return false
			MenuStyleScript.tick_confirm()
			load_requested.emit()
			return true
		Row.SETTINGS:
			_open_settings()
		Row.UNSTUCK:
			close()
			unstuck_requested.emit()
			MenuStyleScript.tick_confirm()
		Row.QUIT:
			quit_requested.emit()
			MenuStyleScript.tick_confirm()
	return true


## Cancel: a sub page goes back to main WITH ITS OWN ROW SELECTED, so cancelling out of the
## compendium leaves the cursor on "Compendium" rather than back at the top; main closes.
func back() -> void:
	MenuStyleScript.tick_back()
	match _page:
		Page.COMPENDIUM:
			_return_to_main(Row.COMPENDIUM)
		Page.REQUESTS:
			_return_to_main(Row.REQUESTS)
		Page.MAIL:
			if not _letter_id.is_empty():
				close_letter()
			else:
				_return_to_main(Row.MAIL)
		Page.LEDGER:
			_return_to_main(Row.LEDGER)
		_:
			close()


func _return_to_main(row: int) -> void:
	_page = Page.MAIN
	_selected = row
	_scroll = 0
	_hovered = -1
	_refresh()


# --- settings: the shared menu ---------------------------------------------------------------

var _settings_menu: SettingsMenu = null


func settings_menu_open() -> bool:
	return _settings_menu != null and _settings_menu.is_open()


func settings_menu() -> SettingsMenu:
	return _settings_menu


## The tabbed Settings menu over this panel. It edits `settings` and writes settings.cfg on
## Apply; `settings_changed` tells ranch.gd to push them into the camera and the HUD.
func _open_settings() -> void:
	if settings == null:
		settings = SettingsScript.new()
	_make_settings()
	_page = Page.MAIN
	_selected = Row.SETTINGS
	$Centre.visible = false
	_settings_menu.open(settings)


func _make_settings() -> void:
	if _settings_menu != null:
		return
	# On a sheet of its own: this one is not shown while the game loads, and what is not shown is not laid out.
	var sheet := CanvasLayer.new()
	# (And one step up: on the same one, this menu's dark sheet lay over the settings.)
	sheet.layer = layer + 1
	add_child(sheet)
	_settings_menu = SettingsMenuScene.instantiate()
	sheet.add_child(_settings_menu)
	_settings_menu.applied.connect(func() -> void: settings_changed.emit())
	_settings_menu.closed.connect(_settings_menu_closed)


## While the game loads: the settings made, and every page of them laid out once where nobody sees it. (Opening them the
## first time was one frame of 86 to 90 ms: sixty rows, and every letter drawn for the first time.)
func prepare_settings() -> void:
	_make_settings()
	await _settings_menu.rehearse(settings)


func _settings_menu_closed() -> void:
	$Centre.visible = true
	_page = Page.MAIN
	_selected = Row.SETTINGS
	_hovered = -1
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if settings_menu_open():
		return
	if not _open:
		if event.is_action_released(&"pause") and _tap:
			_tap = false
			# (Not when it was the skip, and the bars are going: held a second and a bit, it did both.)
			if Cinematic.is_playing() and Cinematic.shared(get_tree()).may_be_skipped():
				open()
		elif event.is_action_pressed(&"pause"):
			if Cinematic.is_playing() and event.is_action(&"ui_cancel") and Cinematic.shared(get_tree()).may_be_skipped():
				_tap = true
			elif open():
				get_viewport().set_input_as_handled()
			elif _nothing_up() and get_parent() != null and get_parent().get("boot_done") != false:
				_want = WANT
				set_process(true)
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		back()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_down"):
		move_selection(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_up"):
		move_selection(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_accept"):
		confirm()
		get_viewport().set_input_as_handled()


# --- the compendium ------------------------------------------------------------------------

## Every character in `registry`, in roster order. Empty (never null) when no registry was
## injected, so every caller can iterate the result unconditionally. See the class comment
## on what that order is.
##
## THE ORDER IS DELIBERATE, NOT INHERITED: it is PonyRegistry.ids()' own (the roster sorted
## by id text, which for this roster reads as the characters' names alphabetically), and
## test_pause_menu.gd pins it so it cannot change again without somebody saying so.
func roster() -> Array[PonyData]:
	if registry == null:
		return [] as Array[PonyData]
	return registry.all()


## Whether the COMPENDIUM page has enough injected to draw anything at all.
func has_book() -> bool:
	return compendium != null and registry != null and not roster().is_empty()


## "12 of 43 caught, 17 seen". Empty when there is nothing to count.
##
## SEEN COUNTS THE CAUGHT ONES TOO, because that is what the word means to the player: she
## has laid eyes on every pony she has ever caught, and a header whose "seen" fell as she
## caught more of them read as the book forgetting. Compendium.State is a ladder, not a set
## of labels (UNSEEN, then SEEN, then CAUGHT), so `count(SEEN)` alone is the number of
## characters seen AND NOT YET CAUGHT, which is a useful number for nothing on this page.
## game/world/ranch.gd's RANCH collection line adds the two the same way.
func compendium_header() -> String:
	if not has_book():
		return ""
	# A delivered pony still counts as caught, since she was, on her way to the Depot,
	# so PROCESSED is folded into the same tally rather than kept as a fourth number
	# nobody reads.
	var caught: int = compendium.count(CompendiumScript.State.CAUGHT, registry) \
		+ compendium.count(CompendiumScript.State.PROCESSED, registry)
	return "%d of %d caught, %d seen" % [
		caught,
		compendium.total(registry),
		compendium.count(CompendiumScript.State.SEEN, registry) + caught,
	]


## The header's second line: which conditions hold right now, so the "when:" lines below it
## can be read against something. Empty string when no clock was injected.
func compendium_now() -> String:
	if world_state == null:
		return ""
	return "Now: %s" % world_state.describe()


## One "%s: %d of %d" line per zone, the homestead first and then the regions in
## RegionRegistry order (cheapest permit first). Counts are CAUGHT of the zone's whole
## spawn list, which is what makes a region worth going back to.
func compendium_region_rows() -> Array[String]:
	var out: Array[String] = []
	if not has_book():
		return out
	out.append(_zone_row(RANCH_NAME, RANCH_ZONE))
	if regions != null:
		for region: RegionData in regions.all():
			# A region nobody lives in is not a line in a book of ponies (playtest 2026-11-05:
			# "The Strip: 0 of 0").
			if registry != null and registry.by_zone(region.id).is_empty():
				continue
			out.append(_zone_row(region.display_name, region.id))
	return out


func _zone_row(zone_name: String, zone: StringName) -> String:
	return "%s: %d of %d" % [
		zone_name,
		compendium.count_in_zone(zone, CompendiumScript.State.CAUGHT, registry),
		registry.by_zone(zone).size(),
	]


## The whole character list, roster order, one string per character: "???" while she is
## UNSEEN, her name once SEEN, and her name plus her conditions once CAUGHT. What is drawn
## splits each of these into a name column and a dim value column; the string here is the
## two joined, which is the row as the player reads it.
##
## EMPTY UNLESS has_book(), which is what _draw_compendium() already decides by: with a
## registry injected but no compendium, every row here would read "???" and the page would
## be claiming the player has seen nobody rather than admitting it cannot say.
func compendium_rows() -> Array[String]:
	var out: Array[String] = []
	if not has_book():
		return out
	for data: PonyData in roster():
		var value := _entry_value(data)
		if value.is_empty():
			out.append(_entry_name(data))
		else:
			out.append("%s  %s" % [_entry_name(data), value])
	return out


## The roster indices currently on screen, in order. At most PAGE_ROWS of them.
func compendium_window() -> Array[int]:
	var out: Array[int] = []
	var n := roster().size()
	if n == 0:
		return out
	var start := clampi(_scroll, 0, maxi(0, n - PAGE_ROWS))
	for i in range(start, mini(n, start + PAGE_ROWS)):
		out.append(i)
	return out


## Keep the window under the cursor. Wrapping from the last row to the first snaps it back
## to the top rather than scrolling all the way there, which is the whole point of a wrap.
func _sync_scroll() -> void:
	var n := roster().size()
	if _page != Page.COMPENDIUM or n <= PAGE_ROWS:
		_scroll = 0
		return
	if _selected < _scroll:
		_scroll = _selected
	elif _selected >= _scroll + PAGE_ROWS:
		_scroll = _selected - PAGE_ROWS + 1
	_scroll = clampi(_scroll, 0, n - PAGE_ROWS)


## A character you have never laid eyes on is a blank with a rarity colour: the tier is the
## one thing the book tells you for free, because it is what makes an empty slot worth
## chasing.
func _entry_name(data: PonyData) -> String:
	if compendium == null or compendium.state_of(data.id) == CompendiumScript.State.UNSEEN:
		return "???"
	return data.display_name


## "when: dawn/day, any" once she is CAUGHT, and nothing before that. Catching her is what
## buys the schedule; seeing her once only proves she exists.
func _entry_value(data: PonyData) -> String:
	if compendium == null:
		return ""
	if compendium.state_of(data.id) == CompendiumScript.State.PROCESSED:
		# The Company's word for it, in the Company's tone, and the tone moves with the
		# chapter. See game/systems/story_wording.gd; game/systems/compendium.gd's class
		# comment has said this is how it would read since the state was added.
		return StoryWordingScript.processed_value(story_chapter,
			data.id == employees_choice)
	if compendium.state_of(data.id) == CompendiumScript.State.UNSEEN:
		# A HINT, NOT A BLANK (playtest 2026-11-05: a page of bare "???"): where to look.
		return "lives in %s" % _zone_name(data.spawn_zones[0] if not data.spawn_zones.is_empty() else &"")
	if compendium.state_of(data.id) != CompendiumScript.State.CAUGHT:
		return ""
	return "when: %s, %s" % [_phases_text(data), _weathers_text(data)]


func _zone_name(zone: StringName) -> String:
	if zone == RANCH_ZONE:
		return RANCH_NAME
	if regions != null:
		for region: RegionData in regions.all():
			if region.id == zone:
				return region.display_name
	return "the valley"


func _phases_text(data: PonyData) -> String:
	if data.phases.is_empty():
		return ANY_TEXT
	var parts: Array[String] = []
	for p: int in data.phases:
		parts.append(WorldStateScript.phase_name(p).to_lower())
	return "/".join(parts)


func _weathers_text(data: PonyData) -> String:
	if data.weathers.is_empty():
		return ANY_TEXT
	var parts: Array[String] = []
	for w: int in data.weathers:
		parts.append(WorldStateScript.weather_name(w).to_lower())
	return "/".join(parts)


func _rarity_color(rarity: int) -> Color:
	var fallback: Color = HudScript.RARITY_COLORS[PonyDataScript.Rarity.COMMON]
	var picked: Color = HudScript.RARITY_COLORS.get(rarity, fallback)
	return picked


# --- the request board ---------------------------------------------------------------------

## One entry per ACTIVE request, in board order, as {"text": String, "value": String}: the
## request as the board words it (with its progress appended when it takes more than one of
## anything) and what finishing it pays. Empty when no board was injected.

## The line at the top of the board, in the chapter it is being read in. Empty when no board
## was injected, which is the state a bare menu is in.
func board_note() -> String:
	return board.note() if board != null else ""


## active() rather than requests(): a finished request has already been paid by ranch.gd and
## is on its way off the board, so showing it would be asking for something twice.
func request_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if board == null:
		return out
	for entry in board.active():
		var req: Dictionary = entry
		var text: String = String(req.get("text", ""))
		var count: int = int(req.get("count", 1))
		if count > 1:
			text = "%s  %d / %d" % [text, int(req.get("progress", 0)), count]
		out.append({"text": text, "value": _reward_text(req)})
	return out


## "80 bits", or "40 bits and 2 hay" for the one kind that pays food as well. Both numbers
## come off the request itself, which carries reward_food_count now; the page and the toast
## ranch.gd shows on payout therefore read the same two fields and cannot drift apart.
func _reward_text(req: Dictionary) -> String:
	var bits: int = int(req.get("reward_bits", 0))
	var food: String = String(req.get("reward_food", ""))
	var count: int = int(req.get("reward_food_count", 0))
	if food.is_empty() or count <= 0:
		return "%d bits" % bits
	return "%d bits and %d %s" % [bits, count, food]


func footer_text() -> String:
	return _footer.text if _footer != null else ""


# --- the ledger ------------------------------------------------------------------------

## The Company's account, repeated from the Ledger's own statement rather than re-derived
## here, so the pause menu and the Depot counter can never disagree about what she owes.
func ledger_rows() -> Array[String]:
	if not statement_provider.is_valid():
		return [EMPTY_TEXT]
	var lines: Array[String] = []
	for line in statement_provider.call():
		lines.append(String(line))
	return lines if not lines.is_empty() else [EMPTY_TEXT]


# --- the mailbox ---------------------------------------------------------------------------

## Every letter she has been sent, NEWEST FIRST. The provider hands them over oldest first
## (Story.mail is a log), and the list shows the new one at the top, because that is the one
## she came to read. Nothing is ever removed: re-reading old mail is the whole point of the
## paper channel.
func mail_rows() -> Array[Dictionary]:
	if _mail_rows_dirty:
		_mail_rows_cache = _fetch_mail_rows()
		_mail_rows_dirty = false
	var out: Array[Dictionary] = []
	for row: Dictionary in _mail_rows_cache:
		out.append(row.duplicate(true))
	return out


func _fetch_mail_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not mail_provider.is_valid():
		return out
	for entry in mail_provider.call():
		out.append((entry as Dictionary).duplicate(true))
	out.reverse()
	return out


func open_letter_id() -> StringName:
	return _letter_id


## Open the letter with this id. Says so with `mail_opened`, which is how ranch.gd marks it
## read; the menu does not own read state any more than it owns bits.
func open_letter(id: StringName) -> bool:
	for row: Dictionary in mail_rows():
		if StringName(String(row.get("id", ""))) == id:
			_letter_id = id
			_selected = 0
			mail_opened.emit(id)
			# THE ENVELOPE ITSELF: a world sound on the Effects bus, not a UI tick; see
			# _sound_call.
			_sound_call(&"play", [&"mail_open"])
			_refresh()
			return true
	return false


func close_letter() -> void:
	_letter_id = &""
	_selected = 0
	_refresh()


## The open letter's row, or an empty dictionary.
func _open_row() -> Dictionary:
	for row: Dictionary in mail_rows():
		if StringName(String(row.get("id", ""))) == _letter_id:
			return row
	return {}


## The body of the open letter, line by line. Empty when the list is showing.
func letter_lines() -> Array[String]:
	var row: Dictionary = _open_row()
	if row.is_empty():
		return []
	var out: Array[String] = []
	for line in row.get("body", []):
		out.append(String(line))
	return out


## The rows a reply control offers: {"label": String, "choice": String}. Empty for a letter
## with no reply control, and empty for one already answered, so a bonus cannot be claimed
## twice from the menu side either.
func reply_rows() -> Array[Dictionary]:
	var row: Dictionary = _open_row()
	if row.is_empty():
		return []
	var ponies: Array = mail_ponies_provider.call() if mail_ponies_provider.is_valid() else []
	return replies_for(row, ponies)


## A letter's answers, the same on this page and on the sheet the mailbox opens
## (letter_panel.gd, PT5): {"label", "choice"} rows, empty for a letter with no question or
## one already answered. `ponies` is owned_rows()'s shape: {uid, name, coat}.
static func replies_for(row: Dictionary, ponies: Array) -> Array[Dictionary]:
	if row.is_empty() or not String(row.get("replied", "")).is_empty():
		return []
	var out: Array[Dictionary] = []
	match int(row.get("reply", 0)):
		StoryBeatScript.Reply.PICK_PONY:
			for entry in ponies:
				var pony: Dictionary = entry
				var coat: String = String(pony.get("coat", ""))
				var who: String = String(pony.get("name", ""))
				out.append({
					"label": "%s %s" % [coat, who] if not coat.is_empty() else who,
					"choice": String(pony.get("uid", "")),
				})
		StoryBeatScript.Reply.YES_NO:
			out.append({"label": "Yes", "choice": "yes"})
			out.append({"label": "No", "choice": "no"})
	return out


## THE PAGE'S SEMANTIC MODEL, which survives the drawing rather than being replaced by it.
## The stage paints; this says what is on the page, so a test can sweep it for a dash and a
## stage that failed to instantiate still has something to print. Same rule the casino's
## drawn_lines() follows.
func mail_lines() -> Array[String]:
	if not _letter_id.is_empty():
		var row: Dictionary = _open_row()
		var out: Array[String] = [String(row.get("sender", "")), String(row.get("title", ""))]
		out.append_array(letter_lines())
		for reply: Dictionary in reply_rows():
			out.append(String(reply["label"]))
		return out
	var rows: Array[Dictionary] = mail_rows()
	if rows.is_empty():
		return [EMPTY_TEXT, MAIL_EMPTY_TEXT]
	var lines: Array[String] = []
	for row: Dictionary in rows:
		lines.append("%s   %s" % [String(row.get("title", "")),
			"new" if not bool(row.get("read", false)) else ""])
	return lines


# --- drawing -------------------------------------------------------------------------------

func _refresh() -> void:
	# Every state change that could move what mail_rows() answers runs through here (open,
	# close, cursor move, ranch.gd's refresh_page() when a letter arrives), so this is the
	# one place the cache needs invalidating; see _mail_rows_cache's own comment.
	_mail_rows_dirty = true
	# remove_child BEFORE queue_free: a queued node is still a child until the end of the
	# frame, so freeing alone would leave the old rows laid out underneath the new ones for
	# one frame every time the cursor moves. Same fix as market_menu.gd's refresh().
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	# THE STAGE IS THE MAIL PAGE'S AND NOBODY ELSE'S. A Control left visible with a minimum
	# size on the compendium would be a blank band above the roster.
	if _stage != null:
		_stage.visible = _page == Page.MAIL
		if _page != Page.MAIL:
			_stage.custom_minimum_size = Vector2.ZERO
	match _page:
		Page.COMPENDIUM:
			_draw_compendium()
		Page.REQUESTS:
			_draw_requests()
		Page.MAIL:
			_draw_mail()
		Page.LEDGER:
			_draw_ledger()
		_:
			_draw_main()
	_sync_bar()


## Redraw whatever page is up. ranch.gd calls this when something the open page is drawing
## has changed under it (a letter arriving while the Mail page is open), which is the same
## push the Depot's refresh() takes.
func refresh_page() -> void:
	if _open:
		_refresh()


func _draw_main() -> void:
	_title.text = "PAUSED"
	_footer.text = MenuStyleScript.footer_rows("select", "resume")
	MenuStyleScript.style_label(_footer, MenuStyleScript.FOOTER_SIZE, MenuStyleScript.COLOR_DIM)
	# WHAT IT WAS I WAS GOING TO DO (owner 2026-12-24: "none of it's clear"): the step is said once in the corner and
	# gone in four seconds. Here it can be looked up; nowhere else (the card stays hidden, 2026-12-18).
	var next: String = String(next_provider.call()) if next_provider.is_valid() else ""
	if next != "":
		var line := Label.new()
		line.name = "Next"
		line.text = "Next: %s" % next
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		MenuStyleScript.style_label(line, 24, MenuStyleScript.COLOR_TITLE)
		_rows.add_child(line)
	for i in range(MAIN_ROWS.size()):
		if i in hidden_rows:
			continue
		_add_row(i, MAIN_ROWS[i], "")


func _draw_compendium() -> void:
	_title.text = "COMPENDIUM"
	_footer.text = MenuStyleScript.footer_reading("back")
	MenuStyleScript.style_label(_footer, MenuStyleScript.FOOTER_SIZE, MenuStyleScript.COLOR_DIM)
	if not has_book():
		_add_note(EMPTY_TEXT)
		return
	_add_note(compendium_header())
	var now := compendium_now()
	if not now.is_empty():
		_add_note(now)
	for line in compendium_region_rows():
		_add_note(line)
	var entries := roster()
	for i in compendium_window():
		var data: PonyData = entries[i]
		_add_row(i, _entry_name(data), _entry_value(data), _rarity_color(data.rarity),
			MenuStyleScript.COLOR_DIM, true, data.rarity)


func _draw_requests() -> void:
	_title.text = "REQUESTS"
	_footer.text = MenuStyleScript.footer_reading("back")
	MenuStyleScript.style_label(_footer, MenuStyleScript.FOOTER_SIZE, MenuStyleScript.COLOR_DIM)
	var note: String = board_note()
	if not note.is_empty():
		_add_note(note)
	var rows := request_rows()
	if rows.is_empty():
		_add_note(EMPTY_TEXT)
		return
	for i in range(rows.size()):
		var row: Dictionary = rows[i]
		_add_row(i, String(row.get("text", "")), String(row.get("value", "")))


const NOTE_WIDTH := 760.0


func _draw_ledger() -> void:
	_title.text = "THE LEDGER"
	_footer.text = MenuStyleScript.footer_reading("back")
	MenuStyleScript.style_label(_footer, MenuStyleScript.FOOTER_SIZE, MenuStyleScript.COLOR_DIM)
	for line in ledger_rows():
		_add_note(line)
		# Her name is on one of these, and forty letters of it ran the panel wide.
		var note := _rows.get_child(-1) as Label
		if note.get_combined_minimum_size().x > NOTE_WIDTH:
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			note.custom_minimum_size.x = NOTE_WIDTH


## A line of text that is not a row: no panel, no border, never selected. The compendium's
## header and its per zone tallies are these.
func _add_note(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MenuStyleScript.style_label(label, 22, MenuStyleScript.COLOR_DIM)
	_rows.add_child(label)


func _add_row(index: int, row_name: String, value: String,
		name_color: Color = MenuStyleScript.COLOR_NAME,
		value_color: Color = MenuStyleScript.COLOR_VALUE, compact: bool = false,
		glyph_rarity: int = -1) -> void:
	var row: PanelContainer = MouseRowsScript.row(index, index == _selected,
		index == _hovered, point_at_row, take_row)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override(&"margin_left", 18)
	margin.add_theme_constant_override(&"margin_right", 18)
	margin.add_theme_constant_override(&"margin_top", 4 if compact else 10)
	margin.add_theme_constant_override(&"margin_bottom", 4 if compact else 10)
	row.add_child(margin)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(head)
	if glyph_rarity >= 0:
		# Not colour alone (FS8.3): the rarity's shape before the name.
		var glyph := RarityGlyph.new()
		glyph.rarity = glyph_rarity
		glyph.colour = name_color
		head.add_child(glyph)
	var title := Label.new()
	title.text = row_name
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	MenuStyleScript.style_label(title, 22 if compact else 26, name_color)
	head.add_child(title)
	if not value.is_empty():
		var val := Label.new()
		val.text = value
		val.mouse_filter = Control.MOUSE_FILTER_IGNORE
		MenuStyleScript.style_label(val, 20 if compact else 24, value_color)
		head.add_child(val)
	_rows.add_child(row)


## THE MAIL PAGE IS THE STAGE. The Rows column prints nothing while a stage is present: the
## page IS the drawing, the way the casino's tables are. A menu instantiated without the
## Stage node (an older scene, a test tree built by hand) falls back to printing
## mail_lines(), so the page is never blank and never a lie about what is in the mailbox.
func _draw_mail() -> void:
	_title.text = "SADDLEBAG COPIES"
	MenuStyleScript.apply_title(_title)
	_add_note(MAIL_ARCHIVE_NOTE)
	_footer.text = _mail_footer()
	MenuStyleScript.style_label(_footer, MenuStyleScript.FOOTER_SIZE, MenuStyleScript.COLOR_DIM)
	if _stage == null:
		for line in mail_lines():
			_add_note(line)
		return
	_stage.custom_minimum_size = Vector2(MAIL_STAGE_WIDTH, _mail_stage_height())
	_stage.queue_redraw()


func _mail_footer() -> String:
	if _letter_id.is_empty():
		return MenuStyleScript.footer([[&"menu_rows", "choose"], [&"ui_accept", "read"],
			[&"ui_cancel", "back"]])
	if reply_rows().is_empty():
		return MenuStyleScript.footer_reading("back")
	return MenuStyleScript.footer([[&"menu_rows", "choose"], [&"ui_accept", "answer"],
		[&"ui_cancel", "back"]])


func _mail_stage_height() -> float:
	if _letter_id.is_empty():
		var count: int = maxi(1, mini(mail_rows().size(), ENVELOPES_ON_SCREEN))
		return float(count) * (ENVELOPE_HEIGHT + ENVELOPE_GAP) + 12.0
	var lines: int = letter_lines().size()
	var replies: int = reply_rows().size()
	return 96.0 + float(lines) * LETTER_LINE_HEIGHT \
		+ float(replies) * (REPLY_ROW_HEIGHT + REPLY_ROW_GAP) + 40.0


## THE ONLY draw_* CONTEXT IN THIS FILE. Connected to the Stage Control's `draw` signal in
## _ready(), which is what makes these calls legal at all.
func _paint_stage() -> void:
	if _stage == null or _page != Page.MAIL:
		return
	var font: Font = MenuStyleScript.title_font()
	var box := Rect2(Vector2.ZERO, _stage.size)
	if _letter_id.is_empty():
		_paint_envelopes(font, box)
	else:
		_paint_letter(font, box)


## THE ONE WINDOW OFFSET THE MAIL PAGE HAS, shared by the paint, the hit-test rects and the
## click handler so the three cannot disagree about which envelope sits at screen row 0.
## Follows the cursor exactly as the compendium's own window does, but kept here rather than
## folded into `_scroll`: `_sync_scroll()` hard-resets `_scroll` to 0 on every page but
## COMPENDIUM, so a click handler reading `_scroll` on the Mail page was always reading 0
## while this window had already followed the keyboard cursor past the first screenful --
## keyboard past row 4, then a click, opened the wrong letter (fix round 1).
func _mail_window_first(rows: Array[Dictionary]) -> int:
	var first: int = clampi(_selected - ENVELOPES_ON_SCREEN + 1, 0,
		maxi(0, rows.size() - ENVELOPES_ON_SCREEN))
	if _selected < first:
		first = _selected
	return first


func _paint_envelopes(font: Font, box: Rect2) -> void:
	var rows: Array[Dictionary] = mail_rows()
	if rows.is_empty():
		PaperPaintScript.sheet(_stage, Rect2(box.position, Vector2(box.size.x, 84.0)))
		PaintScript.text(_stage, font, box.position + Vector2(24.0, 50.0), MAIL_EMPTY_TEXT,
			MenuStyleScript.ROW_SIZE, PaperPaintScript.INK_DIM, HORIZONTAL_ALIGNMENT_LEFT,
			box.size.x - 48.0)
		return
	# A WINDOW OVER THE LIST, not the whole of it: the mailbox fills up forever and the panel
	# does not. Follows the cursor exactly as the compendium's window does.
	var first: int = _mail_window_first(rows)
	var y: float = box.position.y + ENVELOPE_TOP_PAD
	for i in range(first, mini(rows.size(), first + ENVELOPES_ON_SCREEN)):
		var row: Dictionary = rows[i]
		PaperPaintScript.envelope(_stage,
			Rect2(Vector2(box.position.x, y), Vector2(box.size.x, ENVELOPE_HEIGHT)), font,
			String(row.get("sender", "")), String(row.get("title", "")),
			not bool(row.get("read", false)), i == _selected, _anim_t)
		y += ENVELOPE_HEIGHT + ENVELOPE_GAP


func _paint_letter(font: Font, box: Rect2) -> void:
	var row: Dictionary = _open_row()
	PaperPaintScript.sheet(_stage, box)
	PaperPaintScript.letterhead(_stage, box, font, String(row.get("sender", "")))
	var x: float = box.position.x + 28.0
	var width: float = box.size.x - 56.0
	var y: float = box.position.y + 88.0
	PaintScript.text(_stage, font, Vector2(x, y), String(row.get("title", "")),
		MenuStyleScript.TITLE_SIZE, PaperPaintScript.INK, HORIZONTAL_ALIGNMENT_LEFT, width)
	# 20 px below a TITLE_SIZE (30) baseline clears its descender box; 12 sat inside it and
	# the gold rule cut the tails of letters like "p" and "y" (final review, MINOR 1).
	y += 20.0
	MenuStyleScript.rule(_stage, Vector2(x, y), Vector2(x + width, y))
	y += 30.0
	for line: String in letter_lines():
		PaintScript.text(_stage, font, Vector2(x, y), line, MenuStyleScript.ROW_SIZE,
			PaperPaintScript.INK, HORIZONTAL_ALIGNMENT_LEFT, width)
		y += LETTER_LINE_HEIGHT
	var replies: Array[Dictionary] = reply_rows()
	if not replies.is_empty():
		y += 8.0
		# Where the picker starts, kept so the coupon can sit BESIDE it rather than at a
		# typed in height that would slide under a long title.
		var reply_top: float = y
		for i in replies.size():
			var pick := Rect2(Vector2(x, y), Vector2(width * 0.62, REPLY_ROW_HEIGHT))
			PaintScript.rounded(_stage, pick, 6.0, Color(PaperPaintScript.STAMP_INK, 0.08),
				Color(PaperPaintScript.STAMP_INK, 0.55), 1.0)
			PaintScript.text(_stage, font, pick.position + Vector2(14.0, 24.0),
				String(replies[i]["label"]), MenuStyleScript.ROW_SIZE, PaperPaintScript.INK,
				HORIZONTAL_ALIGNMENT_LEFT, pick.size.x - 28.0)
			if i == _selected:
				PaintScript.focus_ring(_stage, pick, 6.0, _anim_t)
			y += REPLY_ROW_HEIGHT + REPLY_ROW_GAP
		# The coupon, drawn on the paper beside the picker, so the thing she is being paid
		# is a thing on the page rather than a sentence about a thing.
		PaperPaintScript.coupon(_stage,
			Rect2(Vector2(x + width * 0.66, reply_top),
				Vector2(width * 0.34, 46.0)), font, "HAY COUPON", PaperPaintScript.PAPER)
	elif not String(row.get("replied", "")).is_empty():
		PaperPaintScript.stamp(_stage,
			Rect2(Vector2(x + width * 0.60, y + 6.0), Vector2(width * 0.36, 44.0)), font,
			"ANSWERED")


# --- the pointer ----------------------------------------------------------------------------


func hovered_index() -> int:
	return _hovered


func close_button_node() -> Button:
	return _close


func point_at_row(index: int) -> void:
	if index < 0 or index >= _row_count():
		return
	if index == _selected and index == _hovered:
		return
	_hovered = index
	if index != _selected:
		_selected = index
		MenuStyleScript.tick_move()
	_refresh()


func take_row(index: int) -> void:
	point_at_row(index)
	if _selected != index:
		return
	confirm()


## I6, final-review.md I4: THE WHEEL MOVES THE SAME CURSOR THE ARROW KEYS DO, on any page
## whose rows can overflow the panel -- the compendium (43 entries, PAGE_ROWS on screen) and
## the mail archive list (behind _on_stage_input below, ENVELOPES_ON_SCREEN on screen). No
## tick: a spun wheel is not a keypress, and MenuStyleScript.tick_move() firing once per
## detent would make scrolling a fast list sound like a rattle.
func _on_rows_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_scroll_by(1)
		_rows.accept_event()
	elif button.button_index == MOUSE_BUTTON_WHEEL_UP:
		_scroll_by(-1)
		_rows.accept_event()


## move_selection() without the tick -- see _on_rows_input()'s own comment on why.
func _scroll_by(step: int) -> void:
	if _row_count() <= 0:
		return
	_selected = posmod(_selected + step, _row_count())
	_sync_scroll()
	_refresh()


## THE MAIL PAGE IS A DRAWING, so its rows are rects rather than PanelContainers. The
## envelope rects are the ones _paint_envelopes() lays out, computed here from the same
## constants -- ENVELOPE_TOP_PAD and _mail_window_first() -- so the drawing and the hit test
## cannot disagree, on origin or on which page of the list is on screen.
func stage_hit_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _page != Page.MAIL or not _letter_id.is_empty():
		return out
	var rows: Array[Dictionary] = mail_rows()
	var first: int = _mail_window_first(rows)
	var shown: int = mini(rows.size() - first, ENVELOPES_ON_SCREEN)
	for i in shown:
		out.append(Rect2(0.0, ENVELOPE_TOP_PAD + float(i) * (ENVELOPE_HEIGHT + ENVELOPE_GAP),
			MAIL_STAGE_WIDTH, ENVELOPE_HEIGHT))
	return out


## `index` IS A SCREEN ROW, NOT A LIST INDEX: rect 0 is whichever envelope _mail_window_first()
## put at the top of the stack, which is the same offset _paint_envelopes() drew it at.
func on_stage_hit(index: int) -> void:
	if _page != Page.MAIL:
		return
	var rows: Array[Dictionary] = mail_rows()
	var first: int = _mail_window_first(rows)
	if index < 0 or first + index >= rows.size():
		return
	_selected = first + index
	open_letter(StringName(String(rows[first + index]["id"])))


func _on_stage_input(event: InputEvent) -> void:
	if not _open or _stage == null:
		return
	var button := event as InputEventMouseButton
	# I6: THE WHEEL, ON THE MAIL PAGE'S ENVELOPE STACK. Same _scroll_by() the Rows column's
	# own wheel branch uses; the stage is a drawing rather than a column of Controls, so it
	# needs its own gui_input branch rather than inheriting the Rows one.
	if button != null and button.pressed:
		if button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_scroll_by(1)
			_stage.accept_event()
			return
		elif button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_scroll_by(-1)
			_stage.accept_event()
			return
	if not MouseRowsScript.is_left_click(event):
		return
	var index: int = MouseRowsScript.hit(stage_hit_rects(), button.position)
	if index < 0:
		return
	on_stage_hit(index)
	_stage.accept_event()
