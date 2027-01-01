class_name CreationScreen
extends CanvasLayer
## WHERE A NEW GAME BEGINS: the player's own pony on a turntable, three rows of swatches, a
## name box, and a square of canvas she draws her cutie mark on.
##
## A CanvasLayer INSIDE ranch.tscn RATHER THAN A SCENE OF ITS OWN. The design doc says the
## screen comes up before the ranch loads. game/project.godot's main scene is
## world/ranch.tscn and every gate, the export smoke run and docs/ci.md are built on that,
## so a title flow that changed the main scene would be a far larger change than this slice
## can carry. The screen therefore opens OVER a paused ranch, with its own SubViewport, its
## own camera and its own dawn sky, so nothing of the ranch shows through and nothing here
## reaches into it. ranch.gd opens it only for an interactive session with no save, so no
## gate and no headless run ever sees it.
##
## THE WIDGET IS DRIVEN BY METHODS, NOT BY INPUT. cycle_coat(), set_name_text(), canvas()
## and confirm() are the whole of what the buttons do, which is what lets
## game/test/test_creation_screen.gd drive the entire screen with no mouse and no viewport.
##
## THE TINT ON THE TURNTABLE IS THE SAME StockTint THE CROWD GOES THROUGH. If the pony she
## is looking at were tinted by a second path, the pony she gets would not be the pony she
## chose.
##
## A STAGE, NOT A FRAME OF RAW WORLD. The owner's first full playtest saw the ranch behind
## this screen: a strip of unpaused map, the farmhouse clipping the edge of the panel, a
## camera pointed somewhere nobody meant it to be. Backdrop is opaque and full screen so
## nothing behind this CanvasLayer ever reaches the player's eye, and the turntable now
## fills a real share of the frame instead of a corner of it.

const PlayerLookScript := preload("res://systems/player_look.gd")
const StockPaletteScript := preload("res://systems/stock_palette.gd")
const StockTintScript := preload("res://systems/stock_tint.gd")
const CutieMarkScript := preload("res://systems/cutie_mark.gd")
const MarkStampsScript := preload("res://systems/mark_stamps.gd")
const MarkPaintScript := preload("res://systems/mark_paint.gd")
const MarkComposerScript := preload("res://systems/mark_composer.gd")
const MarkLayoutScript := preload("res://systems/mark_layout.gd")
const PonySurpriseScript := preload("res://systems/pony_surprise.gd")
const PonyRegistryScript := preload("res://systems/pony_registry.gd")
const PonyVisualsScript := preload("res://actors/pony/pony_visuals.gd")
const MenuStyleScript := preload("res://ui/menu_style.gd")
const SwatchGridScript := preload("res://ui/swatch_grid.gd")

const TITLE := "Who are you?"
const NAME_LABEL := "Your name"
const COAT_LABEL := "Coat"
const MANE_LABEL := "Mane"
const RACE_LABEL := "Kind of pony"
const MANE2_LABEL := "Mane streak"
const TAIL_LABEL := "Tail"
## The first cell of the streak and tail rows: no colour of its own, the mane's.
const SAME_AS_MANE := "="
const PonyPaintScript := preload("res://systems/pony_paint.gd")
const PonyLookScript := preload("res://systems/pony_look.gd")
const AccessoriesScript := preload("res://systems/accessories.gd")
## PS7 item 6: the fourth step, its rows and their picture cards (baked by
## game/scenes/test/style_icons.gd).
const STEP_STYLE_LABEL := "Finishing touches"
const MARKING_LABEL := "Markings"
const MARKING_COLOUR_LABEL := "Marking color"
const EYE_SHAPE_LABEL := "Eye shape"
const WEAR_LABEL := "Wear"
const STYLE_ICONS := "res://assets/ui/style_icons/"
const StyleIconTintScript := preload("res://ui/style_icon_tint.gd")
const MARKING_WHITE := Color(0.98, 0.97, 0.94)
const DonorTableScript := preload("res://systems/donor_table.gd")
const MANE_STYLE_LABEL := "Mane style"
const EYES_LABEL := "Eyes"
const MARK_LABEL := "Your cutie mark; draw it yourself"
const CONFIRM_LABEL := "This is me"
const HINT := "Left click to draw. Click a symbol to stamp it, up to six: drag it to move it, its corner to size it, its top knob to turn it; an ink recolors it."

## HAIR is appended (not inserted) so LOOK and MARK keep their values; the tabs show it
## between them: Your pony, Mane and tail, Your cutie mark.
enum Step { LOOK, MARK, HAIR, STYLE }

const STEP_LOOK_LABEL := "Your pony"
const STEP_MARK_LABEL := "Your cutie mark"
const STEP_HAIR_LABEL := "Mane and tail"

## Radians the turntable turns per pixel of horizontal drag, and how long after she lets go
## before the auto spin picks up again. The auto spin is what shows both flanks to a player
## who touches nothing; the drag is what a player who wants to look at the front expects.
const DRAG_RADIANS_PER_PIXEL := 0.008
const AUTOSPIN_RESUME_SECONDS := 2.0

## THE INKS SHE MAY DRAW HER MARK IN, as a row of named buttons over the canvas. The canvas
## has always been able to take a colour (MarkCanvas.set_colour); until this row existed
## nothing ever called it, so every cutie mark in the game came out the one hard coded grey
## that widget happens to start on, which is not a cutie mark, it is a smudge.
##
## SIX, NAMED, AND FEW ON PURPOSE. This is a sixty four pixel square drawn with a mouse in
## the first two minutes of a new game, not an art package; six inks that read clearly
## against a coat beat a colour wheel nobody wants to fight at that moment. INK_COLOURS[0]
## is the grey the canvas already opens on, so the row includes the state it starts in
## rather than leaving one unnamed colour off the end of it.
##
## NAMES AND COLOURS AS TWO PARALLEL ARRAYS rather than one array of dictionaries: a typed
## Array[Color] is what set_colour() wants and a typed Array[String] is what drawn_lines()
## (and therefore the copy rule test) wants, and neither has to unpack anything to get it.
## They are indexed together; ink_at() and ink_name() are the only two readers.
const INK_NAMES: Array[String] = ["Charcoal", "Rose", "Sunshine", "Meadow", "Sky", "Plum"]
const INK_COLOURS: Array[Color] = [
	Color(0.20, 0.20, 0.24, 1.0),
	Color(0.88, 0.32, 0.42, 1.0),
	Color(0.98, 0.78, 0.24, 1.0),
	Color(0.36, 0.72, 0.42, 1.0),
	Color(0.28, 0.56, 0.88, 1.0),
	Color(0.60, 0.36, 0.78, 1.0),
]

## Degrees per second the turntable turns. Slow enough to read, fast enough to see both
## flanks (and both cutie marks) inside a few seconds.
const TURN_DEGREES_PER_SECOND := 24.0

## THE KEYBOARD'S OWN CURSOR, RUN BY THIS FILE, THE SAME IDIOM game/ui/build_menu.gd's
## move_selection()/confirm() USE. Godot's own focus walk is never turned on anywhere in
## this screen (every Button on it, and every SwatchGrid cell, is FOCUS_NONE) -- a Tab
## walking real engine focus onto a Button would be a second, uncoordinated cursor racing
## this one. Every region below is instead a plain list of BaseButtons this file already
## knows how to press, so _unhandled_input() below never invents behaviour a mouse click
## does not already have a wire for; it only chooses which wire to pull.
##
## ui_focus_next/ui_focus_prev (Tab / Shift+Tab) MOVE BETWEEN REGIONS; ui_left/ui_right/
## ui_up/ui_down MOVE THE HIGHLIGHT INSIDE ONE. A region's "columns" is a SwatchGrid's own
## column count for a grid, or its own button count for a plain row (which makes ui_up/
## ui_down a no-op there: posmod(index + count, count) is index again), so one pair of
## helpers below drives a two column stepper and a six column swatch grid the same way.
const LOOK_REGIONS: Array[StringName] = [&"name", &"step", &"race", &"form", &"coat", &"eyes", &"preset",
	&"confirm"]
## MANE STYLE LIVES WITH THE MANE (PT11; playtest 2026-11-05: "mane style isnt under mane and
## tail").
const HAIR_REGIONS: Array[StringName] = [&"step", &"mane_style", &"mane", &"mane2", &"tail",
	&"confirm"]
const MARK_REGIONS: Array[StringName] = [&"step", &"ink", &"stamp", &"tool", &"action",
	&"confirm"]
const STYLE_REGIONS: Array[StringName] = [&"step", &"marking", &"marking_colour", &"eye_shape",
	&"wear", &"confirm"]

signal confirmed(look: PlayerLook)

var _look: PlayerLook = null
var _palette: StockPalette = null
var _model: Node3D = null
var _model_key := ""
var _open := false
var _step: int = Step.LOOK
var _backdrop_only := false
var _drag_rest := 0.0

## Which region has the keyboard cursor, and where inside it. `_kb_region` indexes
## `_regions()`; `_kb_item` indexes that region's own `_region_buttons()`.
var _kb_region := 0
var _kb_item := 0

## The one Control currently drawn as the keyboard cursor's target, so the next move can
## clear exactly that highlight rather than walking every region hunting for one.
var _kb_grid: SwatchGrid = null
var _kb_button: BaseButton = null
var _kb_on_name := false
## The cursor's button's own normal face, put back when the cursor moves on.
var _kb_saved_box: StyleBox = null
var _kb_cursor_box: StyleBox = null

@onready var _backdrop: Control = get_node_or_null(^"Backdrop")
@onready var _layout: Control = get_node_or_null(^"Layout")
@onready var _turntable: Node3D = get_node_or_null(^"Layout/Stage/Viewport/SubViewport/Turntable")
@onready var _camera: Camera3D = get_node_or_null(^"Layout/Stage/Viewport/SubViewport/Camera3D")
@onready var _viewport: SubViewportContainer = get_node_or_null(^"Layout/Stage/Viewport")
@onready var _name_box: LineEdit = get_node_or_null(^"Layout/Panel/Margin/Column/NameBox")
@onready var _canvas: MarkCanvas = get_node_or_null(^"Layout/Panel/Margin/Column/MarkCanvas")
@onready var _confirm: Button = get_node_or_null(^"Layout/Panel/Margin/Column/Confirm")
@onready var _coat_grid: SwatchGrid = get_node_or_null(^"Layout/Panel/Margin/Column/CoatGrid")
@onready var _mane_grid: SwatchGrid = get_node_or_null(^"Layout/Panel/Margin/Column/ManeGrid")
@onready var _eyes_grid: SwatchGrid = get_node_or_null(^"Layout/Panel/Margin/Column/EyesGrid")
@onready var _mane_style_grid: SwatchGrid = get_node_or_null(
	^"Layout/Panel/Margin/Column/ManeStyleGrid")
@onready var _race_grid: SwatchGrid = get_node_or_null(^"Layout/Panel/Margin/Column/RaceGrid")
@onready var _mane2_grid: SwatchGrid = get_node_or_null(^"Layout/Panel/Margin/Column/Mane2Grid")
@onready var _tail_grid: SwatchGrid = get_node_or_null(^"Layout/Panel/Margin/Column/TailGrid")
@onready var _marking_grid: SwatchGrid = get_node_or_null(^"Layout/Panel/Margin/Column/MarkingGrid")
@onready var _marking_colour_grid: SwatchGrid = get_node_or_null(
	^"Layout/Panel/Margin/Column/MarkingColourGrid")
@onready var _eye_shape_grid: SwatchGrid = get_node_or_null(^"Layout/Panel/Margin/Column/EyeShapeGrid")
@onready var _wear_grid: SwatchGrid = get_node_or_null(^"Layout/Panel/Margin/Column/WearGrid")
@onready var _preset_grid: SwatchGrid = get_node_or_null(^"Layout/Panel/Margin/Column/PresetGrid")

## The ink she is drawing in right now, shown beside the ink buttons the same way each
## colour row shows its own pick. The canvas is the authority on which ink is loaded; this
## is only how it is read back without drawing a test stroke to find out.
@onready var _ink_swatch: ColorRect = get_node_or_null(
	^"Layout/Panel/Margin/Column/InkRow/InkSwatch")

## The screen's own Labels, assigned their text from the consts above in _ready() rather
## than authored a second time as literals in creation_screen.tscn -- the .tscn used to
## carry its own copy of every one of these strings, which is a second place the copy rule
## (and a retitled label) could drift from what test_nothing_the_screen_draws_carries_a_dash
## actually checks. The .gd consts are now the only place any of this text is written.
@onready var _title_label: Label = get_node_or_null(^"Layout/Panel/Margin/Column/Title")
@onready var _name_label: Label = get_node_or_null(^"Layout/Panel/Margin/Column/NameLabel")
@onready var _coat_label: Label = get_node_or_null(^"Layout/Panel/Margin/Column/CoatLabel")
@onready var _mane_label: Label = get_node_or_null(^"Layout/Panel/Margin/Column/ManeLabel")
@onready var _mane_style_label: Label = get_node_or_null(
	^"Layout/Panel/Margin/Column/ManeStyleLabel")
@onready var _eyes_label: Label = get_node_or_null(^"Layout/Panel/Margin/Column/EyesLabel")
@onready var _mark_label: Label = get_node_or_null(^"Layout/Panel/Margin/Column/MarkLabel")
@onready var _hint_label: Label = get_node_or_null(^"Layout/Panel/Margin/Column/HintLabel")


