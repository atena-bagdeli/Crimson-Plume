extends CanvasLayer
## فروشگاه تاجر: با سکه‌ها ارتقا و آیتم می‌خری. کیبورد، ماوس و لمس پشتیبانی می‌شن.

signal closed

const ROW_H := 46
const QUOTES := [
	"Fine steel for fine knights!",
	"Slimes pay no taxes, but you do. Heh.",
	"Everything here has seen battle. Some of it even won.",
	"Coins talk, friend. Let me hear them.",
	"A sharper blade makes for a longer life.",
]

var game
var active := false
var selected := 0
var rows: Array = []
var title_label: Label
var coins_label: Label
var quote_label: Label
var msg_label: Label
var hint_label: Label
var icons_tex: Texture2D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 22
	visible = false
	icons_tex = load("res://assets/shop_icons.png")

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.6)
	add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(60, 20)
	panel.size = Vector2(840, 500)
	panel.add_theme_stylebox_override("panel", _box(Color(0.07, 0.08, 0.11, 0.98), Color("ffd23a"), 4))
	add_child(panel)

	title_label = _label(panel, "TRAVELLING MERCHANT", Vector2(20, 10), 28, Color("ffd23a"))
	coins_label = _label(panel, "", Vector2(520, 14), 22, Color("ffe680"))
	coins_label.size = Vector2(300, 30)
	coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	quote_label = _label(panel, "", Vector2(20, 46), 15, Color("98a6b0"))

	for i in 8:
		rows.append(_make_row(panel, i))

	msg_label = _label(panel, "", Vector2(20, 452), 18, Color("e8eef2"))
	msg_label.size = Vector2(800, 26)
	hint_label = _label(panel, "[UP/DOWN] select    [ENTER] buy    [ESC] leave", Vector2(20, 476), 14, Color("98a6b0"))

	var close_btn := Button.new()
	close_btn.text = "LEAVE"
	close_btn.position = Vector2(690, 466)
	close_btn.size = Vector2(130, 28)
	close_btn.focus_mode = Control.FOCUS_NONE
	_style_button(close_btn)
	close_btn.pressed.connect(close)
	panel.add_child(close_btn)


func _box(bg: Color, border: Color, bw: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	return sb


func _label(parent: Node, text: String, pos: Vector2, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


func _style_button(b: Button) -> void:
	b.add_theme_stylebox_override("normal", _box(Color("2b303c"), Color("98a6b0"), 2))
	b.add_theme_stylebox_override("hover", _box(Color("3e4954"), Color("ffd23a"), 2))
	b.add_theme_stylebox_override("pressed", _box(Color("1c1c28"), Color("ffd23a"), 2))
	b.add_theme_stylebox_override("disabled", _box(Color("1a1c24"), Color("3e4954"), 2))
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", Color("ffe680"))
	b.add_theme_color_override("font_disabled_color", Color("5d6b77"))


func _make_row(parent: Node, i: int) -> Dictionary:
	var p := Panel.new()
	p.position = Vector2(16, 76 + i * ROW_H)
	p.size = Vector2(808, ROW_H - 4)
	parent.add_child(p)
	var icon := Sprite2D.new()
	icon.texture = icons_tex
	icon.hframes = 8
	icon.scale = Vector2(2, 2)
	icon.position = Vector2(30, (ROW_H - 4) / 2.0)
	p.add_child(icon)
	var name_l := _label(p, "", Vector2(58, 1), 18, Color("e8eef2"))
	var desc_l := _label(p, "", Vector2(58, 22), 13, Color("98a6b0"))
	var level_l := _label(p, "", Vector2(520, 8), 14, Color("8fd0ff"))
	level_l.size = Vector2(150, 24)
	level_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var btn := Button.new()
	btn.position = Vector2(684, 5)
	btn.size = Vector2(112, 32)
	btn.focus_mode = Control.FOCUS_NONE
	_style_button(btn)
	p.add_child(btn)
	p.mouse_entered.connect(_select.bind(i))
	btn.pressed.connect(_on_buy_pressed.bind(i))
	return {"panel": p, "icon": icon, "name": name_l, "desc": desc_l, "level": level_l, "button": btn}


func _select(i: int) -> void:
	selected = clampi(i, 0, rows.size() - 1)
	for k in rows.size():
		var sel := k == selected
		rows[k]["panel"].add_theme_stylebox_override("panel",
			_box(Color(0.16, 0.17, 0.22) if sel else Color(0.1, 0.11, 0.14),
				Color("ffd23a") if sel else Color("3e4954"), 2))


func _on_buy_pressed(i: int) -> void:
	_select(i)
	_buy()


func refresh() -> void:
	var entries: Array = game.shop_entries()
	coins_label.text = "COINS: %d" % game.coins
	for i in rows.size():
		var e: Dictionary = entries[i]
		var r: Dictionary = rows[i]
		r["name"].text = e["name"]
		r["desc"].text = e["desc"]
		r["level"].text = e["level"]
		r["icon"].frame = e["icon"]
		var btn: Button = r["button"]
		if e["maxed"]:
			btn.text = e["maxed_text"]
			btn.disabled = true
			r["name"].add_theme_color_override("font_color", Color("5d6b77"))
		else:
			btn.text = "%d COINS" % e["price"]
			btn.disabled = false
			var ok: bool = game.coins >= e["price"]
			btn.add_theme_color_override("font_color", Color("ffe680") if ok else Color("e0605a"))
			btn.add_theme_color_override("font_hover_color", Color("ffe680") if ok else Color("e0605a"))
			r["name"].add_theme_color_override("font_color", Color("e8eef2"))
	_select(selected)


func open() -> void:
	if active:
		return
	active = true
	visible = true
	selected = 0
	quote_label.text = '"%s"' % QUOTES[randi() % QUOTES.size()]
	msg_label.text = ""
	refresh()
	get_tree().paused = true
	get_tree().call_group("audio", "play_sfx", "open")
	get_tree().call_group("audio", "play_music", "shop")


func close() -> void:
	if not active:
		return
	active = false
	visible = false
	get_tree().paused = false
	get_tree().call_group("audio", "play_music", "level")
	closed.emit()


func _buy() -> void:
	var entries: Array = game.shop_entries()
	var res: Dictionary = game.shop_buy(entries[selected]["id"])
	msg_label.text = res["msg"]
	msg_label.add_theme_color_override("font_color", Color("7ee08a") if res["ok"] else Color("e0605a"))
	get_tree().call_group("audio", "play_sfx", "buy" if res["ok"] else "deny")
	if res.get("up", false):
		get_tree().call_group("audio", "play_sfx", "up")
	refresh()


func _input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode
		if k == KEY_UP or k == KEY_W:
			_select((selected + rows.size() - 1) % rows.size())
		elif k == KEY_DOWN or k == KEY_S:
			_select((selected + 1) % rows.size())
		elif k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_SPACE:
			_buy()
		elif k == KEY_ESCAPE or k == KEY_TAB or k == KEY_BACKSPACE:
			close()
		get_viewport().set_input_as_handled()
