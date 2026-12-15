extends CanvasLayer
## نقشه‌ی راه: بعد از شکست هر باس (و با کلید Tab) نشون می‌ده شوالیه کجاست و هدف بعدی کجا و کیه.

signal closed

const PLACES := [
	{"name": "ELDERMOOR GATE", "pos": Vector2(100, 300)},
	{"name": "THE SLIME SEWERS", "pos": Vector2(240, 236)},
	{"name": "THE BLACK GATE", "pos": Vector2(400, 300)},
	{"name": "EMBER KEEP", "pos": Vector2(550, 230)},
	{"name": "THE THRONE ROOM", "pos": Vector2(700, 170)},
	{"name": "THE ROYAL TOWER", "pos": Vector2(850, 104)},
]
const ROUTES := [
	[Vector2(100, 300), Vector2(150, 286), Vector2(200, 260), Vector2(240, 236)],
	[Vector2(240, 236), Vector2(290, 212), Vector2(340, 250), Vector2(370, 284), Vector2(400, 300)],
	[Vector2(400, 300), Vector2(456, 316), Vector2(500, 270), Vector2(524, 244), Vector2(550, 230)],
	[Vector2(550, 230), Vector2(600, 210), Vector2(650, 216), Vector2(676, 192), Vector2(700, 170)],
	[Vector2(700, 170), Vector2(744, 150), Vector2(790, 156), Vector2(824, 128), Vector2(850, 104)],
]
const FALLEN := ["", "THE SLIME KING HAS FALLEN!", "SIR MORDRAKE HAS FALLEN!", "EMBER THE DRAKE HAS FALLEN!", "THE HOLLOW KING HAS FALLEN!"]
const OBJECTIVES := [
	{},
	{
		"title": "THE SLIME SEWERS", "who": "THE SLIME KING", "danger": "LOW",
		"text": "A crowned slime rules the sewers beneath the keep. Follow the old road east. A merchant waits at the camp before the gate.",
	},
	{
		"title": "THE BLACK GATE", "who": "SIR MORDRAKE, THE BLACK KNIGHT", "danger": "HIGH",
		"text": "The flood is ebbing, but a storm gathers on the road. Reach the old gate, where a cursed knight still keeps his watch.",
	},
	{
		"title": "EMBER KEEP", "who": "EMBER, THE CURSED DRAKE", "danger": "DEADLY",
		"text": "Cross the pit beyond the gate. A ghost is said to wander there. The keep's drake burns with a fire that remembers nothing.",
	},
	{
		"title": "THE THRONE ROOM", "who": "THE HOLLOW KING", "danger": "NIGHTMARE",
		"text": "The last gate stands open. Upon the throne sits something that wears a king's face. The curse ends here. Visit the merchant first.",
	},
	{
		"title": "THE ROYAL TOWER", "who": "NO GUARDIAN REMAINS", "danger": "NONE",
		"text": "The curse is lifting. Climb to the tower where the banner of Eldermoor waits, and raise it toward the dawn.",
	},
]

var active := false
var lock := 0.0
var t := 0.0
var done_count := 0
var animate := false
var markers: Array = []
var rings: Array = []
var knight: Sprite2D
var line_done: Line2D
var line_anim: Line2D
var fallen_label: Label
var head_label: Label
var who_label: Label
var text_label: Label
var hint_label: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 25
	visible = false

	var bg := TextureRect.new()
	bg.texture = load("res://assets/map.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.size = Vector2(480, 270)
	bg.scale = Vector2(2, 2)
	add_child(bg)

	var title := Label.new()
	title.text = "THE REALM OF ELDERMOOR"
	title.position = Vector2(0, 12)
	title.size = Vector2(960, 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color("3a2410"))
	title.add_theme_color_override("font_outline_color", Color("e8d9b0"))
	title.add_theme_constant_override("outline_size", 8)
	add_child(title)

	line_done = _line(Color("c0272d"))
	line_anim = _line(Color("c0272d"))

	for i in PLACES.size():
		var m := Node2D.new()
		m.position = PLACES[i]["pos"]
		m.add_child(_circle(13.0, Color("3a2410")))
		var inner := _circle(9.0, Color("8a8f98"))
		inner.name = "Inner"
		m.add_child(inner)
		add_child(m)
		markers.append(m)
		var ring := Line2D.new()
		ring.width = 3.0
		ring.default_color = Color("c0272d")
		ring.closed = true
		for k in 24:
			var a := TAU * k / 24.0
			ring.add_point(Vector2(cos(a), sin(a)) * 19.0)
		ring.visible = false
		m.add_child(ring)
		rings.append(ring)
		var lb := Label.new()
		lb.text = PLACES[i]["name"]
		lb.position = PLACES[i]["pos"] + Vector2(-80, 16)
		lb.size = Vector2(160, 22)
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.add_theme_font_size_override("font_size", 15)
		lb.add_theme_color_override("font_color", Color("2a1808"))
		lb.add_theme_color_override("font_outline_color", Color("e8d9b0"))
		lb.add_theme_constant_override("outline_size", 5)
		add_child(lb)

	knight = Sprite2D.new()
	knight.texture = load("res://assets/knight.png")
	knight.hframes = 5
	knight.scale = Vector2(2, 2)
	add_child(knight)

	var panel := Panel.new()
	panel.position = Vector2(40, 366)
	panel.size = Vector2(880, 160)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.11, 0.96)
	sb.border_color = Color("c9a45a")
	sb.set_border_width_all(4)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	fallen_label = _plabel(panel, Vector2(20, 6), 17, Color("7ee08a"))
	head_label = _plabel(panel, Vector2(20, 28), 26, Color("ffd23a"))
	who_label = _plabel(panel, Vector2(20, 62), 17, Color("ff8a6a"))
	text_label = _plabel(panel, Vector2(20, 88), 16, Color("e8eef2"))
	text_label.size = Vector2(840, 44)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label = _plabel(panel, Vector2(560, 134), 14, Color("98a6b0"))
	hint_label.size = Vector2(300, 20)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint_label.text = "[SPACE] continue"