func _ready() -> void:
	visible = false
	_palette = StockPaletteScript.load_player()
	_name_box.max_length = PlayerLookScript.MAX_NAME_LENGTH
	_title_label.text = TITLE
	_name_label.text = NAME_LABEL
	_coat_label.text = COAT_LABEL
	_mane_label.text = MANE_LABEL
	_mane_style_label.text = MANE_STYLE_LABEL
	for pair in [["RaceLabel", RACE_LABEL], ["Mane2Label", MANE2_LABEL], ["TailLabel", TAIL_LABEL],
			["MarkingLabel", MARKING_LABEL], ["MarkingColourLabel", MARKING_COLOUR_LABEL],
			["EyeShapeLabel", EYE_SHAPE_LABEL], ["WearLabel", WEAR_LABEL], ["PresetLabel", PRESET_LABEL]]:
		var l := get_node_or_null(NodePath("Layout/Panel/Margin/Column/" + pair[0])) as Label
		if l != null:
			l.text = pair[1]
	_eyes_label.text = EYES_LABEL
	_mark_label.text = MARK_LABEL
	_hint_label.text = HINT
	_confirm.text = CONFIRM_LABEL
	MenuStyleScript.primary_button(_confirm)
	_name_box.text_changed.connect(set_name_text)
	# ENTER SUBMITS AND RELEASES. A LineEdit with focus consumes ui_accept itself (that is
	# what text_submitted IS), so this is the one region where _unhandled_input below never
	# sees the key at all; it still has to give the focus back afterward, or Tab/the arrow
	# keys would keep typing into the name instead of moving the cursor.
	_name_box.text_submitted.connect(func(_text: String) -> void: _name_box.release_focus())
	_name_box.focus_exited.connect(func() -> void: _apply_kb_highlight())
	_confirm.pressed.connect(func() -> void: confirm())
	_canvas.changed.connect(func() -> void: _sync_mark())
	set_ink(0)
	_camera.look_at(Vector3(0.0, 1.0, 0.0), Vector3.UP)
	# P9 item 57: the stage is its own SubViewport, and a SubViewport has no MSAA unless it is
	# asked for; Settings.apply_graphics only ever reached the window's own viewport, so the
	# creator (the owner's very first look at their pony) drew with no anti-aliasing at all.
	var sub := get_node_or_null(^"Layout/Stage/Viewport/SubViewport") as SubViewport
	if sub != null:
		sub.msaa_3d = Viewport.MSAA_4X
	_stand_stage()
	_wire_controls()
	MenuStyleScript.apply_panel_box(get_node_or_null(^"Layout/Panel") as PanelContainer,
		MenuStyleScript.paper_box())
	MenuStyleScript.apply_panel_box(get_node_or_null(^"Layout/Stage") as PanelContainer,
		MenuStyleScript.frame_box())
	_style_paper()
	_build_grids()
	_build_talent_gallery()
	_build_surprise_button()
	_pin_confirm()
	_dot_inks()
	_dress_round4()
	# Mane style first on the hair step, the first thing you pick about a mane.
	var col := get_node_or_null(^"Layout/Panel/Margin/Column") as VBoxContainer
	var mane_label := get_node_or_null(^"Layout/Panel/Margin/Column/ManeLabel") as Control
	if col != null and mane_label != null:
		for n: String in ["ManeStyleLabel", "ManeStyleScroll", "ManePartScroll"]:
			var node := col.get_node_or_null(n) as Control
			if node != null:
				col.move_child(node, mane_label.get_index())
	_wire_steps()
	var prev := get_node_or_null(^"Layout/Panel/Margin/Column/StyleRow/StylePrev") as Button
	var nxt := get_node_or_null(^"Layout/Panel/Margin/Column/StyleRow/StyleNext") as Button
	if prev != null and nxt != null:
		prev.focus_mode = Control.FOCUS_NONE
		nxt.focus_mode = Control.FOCUS_NONE
		prev.pressed.connect(func() -> void: cycle_mane_style(-1))
		nxt.pressed.connect(func() -> void: cycle_mane_style(1))
		var sn := get_node_or_null(^"Layout/Panel/Margin/Column/StyleRow/StyleName") as Label
		if sn != null:
			MenuStyleScript.style_label(sn, 24, Color(0.24, 0.17, 0.3))
			sn.add_theme_constant_override(&"outline_size", 0)
	if _viewport != null:
		_viewport.mouse_filter = Control.MOUSE_FILTER_STOP
		_viewport.focus_mode = Control.FOCUS_NONE
		_viewport.gui_input.connect(_on_stage_input)
	_confirm.focus_mode = Control.FOCUS_NONE
	set_step(Step.LOOK)


## I3, final-review.md I1: THE PAPER WITH THE INK, NOT THE DARK THEME'S WHITE ON IT. The
## panel took `paper_box()` in `_ready()` above, but nothing ever told the eight Labels or
## any Button on it to stop inheriting the project Theme's dark-panel palette (near-white
## text, a 5 px black outline) -- on cream that reads as the exact "floating text / roblox"
## register the owner already rejected once (see menu_style.gd's own COLOR_INK comment).
## Fix: every Label reads ink, no outline, through the same `style_label()` every other
## paper page (letter_panel.gd's own footer) already uses; every Button on the panel takes
## `field_box()` -- the Task 1 factory built for the one other paper control on this screen,
## the NameBox -- as its chrome, and ink text to match.
const _PAPER_LABEL_PATHS: Array[NodePath] = [^"Layout/Panel/Margin/Column/Title",
	^"Layout/Panel/Margin/Column/NameLabel", ^"Layout/Panel/Margin/Column/CoatLabel",
	^"Layout/Panel/Margin/Column/ManeLabel", ^"Layout/Panel/Margin/Column/ManeStyleLabel",
	^"Layout/Panel/Margin/Column/EyesLabel", ^"Layout/Panel/Margin/Column/MarkLabel",
	^"Layout/Panel/Margin/Column/HintLabel", ^"Layout/Panel/Margin/Column/RaceLabel",
	^"Layout/Panel/Margin/Column/Mane2Label", ^"Layout/Panel/Margin/Column/TailLabel",
	^"Layout/Panel/Margin/Column/MarkingLabel", ^"Layout/Panel/Margin/Column/MarkingColourLabel",
	^"Layout/Panel/Margin/Column/EyeShapeLabel", ^"Layout/Panel/Margin/Column/WearLabel",
	^"Layout/Panel/Margin/Column/PresetLabel"]

const _PAPER_BUTTON_PATHS: Array[NodePath] = [
	^"Layout/Panel/Margin/Column/StepRow/StepLook",
	^"Layout/Panel/Margin/Column/StepRow/StepHair",
	^"Layout/Panel/Margin/Column/StepRow/StepMark",
	^"Layout/Panel/Margin/Column/StepRow/StepStyle",
	^"Layout/Panel/Margin/Column/InkRow/Ink0", ^"Layout/Panel/Margin/Column/InkRow/Ink1",
	^"Layout/Panel/Margin/Column/InkRow/Ink2", ^"Layout/Panel/Margin/Column/InkRow/Ink3",
	^"Layout/Panel/Margin/Column/InkRow/Ink4", ^"Layout/Panel/Margin/Column/InkRow/Ink5",
	^"Layout/Panel/Margin/Column/StampRow/Stamp0",
	^"Layout/Panel/Margin/Column/StampRow/Stamp1",
	^"Layout/Panel/Margin/Column/StampRow/Stamp2",
	^"Layout/Panel/Margin/Column/StampRow/Stamp3",
	^"Layout/Panel/Margin/Column/StampRow/Stamp4",
	^"Layout/Panel/Margin/Column/StampRow/Stamp5",
	^"Layout/Panel/Margin/Column/ToolRow/Brush1",
	^"Layout/Panel/Margin/Column/ToolRow/Brush2",
	^"Layout/Panel/Margin/Column/ToolRow/Brush4",
	^"Layout/Panel/Margin/Column/ToolRow/Brush8",
	^"Layout/Panel/Margin/Column/ToolRow/Eraser",
	^"Layout/Panel/Margin/Column/ActionRow/Undo",
	^"Layout/Panel/Margin/Column/ActionRow/Clear",
	^"Layout/Panel/Margin/Column/Confirm"]


## Paper chrome on a button built in code (the gallery's, Surprise me).
static func _paper_button(button: Button) -> void:
	# The kit's cream pill (P8 S5), like every button on paper.
	MenuStyleScript.paper_button(button)


func _style_paper() -> void:
	for path: NodePath in _PAPER_LABEL_PATHS:
		var label := get_node_or_null(path) as Label
		if label == null:
			continue
		MenuStyleScript.style_label(label, MenuStyleScript.ROW_SIZE, MenuStyleScript.COLOR_INK)
		label.add_theme_constant_override(&"outline_size", 0)
	_title_label.add_theme_font_size_override("font_size", MenuStyle.font_px(MenuStyleScript.TITLE_SIZE))
	for path: NodePath in _PAPER_BUTTON_PATHS:
		var button := get_node_or_null(path) as Button
		if button == null:
			continue
		MenuStyleScript.paper_button(button)
	# The way forward is the gold one (P8 S5).
	MenuStyleScript.primary_button(_confirm)


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if _name_box != null and _name_box.has_focus():
		# WHILE SHE IS TYPING, THIS FILE TOUCHES NOTHING ELSE. Every printable key and the
		# LineEdit's own arrow-key text-cursor movement is already consumed by its _gui_input
		# before an unhandled_input ever fires, so the only key that reaches here at all is
		# one the LineEdit itself does not handle -- Escape -- and that is the one that gives
		# the highlight back without typing anything.
		if event.is_action_pressed(&"ui_cancel"):
			release_name_edit()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"ui_left"):
		move_highlight(-1)
	elif event.is_action_pressed(&"ui_right"):
		move_highlight(1)
	elif event.is_action_pressed(&"ui_up"):
		move_highlight(-_region_columns(_regions()[_kb_region]))
	elif event.is_action_pressed(&"ui_down"):
		move_highlight(_region_columns(_regions()[_kb_region]))
	elif event.is_action_pressed(&"ui_focus_next"):
		switch_region(1)
	elif event.is_action_pressed(&"ui_focus_prev"):
		switch_region(-1)
	elif event.is_action_pressed(&"ui_accept"):
		activate_highlight()
	else:
		return
	get_viewport().set_input_as_handled()


## Show the screen on `look` and pause the world behind it.
## The turntable's own little 3D world draws only while the screen is up (playtest
## 2026-12-21 N5: it sat in the scene all game).
func _stage_view(on: bool) -> void:
	var sv := get_node_or_null(^"Layout/Stage/Viewport/SubViewport") as SubViewport
	if sv != null:
		sv.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if on else SubViewport.UPDATE_DISABLED


func open(look: PlayerLook) -> void:
	var c := BootClock.now()
	_stage_view(true)
	_look = look if look != null else PlayerLookScript.default_look()
	_open = true
	_cards_wait = 0.0
	_repaint = false
	visible = true
	_backdrop_only = false
	if _layout != null:
		_layout.visible = true
	_drag_rest = 0.0
	set_step(Step.LOOK)
	c = BootClock.lap("creator set_step", c)
	get_tree().paused = true
	_name_box.text = _look.player_name
	_fit_name.call_deferred()
	_canvas.set_image(_look.mark())
	c = BootClock.lap("creator _canvas.set_image", c)
	_build_model()
	c = BootClock.lap("creator _build_model", c)
	_restyle()
	c = BootClock.lap("creator _restyle", c)
	_refresh_swatches()
	c = BootClock.lap("creator _refresh_swatches", c)
	_retint_presets()
	c = BootClock.lap("creator _retint_presets", c)
	_retint_mane_style_grid()
	c = BootClock.lap("creator _retint_mane_style_grid", c)
	_enter_kb_region(0)


func is_open() -> bool:
	return _open


func look() -> PlayerLook:
	return _look


## The pony standing on the turntable, or null on an assetless checkout.
func model() -> Node3D:
	return _model


func canvas() -> MarkCanvas:
	return _canvas


func set_name_text(text: String) -> void:
	_look.player_name = PlayerLookScript.sanitize_name(text)
	_fit_name()


