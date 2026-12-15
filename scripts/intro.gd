extends CanvasLayer
## کات‌سین ابتدای بازی: شوالیه از راه دور برمی‌گرده تا قلمروش رو از دست اسلایم‌ها نجات بده.
## با Space / Enter / Esc / Tab / کلیک ماوس قابل رد کردنه.

signal finished

const STARTS := [0.0, 5.6, 11.2, 17.2, 23.0]
const END_TIME := 25.8
const GY := 400
const CAPTIONS := [
	[1.0, "Far beyond the mountains, a lone knight wandered the world..."],
	[3.6, "...far from the realm he had sworn to protect."],
	[6.0, "Then a dark glow rose over his homeland."],
	[8.8, "The slimes had come. They had swallowed the whole realm."],
	[11.8, "He marched through storm and night, and never once turned back."],
	[14.6, "Every step carried the same vow: to save his home."],
	[17.7, "At last, the gates of his realm stood before him."],
	[20.4, "The slimes would answer for what they had done."],
]

var t := 0.0
var skip_time := -1.0
var done := false
var thunder := [false, false]
var tex := {}
var scenes: Array = []
var torches: Array = []
var fade: ColorRect
var caption: Label
var hint: Label
var cap_idx := -1
var cap_start := 0.0

var knight1: Sprite2D
var glow1: Node2D
var glow2: Node2D
var slimes2: Array = []
var s3_mount: Array = []
var s3_castle: Array = []
var s3_torches: Array = []
var s3_road: Node2D
var knight3: Sprite2D
var rain: Array = []
var flash: ColorRect
var slimes4: Array = []
var title_label: Label
var sub_label: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	for n in ["ground_top", "ground_fill", "bg_mountains", "bg_castle", "stars",
			"knight", "slime", "torch", "gate"]:
		tex[n] = load("res://assets/%s.png" % n)

	scenes.append(_build_s1())
	scenes.append(_build_s2())
	scenes.append(_build_s3())
	scenes.append(_build_s4())
	scenes.append(_build_s5())
	for s in scenes:
		add_child(s)

	fade = _rect(self, Vector2.ZERO, Vector2(960, 540), Color(0, 0, 0, 1))
	_rect(self, Vector2(0, 0), Vector2(960, 54), Color.BLACK)
	_rect(self, Vector2(0, 486), Vector2(960, 54), Color.BLACK)

	caption = Label.new()
	caption.position = Vector2(40, 494)
	caption.size = Vector2(880, 38)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 22)
	caption.add_theme_color_override("font_color", Color("e8eef2"))
	add_child(caption)

	hint = Label.new()
	hint.text = "PRESS SPACE / CLICK TO SKIP"
	hint.position = Vector2(640, 14)
	hint.size = Vector2(300, 28)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color("ffd23a"))
	add_child(hint)


