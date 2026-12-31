extends CanvasLayer
## F10, only in ./play.sh jump: every story, pony's game, place and new sound, one click away (world/jumps.gd).
const Jumps := preload("res://world/jumps.gd")
const Layout := preload("res://world/rnl_layout.gd")
const SOUNDS := "res://scenes/test/new_sounds.txt"

var ranch: Node3D
var jumps: RefCounted
var _box: PanelContainer
var _mouse := Input.MOUSE_MODE_VISIBLE
var _said: Label
var _voice := AudioStreamPlayer.new()


static func wanted() -> bool:
	return OS.get_cmdline_user_args().has("--jumps")


func _ready() -> void:
	layer = 126
	process_mode = Node.PROCESS_MODE_ALWAYS
	jumps = Jumps.new(ranch)
	add_child(_voice)
	_box = PanelContainer.new()
	_box.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_box.custom_minimum_size.x = 420
	_box.visible = false
	add_child(_box)
	var col := VBoxContainer.new()
	_box.add_child(col)
	_said = Label.new()
	_said.text = "F10 shuts this"
	col.add_child(_said)
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(tabs)
	_list(tabs, "Stories", Jumps.stories(), func(id: Variant) -> void: jumps.call("story", id))
	_list(tabs, "Games", Jumps.games(), func(id: Variant) -> void: jumps.call("game", id))
	_list(tabs, "Places", Layout.REGION_CENTRES.keys() + Layout.ZONE_CENTRES.keys(), func(id: Variant) -> void:
		var c: Vector2 = Layout.REGION_CENTRES.get(id, Layout.ZONE_CENTRES.get(id, Vector2.ZERO))
		jumps.call("place", Vector3(c.x, 0, c.y), 6.0))
	_list(tabs, "Hour", ["morning", "noon", "dusk", "night"], func(id: Variant) -> void:
		jumps.call("hour", {"morning": 40.0, "noon": 330.0, "dusk": 700.0, "night": 860.0}[id]))
	_list(tabs, "New sounds", Array(FileAccess.get_file_as_string(SOUNDS).split("\n", false)), func(id: Variant) -> void:
		_voice.stream = load(id)
		_voice.play(), true)


func _list(tabs: TabContainer, title: String, of: Array, then: Callable, stay := false) -> void:
	var l := ItemList.new()
	l.name = title
	for id: Variant in of:
		var i := l.add_item(String(id).trim_prefix("res://assets/audio/"))
		l.set_item_metadata(i, id)
	l.item_selected.connect(func(i: int) -> void:
		_said.text = String(l.get_item_text(i))
		if not stay:
			show_it(false)
		then.call(l.get_item_metadata(i))
		if not stay:
			l.deselect_all())
	tabs.add_child(l)


func show_it(on: bool) -> void:
	if on == _box.visible:
		return
	_box.visible = on
	if on:
		_mouse = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = _mouse


func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F10:
		show_it(not _box.visible)
		get_viewport().set_input_as_handled()