## A long name is set smaller, so all of it shows in the box (playtest 2026-12-21 N1).
func _fit_name() -> void:
	if _name_box == null:
		return
	var px: int = MenuStyle.font_px(30)
	var room: float = (_name_box.size.x if _name_box.size.x > 1.0 else 420.0) - 48.0
	var wide: float = MenuStyleScript.title_font().get_string_size(_name_box.text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if wide > room:
		px = maxi(12, floori(float(px) * room / wide))
		# Small letters round up to whole pixels, so the sum can come out a little wide: measure it.
		while px > 10 and MenuStyleScript.title_font().get_string_size(_name_box.text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
			px -= 1
	_name_box.add_theme_font_size_override(&"font_size", px)


## THE PALETTE, ALL OF IT, ON SCREEN AT ONCE. This is the whole of what "industry standard"
## meant in the owner's note: she wants to see the colours, not click an arrow eleven times to
## find out what the eleventh one was.
func _build_grids() -> void:
	if _coat_grid != null:
		_coat_grid.set_swatches(_palette.coats, [] as Array[String])
		_coat_grid.picked.connect(set_coat)
	if _mane_grid != null:
		_mane_grid.cell_side = HAIR_CELL
		_mane_grid.set_swatches(_palette.manes, [] as Array[String])
		_mane_grid.picked.connect(set_mane)
	if _eyes_grid != null:
		_eyes_grid.set_swatches(_palette.eyes, [] as Array[String])
		_eyes_grid.picked.connect(set_eyes)
	if _mane_style_grid != null:
		_retint_mane_style_grid()
		_mane_style_grid.picked.connect(set_mane_style)
	if _race_grid != null:
		var race_swatches: Array[Color] = [Color(0.98, 0.84, 0.62), Color(0.74, 0.86, 1.0),
			Color(0.88, 0.78, 1.0)]
		var race_labels: Array[String] = []
		race_labels.assign(PlayerLookScript.RACE_LABELS)
		_race_grid.set_swatches(race_swatches, race_labels)
		# Each kind's own picture beside its word: a horseshoe, a wing, a horn.
		var race_icons: Array[Texture2D] = []
		for icon_name: String in ["earth", "pegasus", "unicorn"]:
			race_icons.append(IconSet.texture(icon_name, 96))
		_race_grid.set_card_icons(race_icons)
		_race_grid.picked.connect(set_race)
		_stand_form_grid()
	for grid: SwatchGrid in [_mane2_grid, _tail_grid]:
		if grid == null:
			continue
		grid.cell_side = HAIR_CELL
		var sw: Array[Color] = [Color(0.95, 0.93, 0.9)]
		sw.append_array(_palette.manes)
		var lab: Array[String] = [SAME_AS_MANE]
		for i in _palette.manes.size():
			lab.append("")
		grid.set_swatches(sw, lab)
	_build_style_grids()
	if _preset_grid != null:
		_retint_presets()
		_preset_grid.picked.connect(apply_preset)
	if _mane2_grid != null:
		_mane2_grid.picked.connect(func(i: int) -> void: set_mane2(i - 1))
	if _tail_grid != null:
		_tail_grid.picked.connect(func(i: int) -> void: set_tail(i - 1))


## READY-MADE LOOKS (Fable AAA round 5: "creator_step0 leaves the lower 40% of the right panel
## empty"). Five whole looks she can start from in one click, each a picture card of its mane
## style baked in its own coat and mane, in her chosen kind of pony: a coat, a mane, eyes and
## a style that sit well together, which a first-time player picking one swatch at a time has
## no way to see. Each target colour is matched to the nearest pot in the player palette, so a
## preset can never land a colour the swatches do not offer.
const PRESET_LABEL := "Ready-made looks"
## [name (the card's tooltip), coat, mane, eyes, mane style]
const PRESETS: Array = [
	["Buttercup", Color(1.0, 0.93, 0.6), Color(0.98, 0.6, 0.78), Color(0.2, 0.65, 0.6), 1],
	["Velvet", Color(0.98, 0.97, 0.98), Color(0.45, 0.25, 0.65), Color(0.25, 0.45, 0.85), 2],
	["Sky Dash", Color(0.6, 0.8, 1.0), Color(0.9, 0.3, 0.3), Color(0.7, 0.25, 0.5), 3],
	["Starlight", Color(0.8, 0.7, 0.95), Color(0.2, 0.2, 0.45), Color(0.45, 0.3, 0.7), 4],
	["Harvest", Color(0.95, 0.6, 0.3), Color(0.98, 0.9, 0.55), Color(0.3, 0.6, 0.3), 5],
]


static func _nearest(colours: Array[Color], want: Color) -> int:
	var best := 0
	var best_d := INF
	for i in colours.size():
		var c: Color = colours[i]
		var d: float = Vector3(c.r - want.r, c.g - want.g, c.b - want.b).length_squared()
		if d < best_d:
			best_d = d
			best = i
	return best


## Preset `index` as palette indices for kind of pony `race`: {coat, mane, eyes, mane_style}.
func preset_look(index: int, race: int) -> Dictionary:
	var p: Array = PRESETS[clampi(index, 0, PRESETS.size() - 1)]
	return {"coat": _nearest(_palette.coats, p[1]), "mane": _nearest(_palette.manes, p[2]),
		"eyes": _nearest(_palette.eyes, p[3]),
		"mane_style": int(p[4]) % maxi(1, PlayerLookScript.style_count(race))}


## The preset cards, redrawn for the kind of pony she is (a unicorn's styles are not an earth
## pony's).
func _retint_presets() -> void:
	if _preset_grid == null:
		return
	var race: int = _look.race if _look != null else PlayerLookScript.RACE_UNICORN
	var swatches: Array[Color] = []
	var icons: Array[Texture2D] = []
	for i in PRESETS.size():
		var p := preset_look(i, race)
		swatches.append(Color(0.97, 0.94, 0.88))
		var path := STYLE_ICONS + "mane_%d_%d.png" % [race, int(p.mane_style)]
		if ResourceLoader.exists(path):
			icons.append(StyleIconTintScript.tinted(load(path) as Texture2D,
				_palette.coat_at(int(p.coat)), _palette.mane_at(int(p.mane))))
	_preset_grid.set_swatches(swatches, [] as Array[String])
	if icons.size() == PRESETS.size():
		_preset_grid.set_icons(icons, STYLE_CARD)
	for i in _preset_grid.cell_count():
		_preset_grid.cell(i).tooltip_text = String(PRESETS[i][0])
	_preset_grid.clear_selection()


## Put on ready-made look `index`: her coat, mane, eyes and mane style in one go.
func apply_preset(index: int) -> void:
	if index < 0 or index >= PRESETS.size():
		return
	var p := preset_look(index, _look.race)
	_look.custom.clear()
	_look.size = 1.0
	_look.build = 1.0
	_look.coat = int(p.coat)
	_look.mane = int(p.mane)
	_look.eyes = int(p.eyes)
	_look.mane_style = int(p.mane_style)
	_build_model()
	_show_streak()
	_restyle()
	_refresh_swatches()
	_retint_mane_style_grid()
	_refresh_swatches()
	if _preset_grid != null:
		_preset_grid.set_selected(index)
	react()


## THE FINISHING TOUCHES (PS7 item 6): picture cards for the marking, eye shape and wear rows
## (a baked render of each on a plain pony), and the marking colours as swatches, white first.
func _build_style_grids() -> void:
	var paper := Color(0.97, 0.94, 0.88)
	var rows: Array = [[_marking_grid, "marking_%d", 5, set_marking, 0],
		[_eye_shape_grid, "eye_%d", 3, set_eye_shape, 0],
		[_wear_grid, "acc_%d", AccessoriesScript.count() + 1, set_accessory, -1]]
	for row: Array in rows:
		var grid: SwatchGrid = row[0]
		if grid == null:
			continue
		var sw: Array[Color] = []
		var icons: Array[Texture2D] = []
		for i in int(row[2]):
			sw.append(paper)
			var value: int = i + int(row[4])
			var file: String = "acc_none" if value < 0 and row[1] == "acc_%d" else String(row[1]) % value
			icons.append(load(STYLE_ICONS + file + ".png") as Texture2D)
		grid.set_swatches(sw, [] as Array[String])
		grid.set_icons(icons)
		_style_sources.append([grid, icons])
		var setter: Callable = row[3]
		var shift: int = int(row[4])
		grid.picked.connect(func(i: int) -> void: setter.call(i + shift))
	if _marking_colour_grid != null:
		var cols: Array[Color] = [MARKING_WHITE]
		cols.append_array(_palette.coats)
		_marking_colour_grid.set_swatches(cols, [] as Array[String])
		_marking_colour_grid.picked.connect(func(i: int) -> void: set_marking_colour(i - 1))


## The Finishing touches cards as baked: [grid, Array[Texture2D]] per row.
var _style_sources: Array = []
## The coat and mane the cards were last tinted for.
var _style_tint := ""


## HER OWN COLOURS ON THE FINISHING TOUCHES CARDS (Fable AAA round 2: the marking, eye and
## wear cards showed somebody else's brown pony). The bake's key colours are swapped for her
## coat and mane (ui/style_icon_tint.gd) whenever the step comes up with a look it has not
## been tinted for.
func _tint_style_cards() -> void:
	if _look == null or _palette == null:
		return
	var coat: Color = _look.colour_of(&"coat", _palette)
	var mane: Color = _look.colour_of(&"mane", _palette)
	var key := coat.to_html() + mane.to_html()
	if key == _style_tint:
		return
	_style_tint = key
	for pair: Array in _style_sources:
		var tinted: Array[Texture2D] = []
		for tex: Texture2D in pair[1]:
			tinted.append(StyleIconTintScript.tinted(tex, coat, mane, "touches"))
		(pair[0] as SwatchGrid).set_icons(tinted)


## THE CARDS ARE TINTED BY THE MANE COLOUR SHE IS ON, so they read as manes rather than as
## four identical grey buttons with words on them -- called from _build_grids() (before
## _look exists; mane index 0 stands in) and again every time set_mane()/cycle_mane() change
## which mane she is on, so the cards never fall out of step with her actual pick.
##
## A FULL REBUILD, NOT A RECOLOUR IN PLACE. SwatchGrid has no per cell "just change the
## colour" entry point and does not need one for four cards picked a few times a session;
## set_swatches() replaces the Buttons but leaves the grid's own _selected/_highlighted and
## its `picked` connection untouched, so nothing above this has to rewire afterward.
func _retint_mane_style_grid() -> void:
	if _mane_style_grid == null:
		return
	var swatches: Array[Color] = []
	var labels: Array[String] = []
	var mane_index: int = _look.mane if _look != null else 0
	var race: int = _look.race if _look != null else PlayerLookScript.RACE_UNICORN
	var count := PlayerLookScript.style_count(race)
	# PICTURES, NOT NUMBERS (P8 item 37): each style's own baked card
	# (scenes/test/mane_icons.gd), when the cards are there; numbered swatches otherwise.
	# IN HER OWN COLOURS (Fable AAA round 4): the cards are baked in the tint keys and
	# recoloured for her coat and mane (ui/style_icon_tint.gd).
	var coat: Color = _look.colour_of(&"coat", _palette) if _look != null else _palette.coat_at(0)
	var mane: Color = _look.colour_of(&"mane", _palette) if _look != null else _palette.mane_at(mane_index)
	var paths := PackedStringArray()
	for i in count:
		var path := STYLE_ICONS + "mane_%d_%d.png" % [race, i]
		if _is_there(path):
			paths.append(path)
	if _recolor_cards(_mane_style_grid, paths, coat, mane, "styles"):
		_retint_parts()
		return
	var icons: Array[Texture2D] = []
	for path in paths:
		icons.append(StyleIconTintScript.tinted(load(path) as Texture2D, coat, mane, "styles"))
	var pictures := icons.size() == count
	for i in count:
		swatches.append(Color(0.97, 0.94, 0.88) if pictures else mane)
		labels.append("" if pictures else str(i + 1))
	# Two rows deep; the strip scrolls sideways past the last column she can see.
	_mane_style_grid.columns = maxi(1, ceili(float(count) / 2.0)) if pictures else 7
	_mane_style_grid.set_swatches(swatches, labels)
	if not pictures:
		icons.clear()
	_mane_style_grid.set_icons(icons, STYLE_CARD)
	for i in _mane_style_grid.cell_count():
		_mane_style_grid.cell(i).tooltip_text = "Style %d" % (i + 1)
	_retint_parts()


## THE FOUR ABSOLUTE SETTERS THE GRIDS CALL. cycle_*() stays and is now written in terms of
## these: game/scenes/test/creation_test.gd and game/test/test_creation_screen.gd both drive
## the cycles, and this slice does not get to break the gate that proves a swatch on the
## screen lands the colour StockPalette says it should.
func set_coat(index: int) -> void:
	_look.clear_custom(&"coat")
	_look.coat = posmod(index, maxi(1, _palette.coats.size()))
	_restyle()
	_refresh_swatches()
	_retint_mane_style_grid()
	_refresh_swatches()
	react()


func set_mane(index: int) -> void:
	_look.clear_custom(&"mane")
	_look.mane = posmod(index, maxi(1, _palette.manes.size()))
	_restyle()
	_refresh_swatches()
	_retint_mane_style_grid()
	react()


func set_eyes(index: int) -> void:
	_look.clear_custom(&"eyes")
	_look.eyes = posmod(index, maxi(1, _palette.eyes.size()))
	_restyle()
	_refresh_swatches()
	react()


## THE ONE ROW THAT IS NOT A TINT: a different mesh, so the pony on the turntable is rebuilt.
func set_mane_style(index: int) -> void:
	_look.mane_style = posmod(index, PlayerLookScript.style_count(_look.race))
	_build_model()
	_show_streak()
	_restyle()
	_refresh_swatches()
	react()


## Earth pony, pegasus or unicorn: a different set of bodies, so the style resets to the
## first of that kind and the turntable pony is rebuilt.
func set_race(index: int) -> void:
	_look.race = clampi(index, PlayerLookScript.RACE_EARTH, PlayerLookScript.RACE_UNICORN)
	_look.mane_style = 0
	_retint_mane_style_grid()
	_retint_presets()
	_build_model()
	_restyle()
	_refresh_swatches()
	_retint_mane_style_grid()
	_refresh_swatches()
	react()


## FILLY, MARE OR STALLION, right under what kind of pony she is (PlayerLook.BODIES).
var _form_grid: SwatchGrid = null


func _stand_form_grid() -> void:
	_form_grid = SwatchGridScript.new() as SwatchGrid
	_form_grid.name = "FormGrid"
	_form_grid.columns = 3
	_form_grid.add_theme_constant_override(&"h_separation", _race_grid.get_theme_constant(&"h_separation"))
	_race_grid.add_sibling(_form_grid)
	_form_grid.set_swatches([Color(1.0, 0.82, 0.88), Color(0.98, 0.9, 0.68), Color(0.76, 0.88, 0.84)] as Array[Color],
		PlayerLookScript.BODY_LABELS)
	# (Low enough that the page still fits its sheet.)
	for i in _form_grid.cell_count():
		_form_grid.cell(i).custom_minimum_size = Vector2(_race_grid.cell(0).custom_minimum_size.x, 40.0)
	_form_grid.picked.connect(set_body)


func set_body(index: int) -> void:
	_look.body = clampi(index, PlayerLookScript.AS_WAS, PlayerLookScript.STALLION)
	_build_model()
	_restyle()
	_refresh_swatches()
	react()


## -1 is "same as the mane".
func set_mane2(index: int) -> void:
	_look.clear_custom(&"mane2")
	_look.mane2 = clampi(index, -1, _palette.manes.size() - 1)
	_restyle()
	_refresh_swatches()
	react()


func set_tail(index: int) -> void:
	_look.clear_custom(&"tail")
	_look.tail = clampi(index, -1, _palette.manes.size() - 1)
	_retint_parts()
	_restyle()
	_refresh_swatches()
	react()


func set_marking(index: int) -> void:
	_look.marking = clampi(index, PonyLookScript.Marking.NONE, PonyLookScript.Marking.DAPPLES)
	_restyle()
	_refresh_swatches()
	react()


## -1 is white.
func set_marking_colour(index: int) -> void:
	_look.clear_custom(&"marking")
	_look.marking_colour = clampi(index, -1, _palette.coats.size() - 1)
	_restyle()
	_refresh_swatches()
	react()


func set_eye_shape(index: int) -> void:
	_look.eye_shape = clampi(index, PonyLookScript.EyeShape.ROUND, PonyLookScript.EyeShape.SLEEPY)
	_restyle()
	_refresh_swatches()
	react()


## -1 is nothing.
func set_accessory(index: int) -> void:
	_look.accessory = clampi(index, -1, AccessoriesScript.count() - 1)
	_restyle()
	_refresh_swatches()
	react()


func cycle_coat(step: int) -> void:
	set_coat(_look.coat + step)


func cycle_mane(step: int) -> void:
	set_mane(_look.mane + step)


func cycle_eyes(step: int) -> void:
	set_eyes(_look.eyes + step)


func cycle_mane_style(step: int) -> void:
	set_mane_style(_look.mane_style + step)


func stamp(id: int) -> void:
	_canvas.stamp(id)


## How many inks the row offers.
static func ink_count() -> int:
	return INK_NAMES.size()


## Ink `index`'s colour. Wraps, like every StockPalette row does and for the same reason: an
## off by one in a caller produces the wrong ink rather than an out of range read.
static func ink_at(index: int) -> Color:
	if INK_COLOURS.is_empty():
		return Color.BLACK
	return INK_COLOURS[posmod(index, INK_COLOURS.size())]


## Ink `index`'s name, as the button says it and as drawn_lines() reports it.
static func ink_name(index: int) -> String:
	if INK_NAMES.is_empty():
		return ""
	return INK_NAMES[posmod(index, INK_NAMES.size())]


## PICK AN INK. Everything the ink buttons do, and the one call anything else needs: the
## canvas holds the colour (and turns the eraser off when it takes one), this only chooses
## which and keeps the swatch in step.
func set_ink(index: int) -> void:
	_canvas.set_colour(ink_at(index))
	_ink_index = posmod(index, maxi(1, ink_count()))
	if _ink_swatch != null:
		_ink_swatch.color = ink_at(index)
	_style_inks()
	_refresh_pots()
	if _canvas != null:
		_style_tools()


## Take the look as it stands and hand it over. Returns whether anything happened; a second
## call does nothing, so a double click on the button cannot start two ranches.
func confirm() -> bool:
	if not _open:
		return false
	if _popover != null:
		_popover.close()  # a hex code still being typed counts
	_sync_mark()
	set_name_text(_name_box.text)
	_open = false
	_cards_wait = 0.0
	_repaint = false
	visible = false
	_backdrop_only = false
	_stage_view(false)
	get_tree().paused = false
	confirmed.emit(_look)
	return true


## Every string this screen draws, for the copy rule test.
func drawn_lines() -> Array[String]:
	var lines: Array[String] = [TITLE, NAME_LABEL, COAT_LABEL, MANE_LABEL, MANE_STYLE_LABEL,
		EYES_LABEL, MARK_LABEL, CONFIRM_LABEL, HINT, STEP_LOOK_LABEL, STEP_MARK_LABEL,
		STEP_HAIR_LABEL, RACE_LABEL, MANE2_LABEL, TAIL_LABEL, SAME_AS_MANE, STEP_STYLE_LABEL,
		MARKING_LABEL, MARKING_COLOUR_LABEL, EYE_SHAPE_LABEL, WEAR_LABEL, NAME_PLACEHOLDER]
	lines.append_array(LEGEND_WORDS)
	for i in StockPaletteScript.mane_style_count():
		lines.append(StockPaletteScript.mane_style_label(i))
	for id: int in MarkStampsScript.ids():
		lines.append(MarkStampsScript.stamp_name(id))
	# The ink buttons say these, so the copy rule applies to them like everything else.
	for ink: String in INK_NAMES:
		lines.append(ink)
	return lines


func step() -> int:
	return _step


## TWO STEPS, NOT ONE WALL OF CONTROLS. The old screen put a name box, four rows of steppers,
## a canvas, six inks, six stamps, four brushes and four buttons on one column, and the owner
## read that as cheap. Meeting the pony is one job; drawing her mark is another.
func set_step(value: int) -> void:
	if _cards_wait > 0.0:
		_settle_cards()
	_step = clampi(value, Step.LOOK, Step.STYLE)
	_lock_panel_width()
	_show_step_nodes(_step)
	_show_streak()
	var col := get_node_or_null(^"Layout/Panel/Margin/Column") as VBoxContainer
	if col != null:
		col.add_theme_constant_override(&"separation", HAIR_GAP if _step in [Step.HAIR, Step.LOOK] else STEP_GAP)
	_style_steps()
	if _step == Step.STYLE:
		_tint_style_cards()
	MenuStyleScript.tick_page()
	# THE CURSOR MOVES WITH THE STEP. The two steps do not share a region list (MARK has no
	# name field or colour grids; LOOK has no ink/stamp/tool/action rows), so a cursor left
	# on the last step's region index would either point at a hidden control or an unrelated
	# one now sitting at that index.
	_enter_kb_region(0)


## Which of the column's rows each step shows.
static func _step_nodes() -> Dictionary:
	return {
		Step.LOOK: ["NameBox", "RaceLabel", "RaceGrid", "FormGrid", "CoatLabel", "CoatGrid",
			"EyesLabel", "EyesGrid", "PresetLabel", "PresetGrid"],
		Step.HAIR: ["ManeStyleLabel", "ManePartScroll", "ManeLabel", "ManeGrid", "Mane2Label",
			"Mane2Grid", "TailStyleLabel", "TailPartScroll", "TailLabel", "TailGrid"],
		Step.MARK: ["MarkCanvas", "Legend", "InkRow", "TalentLabel", "TalentGrid",
			"ShapeGrid", "ToolRow", "ActionRow"],
		Step.STYLE: ["BodyLabel", "BodyRow", "MarkingLabel", "MarkingGrid", "MarkingColourLabel", "MarkingColourGrid",
			"EyeShapeLabel", "EyeShapeGrid", "WearLabel", "WearGrid"],
	}


func _show_step_nodes(which: int) -> void:
	var shown := _step_nodes()
	for step: int in shown:
		for n: String in shown[step]:
			var node := get_node_or_null(NodePath("Layout/Panel/Margin/Column/" + n)) as Control
			if node != null:
				node.visible = step == which


## ONE SHEET WIDTH FOR EVERY STEP (Fable AAA round 3, #9: the turntable ended at a different x
## on the cutie mark step, whose ink row is wider than the rest, so the stage jumped between
## tabs). The sheet is measured once with each step's rows shown and held at the widest.
var _panel_width := 0.0


func _lock_panel_width() -> void:
	var panel := get_node_or_null(^"Layout/Panel") as Control
	if panel == null:
		return
	if _panel_width <= 0.0:
		for step: int in _step_nodes():
			_show_step_nodes(step)
			_panel_width = maxf(_panel_width, panel.get_combined_minimum_size().x)
	panel.custom_minimum_size.x = maxf(panel.custom_minimum_size.x, _panel_width)


const STEP_PLUM := MenuStyleScript.PILL_PLUM
const STEP_CREAM := MenuStyleScript.PILL_CREAM


## THE STEPS ARE A TAB STRIP (owner, 2026-11-09: the kit's pill, squeezed under its own corner
## size, folded its ends over the words, and nothing said which step she was on): the step she
## is on is filled plum with cream words, the rest are the paper pill.
static func _step_box(fill: Color, edge: Color) -> StyleBoxFlat:
	return MenuStyleScript.pill_box(fill, edge)


func _style_steps() -> void:
	var on := _step_box(STEP_PLUM, STEP_PLUM.darkened(0.3))
	var off := _step_box(STEP_CREAM, STEP_PLUM.lerp(STEP_CREAM, 0.35))
	var lit := _step_box(STEP_CREAM, MenuStyleScript.COLOR_TAB_ON.darkened(0.15))
	for pair: Array in [[^"StepLook", Step.LOOK], [^"StepHair", Step.HAIR],
			[^"StepMark", Step.MARK], [^"StepStyle", Step.STYLE]]:
		var b := get_node_or_null(NodePath("Layout/Panel/Margin/Column/StepRow/" + String(pair[0]))) as Button
		if b == null:
			continue
		var picked: bool = int(pair[1]) == _step
		b.add_theme_stylebox_override(&"normal", on if picked else off)
		b.add_theme_stylebox_override(&"hover", on if picked else lit)
		b.add_theme_stylebox_override(&"pressed", on)
		b.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
		var ink: Color = STEP_CREAM if picked else MenuStyleScript.COLOR_INK
		for slot: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color",
				&"font_focus_color", &"font_hover_pressed_color"]:
			b.add_theme_color_override(slot, ink)
		b.add_theme_font_override(&"font", MenuStyleScript.title_font())
		b.add_theme_font_size_override(&"font_size", MenuStyle.font_px(19))
		b.add_theme_constant_override(&"outline_size", 0)
		b.custom_minimum_size.y = 44.0


## Which step a step-row button opens, or -1 for any other button.
func _step_of(b: Button) -> int:
	var names := {&"StepLook": Step.LOOK, &"StepHair": Step.HAIR, &"StepMark": Step.MARK,
		&"StepStyle": Step.STYLE}
	return int(names.get(b.name, -1))


func _wire_steps() -> void:
	for pair: Array in [[^"Layout/Panel/Margin/Column/StepRow/StepLook", Step.LOOK,
			STEP_LOOK_LABEL],
			[^"Layout/Panel/Margin/Column/StepRow/StepHair", Step.HAIR, STEP_HAIR_LABEL],
			[^"Layout/Panel/Margin/Column/StepRow/StepStyle", Step.STYLE, STEP_STYLE_LABEL],
			[^"Layout/Panel/Margin/Column/StepRow/StepMark", Step.MARK, STEP_MARK_LABEL]]:
		var button := get_node_or_null(pair[0] as NodePath) as Button
		if button == null:
			continue
		button.text = String(pair[2])
		button.focus_mode = Control.FOCUS_NONE
		var target: int = int(pair[1])
		button.pressed.connect(func() -> void: set_step(target))


# --- the keyboard's own cursor -----------------------------------------------------------
##
## CHARACTER CREATION IS FINISHABLE WITH ZERO MOUSE. Every Button on this screen, and every
## SwatchGrid cell, sets FOCUS_NONE (see swatch_grid.gd's own class comment); this section
## is the compensating cursor that FOCUS_NONE always implies is somebody else's job to
## build, the same way build_menu.gd's move_selection()/confirm() are. It never invents an
## action a mouse click could not already reach -- every branch below ends in either
## `.pressed.emit()` on a Button this file already wired, or `_name_box.grab_focus()`.

func _regions() -> Array[StringName]:
	match _step:
		Step.MARK:
			return MARK_REGIONS
		Step.HAIR:
			return HAIR_REGIONS
		Step.STYLE:
			return STYLE_REGIONS
	return LOOK_REGIONS


func _region_grid(region: StringName) -> SwatchGrid:
	match region:
		&"coat":
			return _coat_grid
		&"mane":
			return _mane_grid
		&"eyes":
			return _eyes_grid
		&"race":
			return _race_grid
		&"form":
			return _form_grid
		&"mane2":
			return _mane2_grid
		&"tail":
			return _tail_grid
		&"marking":
			return _marking_grid
		&"marking_colour":
			return _marking_colour_grid
		&"eye_shape":
			return _eye_shape_grid
		&"wear":
			return _wear_grid
		&"mane_style":
			return _mane_style_grid
		&"preset":
			return _preset_grid
	return null


## Every BaseButton `region` offers the cursor, in the order the cursor visits them. A grid
## region's buttons are its cells, read straight off the SwatchGrid so this never keeps a
## second list a rebuilt grid (see _retint_mane_style_grid()) could fall out of step with.
func _region_buttons(region: StringName) -> Array[BaseButton]:
	var grid := _region_grid(region)
	if grid != null:
		var cells: Array[BaseButton] = []
		for i in grid.cell_count():
			cells.append(grid.cell(i))
		return cells
	var paths: Array[NodePath] = []
	match region:
		&"step":
			paths = [^"Layout/Panel/Margin/Column/StepRow/StepLook",
				^"Layout/Panel/Margin/Column/StepRow/StepHair",
				^"Layout/Panel/Margin/Column/StepRow/StepMark",
				^"Layout/Panel/Margin/Column/StepRow/StepStyle"]
		&"ink":
			for i in ink_count():
				paths.append(NodePath("Layout/Panel/Margin/Column/InkRow/Ink%d" % i))
		&"stamp":
			for id: int in MarkStampsScript.ids():
				paths.append(NodePath("Layout/Panel/Margin/Column/StampRow/Stamp%d" % id))
		&"tool":
			for radius: int in MarkPaintScript.BRUSHES:
				paths.append(NodePath("Layout/Panel/Margin/Column/ToolRow/Brush%d" % radius))
			paths.append(^"Layout/Panel/Margin/Column/ToolRow/Eraser")
		&"action":
			paths = [^"Layout/Panel/Margin/Column/ActionRow/Undo",
				^"Layout/Panel/Margin/Column/ActionRow/Clear"]
		&"confirm":
			paths = [^"Layout/Panel/Margin/Column/Confirm"]
	var out: Array[BaseButton] = []
	for path: NodePath in paths:
		var button := get_node_or_null(path) as BaseButton
		if button != null:
			out.append(button)
	return out


## A grid's own column count for a grid region; the region's whole button count for a row
## (StepRow, InkRow, and the rest are all one row wide), which is what makes ui_up/ui_down a
## no-op on a row region: posmod(index +/- count, count) always answers index back.
func _region_columns(region: StringName) -> int:
	var grid := _region_grid(region)
	if grid != null:
		return maxi(1, grid.columns)
	return maxi(1, _region_buttons(region).size())


## Which region the cursor is on ("name", "step", "coat", ...; see LOOK_REGIONS/MARK_REGIONS).
func kb_region() -> StringName:
	var regions := _regions()
	if _kb_region < 0 or _kb_region >= regions.size():
		return &""
	return regions[_kb_region]


## Which item inside that region the cursor is on.
func kb_item() -> int:
	return _kb_item


## Whether the name field currently holds real engine keyboard focus. Typing in it is the
## one thing on this screen that is NOT driven through a Button; a test that wants to prove
## the cursor never steals a letter checks this rather than reading LineEdit internals.
func is_editing_name() -> bool:
	return _name_box != null and _name_box.has_focus()


## ESCAPE, WHILE TYPING. Hands the highlight back to the name region without touching what
## she has typed so far -- the same "give up the field, keep the cursor here" contract the
## coordinator's ruling asked for. A no-op if nothing has focus, so a stray call is cheap.
func release_name_edit() -> void:
	if _name_box != null:
		_name_box.release_focus()


## TAB / SHIFT+TAB. Move to the region `delta` steps away (wraps), and put the item cursor
## somewhere sensible inside it: a grid's own current pick, so pressing Enter right after
## switching in re-confirms what she already chose rather than landing on cell zero.
func switch_region(delta: int) -> void:
	if is_editing_name():
		return
	var regions := _regions()
	if regions.is_empty():
		return
	_enter_kb_region(_kb_region + delta)


func _enter_kb_region(index: int) -> void:
	var regions := _regions()
	if regions.is_empty():
		_kb_region = 0
		_kb_item = 0
		_apply_kb_highlight()
		return
	_kb_region = posmod(index, regions.size())
	var grid := _region_grid(regions[_kb_region])
	_kb_item = grid.selected() if grid != null and grid.cell_count() > 0 else 0
	_apply_kb_highlight()


## THE ARROW KEYS. `delta` is +/-1 from ui_left/ui_right, or +/- the region's own column
## count from ui_up/ui_down -- see _unhandled_input(). The name region has no items to move
## across (there is exactly one field, and Enter is how she gets into it), so this is a
## deliberate no-op there rather than a special case the caller has to know about.
func move_highlight(delta: int) -> void:
	if is_editing_name():
		return
	var region := kb_region()
	if region == &"" or region == &"name":
		return
	var buttons := _region_buttons(region)
	if buttons.is_empty():
		return
	_kb_item = posmod(_kb_item + delta, buttons.size())
	_apply_kb_highlight()
	# M12, final-review.md M4: THE STANDARD MenuStyle TICKS. Every other screen ticks on
	# hover-move, on confirm and on a step switch (set_step() already does, above); this
	# screen shipped silent on the two the arrow keys and Enter drive.
	MenuStyleScript.tick_move()


## ENTER. Presses whatever the cursor is on -- literally: `.pressed.emit()` on the same
## Button a click would fire, which is what lets every region below reuse the wiring
## _wire_controls()/_wire_steps()/_build_grids() already built rather than duplicating it.
## The name region is the one exception, because there is no Button behind it to press.
func activate_highlight() -> void:
	if is_editing_name():
		return
	var region := kb_region()
	if region == &"name":
		_name_box.grab_focus()
		_apply_kb_highlight()
		MenuStyleScript.tick_confirm()
		return
	# M12, final-review.md M4: TICK_CONFIRM(), NOT ON THE STEP REGION. set_step() already
	# ticks tick_page() (every other menu's own "a page turned inside a panel that was
	# already open" tick), and ticking here too would make one Enter press fire two sounds --
	# the same double tick casino_menu.gd's own confirm() takes care not to make on the rows
	# that open a table, which already ticks tick_open() on its own.
	if region != &"step":
		MenuStyleScript.tick_confirm()
	var buttons := _region_buttons(region)
	if _kb_item >= 0 and _kb_item < buttons.size():
		buttons[_kb_item].pressed.emit()


## REDRAW THE CURSOR. Clears whatever was highlighted before (a grid's border, a button's
## override, or the name field's) and marks the new one -- at most one Control is ever
## highlighted at a time, so clearing is always exactly the three lines below rather than a
## walk over every region hunting for a stale mark.
func _apply_kb_highlight() -> void:
	if _kb_grid != null:
		_kb_grid.set_highlighted(-1)
		_kb_grid = null
	if _kb_button != null:
		# Back to the button's own face (a paper pill, a pot, a tool), not the theme's.
		# Only if nothing restyled it meanwhile (a step tab is restyled when the step turns).
		if _kb_button.get_theme_stylebox(&"normal") == _kb_cursor_box:
			if _kb_saved_box != null:
				_kb_button.add_theme_stylebox_override(&"normal", _kb_saved_box)
			else:
				_kb_button.remove_theme_stylebox_override(&"normal")
		_kb_button = null
		_kb_saved_box = null
	if _kb_on_name and _name_box != null:
		_name_box.add_theme_stylebox_override(&"normal", plaque_box(false))
	_kb_on_name = false
	if not _open:
		return
	var region := kb_region()
	if region == &"name":
		if _name_box != null and not _name_box.has_focus():
			_name_box.add_theme_stylebox_override(&"normal", plaque_box(true))
			_kb_on_name = true
		return
	var grid := _region_grid(region)
	if grid != null:
		grid.set_highlighted(_kb_item)
		_kb_grid = grid
		return
	var buttons := _region_buttons(region)
	if _kb_item >= 0 and _kb_item < buttons.size():
		# The cursor's mark is the button's own pill with a gold edge, never the kit's textured
		# pill: squeezed onto a 44 px step tab, that one folded into a stray gold half-ring
		# under "Your pony" (Fable AAA round 2).
		var b := buttons[_kb_item]
		var fill := MenuStyleScript.PILL_PLUM if _step_of(b) == _step else MenuStyleScript.PILL_CREAM
		_kb_saved_box = b.get_theme_stylebox(&"normal") \
			if b.has_theme_stylebox_override(&"normal") else null
		_kb_cursor_box = MenuStyleScript.pill_box(fill, MenuStyleScript.COLOR_TAB_ON.darkened(0.15))
		b.add_theme_stylebox_override(&"normal", _kb_cursor_box)
		_kb_button = b


## THE VEIL, RAISED BEFORE THE WORLD HAS FINISHED BUILDING. Acceptance item 1: "New save: no
## frame of raw world". game/world/ranch.gd calls this at the top of its boot, long before
## open(); the sky goes up and the ranch builds behind it, invisibly.
##
## THE TREE IS NOT PAUSED HERE. Boot awaits physics frames (the warmup, the settle, the pen
## containment probe), and a paused tree never delivers one, so pausing here would hang the
## boot at the veil. open() pauses, exactly as it always has.
func raise_backdrop() -> void:
	visible = true
	_backdrop_only = true
	# THE VEIL IS NOT AN OPEN SCREEN. Raising it says nothing about a look, builds no model
	# and pauses nothing; whatever state _open was already in, this call puts the screen
	# back to "not opened yet" so is_open() answers honestly until open() actually runs.
	_open = false
	if _layout != null:
		_layout.visible = false
	if _backdrop != null:
		_backdrop.visible = true


func backdrop_only() -> bool:
	return _backdrop_only


## DRAG TO ROTATE, ON TOP OF THE AUTO SPIN. The pony keeps turning on her own so a player who
## touches nothing still sees both flanks and both cutie marks; a hand on her stops that for a
## couple of seconds so she can be held still and looked at.
func _on_stage_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion == null or _turntable == null:
		return
	if (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
		return
	_turntable.rotate_y(-motion.relative.x * DRAG_RADIANS_PER_PIXEL)
	_drag_rest = AUTOSPIN_RESUME_SECONDS
	if _viewport != null:
		_viewport.accept_event()


func _sync_mark() -> void:
	_look.set_mark(_canvas.image())
	if _model != null:
		CutieMarkScript.apply(_model, _look.mark())
	if _step == Step.MARK:
		show_flank()


## THE MARK, LIVE, WHERE SHE WEARS IT (Fable AAA round 3, #6): while she draws or stamps, the
## turntable swings to the nearer flank and holds there, so the mark is seen on the pony as it
## is made; the auto spin picks up again a few seconds after she stops.
const FLANK_HOLD_SECONDS := 4.0
var _flank_tween: Tween = null


func show_flank() -> void:
	if _turntable == null or not is_inside_tree():
		return
	var yaw: float = wrapf(_turntable.rotation.y, -PI, PI)
	# At 0 she faces the lens; a quarter turn either way shows a flank, and both
	# wear the mark.
	var target: float = PI * 0.5 if yaw >= 0.0 else -PI * 0.5
	_drag_rest = FLANK_HOLD_SECONDS
	if absf(target - yaw) < 0.02:
		return
	_turntable.rotation.y = yaw
	if _flank_tween != null and _flank_tween.is_valid():
		_flank_tween.kill()
	_flank_tween = create_tween()
	_flank_tween.tween_property(_turntable, ^"rotation:y", target, 0.4) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## THE STAGE IS THE BOUTIQUE (Fable AAA round 4: the grassy hillock under a gradient sky read
## as "a flat green plane with a lone fence"): ui/boutique_stage.gd builds the show's Carousel
## Boutique round the turntable, and the room's own warm air replaces the dawn sky.
const BoutiqueStageScript := preload("res://ui/boutique_stage.gd")
const ROOM_AIR := Color(0.30, 0.20, 0.34)


func _stand_stage() -> void:
	if _turntable == null:
		return
	var stage: Node3D = BoutiqueStageScript.new()
	stage.name = "Stage"
	_turntable.get_parent().add_child(stage)
	stage.position = _turntable.position
	var world := _turntable.get_parent().get_node_or_null(^"WorldEnvironment") as WorldEnvironment
	if world != null and world.environment != null:
		var env := world.environment.duplicate() as Environment
		env.background_mode = Environment.BG_COLOR
		env.background_color = ROOM_AIR
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(1.0, 0.92, 0.94)
		# THE COAT ON THE STAGE IS THE COAT YOU PICKED: no film curve, and lights that add up to
		# one on her (within 0.03 a channel, stage_light_probe.gd). The room has its own lamps.
		env.ambient_light_energy = 0.2
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		env.tonemap_exposure = 1.0
		world.environment = env
	var key := _turntable.get_parent().get_node_or_null(^"DirectionalLight3D") as DirectionalLight3D
	if key != null:
		key.light_energy = 0.25


## THE STREAK ROW ONLY WHERE THERE IS A STREAK (PT11; playtest 2026-11-05: "mane streak is
## visible always when its like never used"): shown on the hair step for a mane style whose
## donor carries second-colour locks, hidden otherwise.
func _show_streak() -> void:
	var on := _step == Step.HAIR and style_has_streak()
	for n: String in ["Mane2Label", "Mane2Grid"]:
		var node := get_node_or_null(NodePath("Layout/Panel/Margin/Column/" + n)) as Control
		if node != null:
			node.visible = on


func style_has_streak() -> bool:
	# The mane she wears, which may be another model's (N2), and the few tails with streaks.
	if worn_part(&"tail") in DonorTableScript.HAIR_STREAKED:
		return true
	var entry: Dictionary = DonorTableScript.load_table().part_row(worn_part(&"mane"))
	return not (entry.get("mane2", PackedStringArray()) as PackedStringArray).is_empty()


## SURPRISE ME (PT11; playtest 2026-11-05: "maybe random on pony creation?"): a whole new pony,
## kind, coat, eyes, mane style and colours, and a generated cutie mark; her name is kept.
func surprise(seed_value: int = -1) -> void:
	var r: Dictionary = PonySurpriseScript.roll(seed_value, _palette.coats.size(),
		_palette.manes.size(), _palette.eyes.size(), ink_count())
	_look.custom.clear()
	_look.race = int(r.race)
	_look.mane_style = int(r.mane_style)
	_look.coat = int(r.coat)
	_look.mane = int(r.mane)
	_look.eyes = int(r.eyes)
	_look.mane2 = int(r.mane2)
	_look.tail = int(r.tail)
	_motif = int(r.motif)
	set_ink(int(r.ink))
	use_talent(StringName(r.talent))
	_build_model()
	_retint_mane_style_grid()
	_restyle()
	_refresh_swatches()
	_show_streak()
	if _step == Step.STYLE:
		_tint_style_cards()
	react()


## A GALLERY OF REAL MARKS TO START FROM (PT11; playtest 2026-11-05: "cutie mark creation has to
## be better"). The 24 talents the valley's own ponies Bloom into (MarkComposer), drawn in her
## chosen ink with a gold accent, alone, in a pair or in three: click one and it lands on the
## canvas, ready to draw over.
var _motif := 0
var _talent_buttons: Array[Button] = []
var _shape_buttons: Array[Button] = []
const ACCENT := Color(1.0, 0.86, 0.42)
const TALENT_THUMB := 52


## A STAMP IS A LITTLE COLOURED TILE (Fable AAA round 3, #6: "black Unicode-style
## silhouettes"). Each symbol is shown in its own colours (MarkComposer.PALETTE) on a cream
## tile with a soft plum rim that turns gold under the pointer, and lands on the mark in those
## colours; an ink recolours it after.
static func _stamp_tile_box(state: StringName) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1.0, 0.98, 0.93) if state == &"normal" else Color(1.0, 0.94, 0.78)
	box.border_color = MenuStyleScript.PILL_PLUM.lerp(MenuStyleScript.PILL_CREAM, 0.55)
	if state == &"hover":
		box.border_color = MenuStyleScript.COLOR_TAB_ON.darkened(0.12)
	elif state == &"pressed":
		box.border_color = MenuStyleScript.PILL_PLUM
	box.set_border_width_all(2)
	box.border_width_bottom = 2 if state == &"pressed" else 4
	box.set_corner_radius_all(12)
	box.set_content_margin_all(4.0)
	box.anti_aliasing = true
	return box


func _stamp_tile(node_name: String, tip: String, kind: StringName) -> Button:
	var b := Button.new()
	b.name = node_name
	b.custom_minimum_size = Vector2(TALENT_THUMB, TALENT_THUMB)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		b.add_theme_stylebox_override(state,
			_stamp_tile_box(&"pressed" if state == &"hover_pressed" else state))
	b.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	var st: Dictionary = MarkLayoutScript.new_stamp(kind, Color.WHITE, Color.WHITE)
	var colours: Array = MarkLayoutScript.palette(kind)
	st.a = colours[0]
	st.b = colours[1]
	st.scale = 0.92
	b.icon = ImageTexture.create_from_image(MarkLayoutScript.compose([st], 96))
	# STAMPED, NOT PASTED (PS7 item 3): the symbol lands as a stamp she can move, size, turn
	# and recolour, over whatever she has drawn.
	b.pressed.connect(func() -> void: stamp_symbol(kind))
	return b


func _build_talent_gallery() -> void:
	var column := get_node_or_null(^"Layout/Panel/Margin/Column") as VBoxContainer
	var stamps := get_node_or_null(^"Layout/Panel/Margin/Column/StampRow") as Control
	if column == null or stamps == null:
		return
	var label := Label.new()
	label.name = "TalentLabel"
	label.text = "Stamp a symbol, up to six"
	MenuStyleScript.style_label(label, 20, MenuStyleScript.COLOR_INK)
	column.add_child(label)
	column.move_child(label, stamps.get_index())
	var grid := GridContainer.new()
	grid.name = "TalentGrid"
	grid.columns = 12
	grid.add_theme_constant_override(&"h_separation", 5)
	grid.add_theme_constant_override(&"v_separation", 5)
	column.add_child(grid)
	column.move_child(grid, stamps.get_index())
	for t: StringName in MarkComposerScript.talent_ids():
		var b := _stamp_tile("Talent_" + String(t), MarkComposerScript.talent_name(t),
			StringName("talent:" + String(t)))
		grid.add_child(b)
		_talent_buttons.append(b)
	# THE EQUESTRIAN SYMBOLS beside the talents (MarkLayout.SHAPES): a horseshoe, a sparkle,
	# balloons, a crown and the rest. The old one, pair and three arrangements and the six
	# whole-canvas stamps are gone: a stamp is placed by hand now.
	var shapes := GridContainer.new()
	shapes.name = "ShapeGrid"
	shapes.columns = 12
	shapes.add_theme_constant_override(&"h_separation", 5)
	column.add_child(shapes)
	column.move_child(shapes, stamps.get_index())
	for sh: StringName in MarkLayoutScript.SHAPES:
		var b := _stamp_tile("Shape_" + String(sh), String(sh).capitalize(),
			StringName("shape:" + String(sh)))
		shapes.add_child(b)
		_shape_buttons.append(b)
	stamps.visible = false
	var actions := get_node_or_null(^"Layout/Panel/Margin/Column/ActionRow") as HBoxContainer
	if actions != null and actions.get_node_or_null(^"Remove") == null:
		var rm := Button.new()
		rm.name = "Remove"
		rm.text = "Remove stamp"
		rm.focus_mode = Control.FOCUS_NONE
		rm.pressed.connect(func() -> void:
			if _canvas != null:
				_canvas.remove_selected())
		_paper_button(rm)
		actions.add_child(rm)


## Stamp a symbol (a MarkLayout kind) on her mark, in its own colours, selected and ready to
## move.
func stamp_symbol(kind: StringName) -> bool:
	if _canvas == null or not _canvas.add_stamp(kind, MarkLayoutScript.palette(kind)):
		return false
	_sync_mark()
	return true


func use_talent(talent: StringName) -> void:
	var ink: Color = _canvas.get("_colour") if _canvas != null and _canvas.get("_colour") is Color else ink_at(0)
	var img: Image = MarkComposerScript.compose({"talent": talent, "motif": _motif, "a": ink, "b": ACCENT})
	if img == null or _canvas == null:
		return
	var sized := img.duplicate() as Image
	var current: Image = _canvas.image()
	if current != null and sized.get_size() != current.get_size():
		sized.resize(current.get_width(), current.get_height(), Image.INTERPOLATE_BILINEAR)
	_canvas.set_image(sized)
	_sync_mark()


## "This is me" sits at the foot of the sheet, not under whichever step is shortest with a
## third of the page empty below it: a spacer that takes the slack goes in above it.
func _pin_confirm() -> void:
	if _confirm == null or _confirm.get_parent() == null:
		return
	var column := _confirm.get_parent()
	var gap := Control.new()
	gap.name = "ConfirmGap"
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(gap)
	column.move_child(gap, _confirm.get_index())


## THE CANVAS IS HER FLANK (owner's flag on the creator, 2026-11-09; a grey square read as a
## placeholder): a round patch of her own coat, plum-rimmed, so the mark is drawn on what it
## will be worn on.
func _tint_canvas() -> void:
	var backing := _canvas.get_node_or_null(^"Backing") as Panel if _canvas != null else null
	if backing == null or _palette == null or _palette.coats.is_empty():
		return
	var box := StyleBoxFlat.new()
	box.bg_color = _look.colour_of(&"coat", _palette)
	box.border_color = STEP_PLUM
	box.set_border_width_all(3)
	box.set_corner_radius_all(512)
	box.anti_aliasing = true
	backing.add_theme_stylebox_override(&"panel", box)


## A dot of each ink on its button, so the row reads as colours, not six words.
func _dot_inks() -> void:
	for i in INK_COLOURS.size():
		var b := get_node_or_null(NodePath("Layout/Panel/Margin/Column/InkRow/Ink%d" % i)) as Button
		if b == null:
			continue
		var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
		for y in 24:
			for x in 24:
				var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(12, 12))
				if d <= 11.0:
					img.set_pixel(x, y, STEP_PLUM.darkened(0.2) if d > 9.5 else INK_COLOURS[i])
				elif d <= 11.8:
					img.set_pixel(x, y, Color(STEP_PLUM, 11.8 - d))
		b.icon = ImageTexture.create_from_image(img)