# ---------------------------------------------------------------- helpers
func _rect(parent: Node, pos: Vector2, dim: Vector2, col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = dim
	r.color = col
	parent.add_child(r)
	return r


func _tile(parent: Node, texture: Texture2D, pos: Vector2, dim: Vector2) -> void:
	var tr := TextureRect.new()
	tr.texture = texture
	tr.stretch_mode = TextureRect.STRETCH_TILE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.scale = Vector2(2, 2)
	tr.position = pos
	tr.size = dim / 2.0
	parent.add_child(tr)


func _spr(parent: Node, texture: Texture2D, pos: Vector2, hframes: int = 1,
		scl: float = 2.0, centered: bool = true) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.hframes = hframes
	s.centered = centered
	s.scale = Vector2(scl, scl)
	s.position = pos
	parent.add_child(s)
	return s


func _circle(radius: float, col: Color, segs: int = 24) -> Polygon2D:
	var pts := PackedVector2Array()
	for i in segs:
		var a := TAU * i / segs
		pts.append(Vector2(cos(a), sin(a)) * radius)
	var p := Polygon2D.new()
	p.polygon = pts
	p.color = col
	return p


func _glow(parent: Node, pos: Vector2, radius: float, col: Color) -> Node2D:
	var g := Node2D.new()
	g.position = pos
	for i in 6:
		g.add_child(_circle(radius * (1.0 - i * 0.15), Color(col.r, col.g, col.b, 0.13), 32))
	parent.add_child(g)
	return g


func _stars(parent: Node, alpha: float) -> void:
	var st := TextureRect.new()
	st.texture = tex["stars"]
	st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	st.size = Vector2(480, 270)
	st.scale = Vector2(2, 2)
	st.modulate.a = alpha
	parent.add_child(st)


func _ground(parent: Node) -> void:
	_tile(parent, tex["ground_top"], Vector2(0, GY), Vector2(960, 40))
	_tile(parent, tex["ground_fill"], Vector2(0, GY + 40), Vector2(960, 100))


func _torch(parent: Node, x: float) -> Sprite2D:
	var tr := _spr(parent, tex["torch"], Vector2(x, GY - 16), 2, 2.0)
	torches.append(tr)
	return tr


# ---------------------------------------------------------------- scenes
func _build_s1() -> Node2D:
	# شوالیه‌ی تنها، دور از خونه
	var s := Node2D.new()
	_rect(s, Vector2.ZERO, Vector2(960, 540), Color("232848"))
	_stars(s, 1.0)
	_spr(s, tex["bg_mountains"], Vector2(0, 230), 1, 2.0, false)
	var far := _spr(s, tex["bg_castle"], Vector2(640, 200), 1, 2.0, false)
	far.region_enabled = true
	far.region_rect = Rect2(320, 0, 160, 110)
	far.modulate = Color(0.85, 0.85, 1.0)
	glow1 = _glow(s, Vector2(780, 340), 170, Color("a050f0"))
	glow1.modulate.a = 0.0
	_ground(s)
	knight1 = _spr(s, tex["knight"], Vector2(230, 370), 5, 3.0)
	return s


func _build_s2() -> Node2D:
	# قلمرو زیر سیلاب اسلایم
	var s := Node2D.new()
	_rect(s, Vector2.ZERO, Vector2(960, 540), Color("2e2250"))
	_stars(s, 0.6)
	var m := _spr(s, tex["bg_mountains"], Vector2(0, 230), 1, 2.0, false)
	m.modulate = Color(0.9, 0.7, 1.0)
	var c := _spr(s, tex["bg_castle"], Vector2(0, 180), 1, 2.0, false)
	c.modulate = Color(1.0, 0.85, 1.0)
	glow2 = _glow(s, Vector2(480, 290), 330, Color("b060ff"))
	var goo := Node2D.new()
	s.add_child(goo)
	for x in range(0, 1000, 50):
		var b := _circle(20 + (x * 7) % 18, Color("6b3a95"), 16)
		b.position = Vector2(x, GY - 6)
		goo.add_child(b)
	for i in 14:
		var b2 := _circle(6 + (i * 5) % 6, Color("8a52b8"), 12)
		b2.position = Vector2(40 + i * 66, 250 + (i * 53) % 130)
		goo.add_child(b2)
	_ground(s)
	for i in 8:
		var sl := _spr(s, tex["slime"], Vector2(70 + i * 115, 384), 1, 2.0)
		sl.set_meta("phase", i * 0.9)
		slimes2.append(sl)
	return s


func _build_s3() -> Node2D:
	# راهپیمایی در طوفان
	var s := Node2D.new()
	_rect(s, Vector2.ZERO, Vector2(960, 540), Color("181c34"))
	_stars(s, 0.35)
	for i in 2:
		s3_mount.append(_spr(s, tex["bg_mountains"], Vector2(i * 960, 230), 1, 2.0, false))
	for i in 2:
		var c := _spr(s, tex["bg_castle"], Vector2(i * 960, 180), 1, 2.0, false)
		c.modulate = Color(0.8, 0.8, 1.0)
		s3_castle.append(c)
	s3_road = Node2D.new()
	s.add_child(s3_road)
	_tile(s3_road, tex["ground_top"], Vector2(0, GY), Vector2(1040, 40))
	_tile(s3_road, tex["ground_fill"], Vector2(0, GY + 40), Vector2(1040, 100))
	for i in 4:
		s3_torches.append(_torch(s, 0.0))
	knight3 = _spr(s, tex["knight"], Vector2(300, 370), 5, 3.0)
	for i in 46:
		var r := _rect(s, Vector2(randf() * 1100.0, randf() * 540.0), Vector2(2, 14), Color(0.75, 0.85, 1.0, 0.55))
		r.rotation = 0.16
		rain.append(r)
	flash = _rect(s, Vector2.ZERO, Vector2(960, 540), Color(1, 1, 1, 0))
	return s


func _build_s4() -> Node2D:
	# دروازه‌ی قلمرو
	var s := Node2D.new()
	_rect(s, Vector2.ZERO, Vector2(960, 540), Color("232848"))
	_stars(s, 0.8)
	_spr(s, tex["bg_mountains"], Vector2(0, 230), 1, 2.0, false)
	var c := _spr(s, tex["bg_castle"], Vector2(0, 180), 1, 2.0, false)
	c.modulate = Color(0.9, 0.85, 1.0)
	var g4 := _glow(s, Vector2(780, 300), 260, Color("a050f0"))
	g4.modulate.a = 0.6
	_tile(s, tex["ground_fill"], Vector2(680, GY - 280), Vector2(40, 280))
	_tile(s, tex["ground_fill"], Vector2(840, GY - 280), Vector2(40, 280))
	_tile(s, tex["ground_fill"], Vector2(680, GY - 320), Vector2(200, 40))
	_tile(s, tex["gate"], Vector2(720, GY - 240), Vector2(120, 240))
	_ground(s)
	_torch(s, 640.0)
	_torch(s, 920.0)
	_spr(s, tex["knight"], Vector2(250, 370), 5, 3.0)
	for i in 3:
		var sl := _spr(s, tex["slime"], Vector2(520 + i * 50, 384), 1, 2.0)
		sl.set_meta("x0", 520.0 + i * 50.0)
		slimes4.append(sl)
	return s


func _build_s5() -> Node2D:
	# کارت عنوان
	var s := Node2D.new()
	_rect(s, Vector2.ZERO, Vector2(960, 540), Color.BLACK)
	_stars(s, 1.0)
	_ground(s)
	title_label = Label.new()
	title_label.text = "PIXEL KNIGHT"
	title_label.position = Vector2(0, 150)
	title_label.size = Vector2(960, 90)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 72)
	title_label.add_theme_color_override("font_color", Color("ffd23a"))
	title_label.add_theme_color_override("font_outline_color", Color("6e1118"))
	title_label.add_theme_constant_override("outline_size", 12)
	title_label.modulate.a = 0.0
	s.add_child(title_label)
	sub_label = Label.new()
	sub_label.text = "A tale of slimes and steel"
	sub_label.position = Vector2(0, 250)
	sub_label.size = Vector2(960, 40)
	sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_label.add_theme_font_size_override("font_size", 24)
	sub_label.add_theme_color_override("font_color", Color("98a6b0"))
	sub_label.modulate.a = 0.0
	s.add_child(sub_label)
	_spr(s, tex["knight"], Vector2(480, 360), 5, 4.0)
	return s