func _line(col: Color) -> Line2D:
	var l := Line2D.new()
	l.width = 4.0
	l.default_color = col
	add_child(l)
	return l


func _plabel(parent: Node, pos: Vector2, size: int, col: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


func _circle(radius: float, col: Color) -> Polygon2D:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(Vector2(cos(a), sin(a)) * radius)
	var p := Polygon2D.new()
	p.polygon = pts
	p.color = col
	return p


func _route_points(seg: int) -> Array:
	return ROUTES[seg]


func _partial(points: Array, f: float) -> PackedVector2Array:
	var total := 0.0
	for i in points.size() - 1:
		total += points[i].distance_to(points[i + 1])
	var want := total * clampf(f, 0.0, 1.0)
	var out := PackedVector2Array([points[0]])
	var acc := 0.0
	for i in points.size() - 1:
		var seg_len: float = points[i].distance_to(points[i + 1])
		if acc + seg_len >= want:
			var k := (want - acc) / maxf(seg_len, 0.001)
			out.append(points[i].lerp(points[i + 1], k))
			return out
		acc += seg_len
		out.append(points[i + 1])
	return out


func open(done: int, do_animate: bool) -> void:
	if active:
		return
	active = true
	visible = true
	done_count = clampi(done, 0, 4)
	animate = do_animate
	t = 0.0
	lock = 0.6
	var to_idx := done_count + 1
	for i in markers.size():
		var inner: Polygon2D = markers[i].get_node("Inner")
		if i <= done_count:
			inner.color = Color("4fae5a")
		elif i == to_idx:
			inner.color = Color("e8453c")
		else:
			inner.color = Color("8a8f98")
		rings[i].visible = i == to_idx
	var obj: Dictionary = OBJECTIVES[to_idx]
	fallen_label.text = FALLEN[done_count]
	head_label.text = "NEXT OBJECTIVE:  %s" % obj["title"]
	who_label.text = "Guardian: %s        Danger: %s" % [obj["who"], obj["danger"]]
	text_label.text = obj["text"]
	# completed route (solid red)
	var pts := PackedVector2Array()
	for s in done_count:
		for p in ROUTES[s]:
			if pts.size() == 0 or pts[pts.size() - 1] != p:
				pts.append(p)
	line_done.points = pts
	line_anim.points = PackedVector2Array()
	knight.position = PLACES[done_count]["pos"] + Vector2(0, -26)
	get_tree().paused = true
	get_tree().call_group("audio", "play_sfx", "map")
	get_tree().call_group("audio", "play_music", "map")


func close() -> void:
	if not active:
		return
	active = false
	visible = false
	get_tree().paused = false
	get_tree().call_group("audio", "play_music", "level")
	closed.emit()


func _process(delta: float) -> void:
	if not active:
		return
	t += delta
	lock = maxf(lock - delta, 0.0)
	var to_idx := done_count + 1
	var pulse := 1.0 + 0.18 * sin(t * 6.0)
	markers[to_idx].scale = Vector2(pulse, pulse)
	var f := 0.0
	if animate:
		f = clampf((t - 0.7) / 2.8, 0.0, 1.0)
		f = f * f * (3.0 - 2.0 * f)
	var seg_pts: Array = ROUTES[done_count]
	var part := _partial(seg_pts, f)
	line_anim.points = part if animate else PackedVector2Array()
	var pos: Vector2 = part[part.size() - 1] if animate else PLACES[done_count]["pos"]
	knight.position = pos + Vector2(0, -26 + sin(t * 8.0) * 2.0)
	knight.frame = 0 if (not animate or f >= 1.0 or f <= 0.0) else [1, 2, 1, 3][int(t * 8.0) % 4]
	if animate and f >= 1.0:
		markers[to_idx].get_node("Inner").color = Color("e8453c") if int(t * 3.0) % 2 == 0 else Color("ffb0a0")


func _input(event: InputEvent) -> void:
	if not active:
		return
	var press := false
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode
		press = k == KEY_SPACE or k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_ESCAPE or k == KEY_TAB or k == KEY_N
	elif event is InputEventMouseButton and event.pressed:
		press = true
	if press:
		if lock <= 0.0:
			close()
		get_viewport().set_input_as_handled()
