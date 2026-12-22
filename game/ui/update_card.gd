extends CanvasLayer
## THE UPDATE PROMPT ON THE TITLE (systems/updater.gd). A paper card: what is new, how big, and
## two buttons. Update downloads the patch with a bar, then restarts into it; Later closes the
## card. A new full version (another base) offers the installer instead of a patch.

const MenuStyleScript := preload("res://ui/menu_style.gd")

var _info: Dictionary = {}
var _updater: Node = null
var _title: Label
var _sub: Label
var _bar: ProgressBar
var _row: HBoxContainer
var _go: Button
var _later: Button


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
		var mb := float(_info.get("patch_size", 0)) / 1000000.0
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
	_row.visible = false
	_bar.visible = true
	_bar.value = 0.0
	_sub.text = "Fetching the update..."
	_updater.call(&"download")


func _on_progress(fraction: float) -> void:
	_bar.value = fraction


func _on_finished(ok: bool, message: String) -> void:
	if ok:
		_bar.value = 1.0
		_sub.text = "All set. Restarting..."
		await get_tree().create_timer(0.8).timeout
		_updater.call(&"restart")
		return
	_bar.visible = false
	_sub.text = message
	_row.visible = true
	_go.text = "Try again"
