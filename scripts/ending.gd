extends CanvasLayer
## اندینگ: شکسته شدن نفرین، خداحافظی پادشاه، بالا رفتن از برج، طلوع و برافراشتن پرچم، مرور سفر روی نقشه، آمار پایانی.
## با Esc / Tab / Space / Enter / کلیک رد می‌شه و به صفحه‌ی THE END می‌ره.

const BOUNDS := [16.0, 25.0, 36.0, 46.0]
const END_T := 46.0
const GY := 400
const CAPTIONS := [
	[0.8, "The Hollow King fell, and with him, the curse."],
	[4.2, "For a moment, the old king remembered who he was."],
	[8.4, "\"Thank you, brave knight. Raise my banner. Let Eldermoor wake.\""],
	[12.2, "And Aldric faded into the first light of morning."],
	[16.5, "He climbed the long stair, step after step..."],
	[20.4, "...toward the tallest tower, where the first light waits."],
	[25.6, "At dawn, he raised the banner of Eldermoor."],
	[30.0, "The bells rang once more, and the realm woke."],
	[36.6, "Every place he had fought through lay in sunlight."],
	[40.6, "But beyond the mountains, other kingdoms still whisper for a hero..."],
]
const PLACES := [Vector2(100, 300), Vector2(240, 236), Vector2(400, 300), Vector2(550, 230), Vector2(700, 170), Vector2(850, 104)]
const ROUTES := [
	[Vector2(100, 300), Vector2(150, 286), Vector2(200, 260), Vector2(240, 236)],
	[Vector2(240, 236), Vector2(290, 212), Vector2(340, 250), Vector2(370, 284), Vector2(400, 300)],
	[Vector2(400, 300), Vector2(456, 316), Vector2(500, 270), Vector2(524, 244), Vector2(550, 230)],
	[Vector2(550, 230), Vector2(600, 210), Vector2(650, 216), Vector2(676, 192), Vector2(700, 170)],
	[Vector2(700, 170), Vector2(744, 150), Vector2(790, 156), Vector2(824, 128), Vector2(850, 104)],
]
const NIGHT := [Color("10163a"), Color("161d48"), Color("1e2858"), Color("2a3068"), Color("3a3a78"), Color("4a4a84"), Color("5a4a80"), Color("6a4a78")]
const DAWN := [Color("2f4a8a"), Color("4a6aa8"), Color("6e8cc0"), Color("9ab0d0"), Color("f2c09a"), Color("f7a45a"), Color("f58a4a"), Color("f2703a")]

var game
var t := 0.0
var done := false
var skipped := false
var tex := {}
var scenes: Array = []
var fade: ColorRect
var bars: Array = []
var caption: Label
var hint: Label
var cap_idx := -1
var cap_start := 0.0
var sfx_done := {}

# scene A (hall)
var ghost: Sprite2D
var rays: Array = []
var sparks: Array = []
var hall_slimes: Array = []
var held_banner: Node2D
var knight_a: Sprite2D
# scene B (tower)
var wall: TextureRect
var steps: Array = []
var knight_b: Sprite2D
var glare: ColorRect
var slits: Array = []
# scene C (sunrise)
var bands: Array = []
var sun: Node2D
var sun_glow: Node2D
var mtn: Sprite2D
var cas: Sprite2D
var cloth: Polygon2D
var cloth_stripe: Polygon2D
var birds: Array = []
var knight_c: Sprite2D
var flare: ColorRect
# scene D (map)
var map_line: Line2D
var map_marks: Array = []
var map_knight: Sprite2D
# scene E (end)
var end_scene: Node2D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 60
	for n in ["ground_top", "ground_fill", "bg_mountains", "bg_castle", "stars", "knight", "slime",
			"npc_ghost", "map", "torch"]:
		tex[n] = load("res://assets/%s.png" % n)
	scenes.append(_build_hall())
	scenes.append(_build_tower())
	scenes.append(_build_sunrise())
	scenes.append(_build_map())
	end_scene = _build_end()
	scenes.append(end_scene)
	for s in scenes:
		add_child(s)

	fade = _rect(self, Vector2.ZERO, Vector2(960, 540), Color(0, 0, 0, 1))
	bars.append(_rect(self, Vector2(0, 0), Vector2(960, 54), Color.BLACK))
	bars.append(_rect(self, Vector2(0, 486), Vector2(960, 54), Color.BLACK))
	caption = Label.new()
	caption.position = Vector2(30, 494)
	caption.size = Vector2(900, 38)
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
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _tile(parent: Node, texture: Texture2D, pos: Vector2, dim: Vector2) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = texture
	tr.stretch_mode = TextureRect.STRETCH_TILE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.scale = Vector2(2, 2)
	tr.position = pos
	tr.size = dim / 2.0
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(tr)
	return tr