## SURPRISE ME LIVES ON HER PICTURE, NOT IN THE STEPS (owner, 2026-11-09: "surprise me being in
## line also reads as another configuration option"). It re-rolls the pony on the stage, so it
## sits on the stage: a gold pill with a sparkle at the foot of the frame, over the grass.
func _build_surprise_button() -> void:
	var stage := get_node_or_null(^"Layout/Stage") as Control
	if stage == null:
		return
	var layer := Control.new()
	layer.name = "StageOverlay"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(layer)
	var b := Button.new()
	b.name = "Surprise"
	b.text = "Surprise me"
	b.focus_mode = Control.FOCUS_NONE
	b.icon = IconSet.texture("sparkler", 48, false)
	b.expand_icon = false
	b.pressed.connect(func() -> void: surprise())
	MenuStyleScript.primary_button(b)
	b.add_theme_font_size_override(&"font_size", MenuStyle.font_px(26))
	b.custom_minimum_size = Vector2(250.0, 60.0)
	layer.add_child(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 28)
	b.grow_horizontal = Control.GROW_DIRECTION_BOTH
	b.grow_vertical = Control.GROW_DIRECTION_BEGIN


func _build_model() -> void:
	if _model != null and is_instance_valid(_model):
		_model.queue_free()
		_model = null
	var registry := PonyRegistryScript.new()
	registry.load_all("res://data/ponies")
	var data: PonyData = registry.by_id(StockPaletteScript.IDS[0])
	if data == null or not ResourceLoader.exists(data.model_path):
		# The assetless checkout (docs/ci.md section 4). The swatches and the canvas still
		# work; there is simply nothing standing on the turntable to look at.
		return
	# The body her paint expects: her race's donor list (PlayerLook.styles_for), never the
	# old four-unicorn list, or past the fourth style the mane names miss and the mane keeps
	# the donor's own texture (owner playtest 2026-10-25, "cant customize my ponies hair").
	var pl: PonyLook = _look.to_pony_look(_palette)
	var donor: StringName = pl.donor
	_model_key = pl.build_key()
	_model = PonyVisualsScript.build(data, DonorTableScript.model_path(donor) if donor != &"" \
		else StockPaletteScript.mane_style_path(_look.mane_style), pl.parts)
	if _model != null:
		_model.rotate_y(PI)
		_turntable.add_child(_model)
		# NO HAIR SPRINGS ON THE TURNTABLE (PT11; playtest 2026-11-05: "spinning the pony makes
		# it bug out", the mane flung spiky and the tail through her): a spin is the stand
		# turning, not her running, and the preview shows her hair as styled.
		for sim: SkeletonModifier3D in _model.find_children("*", "SpringBoneSimulator3D", true, false):
			sim.active = false


