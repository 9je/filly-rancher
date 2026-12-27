extends CanvasLayer
## THE UPDATE PROMPT ON THE TITLE (systems/updater.gd). A paper card: what is new, how big, and
## two buttons. Update downloads the patch with a bar, then restarts into it; Later closes the
## card. A new full version (another base) offers the installer instead of a patch.
##
## THE RESTART IS DONE HERE, NOT BY THE UPDATER (owner 2026-12-23, Windows: "it didn't restart it
## just opened a new one on top of it"). The updater's restart() starts the new copy while the
## old one shuts down, so an old one that hangs stays open under it; and its code comes from the
## installed base, which a patch cannot change. Here the new copy starts first, the old window
## gets out of the way, and once the new copy has stayed up the old process is ended outright
## (nothing is unsaved on the title). If the new copy does not stay up, the old game comes back.

const MenuStyleScript := preload("res://ui/menu_style.gd")
const SmallScript := preload("res://ui/small_update.gd")

var _info: Dictionary = {}
var _updater: Node = null
var _title: Label
var _sub: Label
var _bar: ProgressBar
var _row: HBoxContainer
var _go: Button
var _later: Button
## The update is in; the button restarts instead of downloading.
var _ready_to_restart := false
## How long the new copy must stay up before the old one ends: past its engine start and the
## patch's mount (a copy that dies on the way up took over 1.5 s to do it).
var watch_seconds := 6.0


static func show_for(parent: Node, updater: Node, info: Dictionary) -> CanvasLayer:
	var card: CanvasLayer = (load("res://ui/update_card.gd") as GDScript).new()
	card.set(&"_info", info)
	card.set(&"_updater", updater)
	parent.add_child(card)
	return card


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	MenuStyleScript.soften_dim(dim)
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(centre)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", MenuStyleScript.paper_box())
	panel.custom_minimum_size = Vector2(560, 0)
	centre.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 16)
	panel.add_child(box)
	var art := load("res://assets/ui/update_pony.png") as Texture2D
	if art != null:
		var pony := TextureRect.new()
		pony.texture = art
		pony.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pony.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pony.custom_minimum_size = Vector2(0, 150)
		pony.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(pony)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MenuStyleScript.style_label(_title, 40, MenuStyleScript.TOOLTIP_INK)
	_title.add_theme_font_override(&"font", MenuStyleScript.title_font())
	box.add_child(_title)
	_sub = Label.new()
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MenuStyleScript.style_label(_sub, 22, Color(MenuStyleScript.COLOR_INK, 0.78))
	box.add_child(_sub)
	_bar = ProgressBar.new()
	_bar.min_value = 0.0
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 18)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(MenuStyleScript.TOOLTIP_INK, 0.16)
	track.set_corner_radius_all(9)
	_bar.add_theme_stylebox_override(&"background", track)
	_bar.add_theme_stylebox_override(&"fill", MenuStyleScript.slider_box(true))
	_bar.visible = false
	box.add_child(_bar)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override(&"separation", 20)
	box.add_child(_row)
	_go = Button.new()
	_go.custom_minimum_size = Vector2(220, 54)
	MenuStyleScript.primary_button(_go)
	_go.pressed.connect(_on_go)
	_row.add_child(_go)
	_later = Button.new()
	_later.text = "Later"
	_later.custom_minimum_size = Vector2(160, 54)
	MenuStyleScript.paper_button(_later)
	_later.pressed.connect(queue_free)
	_row.add_child(_later)
	var latest := String(_info.get("version", "?"))
	_title.text = "Version %s is here!" % latest
	var notes := String(_info.get("notes", ""))
	if _info.get("kind", "") == "patch":
		var small: Dictionary = SmallScript.offer(_info, _running())
		var mb := float(small.get("size", _info.get("patch_size", 0))) / 1000000.0
		_sub.text = (notes + "\n" if not notes.is_empty() else "") + "A quick %.0f MB update." % maxf(mb, 1.0)
		_go.text = "Update"
	else:
		_sub.text = (notes + "\n" if not notes.is_empty() else "") + "This one needs the new installer."
		_go.text = "Get it"
	_go.grab_focus.call_deferred()
	if _updater != null:
		_updater.connect(&"progress", _on_progress)
		_updater.connect(&"finished", _on_finished)