# ---------------------------------------------------------------- animation
func _hop(sl: Sprite2D, tt: float, phase: float) -> void:
	var k := absf(sin(tt * 2.6 + phase))
	var sy := 1.75 + 0.5 * k
	sl.scale = Vector2(4.0 - sy, sy)
	sl.position.y = GY - 8.0 * sy - k * 26.0


func _animate(idx: int, delta: float) -> void:
	var k: float = t - STARTS[idx]
	var tf := int(t * 7.0) % 2
	for tr in torches:
		tr.frame = tf
	match idx:
		0:
			glow1.modulate.a = clampf((t - 3.4) / 2.0, 0.0, 1.0) * 0.85
			knight1.position.y = 370.0 + sin(t * 1.6)
		1:
			glow2.modulate.a = 0.38 + 0.12 * sin(t * 3.0)
			for sl in slimes2:
				_hop(sl, t, sl.get_meta("phase"))
		2:
			var off := k * 230.0
			for i in 2:
				s3_mount[i].position.x = i * 960.0 - fposmod(off * 0.12, 960.0)
				s3_castle[i].position.x = i * 960.0 - fposmod(off * 0.35, 960.0)
			s3_road.position.x = -fposmod(off, 40.0)
			for i in s3_torches.size():
				s3_torches[i].position.x = fposmod(i * 290.0 - off, 1160.0) - 100.0
			knight3.frame = [1, 2, 1, 3][int(k * 8.0) % 4]
			knight3.position.y = 370.0 - (2.0 if int(k * 8.0) % 2 == 1 else 0.0)
			for r in rain:
				r.position += Vector2(-120.0, 760.0) * delta
				if r.position.y > 540.0:
					r.position = Vector2(randf() * 1100.0, -20.0)
			if k >= 1.6 and not thunder[0]:
				thunder[0] = true
				get_tree().call_group("audio", "play_sfx", "thunder")
			if k >= 4.0 and not thunder[1]:
				thunder[1] = true
				get_tree().call_group("audio", "play_sfx", "thunder")
			var lit := (k > 1.6 and k < 1.72) or (k > 4.0 and k < 4.1) or (k > 4.22 and k < 4.3)
			flash.color.a = 0.55 if lit else 0.0
		3:
			for i in slimes4.size():
				var sl: Sprite2D = slimes4[i]
				_hop(sl, t, i * 1.3)
				sl.position.x = sl.get_meta("x0") - k * 14.0
		4:
			title_label.modulate.a = clampf((k - 0.5) / 1.0, 0.0, 1.0)
			sub_label.modulate.a = clampf((k - 1.3) / 1.0, 0.0, 1.0)