func _restyle() -> void:
	_tint_canvas()
	if _model == null:
		return
	var pl: PonyLook = _look.to_pony_look(_palette)
	if pl.build_key() != _model_key:
		_build_model()
		if _model == null:
			return
	# The same paint every pony in the game wears (game/systems/pony_paint.gd).
	PonyPaintScript.apply(_model, pl)
	_model.scale = PonyPaintScript.body_shape(pl)


func _process(delta: float) -> void:
	if not _open or _turntable == null:
		return
	_settle_react(delta)
	_settle_color(delta)
	_color_cards_due()
	if _drag_rest > 0.0:
		_drag_rest -= delta
		return
	_turntable.rotate_y(deg_to_rad(TURN_DEGREES_PER_SECOND) * delta)


# --- human-playable polish, wiring the scene's buttons onto the methods above ------------
##
## NONE OF THIS IS ON THE TESTED CONTRACT. game/test/test_creation_screen.gd drives
## cycle_coat()/cycle_mane()/cycle_eyes()/canvas()/confirm() directly -- see the class
## comment -- so a mouse click just has to reach one of those same public methods. This
## section is what makes Step 9 ("look at her") a screen a person can actually click
## through rather than only a screen a test can drive.

func _wire_controls() -> void:
	for id: int in MarkStampsScript.ids():
		_connect(NodePath("Layout/Panel/Margin/Column/StampRow/Stamp%d" % id),
			func() -> void: stamp(id))

	# The ink row. The buttons' labels are assigned from INK_NAMES here rather than authored
	# a second time in creation_screen.tscn, for the reason the Label block above gives: the
	# .gd consts are the only place any of this screen's text is written.
	for index: int in range(ink_count()):
		var ink := get_node_or_null(
			NodePath("Layout/Panel/Margin/Column/InkRow/Ink%d" % index)) as BaseButton
		if ink == null:
			continue
		if ink is Button:
			(ink as Button).text = ink_name(index)
		ink.pressed.connect(func() -> void: set_ink(index))

	for radius: int in MarkPaintScript.BRUSHES:
		_connect(NodePath("Layout/Panel/Margin/Column/ToolRow/Brush%d" % radius),
			func() -> void: _canvas.set_brush(radius))
	# Toggled rather than pressed: a colour brush pressed while erasing has to be able to
	# turn the eraser back off, and this button is the only control that does.
	_connect(^"Layout/Panel/Margin/Column/ToolRow/Eraser", func() -> void: _canvas.set_eraser(
		not _canvas.is_erasing()))

	_connect(^"Layout/Panel/Margin/Column/ActionRow/Undo", func() -> void: _canvas.undo())
	_connect(^"Layout/Panel/Margin/Column/ActionRow/Clear", func() -> void: _canvas.clear_all())