func _on_go() -> void:
	if _updater == null:
		return
	if _info.get("kind", "") != "patch":
		_updater.call(&"open_installer")
		queue_free()
		return
	if _ready_to_restart:
		_row.visible = false
		_restart()
		return
	_row.visible = false
	_bar.visible = true
	_bar.value = 0.0
	_sub.text = "Fetching the update..."
	if not _tried_small and not SmallScript.offer(_info, _running()).is_empty():
		# (Only what changed; if that comes to nothing, the whole patch after all.)
		_tried_small = true
		var small := SmallScript.new()
		small.updater = _updater
		small.progress.connect(_on_progress)
		small.gave_up.connect(func() -> void:
			small.queue_free()
			_bar.value = 0.0
			_updater.call(&"download"), CONNECT_ONE_SHOT)
		add_child(small)
		small.start(_info, _running())
		return
	_updater.call(&"download")


var _tried_small := false


func _running() -> String:
	return String(_updater.get(&"version")) if _updater != null else ""


func _on_progress(fraction: float) -> void:
	_bar.value = fraction


func _on_finished(ok: bool, message: String) -> void:
	if ok:
		_bar.value = 1.0
		_sub.text = "All set. Restarting..."
		await get_tree().create_timer(0.8).timeout
		_ready_to_restart = true
		_restart()
		return
	_bar.visible = false
	_sub.text = message
	_row.visible = true
	_go.text = "Try again"


func _restart() -> void:
	var pid := _start_copy(restart_args(OS.get_cmdline_args(), OS.get_cmdline_user_args()))
	if pid > 0:
		_step_aside(true)
		var left := watch_seconds
		while left > 0.0 and _is_up(pid):
			await get_tree().create_timer(0.25).timeout
			left -= 0.25
		# Closed by the player already (a clean exit): she does not want the old one back.
		if _is_up(pid) or _closed_cleanly(pid):
			print("UPDATE_CARD new copy %d started, ending this one" % pid)
			_end_this_copy()
			return
		_step_aside(false)
	print("UPDATE_CARD the new copy did not stay up (pid %d)" % pid)
	_bar.visible = false
	_sub.text = "The update is in. Close the game and open it again to play it."
	_go.text = "Restart"
	_row.visible = true
	_go.grab_focus()


## The arguments this copy was started with, the game's own after "--" (updater.gd restart()).
static func restart_args(engine: PackedStringArray, user: PackedStringArray) -> PackedStringArray:
	var args := engine.duplicate()
	if not user.is_empty():
		args.append("--")
		args.append_array(user)
	return args


func _start_copy(args: PackedStringArray) -> int:
	return OS.create_instance(args)


func _is_up(pid: int) -> bool:
	return OS.is_process_running(pid)


func _closed_cleanly(pid: int) -> bool:
	return OS.get_process_exit_code(pid) == 0


var _mode_before := DisplayServer.WINDOW_MODE_WINDOWED
var _was_muted := false


## The main window cannot be hidden, so it is minimized; its sound goes too.
func _step_aside(aside: bool) -> void:
	if aside:
		_mode_before = DisplayServer.window_get_mode()
		_was_muted = AudioServer.is_bus_mute(0)
		AudioServer.set_bus_mute(0, true)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
	else:
		AudioServer.set_bus_mute(0, _was_muted)
		DisplayServer.window_set_mode(_mode_before)


func _end_this_copy() -> void:
	OS.kill(OS.get_process_id())
	# Only reached if the system refused.
	get_tree().quit()
