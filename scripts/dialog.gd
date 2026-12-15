extends CanvasLayer

signal finished

var pages: Array = []
var page := 0
var chars := 0.0
var active := false
var panel: Panel
var title_label: Label
var body_label: Label
var hint_label: Label
var portrait: Sprite2D
var last_n := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	visible = false

	panel = Panel.new()
	panel.position = Vector2(50, 320)
	panel.size = Vector2(860, 190)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.11, 0.95)
	sb.border_color = Color("98a6b0")
	sb.set_border_width_all(4)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	portrait = Sprite2D.new()
	portrait.position = Vector2(100, 95)
	panel.add_child(portrait)

	title_label = Label.new()
	title_label.position = Vector2(200, 14)
	_style(title_label, 26, Color("ffd23a"))
	panel.add_child(title_label)

	body_label = Label.new()
	body_label.position = Vector2(200, 58)
	body_label.size = Vector2(630, 100)
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style(body_label, 20, Color("e8eef2"))
	panel.add_child(body_label)

	hint_label = Label.new()
	hint_label.position = Vector2(200, 156)
	hint_label.text = "[SPACE / ENTER] next        [ESC / TAB] skip"
	_style(hint_label, 15, Color("98a6b0"))
	panel.add_child(hint_label)


func _style(l: Label, size: int, col: Color) -> void:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color("1c1c28"))
	l.add_theme_constant_override("outline_size", 4)


func play(title: String, texts: Array, tex: Texture2D, hframes: int, scl: float) -> void:
	pages = texts
	page = 0
	title_label.text = title
	portrait.texture = tex
	portrait.hframes = hframes
	portrait.frame = 0
	portrait.scale = Vector2(scl, scl)
	_show_page()
	visible = true
	active = true


func _show_page() -> void:
	body_label.text = pages[page]
	body_label.visible_characters = 0
	chars = 0.0
	last_n = 0


func _process(delta: float) -> void:
	if not active:
		return
	chars += delta * 45.0
	body_label.visible_characters = int(chars)
	var n := int(chars)
	if n != last_n:
		if n % 3 == 0 and n < body_label.text.length():
			get_tree().call_group("audio", "play_sfx", "blip")
		last_n = n


func _input(event: InputEvent) -> void:
	if not active:
		return
	var advance := false
	var skip := false
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode
		if k == KEY_ESCAPE or k == KEY_TAB:
			skip = true
		elif k == KEY_SPACE or k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_Z:
			advance = true
	elif event is InputEventMouseButton and event.pressed:
		advance = true
	if skip:
		_finish()
	elif advance:
		if body_label.visible_characters < body_label.text.length():
			chars = body_label.text.length() + 1.0
			body_label.visible_characters = -1
		else:
			page += 1
			if page >= pages.size():
				_finish()
			else:
				_show_page()
	if skip or advance:
		get_tree().call_group("audio", "play_sfx", "next")
		get_viewport().set_input_as_handled()


func _finish() -> void:
	active = false
	visible = false
	finished.emit()