func _spr(parent: Node, texture: Texture2D, pos: Vector2, hframes: int = 1, scl: float = 2.0, centered: bool = true) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.hframes = hframes
	s.centered = centered
	s.scale = Vector2(scl, scl)
	s.position = pos
	parent.add_child(s)
	return s


func _circle(radius: float, col: Color, segs: int = 28) -> Polygon2D:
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
		g.add_child(_circle(radius * (1.0 - i * 0.15), Color(col.r, col.g, col.b, 0.12), 32))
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


func _label(parent: Node, text: String, pos: Vector2, dim: Vector2, size: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = dim
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


# ---------------------------------------------------------------- scenes
func _build_hall() -> Node2D:
	var s := Node2D.new()
	_rect(s, Vector2.ZERO, Vector2(960, 540), Color("1a1228"))
	for x in [90, 330, 570, 810]:
		_rect(s, Vector2(x, 60), Vector2(52, 345), Color("2a2040"))
		_rect(s, Vector2(x + 6, 60), Vector2(8, 345), Color("3e3060"))
	_tile(s, tex["ground_fill"], Vector2(0, GY), Vector2(960, 140))
	for i in 5:
		var poly := Polygon2D.new()
		var x0 := 200.0 + i * 140.0
		poly.polygon = PackedVector2Array([Vector2(x0, 54), Vector2(x0 + 30, 54), Vector2(x0 + 110, GY), Vector2(x0 - 80, GY)])
		poly.color = Color(1.0, 0.86, 0.45, 0.07)
		s.add_child(poly)
		rays.append(poly)
	# remains of the hollow king
	var goo := _circle(70.0, Color(0.35, 0.18, 0.5, 0.8), 24)
	goo.scale = Vector2(1.0, 0.16)
	goo.position = Vector2(700, GY - 4)
	s.add_child(goo)
	var crown := Polygon2D.new()
	crown.polygon = PackedVector2Array([Vector2(-18, 0), Vector2(-18, -16), Vector2(-9, -8), Vector2(0, -22), Vector2(9, -8), Vector2(18, -16), Vector2(18, 0)])
	crown.color = Color("ffd23a")
	crown.position = Vector2(700, GY - 6)
	s.add_child(crown)
	for i in 4:
		var sl := _spr(s, tex["slime"], Vector2(420 + i * 55, 384), 1, 2.0)
		hall_slimes.append(sl)
	ghost = _spr(s, tex["npc_ghost"], Vector2(700, 290), 1, 4.0)
	ghost.modulate.a = 0.0
	knight_a = _spr(s, tex["knight"], Vector2(300, 370), 5, 3.0)
	held_banner = Node2D.new()
	held_banner.position = Vector2(334, 330)
	var pole := _rect(held_banner, Vector2(-2, -50), Vector2(4, 100), Color("d6dee3"))
	pole.name = "Pole"
	var cl := Polygon2D.new()
	cl.polygon = PackedVector2Array([Vector2(2, -48), Vector2(44, -42), Vector2(36, -30), Vector2(44, -18), Vector2(2, -14)])
	cl.color = Color("c0272d")
	held_banner.add_child(cl)
	held_banner.modulate.a = 0.0
	s.add_child(held_banner)
	for i in 44:
		var sp := _rect(s, Vector2(randf() * 960.0, 54.0 + randf() * 430.0), Vector2(5, 5), Color(1.0, 0.9, 0.55, 0.8))
		sp.set_meta("v", randf_range(24.0, 90.0))
		sparks.append(sp)
	return s


func _build_tower() -> Node2D:
	var s := Node2D.new()
	_rect(s, Vector2.ZERO, Vector2(960, 540), Color("23212e"))
	wall = _tile(s, tex["ground_fill"], Vector2(0, -80), Vector2(960, 700))
	for i in 5:
		for x in [150, 770]:
			var sl := _rect(s, Vector2(x, 0), Vector2(18, 64), Color("ffe8a8"))
			sl.set_meta("base", i * 160.0)
			sl.set_meta("x", float(x))
			slits.append(sl)
	for i in 16:
		var st := Node2D.new()
		_tile(st, tex["ground_fill"], Vector2(0, 0), Vector2(80, 200))
		_tile(st, tex["ground_top"], Vector2(0, 0), Vector2(80, 40))
		s.add_child(st)
		steps.append(st)
	knight_b = _spr(s, tex["knight"], Vector2(480, 330), 5, 3.0)
	glare = _rect(s, Vector2.ZERO, Vector2(960, 540), Color(1.0, 0.93, 0.7, 0.0))
	return s


func _build_sunrise() -> Node2D:
	var s := Node2D.new()
	for i in 8:
		bands.append(_rect(s, Vector2(0, 40 + i * 41), Vector2(960, 42), NIGHT[i]))
	_stars(s, 0.8)
	sun_glow = _glow(s, Vector2(660, 380), 220, Color("ffd98a"))
	sun = Node2D.new()
	sun.position = Vector2(660, 380)
	sun.add_child(_circle(58.0, Color("fff0b0")))
	s.add_child(sun)
	mtn = _spr(s, tex["bg_mountains"], Vector2(0, 150), 1, 2.0, false)
	cas = _spr(s, tex["bg_castle"], Vector2(0, 122), 1, 2.0, false)
	_rect(s, Vector2(0, 330), Vector2(960, 40), Color("4a9a4a"))
	_rect(s, Vector2(0, 370), Vector2(960, 40), Color("5aaa50"))
	_tile(s, tex["ground_fill"], Vector2(0, GY + 4), Vector2(960, 140))
	_tile(s, tex["ground_top"], Vector2(0, GY), Vector2(960, 40))
	_rect(s, Vector2(470, 200), Vector2(6, 200), Color("d6dee3"))
	_rect(s, Vector2(466, 194), Vector2(14, 10), Color("ffd23a"))
	cloth = Polygon2D.new()
	cloth.color = Color("c0272d")
	s.add_child(cloth)
	cloth_stripe = Polygon2D.new()
	cloth_stripe.color = Color("ffd23a")
	s.add_child(cloth_stripe)
	knight_c = _spr(s, tex["knight"], Vector2(330, 370), 5, 3.0)
	for i in 6:
		var b := Line2D.new()
		b.width = 2.0
		b.default_color = Color("2a2030")
		b.add_point(Vector2(-9, -3))
		b.add_point(Vector2(0, 4))
		b.add_point(Vector2(9, -3))
		s.add_child(b)
		birds.append(b)
	flare = _rect(s, Vector2.ZERO, Vector2(960, 540), Color(1, 0.95, 0.8, 0.0))
	return s


func _build_map() -> Node2D:
	var s := Node2D.new()
	var bg := TextureRect.new()
	bg.texture = tex["map"]
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.size = Vector2(480, 270)
	bg.scale = Vector2(2, 2)
	bg.modulate = Color(1.0, 0.97, 0.88)
	s.add_child(bg)
	_label(s, "ELDERMOOR IS SAVED", Vector2(0, 58), Vector2(960, 40), 34, Color("3a2410"), HORIZONTAL_ALIGNMENT_CENTER)
	map_line = Line2D.new()
	map_line.width = 4.0
	map_line.default_color = Color("c0272d")
	s.add_child(map_line)
	for i in PLACES.size():
		var m := Node2D.new()
		m.position = PLACES[i]
		m.add_child(_circle(13.0, Color("3a2410")))
		var inner := _circle(9.0, Color("8a8f98"))
		inner.name = "Inner"
		m.add_child(inner)
		s.add_child(m)
		map_marks.append(m)
	map_knight = _spr(s, tex["knight"], PLACES[0] + Vector2(0, -26), 5, 2.0)
	return s


func _build_end() -> Node2D:
	var s := Node2D.new()
	_rect(s, Vector2.ZERO, Vector2(960, 540), Color.BLACK)
	_stars(s, 1.0)
	_label(s, "THE END", Vector2(0, 40), Vector2(960, 90), 76, Color("ffd23a"), HORIZONTAL_ALIGNMENT_CENTER)
	_label(s, "Thank you for playing PIXEL KNIGHT", Vector2(0, 128), Vector2(960, 30), 20, Color("98a6b0"), HORIZONTAL_ALIGNMENT_CENTER)
	var mins := int(game.play_time) / 60
	var secs := int(game.play_time) % 60
	var rows := [
		["SLIMES SLAIN", str(game.slain)],
		["COINS COLLECTED", str(game.coins + game.spent)],
		["TREASURES FOUND", "%d / 3" % game.chests_found],
		["DEATHS", str(game.deaths)],
		["SWORD", game.SWORD_NAMES[game.sword_lv]],
		["TIME", "%02d:%02d" % [mins, secs]],
		["FINAL SCORE", "%06d" % game.score],
	]
	var y := 186.0
	for r in rows:
		_label(s, r[0], Vector2(250, y), Vector2(260, 28), 22, Color("98a6b0"))
		_label(s, r[1], Vector2(520, y), Vector2(220, 28), 22, Color("e8eef2"), HORIZONTAL_ALIGNMENT_RIGHT)
		y += 36.0
	var again := _label(s, "PRESS ENTER OR CLICK TO PLAY AGAIN", Vector2(0, 462), Vector2(960, 30), 20, Color("ffd23a"), HORIZONTAL_ALIGNMENT_CENTER)
	again.name = "Again"
	_spr(s, tex["knight"], Vector2(150, 452), 5, 3.0)
	_label(s, "Made with Godot 4. Pixel art and music generated in code.", Vector2(0, 504), Vector2(960, 22), 14, Color("5d6b77"), HORIZONTAL_ALIGNMENT_CENTER)
	return s


# ---------------------------------------------------------------- animation
func _scene_index() -> int:
	if t < BOUNDS[0]:
		return 0
	if t < BOUNDS[1]:
		return 1
	if t < BOUNDS[2]:
		return 2
	if t < BOUNDS[3]:
		return 3
	return 4


func _sfx_once(id: String, at: float, sfx_name: String) -> void:
	if t >= at and not sfx_done.has(id):
		sfx_done[id] = true
		get_tree().call_group("audio", "play_sfx", sfx_name)


func _anim_hall(delta: float) -> void:
	var glowk := 0.07 + 0.05 * sin(t * 2.0) + clampf((t - 10.0) / 6.0, 0.0, 1.0) * 0.12
	for i in rays.size():
		rays[i].color.a = glowk * (0.7 + 0.3 * sin(t * 1.4 + i))
	ghost.modulate.a = clampf((t - 1.0) / 3.0, 0.0, 0.88) * (1.0 - clampf((t - 12.4) / 3.2, 0.0, 1.0))
	ghost.position.y = 290.0 + sin(t * 1.5) * 8.0 - clampf((t - 12.4) / 3.2, 0.0, 1.0) * 60.0
	for i in hall_slimes.size():
		var k := clampf((t - (1.5 + i * 0.7)) / 2.0, 0.0, 1.0)
		hall_slimes[i].scale = Vector2(2.0, 2.0) * (1.0 - k)
		hall_slimes[i].modulate.a = 1.0 - k
	held_banner.modulate.a = clampf((t - 10.2) / 1.2, 0.0, 1.0)
	held_banner.position.y = 330.0 + sin(t * 3.0) * 1.5
	var fast := clampf((t - 12.4) / 3.0, 0.0, 1.0)
	for sp in sparks:
		sp.position.y -= (sp.get_meta("v") * (1.0 + fast * 2.5)) * delta
		if sp.position.y < 54.0:
			sp.position.y = 486.0
			sp.position.x = randf() * 960.0
		sp.color.a = 0.4 + 0.5 * absf(sin(t * 3.0 + sp.position.x))
	_sfx_once("up1", 2.2, "up")
	_sfx_once("heart", 10.6, "heart")


func _anim_tower(delta: float) -> void:
	var k := t - BOUNDS[0]
	var off := fposmod(k * 110.0, 80.0)
	wall.position.y = -80.0 + fposmod(k * 90.0, 80.0)
	for sl in slits:
		var yy := fposmod(sl.get_meta("base") + k * 90.0, 800.0) - 120.0
		sl.position = Vector2(sl.get_meta("x"), yy)
	for i in steps.size():
		var idx := i - 6
		steps[i].position = Vector2(480.0 + idx * 80.0 - off - 40.0, 372.0 - idx * 40.0 + off * 0.5)
	knight_b.frame = [1, 2, 1, 3][int(k * 8.0) % 4]
	knight_b.position.y = 330.0 - (2.0 if int(k * 8.0) % 2 == 1 else 0.0)
	glare.color.a = clampf((k - 5.0) / 4.0, 0.0, 0.85)


func _anim_sunrise(delta: float) -> void:
	var k := t - BOUNDS[1]
	var p := clampf(k / 9.0, 0.0, 1.0)
	for i in bands.size():
		bands[i].color = NIGHT[i].lerp(DAWN[i], p)
	var sy := lerpf(392.0, 250.0, p)
	sun.position.y = sy
	sun_glow.position.y = sy
	sun_glow.modulate.a = 0.3 + p * 0.7
	var warm := Color(0.6, 0.5, 0.65).lerp(Color(1.0, 0.92, 0.85), p)
	mtn.modulate = warm
	cas.modulate = warm
	# banner rises up the pole
	var up := clampf((k - 2.2) / 4.6, 0.0, 1.0)
	var y0 := lerpf(340.0, 212.0, up)
	var wv := 4.0 * sin(t * 6.0)
	cloth.polygon = PackedVector2Array([Vector2(476, y0), Vector2(556 + wv, y0 + 8), Vector2(540 + wv * 0.6, y0 + 26), Vector2(556 + wv, y0 + 44), Vector2(476, y0 + 52)])
	cloth_stripe.polygon = PackedVector2Array([Vector2(476, y0 + 20), Vector2(548 + wv * 0.8, y0 + 22), Vector2(546 + wv * 0.8, y0 + 30), Vector2(476, y0 + 32)])
	knight_c.frame = 0
	for i in birds.size():
		var bx := fposmod(-60.0 + k * 70.0 + i * 170.0, 1100.0) - 70.0
		birds[i].position = Vector2(bx, 150.0 + i * 24.0 + sin(k * 2.0 + i) * 8.0)
		birds[i].scale.y = 0.4 + 0.6 * absf(sin(k * 9.0 + i))
		birds[i].modulate.a = clampf(p * 1.4, 0.0, 1.0)
	# bell + flare when the banner tops the pole
	flare.color.a = maxf(0.0, 0.0) if k < 6.8 else maxf(flare.color.a - delta * 0.6, 0.0)
	if k >= 6.8 and not sfx_done.has("flare"):
		flare.color.a = 0.55
	_sfx_once("flare", BOUNDS[1] + 6.8, "open")
	_sfx_once("up2", BOUNDS[1] + 7.0, "up")


func _anim_map(_delta: float) -> void:
	var k := t - BOUNDS[2]
	var f := clampf((k - 0.8) / 7.0, 0.0, 1.0)
	f = f * f * (3.0 - 2.0 * f)
	var total := 0.0
	var lens: Array = []
	for r in ROUTES:
		var l := 0.0
		for i in r.size() - 1:
			l += r[i].distance_to(r[i + 1])
		lens.append(l)
		total += l
	var want := total * f
	var pts := PackedVector2Array([PLACES[0]])
	var acc := 0.0
	var pos: Vector2 = PLACES[0]
	var reached := 0
	var stop := false
	for si in ROUTES.size():
		if stop:
			break
		var r: Array = ROUTES[si]
		for i in r.size() - 1:
			var seg_l: float = r[i].distance_to(r[i + 1])
			if acc + seg_l <= want:
				pts.append(r[i + 1])
				acc += seg_l
				pos = r[i + 1]
			else:
				var kk := (want - acc) / maxf(seg_l, 0.001)
				pos = r[i].lerp(r[i + 1], kk)
				pts.append(pos)
				stop = true
				break
		if not stop:
			reached = si + 1
	map_line.points = pts
	for i in map_marks.size():
		var inner: Polygon2D = map_marks[i].get_node("Inner")
		inner.color = Color("4fae5a") if i <= reached else Color("8a8f98")
	map_knight.position = pos + Vector2(0, -26 + sin(t * 8.0) * 2.0)
	map_knight.frame = 0 if f >= 1.0 or f <= 0.0 else [1, 2, 1, 3][int(t * 8.0) % 4]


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
	var idx := _scene_index()
	for i in scenes.size():
		scenes[i].visible = (i == idx)
	match idx:
		0:
			_anim_hall(delta)
		1:
			_anim_tower(delta)
		2:
			_anim_sunrise(delta)
		3:
			_anim_map(delta)
		4:
			var again: Label = end_scene.get_node("Again")
			again.modulate.a = 0.55 + 0.45 * sin(t * 4.0)
	_update_caption(idx)
	for b in bars:
		b.visible = idx != 4
	hint.visible = idx != 4 and t > 1.5
	var a := 0.0
	if t < 1.0:
		a = 1.0 - t / 1.0
	for i in BOUNDS.size():
		var d := absf(t - BOUNDS[i])
		if d < 0.5:
			a = maxf(a, 1.0 - d / 0.5)
	fade.color.a = clampf(a, 0.0, 1.0)


func _input(event: InputEvent) -> void:
	if done:
		return
	var press := false
	var kc := 0
	if event is InputEventKey and event.pressed and not event.echo:
		kc = event.physical_keycode
		press = true
	elif event is InputEventMouseButton and event.pressed:
		press = true
	if not press:
		return
	if t >= END_T:
		if kc == KEY_ENTER or kc == KEY_KP_ENTER or kc == KEY_SPACE or kc == KEY_R or kc == 0:
			done = true
			get_tree().paused = false
			get_tree().reload_current_scene()
	elif t > 1.5 and t < END_T - 0.6:
		t = END_T - 0.6
		get_tree().call_group("audio", "play_sfx", "next")
	get_viewport().set_input_as_handled()