func _connect(path: NodePath, action: Callable) -> void:
	var button := get_node_or_null(path) as BaseButton
	if button != null:
		button.pressed.connect(action)


## The current pick on each row, shown as the outlined cell in its own grid. The turntable
## already shows the whole pony; this is how a choice reads before the pony has turned round.
func _refresh_swatches() -> void:
	if _coat_grid != null:
		_coat_grid.set_selected(_look.coat)
	if _mane_grid != null:
		_mane_grid.set_selected(_look.mane)
	if _eyes_grid != null:
		_eyes_grid.set_selected(_look.eyes)
	if _mane_style_grid != null:
		_mane_style_grid.set_selected(_look.mane_style)
		_show_style_pick()
	var style_name := get_node_or_null(^"Layout/Panel/Margin/Column/StyleRow/StyleName") as Label
	if style_name != null:
		style_name.text = "Style %d of %d" % [_look.mane_style + 1,
			PlayerLookScript.style_count(_look.race)]
	if _race_grid != null:
		_race_grid.set_selected(_look.race)
	if _form_grid != null:
		if _look.body >= 0:
			_form_grid.set_selected(_look.body)
		else:
			_form_grid.clear_selection()
	if _mane2_grid != null:
		_mane2_grid.set_selected(_look.mane2 + 1)
	if _tail_grid != null:
		_tail_grid.set_selected(_look.tail + 1)
	if _marking_grid != null:
		_marking_grid.set_selected(_look.marking)
	if _marking_colour_grid != null:
		_marking_colour_grid.set_selected(_look.marking_colour + 1)
	if _eye_shape_grid != null:
		_eye_shape_grid.set_selected(_look.eye_shape)
	if _wear_grid != null:
		_wear_grid.set_selected(_look.accessory + 1)
	_refresh_pots()
	_refresh_parts()
	_refresh_body()

# --- the boutique's dressing (Fable AAA round 4) ---------------------------------------------
##
## THE CREATOR WAS "A WEB FORM" (creator 4/10: a plain name field, square swatch grids, "Style
## 1 of 9" with arrows, a paragraph of help, brush sizes as "1 2 4 8"). Each of those is
## dressed here, after the scene's nodes are built and wired, so every tested method and every
## keyboard region keeps its wire: the name is a gold-rimmed plaque, the colours are round pots,
## the mane styles are a strip of pictures of each style in her own colours, the help is four
## pictures with a word each (the full sentence stays as the canvas's tooltip), the inks are
## pots, the brushes are dots of their size, and the tools carry their pictures.

const NAME_PLACEHOLDER := "Name your pony"
const LEGEND: Array = [["tool_draw", "Draw"], ["tool_move", "Move"], ["tool_size", "Size"],
	["tool_turn", "Turn"]]
const LEGEND_WORDS: Array[String] = ["Draw", "Move", "Size", "Turn"]
const STYLE_CARD := Vector2(92.0, 92.0)
## Brush radius (MarkPaint.BRUSHES) to the dot drawn on its button, in pixels across.
const BRUSH_DOTS := {1: 6, 2: 11, 4: 17, 8: 26}
const POT_PX := 44
const TOOL_ICON_PX := 34

var _ink_index := 0
var _brush_px := 0


func _dress_round4() -> void:
	# The step tab already says "Your cutie mark": its line went to make room for a bigger canvas.
	if _mark_label != null:
		_mark_label.visible = false
	_plaque_name()
	_mane_style_strip()
	_part_strips()
	_body_sliders()
	_legend()
	_pot_inks()
	_dot_brushes()
	_icon_actions()
	for g: SwatchGrid in [_coat_grid, _mane_grid, _eyes_grid, _mane2_grid, _tail_grid,
			_marking_colour_grid]:
		if g != null:
			g.set_round(true)
	_add_pots()


## The name on a plaque: cream, a gold rim, her name large and centred in the title face.
static func plaque_box(lit: bool) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(1.0, 0.97, 0.90)
	b.border_color = MenuStyleScript.COLOR_TAB_ON.darkened(0.1) if lit \
		else Color(0.86, 0.66, 0.30)
	b.set_border_width_all(4 if lit else 3)
	b.border_width_bottom = 6
	b.set_corner_radius_all(30)
	b.content_margin_left = 26.0
	b.content_margin_right = 26.0
	b.content_margin_top = 8.0
	b.content_margin_bottom = 10.0
	b.shadow_color = Color(0.36, 0.16, 0.42, 0.25)
	b.shadow_size = 6
	b.shadow_offset = Vector2(0.0, 3.0)
	b.anti_aliasing = true
	return b


func _plaque_name() -> void:
	if _name_box == null:
		return
	_name_box.placeholder_text = NAME_PLACEHOLDER
	_name_box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_box.add_theme_font_override(&"font", MenuStyleScript.title_font())
	_name_box.add_theme_font_size_override(&"font_size", MenuStyle.font_px(30))
	_name_box.add_theme_color_override(&"font_color", STEP_PLUM)
	_name_box.add_theme_color_override(&"font_placeholder_color", Color(STEP_PLUM, 0.45))
	_name_box.add_theme_color_override(&"caret_color", STEP_PLUM)
	_name_box.custom_minimum_size.y = 66.0
	_name_box.add_theme_stylebox_override(&"normal", plaque_box(false))
	_name_box.add_theme_stylebox_override(&"focus", plaque_box(true))
	_name_box.add_theme_stylebox_override(&"read_only", plaque_box(false))
	if _name_label != null:
		_name_label.visible = false


## The mane styles as a strip of pictures, two rows deep, scrolling sideways.
func _mane_style_strip() -> void:
	var col := get_node_or_null(^"Layout/Panel/Margin/Column") as VBoxContainer
	if col == null or _mane_style_grid == null:
		return
	var scroll := ScrollContainer.new()
	scroll.name = "ManeStyleScroll"
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.custom_minimum_size = Vector2(0.0, STYLE_CARD.y * 2.0 + 30.0)
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	col.add_child(scroll)
	col.move_child(scroll, _mane_style_grid.get_index())
	_mane_style_grid.reparent(scroll)
	_mane_style_grid.visible = true
	_mane_style_grid.add_theme_constant_override(&"h_separation", 8)
	_mane_style_grid.add_theme_constant_override(&"v_separation", 8)
	var bar := scroll.get_h_scroll_bar()
	var track := StyleBoxFlat.new()
	track.bg_color = Color(STEP_PLUM, 0.12)
	track.set_corner_radius_all(5)
	track.content_margin_top = 5.0
	track.content_margin_bottom = 5.0
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(STEP_PLUM, 0.6)
	grab.set_corner_radius_all(5)
	for slot: StringName in [&"scroll", &"scroll_focus"]:
		bar.add_theme_stylebox_override(slot, track)
	for slot: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		bar.add_theme_stylebox_override(slot, grab)
	var row := get_node_or_null(^"Layout/Panel/Margin/Column/StyleRow") as Control
	if row != null:
		row.visible = false


func _mane_scroll() -> ScrollContainer:
	return get_node_or_null(^"Layout/Panel/Margin/Column/ManeStyleScroll") as ScrollContainer


## The picked style card kept in view in the strip.
func _show_style_pick() -> void:
	var scroll := _mane_scroll()
	if scroll == null or _mane_style_grid == null or _look == null:
		return
	# Deferred, and the card looked up again then: a retint rebuilds the cards.
	(func() -> void:
		if not is_instance_valid(scroll) or _mane_style_grid == null or _look == null:
			return
		var cell := _mane_style_grid.cell(_look.mane_style)
		if cell != null and is_instance_valid(cell) and scroll.is_ancestor_of(cell):
			scroll.ensure_control_visible(cell)).call_deferred()