func _update_caption(idx: int) -> void:
	var cur := -1
	for i in CAPTIONS.size():
		if t >= CAPTIONS[i][0]:
			cur = i
	if idx == 4 or cur < 0:
		caption.text = ""
		cap_idx = -1
		return
	if cur != cap_idx:
		cap_idx = cur
		caption.text = CAPTIONS[cur][1]
		cap_start = CAPTIONS[cur][0]
	caption.visible_characters = int((t - cap_start) * 38.0)


func _process(delta: float) -> void:
	if done:
		return
	t += delta
	var idx := 0
	for i in STARTS.size():
		if t >= STARTS[i]:
			idx = i
	for i in scenes.size():
		scenes[i].visible = (i == idx)
	_animate(idx, delta)
	_update_caption(idx)

	var a := 0.0
	if t < 0.8:
		a = 1.0 - t / 0.8
	for i in range(1, STARTS.size()):
		var d := absf(t - STARTS[i])
		if d < 0.35:
			a = maxf(a, 1.0 - d / 0.35)
	if t > END_TIME - 0.8:
		a = maxf(a, (t - (END_TIME - 0.8)) / 0.8)
	var over := t >= END_TIME
	if skip_time >= 0.0:
		skip_time += delta
		a = maxf(a, skip_time / 0.5)
		over = over or skip_time >= 0.5
	fade.color.a = clampf(a, 0.0, 1.0)
	hint.visible = t > 0.8 and skip_time < 0.0

	if over:
		done = true
		finished.emit()


func _input(event: InputEvent) -> void:
	if done:
		return
	var press := false
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode
		press = k == KEY_SPACE or k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_ESCAPE or k == KEY_TAB or k == KEY_Z
	elif event is InputEventMouseButton and event.pressed:
		press = true
	if press:
		if skip_time < 0.0:
			skip_time = 0.0
			get_tree().call_group("audio", "play_sfx", "next")
		get_viewport().set_input_as_handled()