## Four pictures and a word each under the canvas, in place of the paragraph.
func _legend() -> void:
	var col := get_node_or_null(^"Layout/Panel/Margin/Column") as VBoxContainer
	if col == null:
		return
	if _hint_label != null:
		_hint_label.visible = false
	if _canvas != null:
		_canvas.tooltip_text = HINT
	var row := HBoxContainer.new()
	row.name = "Legend"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.tooltip_text = HINT
	row.add_theme_constant_override(&"separation", 22)
	col.add_child(row)
	if _hint_label != null:
		col.move_child(row, _hint_label.get_index())
	for pair: Array in LEGEND:
		var chip := HBoxContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_theme_constant_override(&"separation", 6)
		var pic := TextureRect.new()
		pic.texture = IconSet.texture(String(pair[0]), 64)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(34.0, 34.0)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(pic)
		var word := Label.new()
		word.text = String(pair[1])
		word.mouse_filter = Control.MOUSE_FILTER_IGNORE
		MenuStyleScript.style_label(word, 18, MenuStyleScript.COLOR_INK)
		word.add_theme_constant_override(&"outline_size", 0)
		chip.add_child(word)
		row.add_child(chip)


## A pot of colour: a disc with a darker rim and a gloss, `px` across.
static func pot_texture(colour: Color, px: int) -> ImageTexture:
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	var c := Vector2(px, px) * 0.5
	var r := float(px) * 0.5 - 1.0
	var gloss := c + Vector2(-r * 0.32, -r * 0.36)
	for y in px:
		for x in px:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(c)
			if d > r + 1.0:
				continue
			var col := colour
			if d > r - 2.5:
				col = colour.darkened(0.35)
			else:
				var g := ((p - gloss) / Vector2(r * 0.34, r * 0.2)).length()
				if g < 1.0:
					col = col.lerp(Color.WHITE, 0.5 * (1.0 - g))
			col.a = clampf(r + 1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


## A tool button's frame: clear at rest, a gold ring when it is the one in use, a soft ring
## under the pointer.
static func tool_box(on: bool, state: StringName) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(1.0, 0.94, 0.78, 0.9) if on else Color(1.0, 1.0, 1.0, 0.0)
	b.border_color = MenuStyleScript.COLOR_TAB_ON.darkened(0.1) if on \
		else Color(STEP_PLUM, 0.35 if state == &"hover" else 0.0)
	b.set_border_width_all(4 if on else 2)
	b.set_corner_radius_all(40)
	if on:
		b.shadow_color = Color(1.0, 0.8, 0.3, 0.5)
		b.shadow_size = 6
	b.set_content_margin_all(4.0)
	b.anti_aliasing = true
	return b


func _tool_look(b: Button, on: bool) -> void:
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus"]:
		b.add_theme_stylebox_override(state, tool_box(on, state) if state != &"focus"
			else StyleBoxEmpty.new())


func _pot_inks() -> void:
	var swatch := get_node_or_null(^"Layout/Panel/Margin/Column/InkRow/InkSwatch") as Control
	if swatch != null:
		swatch.visible = false
	var row := get_node_or_null(^"Layout/Panel/Margin/Column/InkRow") as HBoxContainer
	if row != null:
		row.add_theme_constant_override(&"separation", 8)
		# The row centred in the column, its glow clear of both edges (item 55: "row clipped at
		# the left edge").
		row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in ink_count():
		var b := get_node_or_null(NodePath("Layout/Panel/Margin/Column/InkRow/Ink%d" % i)) as Button
		if b == null:
			continue
		b.text = ""
		b.tooltip_text = ink_name(i)
		b.icon = pot_texture(ink_at(i), POT_PX)
		b.expand_icon = false
		# CENTRED IN ITS RING (P9, playtest 2026-11-10 item 55: "selected ring off-centre"): a
		# Button with no text draws its icon at the LEFT by default, so every pot sat 5 px
		# left of the round box drawn around it.
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(POT_PX + 18.0, POT_PX + 18.0)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_style_inks()


func _style_inks() -> void:
	for i in ink_count():
		var b := get_node_or_null(NodePath("Layout/Panel/Margin/Column/InkRow/Ink%d" % i)) as Button
		if b != null and b.text.is_empty():
			_tool_look(b, i == _ink_index)


## A dot `px` across in plum ink, centred on a square the size of the biggest.
static func dot_texture(px: int) -> ImageTexture:
	var side := 30
	var img := Image.create(side, side, false, Image.FORMAT_RGBA8)
	var c := Vector2(side, side) * 0.5
	var r := float(px) * 0.5
	for y in side:
		for x in side:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			if d <= r + 1.0:
				img.set_pixel(x, y, Color(STEP_PLUM.darkened(0.2), clampf(r + 1.0 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _dot_brushes() -> void:
	var row := get_node_or_null(^"Layout/Panel/Margin/Column/ToolRow") as HBoxContainer
	if row != null:
		row.add_theme_constant_override(&"separation", 8)
		row.alignment = BoxContainer.ALIGNMENT_BEGIN
	for radius: int in MarkPaintScript.BRUSHES:
		var b := get_node_or_null(NodePath("Layout/Panel/Margin/Column/ToolRow/Brush%d" % radius)) as Button
		if b == null:
			continue
		b.text = ""
		b.tooltip_text = "Brush"
		b.icon = dot_texture(int(BRUSH_DOTS.get(radius, 8)))
		b.custom_minimum_size = Vector2(52.0, 52.0)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(func() -> void:
			_brush_px = radius
			_style_tools())
	var eraser := get_node_or_null(^"Layout/Panel/Margin/Column/ToolRow/Eraser") as Button
	if eraser != null:
		eraser.text = ""
		eraser.tooltip_text = "Eraser"
		eraser.icon = IconSet.texture("tool_eraser", 2 * TOOL_ICON_PX)
		eraser.expand_icon = true
		eraser.custom_minimum_size = Vector2(52.0, 52.0)
		eraser.pressed.connect(func() -> void: _style_tools())
	var tools_row := get_node_or_null(^"Layout/Panel/Margin/Column/ToolRow") as HBoxContainer
	if tools_row != null and tools_row.get_node_or_null(^"Fill") == null:
		for pair: Array in [["Fill", "tool_fill", "Fill"], ["Mirror", "tool_mirror", "Mirror"]]:
			var b := Button.new()
			b.name = String(pair[0])
			b.tooltip_text = String(pair[2])
			b.icon = IconSet.texture(String(pair[1]), 2 * TOOL_ICON_PX)
			b.expand_icon = true
			b.custom_minimum_size = Vector2(52.0, 52.0)
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			tools_row.add_child(b)
		(tools_row.get_node(^"Fill") as Button).pressed.connect(func() -> void:
			if _canvas != null:
				_canvas.set_tool(&"draw" if _canvas.tool() == &"fill" else &"fill")
			_style_tools())
		(tools_row.get_node(^"Mirror") as Button).pressed.connect(func() -> void:
			if _canvas != null:
				_canvas.set_mirror(not _canvas.is_mirrored())
			_style_tools())
	_brush_px = MarkPaintScript.BRUSHES[1] if MarkPaintScript.BRUSHES.size() > 1 else 1
	if _canvas != null:
		_canvas.set_brush(_brush_px)
	_style_tools()


func _style_tools() -> void:
	var erasing: bool = _canvas != null and _canvas.is_erasing()
	var filling: bool = _canvas != null and _canvas.tool() == &"fill"
	for radius: int in MarkPaintScript.BRUSHES:
		var b := get_node_or_null(NodePath("Layout/Panel/Margin/Column/ToolRow/Brush%d" % radius)) as Button
		if b != null:
			_tool_look(b, radius == _brush_px and not erasing and not filling)
	var eraser := get_node_or_null(^"Layout/Panel/Margin/Column/ToolRow/Eraser") as Button
	if eraser != null:
		_tool_look(eraser, erasing)
	var fill := get_node_or_null(^"Layout/Panel/Margin/Column/ToolRow/Fill") as Button
	if fill != null:
		_tool_look(fill, filling)
	var mirror := get_node_or_null(^"Layout/Panel/Margin/Column/ToolRow/Mirror") as Button
	if mirror != null:
		_tool_look(mirror, _canvas != null and _canvas.is_mirrored())


func _icon_actions() -> void:
	for pair: Array in [[^"Layout/Panel/Margin/Column/ActionRow/Undo", "tool_undo"],
			[^"Layout/Panel/Margin/Column/ActionRow/Clear", "tool_clear"],
			[^"Layout/Panel/Margin/Column/ActionRow/Remove", "tool_unstamp"]]:
		var b := get_node_or_null(pair[0] as NodePath) as Button
		if b == null:
			continue
		b.icon = IconSet.texture(String(pair[1]), 2 * TOOL_ICON_PX)
		b.expand_icon = false
		b.add_theme_constant_override(&"icon_max_width", TOOL_ICON_PX)
		b.add_theme_constant_override(&"h_separation", 8)


# --- she reacts to every pick ------------------------------------------------------------
##
## SHE TURNS AND REACTS ON EACH PICK (Fable AAA round 4): a quick swing to three-quarter front,
## a little hop with a squash on landing, a happy face with her eyes on the lens, then the
## turntable rests a moment before it spins on.
const REACT_HOLD := 2.4
## Three-quarter front: at a yaw of 0 she faces the lens.
const REACT_YAW := 0.62
var _react_tween: Tween = null
var _react_clock := 0.0


func react() -> void:
	if not _open or _turntable == null or not is_inside_tree():
		return
	if _step == Step.MARK:
		return
	var yaw: float = wrapf(_turntable.rotation.y, -PI, PI)
	var target: float = REACT_YAW if yaw >= 0.0 else -REACT_YAW
	_turntable.rotation.y = yaw
	_drag_rest = REACT_HOLD
	if _react_tween != null and _react_tween.is_valid():
		_react_tween.kill()
	_react_tween = create_tween()
	_react_tween.tween_property(_turntable, ^"rotation:y", target, 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _model != null:
		var hop := create_tween()
		_model.position.y = 0.0
		# (Back to her own size, not everypony's: a filly grew up at every pick.)
		var own: Vector3 = PonyPaintScript.body_shape(_look.to_pony_look(_palette))
		_model.scale = own
		hop.tween_property(_model, ^"position:y", 0.12, 0.14).set_trans(Tween.TRANS_SINE) \
			.set_ease(Tween.EASE_OUT)
		hop.tween_property(_model, ^"position:y", 0.0, 0.14).set_trans(Tween.TRANS_SINE) \
			.set_ease(Tween.EASE_IN)
		hop.tween_property(_model, ^"scale", own * Vector3(1.04, 0.94, 1.04), 0.07)
		hop.tween_property(_model, ^"scale", own, 0.16).set_trans(Tween.TRANS_BACK) \
			.set_ease(Tween.EASE_OUT)
		for f in _model.find_children("*", "", true, false):
			if f is PonyFace:
				(f as PonyFace).mood = PonyFace.Mood.HAPPY
				if _camera != null:
					(f as PonyFace).look_target = _camera.global_position
					(f as PonyFace).look_weight = 1.0
		_react_clock = REACT_HOLD


## The happy face lasts the hold, then she is herself again.
func _settle_react(delta: float) -> void:
	if _react_clock <= 0.0:
		return
	_react_clock -= delta
	if _react_clock > 0.0 or _model == null:
		return
	for f in _model.find_children("*", "", true, false):
		if f is PonyFace:
			(f as PonyFace).mood = PonyFace.Mood.NEUTRAL
			(f as PonyFace).look_weight = 0.0


# --- any colour (character customization 2026-12-11) ----------------------------------------
## Each colour row ends in a rainbow pot (ui/colour_pot.gd) that opens the picker
## (ui/colour_popover.gd); the colour shows on her live and is kept in PlayerLook.custom.

const ColourPotScript := preload("res://ui/colour_pot.gd")
const ColourPopoverScript := preload("res://ui/colour_popover.gd")
const POT_TITLES := {&"coat": "Coat color", &"mane": "Mane color", &"mane2": "Second mane color",
	&"tail": "Tail color", &"eyes": "Eye color", &"marking": "Marking color", &"ink": "Mark ink"}

var _pots := {}
var _popover: Control = null
var _popover_slot: StringName = &""


func _pot_grids() -> Dictionary:
	return {&"coat": _coat_grid, &"mane": _mane_grid, &"eyes": _eyes_grid, &"mane2": _mane2_grid,
		&"tail": _tail_grid, &"marking": _marking_colour_grid}


func _add_pots() -> void:
	var grids := _pot_grids()
	for slot: StringName in grids:
		var grid: SwatchGrid = grids[slot]
		if grid == null or (_pots.has(slot) and is_instance_valid(_pots[slot])):
			continue
		var pot: Button = ColourPotScript.new(slot)
		pot.pressed.connect(open_colour_picker.bind(slot))
		if grid.cell_side == HAIR_CELL:
			pot.custom_minimum_size = HAIR_CELL
		grid.add_child(pot)
		_pots[slot] = pot
	var inks := get_node_or_null(^"Layout/Panel/Margin/Column/InkRow") as HBoxContainer
	if inks != null and not (_pots.has(&"ink") and is_instance_valid(_pots[&"ink"])):
		var ink_pot: Button = ColourPotScript.new(&"ink")
		ink_pot.pressed.connect(open_colour_picker.bind(&"ink"))
		inks.add_child(ink_pot)
		_pots[&"ink"] = ink_pot
	if _popover == null:
		_popover = ColourPopoverScript.new()
		_popover.name = "ColourPopover"
		add_child(_popover)
		_popover.changed.connect(_on_custom_colour)
		_popover.closed.connect(func() -> void:
			_popover_slot = &""
			if _cards_wait > 0.0:
				_settle_cards()
			react())
	_refresh_pots()


func pot(slot: StringName) -> Button:
	return _pots.get(slot) as Button


func colour_popover() -> Control:
	return _popover


## Open the picker for `slot`, starting on the colour she shows there now.
func open_colour_picker(slot: StringName) -> void:
	if _popover == null:
		return
	MenuStyleScript.tick_move()
	_popover_slot = slot
	var p: Button = pot(slot)
	var anchor := p.get_global_rect() if p != null else Rect2(get_viewport().get_visible_rect().size * 0.5, Vector2.ZERO)
	var start: Color = _ink_custom if slot == &"ink" and _ink_custom.a > 0.0 \
		else (ink_at(_ink_index) if slot == &"ink" else _look.colour_of(slot, _palette))
	_popover.open(POT_TITLES.get(slot, "Colour"), start, anchor)


## Pick `colour` for `slot` as the picker does (also what tests call).
func set_custom_colour(slot: StringName, colour: Color) -> void:
	_look.set_custom(slot, colour)
	if slot in PLAIN:
		_cards_wait = CARDS_REST
	else:
		_paint_all = true
	_repaint = true
	_refresh_pots()


## A COLOR BEING DRAGGED (owner, 2026-12-24: "laggy"). The picker calls several times a frame, and each call
## painted her again and every mane and tail card with her, 0.6 s a time. Now she is painted once a frame, and
## the cards when the color has been left alone this long.
const CARDS_REST := 0.25
## These need no new materials, only another number in the ones she wears (PonyPaint.recolor).
const PLAIN: Array[StringName] = [&"coat", &"mane", &"mane2", &"tail"]
var _cards_wait := 0.0
var _repaint := false
var _paint_all := false
## Times a dragged color has painted her, for the tests.
var _repaints := 0


func _settle_color(delta: float) -> void:
	if _repaint:
		_repaint = false
		_repaints += 1
		if _paint_all or _model == null:
			_restyle()
		else:
			_tint_canvas()
			var colors := {}
			for slot in PLAIN:
				colors[slot] = _look.colour_of(slot, _palette)
			PonyPaintScript.recolor(_model, StringName(_model_key.get_slice("|", 0)), colors)
		_paint_all = false
	if _cards_wait > 0.0:
		_cards_wait -= delta
		if _cards_wait <= 0.0:
			_settle_cards()


## The cards in her color now, not in a moment: the picker is shut or the step is changing.
func _settle_cards() -> void:
	_cards_wait = 0.0
	_retint_mane_style_grid()
	_refresh_swatches()


func _on_custom_colour(colour: Color) -> void:
	if _popover_slot == &"ink":
		set_ink_colour(colour)
	elif _popover_slot != &"":
		set_custom_colour(_popover_slot, colour)


## Any ink for the mark (the rainbow pot at the end of the ink row): the brush, the bucket and
## a selected stamp all take it.
var _ink_custom := Color(0, 0, 0, 0)


func set_ink_colour(colour: Color) -> void:
	_ink_custom = colour
	if _canvas != null:
		_canvas.set_colour(colour)
	_ink_index = -1
	_style_inks()
	_refresh_pots()


func _refresh_pots() -> void:
	var grids := _pot_grids()
	for slot: StringName in _pots:
		var p: Button = _pots[slot]
		if not is_instance_valid(p):
			continue
		if slot == &"ink":
			var on := _ink_index < 0 and _ink_custom.a > 0.0
			p.set("chosen", on)
			p.set("colour", _ink_custom if on else Color(0, 0, 0, 0))
			continue
		var has: bool = _look != null and _look.has_custom(slot)
		p.set("chosen", has)
		p.set("colour", _look.custom[slot] if has else Color(0, 0, 0, 0))
		if has and grids.get(slot) != null:
			(grids[slot] as SwatchGrid).clear_selection()


# --- mix and match (character customization 2026-12-11) -------------------------------------
## Any of the models' manes and tails on her body (systems/part_graft.gd): a two-row picture
## strip of every mane and one of every tail, in her colours. The old per-kind style row stays
## in the tree, hidden; its index still picks the body the parts are grafted onto.

const PartGraftScript := preload("res://systems/part_graft.gd")
const PART_ROWS := {&"mane": 2, &"tail": 1}
## A shade smaller than the style cards so the hair step still fits 1080 with both strips.
const PART_CARD := Vector2(72.0, 72.0)
## THE STEP FITS WITH THE STREAK ROW TOO (N2): the whole column ran 200 px past the bottom of
## the screen whenever a mane had streaks, "This is me" with it. Tighter only on this step.
const HAIR_CELL := Vector2(48.0, 48.0)
const HAIR_GAP := 8
## Every other step's gap (creation_screen.tscn's Column).
const STEP_GAP := 14
const PART_TITLES := {&"mane": "Mane style", &"tail": "Tail style"}
var _part_grids := {}


func _part_strips() -> void:
	var col := get_node_or_null(^"Layout/Panel/Margin/Column") as VBoxContainer
	var old := _mane_scroll()
	if col == null or old == null:
		return
	old.visible = false
	for kind: StringName in [&"mane", &"tail"]:
		var ids := PartGraftScript.catalog(kind)
		if ids.is_empty():
			continue
		var anchor: Control = old if kind == &"mane" else get_node_or_null(^"Layout/Panel/Margin/Column/TailLabel") as Control
		var at: int = anchor.get_index() if anchor != null else col.get_child_count()
		if kind == &"tail":
			var lab := Label.new()
			lab.name = "TailStyleLabel"
			lab.text = PART_TITLES[kind]
			var ref := get_node_or_null(^"Layout/Panel/Margin/Column/ManeStyleLabel") as Label
			if ref != null:
				for c in [&"font_color"]:
					if ref.has_theme_color_override(c):
						lab.add_theme_color_override(c, ref.get_theme_color(c))
				lab.add_theme_font_size_override(&"font_size", ref.get_theme_font_size(&"font_size"))
				lab.label_settings = ref.label_settings
			col.add_child(lab)
			col.move_child(lab, at)
			at += 1
		var scroll := ScrollContainer.new()
		scroll.name = "ManePartScroll" if kind == &"mane" else "TailPartScroll"
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		scroll.custom_minimum_size = Vector2(0.0, PART_CARD.y * float(PART_ROWS[kind]) + 6.0 * (PART_ROWS[kind] - 1) + 16.0)
		scroll.mouse_filter = Control.MOUSE_FILTER_PASS
		for slot: StringName in [&"scroll", &"scroll_focus", &"grabber", &"grabber_highlight", &"grabber_pressed"]:
			var bar := old.get_h_scroll_bar()
			if bar.has_theme_stylebox_override(slot):
				scroll.get_h_scroll_bar().add_theme_stylebox_override(slot, bar.get_theme_stylebox(slot))
		col.add_child(scroll)
		col.move_child(scroll, at)
		var grid := SwatchGridScript.new() as SwatchGrid
		grid.name = "ManePartGrid" if kind == &"mane" else "TailPartGrid"
		grid.columns = maxi(1, ceili(float(ids.size()) / float(PART_ROWS[kind])))
		grid.add_theme_constant_override(&"h_separation", 6)
		grid.add_theme_constant_override(&"v_separation", 6)
		scroll.add_child(grid)
		var k := kind
		grid.picked.connect(func(i: int) -> void: set_part(k, PartGraftScript.catalog(k)[i]))
		_part_grids[kind] = grid
	_retint_parts()
	_refresh_parts()
	_show_step_nodes(_step)


func part_grid(kind: StringName) -> SwatchGrid:
	return _part_grids.get(kind) as SwatchGrid


## Wear `donor`'s `kind` (&"mane" or &"tail") on her body.
func set_part(kind: StringName, donor: StringName) -> void:
	if kind == &"mane":
		_look.mane_part = donor
	elif kind == &"tail":
		_look.tail_part = donor
	_restyle()
	_refresh_swatches()
	_show_streak()
	react()


## The donor whose `kind` she wears now: her pick, else her body's own.
func worn_part(kind: StringName) -> StringName:
	var picked: StringName = _look.mane_part if kind == &"mane" else _look.tail_part
	return picked if picked != &"" else _look.to_pony_look(_palette).donor


## THE CARDS ALREADY LIE THERE: ONLY THEIR COLORS CHANGE, A FEW A FRAME (owner, 2026-12-24: "laggy"). Every color
## left alone for a moment built all three rows of buttons anew and handed every card to the workers in one frame: 0.3 to
## 0.5 s. False: these are not the cards that lie there, build the row.
const CARDS_MS := 2.0
var _cards_due: Array[Dictionary] = []


func _recolor_cards(grid: SwatchGrid, paths: PackedStringArray, coat: Color, hair: Color, slot: String) -> bool:
	var tint := coat.to_html(false) + hair.to_html(false)
	var same: bool = not paths.is_empty() and grid.get_meta(&"cards", PackedStringArray()) == paths \
		and grid.cell_count() == paths.size()
	if same and grid.get_meta(&"tint", "") == tint:
		return true
	_cards_due = _cards_due.filter(func(d: Dictionary) -> bool: return d.grid != grid)
	grid.set_meta(&"cards", paths)
	grid.set_meta(&"tint", tint)
	if not same:
		return false
	for i in paths.size():
		_cards_due.append({"grid": grid, "i": i, "path": paths[i], "coat": coat, "hair": hair, "slot": slot})
	return true


## A card's file, asked for once. (Every color let go of asked the disk for all ninety again: 6 to 13 ms of the 15 it took,
## and 80 on a busy PC, 2026-12-31.)
static var _there := {}


static func _is_there(path: String) -> bool:
	if not _there.has(path):
		_there[path] = ResourceLoader.exists(path)
	return _there[path]


func _color_cards_due() -> void:
	var until := Time.get_ticks_usec() + int(CARDS_MS * 1000.0)
	while not _cards_due.is_empty():
		var d: Dictionary = _cards_due.pop_front()
		(d.grid as SwatchGrid).set_icon(d.i, StyleIconTintScript.tinted(load(d.path) as Texture2D, d.coat, d.hair, d.slot))
		if Time.get_ticks_usec() >= until:
			return


func _retint_parts() -> void:
	if _look == null:
		return
	var coat: Color = _look.colour_of(&"coat", _palette)
	for kind: StringName in _part_grids:
		var grid: SwatchGrid = _part_grids[kind]
		var hair: Color = _look.colour_of(&"mane" if kind == &"mane" else &"tail", _palette)
		var ids := PartGraftScript.catalog(kind)
		var paths := PackedStringArray()
		for id in ids:
			var path := STYLE_ICONS + "part_%s_%s.png" % [kind, id]
			if _is_there(path):
				paths.append(path)
		if _recolor_cards(grid, paths, coat, hair, String(kind)):
			continue
		var sw: Array[Color] = []
		var labels: Array[String] = []
		var icons: Array[Texture2D] = []
		for id in ids:
			sw.append(Color(0.97, 0.94, 0.88))
			labels.append("")
		for path in paths:
			icons.append(StyleIconTintScript.tinted(load(path) as Texture2D, coat, hair, String(kind)))
		grid.set_swatches(sw, labels)
		if icons.size() == ids.size():
			grid.set_icons(icons, PART_CARD)
	_refresh_parts()


func _refresh_parts() -> void:
	if _look == null:
		return
	for kind: StringName in _part_grids:
		var grid: SwatchGrid = _part_grids[kind]
		var i := PartGraftScript.catalog(kind).find(worn_part(kind))
		if i >= 0:
			grid.set_selected(i)
		else:
			grid.clear_selection()


# --- body shape (character customization 2026-12-11) ----------------------------------------
## Two sliders on the finishing step: her size and her build (PonyLook.size / build), shown on
## the turntable as she drags.

var _size_slider: HSlider = null
var _build_slider: HSlider = null


func _body_sliders() -> void:
	var col := get_node_or_null(^"Layout/Panel/Margin/Column") as VBoxContainer
	var before := get_node_or_null(^"Layout/Panel/Margin/Column/MarkingLabel") as Label
	if col == null or before == null:
		return
	var lab := Label.new()
	lab.name = "BodyLabel"
	lab.text = "Body"
	lab.label_settings = before.label_settings
	for c: StringName in [&"font_color"]:
		if before.has_theme_color_override(c):
			lab.add_theme_color_override(c, before.get_theme_color(c))
	if before.has_theme_font_size_override(&"font_size"):
		lab.add_theme_font_size_override(&"font_size", before.get_theme_font_size(&"font_size"))
	col.add_child(lab)
	col.move_child(lab, before.get_index())
	var row := HBoxContainer.new()
	row.name = "BodyRow"
	row.add_theme_constant_override(&"separation", 36)
	col.add_child(row)
	col.move_child(row, before.get_index())
	_size_slider = _body_slider(row, "Small", "Big", PonyLook.SIZE_RANGE, set_body_size)
	_build_slider = _body_slider(row, "Slim", "Stocky", PonyLook.BUILD_RANGE, set_body_build)
	_size_slider.name = "SizeSlider"
	_build_slider.name = "BuildSlider"
	_refresh_body()


func _body_slider(row: HBoxContainer, low: String, high: String, span: Vector2, setter: Callable) -> HSlider:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(box)
	var slider := HSlider.new()
	slider.min_value = span.x
	slider.max_value = span.y
	slider.step = 0.005
	slider.value = 1.0
	slider.focus_mode = Control.FOCUS_NONE
	slider.custom_minimum_size = Vector2(0, 30)
	slider.custom_minimum_size = Vector2(0, 40)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(STEP_PLUM, 0.16)
	track.set_corner_radius_all(6)
	track.content_margin_top = 6.0
	track.content_margin_bottom = 6.0
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = Color(STEP_PLUM, 0.55)
	slider.add_theme_stylebox_override(&"slider", track)
	slider.add_theme_stylebox_override(&"grabber_area", fill)
	slider.add_theme_stylebox_override(&"grabber_area_highlight", fill)
	slider.add_theme_icon_override(&"grabber", _knob(false))
	slider.add_theme_icon_override(&"grabber_highlight", _knob(true))
	slider.value_changed.connect(func(v: float) -> void: setter.call(v))
	box.add_child(slider)
	var ends := HBoxContainer.new()
	box.add_child(ends)
	for word in [low, high]:
		var l := Label.new()
		l.text = word
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if word == low else HORIZONTAL_ALIGNMENT_RIGHT
		l.add_theme_font_size_override(&"font_size", 20)
		l.add_theme_color_override(&"font_color", Color(STEP_PLUM, 0.85))
		ends.add_child(l)
	return slider


func set_body_size(v: float) -> void:
	_look.size = clampf(v, PonyLook.SIZE_RANGE.x, PonyLook.SIZE_RANGE.y)
	_restyle()


func set_body_build(v: float) -> void:
	_look.build = clampf(v, PonyLook.BUILD_RANGE.x, PonyLook.BUILD_RANGE.y)
	_restyle()


func _refresh_body() -> void:
	if _look == null:
		return
	if _size_slider != null:
		_size_slider.set_value_no_signal(_look.size)
	if _build_slider != null:
		_build_slider.set_value_no_signal(_look.build)


## A gold knob with a plum rim, drawn once per state.
static var _knobs := {}


static func _knob(hot: bool) -> Texture2D:
	if _knobs.has(hot):
		return _knobs[hot]
	var n := 34
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := Vector2(n, n) * 0.5
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			var col := Color(0, 0, 0, 0)
			if d <= n * 0.5 - 1.0:
				col = Color(0.36, 0.2, 0.5)
			if d <= n * 0.5 - 4.0:
				col = Color(1.0, 0.9, 0.55) if hot else Color(1.0, 0.82, 0.36)
			col.a *= clampf(n * 0.5 - d, 0.0, 1.0)
			img.set_pixel(x, y, col)
	_knobs[hot] = ImageTexture.create_from_image(img)
	return _knobs[hot]
