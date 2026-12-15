extends Node2D

const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const BlockScript = preload("res://scripts/block.gd")
const ArenaScript = preload("res://scripts/arena.gd")
const DialogScript = preload("res://scripts/dialog.gd")
const IntroScript = preload("res://scripts/intro.gd")
const AudioScript = preload("res://scripts/audio.gd")
const TouchControlsScript = preload("res://scripts/touch_controls.gd")
const ShopScript = preload("res://scripts/shop.gd")
const MapScript = preload("res://scripts/map_view.gd")
const EventsScript = preload("res://scripts/events.gd")
const WeatherScript = preload("res://scripts/weather.gd")
const EndingScript = preload("res://scripts/ending.gd")

const GROUND_Y := 440
const TOWER_X := 11420
const START_LIVES := 3
const HEART_CAP := 6
const POWER_TIME := 18.0
const POTION_MAX := 5
const SHOP_X := [2900, 6080, 7930, 9760]
const SWORD_NAMES := ["", "OLD SWORD", "STEEL BLADE", "KNIGHT'S CLAYMORE", "DRAGONBANE"]
const SWORD_COST := [0, 0, 30, 70, 130]
const ARMOR_NAMES := ["NO ARMOR", "LEATHER ARMOR", "CHAIN MAIL", "PLATE ARMOR"]
const ARMOR_COST := [0, 30, 60, 110]
const ARMOR_PIPS := [0, 1, 2, 4]
const BOOTS_NAMES := ["BARE FEET", "WINGED BOOTS I", "WINGED BOOTS II", "WINGED BOOTS III"]
const BOOTS_COST := [0, 40, 80, 130]
const SKY := Color("3e4670")

# هر باس: لور (سه صفحه، قابل اسکیپ با ESC) و محل میدان نبرد
const BOSSES := [
	{
		"name": "THE SLIME KING", "kind": 0, "left": 3120,
		"tex": "boss_slime", "frames": 1, "scale": 3.0,
		"pages": [
			"Long ago he was only a drop of water in the castle moat, drifting through the dark without a name.",
			"Then the old king's crown slipped from a tower and sank beside him. The little drop learned, for the first time, what it was to want something.",
			"Now he reigns over the sewers beneath the keep, wearing a stolen crown and a hunger that never ends. Turn back, little knight.",
		],
	},
	{
		"name": "SIR MORDRAKE, THE BLACK KNIGHT", "kind": 1, "left": 6440,
		"tex": "boss_knight", "frames": 5, "scale": 5.0,
		"pages": [
			"Sir Mordrake was once the finest blade in the king's guard. He never lost a duel, and never broke an oath.",
			"When the curse fell on the castle, he swore to hold this gate until the king returned.",
			"The king never came back. Mordrake still keeps his watch, and the oath is all that is left of him. No one passes.",
		],
	},
	{
		"name": "EMBER, THE CURSED DRAKE", "kind": 2, "left": 8520,
		"tex": "boss_drake", "frames": 3, "scale": 3.0,
		"pages": [
			"Beneath the throne room slept a drake, bound by an ancient pact to guard the heart of the castle.",
			"The curse burned the pact away. Now only the fire remains, and the fire remembers nothing.",
			"End its sorrow, knight. Beyond this gate lies the throne room, and the one who wears the crown of slime.",
		],
	},
	{
		"name": "THE HOLLOW KING", "kind": 3, "left": 10040,
		"tex": "boss_king", "frames": 3, "scale": 2.0,
		"pages": [
			"I am Aldric, king of Eldermoor. Or what is left of him.",
			"Grief opened the sewers, and the slimes rose to comfort me. I wore their sorrow like a crown, and the realm drowned.",
			"You wear the shield of my old guard, knight. Then you know what must be done. Do not hold back.",
		],
	},
]

var tex := {}
var player
var dialog
var arenas: Array = []
static var intro_seen := false
var intro
var audio
var touch_ui
var shop_ui
var map_ui
var sword_lv := 1
var armor_lv := 0
var armor := 0
var boots_lv := 0
var magnet := false
var potions := 0
var interactables: Array = []
var events
var weather
var weather_tint := Color.WHITE
var arena_tint := Color.WHITE
var modulates: Array = []
var sky_stars: TextureRect
var dark_layer: CanvasLayer
var dark_rect: TextureRect
var darkness := 0.0
var play_time := 0.0
var deaths := 0
var spent := 0
var chests_found := 0
var slain := 0
var shop_nodes: Array = []
var interact_prev := false
var armor_icons: Array = []
var focus_label: Label
var max_lives := START_LIVES
var lives := START_LIVES
var power_label: Label
var power_icon: Sprite2D
var checkpoint_x := 100.0
var coins := 0
var score := 0
var won := false
var respawning := false
var anim_tick := -1

var hud_label: Label
var msg_label: Label
var toast_label: Label
var toast_tween: Tween
var hearts: Array = []
var boss_ui: Control
var boss_name_label: Label
var boss_fill: ColorRect


func _ready() -> void:
	RenderingServer.set_default_clear_color(SKY)
	for n in ["ground_top", "ground_fill", "brick", "coin", "torch", "flag", "stars",
			"bg_mountains", "bg_castle", "checkpoint", "heart", "potion", "dracula_heart", "shop", "armor_pip", "tower"]:
		tex[n] = load("res://assets/%s.png" % n)
	_build_background()
	_build_hud()
	_build_level()
	_build_arenas()
	dialog = DialogScript.new()
	add_child(dialog)
	touch_ui = TouchControlsScript.new()
	add_child(touch_ui)
	audio = AudioScript.new()
	add_child(audio)
	add_to_group("game")
	shop_ui = ShopScript.new()
	shop_ui.game = self
	add_child(shop_ui)
	map_ui = MapScript.new()
	add_child(map_ui)
	events = EventsScript.new()
	events.game = self
	add_child(events)
	weather = WeatherScript.new()
	weather.game = self
	add_child(weather)
	_build_dark()
	_spawn_player()
	_update_hud()

	if not intro_seen:
		intro_seen = true
		intro = IntroScript.new()
		add_child(intro)
		intro.finished.connect(_on_intro_finished)
		get_tree().paused = true
		audio.play_music("intro")
	else:
		audio.play_music("level")


func _on_intro_finished() -> void:
	get_tree().paused = false
	intro.queue_free()
	audio.play_music("level")
	toast("SLAY THE SLIMES. REACH THE BANNER.")


func _process(delta: float) -> void:
	focus_label.visible = not get_window().has_focus() and int(Time.get_ticks_msec() / 500.0) % 2 == 0
	var alive: bool = is_instance_valid(player) and not player.dead
	var powered: bool = alive and player.power > 0.0
	if powered:
		power_label.text = "POWER  %d" % int(ceil(player.power))
	elif alive and potions > 0:
		power_label.text = "POTION x%d  [Q]" % potions
	power_label.visible = powered or (alive and potions > 0)
	power_icon.visible = power_label.visible
	# تاجرها
	var near = null
	if alive and not player.frozen and not won:
		for s in interactables:
			if absf(player.global_position.x - s.position.x) < 70.0 and absf(player.global_position.y - GROUND_Y) < 80.0:
				near = s
	for s in interactables:
		s.get_node("Prompt").visible = (s == near)
	touch_ui.set_interact_visible(near != null)
	var idown := _key_down([KEY_E, KEY_DOWN, KEY_S]) or TouchControlsScript.interact
	if idown and not interact_prev and near != null:
		interact_with(near)
	interact_prev = idown
	play_time += delta
	_update_dark(delta, alive)
	# آهن‌ربای سکه
	if magnet and alive:
		for c in get_tree().get_nodes_in_group("coin_pickups"):
			var d: Vector2 = player.global_position - c.global_position
			if d.length() < 170.0:
				c.global_position += d.normalized() * 480.0 * delta
	var t := int(Time.get_ticks_msec() / 130.0)
	if t == anim_tick:
		return
	anim_tick = t
	get_tree().call_group("coins", "set_frame", [0, 1, 2, 1][t % 4])
	get_tree().call_group("torches", "set_frame", int(t / 2.0) % 2)
	get_tree().call_group("cp_lit", "set_frame", 1 + int(t / 2.0) % 2)
	get_tree().call_group("dracula_hearts", "set_frame", int(t / 3.0) % 2)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		touch_ui.dim()
		if event.physical_keycode == KEY_R:
			get_tree().reload_current_scene()
		elif event.physical_keycode == KEY_M:
			toast("SOUND OFF" if audio.toggle_mute() else "SOUND ON")
		elif event.physical_keycode == KEY_Q:
			use_potion()
		elif event.physical_keycode == KEY_TAB or event.physical_keycode == KEY_N:
			_open_map_manual()
	elif event is InputEventMouseButton and event.pressed:
		if won:
			get_tree().reload_current_scene()
		elif Rect2(14, 108, 270, 34).has_point(event.position):
			use_potion()


# ---------------------------------------------------------------- HUD
func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	for i in HEART_CAP:
		var h := Sprite2D.new()
		h.texture = tex["heart"]
		h.hframes = 2
		h.scale = Vector2(3, 3)
		h.position = Vector2(40 + i * 36, 30)
		layer.add_child(h)
		hearts.append(h)

	for i in 4:
		var ap := Sprite2D.new()
		ap.texture = tex["armor_pip"]
		ap.hframes = 2
		ap.scale = Vector2(3, 3)
		ap.position = Vector2(38 + i * 30, 66)
		layer.add_child(ap)
		armor_icons.append(ap)

	power_icon = Sprite2D.new()
	power_icon.texture = tex["potion"]
	power_icon.scale = Vector2(2, 2)
	power_icon.position = Vector2(34, 128)
	power_icon.visible = false
	layer.add_child(power_icon)
	power_label = Label.new()
	power_label.position = Vector2(54, 114)
	_style_label(power_label, 20)
	power_label.add_theme_color_override("font_color", Color("ff8a6a"))
	power_label.visible = false
	layer.add_child(power_label)

	hud_label = Label.new()
	hud_label.position = Vector2(20, 84)
	_style_label(hud_label, 22)
	layer.add_child(hud_label)

	msg_label = Label.new()
	msg_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(msg_label, 48)
	layer.add_child(msg_label)

	toast_label = Label.new()
	toast_label.position = Vector2(0, 175)
	toast_label.size = Vector2(960, 40)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.modulate.a = 0.0
	_style_label(toast_label, 30)
	toast_label.add_theme_color_override("font_color", Color("ffd23a"))
	layer.add_child(toast_label)

	focus_label = Label.new()
	focus_label.text = "CLICK THE GAME WINDOW TO ENABLE THE KEYBOARD"
	focus_label.position = Vector2(0, 250)
	focus_label.size = Vector2(960, 40)
	focus_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(focus_label, 26)
	focus_label.add_theme_color_override("font_color", Color("ffd23a"))
	focus_label.visible = false
	layer.add_child(focus_label)

	var help := Label.new()
	help.text = "A/D move   Space jump   J attack   Shift run   E shop   Q potion   Tab map   M mute   R restart"
	help.position = Vector2(170, 10)
	help.size = Vector2(780, 24)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style_label(help, 14)
	layer.add_child(help)

	# نوار جون باس
	boss_ui = Control.new()
	boss_ui.visible = false
	layer.add_child(boss_ui)
	boss_name_label = Label.new()
	boss_name_label.position = Vector2(180, 432)
	boss_name_label.size = Vector2(600, 30)
	boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(boss_name_label, 20)
	boss_ui.add_child(boss_name_label)
	var bg := ColorRect.new()
	bg.position = Vector2(280, 466)
	bg.size = Vector2(400, 18)
	bg.color = Color("1c1c28")
	boss_ui.add_child(bg)
	boss_fill = ColorRect.new()
	boss_fill.position = Vector2(284, 470)
	boss_fill.size = Vector2(392, 10)
	boss_fill.color = Color("c0272d")
	boss_ui.add_child(boss_fill)


func _style_label(l: Label, size: int) -> void:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("e8eef2"))
	l.add_theme_color_override("font_outline_color", Color("1c1c28"))
	l.add_theme_constant_override("outline_size", 8)


func _update_hud() -> void:
	hud_label.text = "COINS x %d     SCORE %06d" % [coins, score]
	for i in hearts.size():
		hearts[i].visible = i < max_lives
		hearts[i].frame = 0 if i < lives else 1
	for i in armor_icons.size():
		armor_icons[i].visible = i < armor_cap()
		armor_icons[i].frame = 0 if i < armor else 1


func toast(text: String) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	if toast_tween:
		toast_tween.kill()
	toast_tween = create_tween()
	toast_tween.tween_interval(1.5)
	toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.6)


func set_boss_bar(boss_name: String, ratio: float) -> void:
	boss_name_label.text = boss_name
	boss_ui.visible = true
	set_boss_ratio(ratio)


func set_boss_ratio(ratio: float) -> void:
	boss_fill.size.x = 392.0 * clampf(ratio, 0.0, 1.0)


func hide_boss_bar() -> void:
	boss_ui.visible = false


func add_score(n: int) -> void:
	score += n
	_update_hud()


func audio_boss_clear() -> void:
	audio.play_jingle("boss")
	await get_tree().create_timer(3.8).timeout
	if is_inside_tree() and not won and not respawning and not map_ui.active and not shop_ui.active:
		audio.play_music("level")


func clear_hazards() -> void:
	for n in get_tree().get_nodes_in_group("hazards"):
		n.queue_free()


# ---------------------------------------------------------------- helpers
func _tile(parent: Node, texture: Texture2D, pos: Vector2, dim: Vector2) -> void:
	var t := TextureRect.new()
	t.texture = texture
	t.stretch_mode = TextureRect.STRETCH_TILE
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.scale = Vector2(2, 2)
	t.position = pos
	t.size = dim / 2.0
	parent.add_child(t)


func _solid(x: float, y: float, w: float, h: float, kind: String) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector2(x + w / 2.0, y + h / 2.0)
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(w, h)
	cs.shape = shape
	body.add_child(cs)
	var origin := Vector2(-w / 2.0, -h / 2.0)
	match kind:
		"ground":
			_tile(body, tex["ground_top"], origin, Vector2(w, 40))
			if h > 40:
				_tile(body, tex["ground_fill"], origin + Vector2(0, 40), Vector2(w, h - 40))
		"brick":
			_tile(body, tex["brick"], origin, Vector2(w, h))
		_:
			_tile(body, tex["ground_fill"], origin, Vector2(w, h))
	add_child(body)


func _sprite(texture: Texture2D, pos: Vector2, hframes: int = 1) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.hframes = hframes
	s.scale = Vector2(2, 2)
	s.position = pos
	return s


# ---------------------------------------------------------------- background
func _build_background() -> void:
	var sky := CanvasLayer.new()
	sky.layer = -10
	add_child(sky)
	var stars := TextureRect.new()
	stars.texture = tex["stars"]
	stars.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stars.size = Vector2(480, 270)
	stars.scale = Vector2(2, 2)
	sky.add_child(stars)
	sky_stars = stars
	var cm_sky := CanvasModulate.new()
	sky.add_child(cm_sky)
	modulates.append(cm_sky)

	var pb := ParallaxBackground.new()
	pb.layer = -5
	add_child(pb)
	var cm_pb := CanvasModulate.new()
	pb.add_child(cm_pb)
	modulates.append(cm_pb)
	var cm_w := CanvasModulate.new()
	add_child(cm_w)
	modulates.append(cm_w)
	_add_parallax(pb, tex["bg_mountains"], 0.12, GROUND_Y + 40)
	_add_parallax(pb, tex["bg_castle"], 0.3, GROUND_Y + 30)


func _add_parallax(pb: ParallaxBackground, texture: Texture2D, factor: float, bottom_y: float) -> void:
	var layer := ParallaxLayer.new()
	layer.motion_scale = Vector2(factor, 1.0)
	layer.motion_mirroring = Vector2(texture.get_width() * 2, 0)
	var s := Sprite2D.new()
	s.texture = texture
	s.centered = false
	s.scale = Vector2(2, 2)
	s.position = Vector2(0, bottom_y - texture.get_height() * 2)
	layer.add_child(s)
	pb.add_child(layer)


# ---------------------------------------------------------------- level
func _build_level() -> void:
	var ground := [[0, 1200], [1360, 2400], [2560, 4400], [4560, 5600], [5760, 7540], [7860, 11600]]
	for g in ground:
		_solid(g[0], GROUND_Y, g[1] - g[0], 200, "ground")
		# مشعل‌ها
		var tx: float = g[0] + 150.0
		while tx < g[1] - 100.0:
			var torch := _sprite(tex["torch"], Vector2(tx, GROUND_Y - 16), 2)
			torch.z_index = -4
			torch.add_to_group("torches")
			add_child(torch)
			tx += 450.0

	var platforms := [[700, 340, 160], [1500, 340, 120], [2000, 340, 160], [2300, 340, 120], [1860, 260, 120],
		[4620, 340, 160], [4900, 340, 200], [5200, 340, 120], [5350, 260, 120], [4880, 200, 200],
		[8160, 340, 160], [8320, 260, 120]]
	for p in platforms:
		_solid(p[0], p[1], p[2], 40, "brick")

	var blocks := [[400, 280], [440, 280], [480, 280], [1000, 280], [1700, 280], [1740, 280],
		[2820, 280], [2860, 280], [4300, 280], [4340, 280], [4840, 280], [5500, 280],
		[7500, 280], [7940, 280], [7980, 280]]
	for b in blocks:
		var blk = BlockScript.new()
		blk.position = Vector2(b[0] + 20, b[1] + 20)
		blk.activated.connect(_on_block_activated.bind(blk))
		add_child(blk)

	# سکه‌ها
	_coin_row(720, 310, 4)
	_coin_row(1500, 310, 3)
	_coin_row(2000, 310, 4)
	_coin_row(600, 400, 3)
	_coin_row(2900, 400, 4)
	_coin_row(4640, 310, 4)
	_coin_row(4900, 310, 5)
	_coin_row(5200, 310, 3)
	_coin_row(7450, 400, 2)
	_coin_row(8170, 310, 4)
	_coin_row(800, 400, 3)
	_coin_row(1620, 400, 3)
	_coin_row(2250, 400, 3)
	_coin_row(4150, 400, 4)
	_coin_row(4700, 400, 4)
	_coin_row(5300, 400, 3)
	_coin_row(6150, 400, 4)
	_coin_row(4900, 168, 2)
	for cx in [1280, 2480, 4480, 5680]:
		_add_coin(Vector2(cx - 40, 370))
		_add_coin(Vector2(cx, 330))
		_add_coin(Vector2(cx + 40, 370))

	# دشمن‌ها
	for ed in [[780, 0], [900, 0], [1150, 4], [1500, 0], [1800, 2], [2200, 0], [2900, 1], [4250, 1], [4700, 0], [5000, 2],
			[5300, 1], [5450, 0], [5550, 4], [8100, 1], [8350, 2], [8450, 1]]:
		spawn_enemy(Vector2(ed[0], GROUND_Y - 16), ed[1])

	# سیو پوینت‌ها
	for cpx in [2700, 5900, 8040, 9640]:
		_add_checkpoint(cpx)

	_build_shops()
	_build_items()
	_build_tower()


func spawn_enemy(pos: Vector2, kind: int) -> Node:
	var e = EnemyScript.new()
	e.kind = kind
	e.position = pos
	e.stomped.connect(func():
		score += 100 * (1 + e.kind)
		coins += e.reward
		slain += 1
		popup_text("+%d" % e.reward, e.global_position + Vector2(0, -34))
		_update_hud()
	)
	add_child(e)
	return e


func _build_tower() -> void:
	var root := Node2D.new()
	root.position = Vector2(TOWER_X, GROUND_Y)
	root.z_index = -2
	root.add_child(_sprite(tex["tower"], Vector2(0, -64)))
	add_child(root)
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	area.position = Vector2(TOWER_X, GROUND_Y - 40)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(50, 100)
	cs.shape = sh
	area.add_child(cs)
	area.body_entered.connect(func(b):
		if b.is_in_group("player") and not b.dead and not won:
			start_ending()
	)
	add_child(area)


func _build_arenas() -> void:
	for b in BOSSES:
		var a = ArenaScript.new()
		a.game = self
		a.kind = b["kind"]
		a.left = b["left"]
		a.right = b["left"] + 960
		a.ground_y = GROUND_Y
		a.boss_name = b["name"]
		a.pages = b["pages"].duplicate()
		a.portrait = load("res://assets/%s.png" % b["tex"])
		a.portrait_frames = b["frames"]
		a.portrait_scale = b["scale"]
		add_child(a)
		arenas.append(a)


func _coin_row(x: float, y: float, n: int) -> void:
	for i in n:
		_add_coin(Vector2(x + 20 + i * 40, y))


func _add_coin(pos: Vector2) -> void:
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	area.position = pos
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 12
	cs.shape = sh
	area.add_child(cs)
	var s := _sprite(tex["coin"], Vector2.ZERO, 4)
	s.add_to_group("coins")
	area.add_to_group("coin_pickups")
	area.add_child(s)
	area.body_entered.connect(func(b):
		if b.is_in_group("player") and not area.is_queued_for_deletion():
			area.queue_free()
			get_tree().call_group("audio", "play_sfx", "coin")
			coins += 1
			score += 50
			_update_hud()
	)
	add_child(area)


func _add_checkpoint(x: float) -> void:
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	area.position = Vector2(x, GROUND_Y - 30)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(60, 60)
	cs.shape = sh
	area.add_child(cs)
	var s := _sprite(tex["checkpoint"], Vector2.ZERO, 3)
	area.add_child(s)
	area.body_entered.connect(func(b):
		if not b.is_in_group("player") or b.dead:
			return
		checkpoint_x = x
		if lives < max_lives or armor < armor_cap():
			lives = max_lives
			armor = armor_cap()
			_update_hud()
		if not s.is_in_group("cp_lit"):
			s.add_to_group("cp_lit")
			audio.play_sfx("checkpoint")
			s.frame = 1
			toast("CHECKPOINT SAVED")
	)
	add_child(area)


func _on_block_activated(blk: Node2D) -> void:
	get_tree().call_group("audio", "play_sfx", "coin")
	coins += 1
	score += 200
	_update_hud()
	var pop := _sprite(tex["coin"], blk.position + Vector2(0, -40), 4)
	add_child(pop)
	var t := create_tween()
	t.tween_property(pop, "position:y", pop.position.y - 70.0, 0.4)
	t.tween_callback(pop.queue_free)


# ---------------------------------------------------------------- items
func _build_items() -> void:
	# معجون قدرت: سریع‌تر، بلندتر، له کردن اسلایم‌ها با لمس و دو برابر آسیب به باس
	for px in [1100, 3000, 4800, 6200, 7510, 8460, 9900]:
		_add_item("potion", Vector2(px, GROUND_Y - 24))
	# قلب دراکولا: یک قلب به حداکثر جون اضافه می‌کنه (روی سکوهای بلند)
	for hp in [Vector2(1920, 236), Vector2(5410, 236), Vector2(8380, 236)]:
		_add_item("heart", hp)


func _add_item(kind: String, pos: Vector2) -> void:
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	area.position = pos
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(30, 36)
	cs.shape = sh
	area.add_child(cs)
	var s: Sprite2D
	if kind == "potion":
		s = _sprite(tex["potion"], Vector2.ZERO)
	else:
		s = _sprite(tex["dracula_heart"], Vector2.ZERO, 2)
		s.add_to_group("dracula_hearts")
	area.add_child(s)
	add_child(area)
	var tw := s.create_tween().set_loops()
	tw.tween_property(s, "position:y", -6.0, 0.6)
	tw.tween_property(s, "position:y", 0.0, 0.6)
	area.body_entered.connect(func(b):
		if not b.is_in_group("player") or b.dead or area.is_queued_for_deletion():
			return
		area.queue_free()
		if kind == "potion":
			b.power = POWER_TIME
			audio.play_sfx("power")
			score += 100
			toast("POWER POTION!  STRONGER FOR %d SECONDS" % int(POWER_TIME))
		else:
			audio.play_sfx("heart")
			max_lives = mini(max_lives + 1, HEART_CAP)
			lives = max_lives
			score += 300
			toast("DRACULA'S HEART!  +1 MAX HEART")
		_update_hud()
	)


# ---------------------------------------------------------------- shop / upgrades
func _build_shops() -> void:
	for x in SHOP_X:
		var root := Node2D.new()
		root.position = Vector2(x, GROUND_Y)
		root.z_index = -2
		root.add_child(_sprite(tex["shop"], Vector2(0, -36)))
		var lbl := Label.new()
		lbl.name = "Prompt"
		lbl.text = "[E] SHOP"
		lbl.position = Vector2(-60, -112)
		lbl.size = Vector2(120, 24)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", Color("ffd23a"))
		lbl.add_theme_color_override("font_outline_color", Color("1c1c28"))
		lbl.add_theme_constant_override("outline_size", 6)
		lbl.visible = false
		root.add_child(lbl)
		add_child(root)
		root.set_meta("type", "shop")
		shop_nodes.append(root)
		interactables.append(root)


func armor_cap() -> int:
	return ARMOR_PIPS[armor_lv]


func _apply_upgrades() -> void:
	if is_instance_valid(player):
		player.sword_lv = sword_lv
		player.boots_lv = boots_lv


func interact_with(node: Node2D) -> void:
	if node.get_meta("type") == "shop":
		open_shop()
	else:
		talk(node)


func talk(node: Node2D) -> void:
	if dialog.active or shop_ui.active or map_ui.active or won or respawning:
		return
	var id: String = node.get_meta("id")
	var d: Dictionary = events.NPC_DATA[id]
	player.frozen = true
	get_tree().paused = true
	dialog.play(d["title"], d["pages"].duplicate(), load("res://assets/%s.png" % d["tex"]), d["frames"], d["scale"])
	await dialog.finished
	get_tree().paused = false
	if is_instance_valid(player):
		player.frozen = false
	if not node.get_meta("done", false):
		node.set_meta("done", true)
		events.npc_reward(id)


func update_ambient() -> void:
	var c: Color = weather_tint * arena_tint
	for m in modulates:
		m.color = c


func set_arena_tint(c: Color) -> void:
	arena_tint = c


func set_darkness(v: float) -> void:
	darkness = v


func flash(a: float) -> void:
	if weather:
		weather.flash(a)


func _build_dark() -> void:
	dark_layer = CanvasLayer.new()
	dark_layer.layer = 4
	add_child(dark_layer)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.1, 0.3, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.94), Color(0, 0, 0, 0.94)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 512
	gt.height = 512
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	dark_rect = TextureRect.new()
	dark_rect.texture = gt
	dark_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dark_rect.size = Vector2(512, 512)
	dark_rect.scale = Vector2(5, 5)
	dark_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark_rect.modulate.a = 0.0
	dark_layer.add_child(dark_rect)
	dark_layer.visible = false


func _update_dark(delta: float, alive: bool) -> void:
	dark_rect.modulate.a = move_toward(dark_rect.modulate.a, darkness, delta * 1.5)
	dark_layer.visible = dark_rect.modulate.a > 0.01
	if alive and dark_layer.visible:
		var sp: Vector2 = get_viewport().get_canvas_transform() * player.global_position
		dark_rect.position = sp - dark_rect.size * dark_rect.scale / 2.0


func chest_opened(ch) -> void:
	chests_found += 1
	audio.play_sfx("chest")
	add_coins(ch.coins)
	if ch.potion:
		potions = mini(potions + 1, POTION_MAX)
		toast("TREASURE!  COINS AND A POWER POTION")
	else:
		toast("TREASURE CHEST!  +%d COINS" % ch.coins)
	_update_hud()


func dawn_begin() -> void:
	var tw := create_tween()
	tw.tween_property(weather, "dawn", 1.0, 6.0)
	tw.parallel().tween_property(sky_stars, "modulate:a", 0.0, 5.0)
	tw.parallel().tween_method(func(v): RenderingServer.set_default_clear_color(SKY.lerp(Color("f2a56a"), v)), 0.0, 1.0, 6.0)


func start_ending() -> void:
	if won:
		return
	won = true
	if is_instance_valid(player):
		player.velocity = Vector2.ZERO
		player.set_physics_process(false)
	score += 1000
	_update_hud()
	hide_boss_bar()
	var e = EndingScript.new()
	e.game = self
	add_child(e)
	get_tree().paused = true
	audio.play_music("ending")


func open_shop() -> void:
	if shop_ui.active or dialog.active or map_ui.active or won or respawning:
		return
	shop_ui.open()


func shop_entries() -> Array:
	var out: Array = []
	# --- sword
	var sw := {"id": "sword", "icon": 0, "maxed_text": "MAX"}
	if sword_lv < 4:
		var nx := sword_lv + 1
		sw["name"] = SWORD_NAMES[nx]
		sw["desc"] = "Damage %d > %d, longer reach, faster swings. Attack: J / K / F" % [PlayerScript.SWORD_DMG[sword_lv], PlayerScript.SWORD_DMG[nx]]
		sw["price"] = SWORD_COST[nx]
		sw["maxed"] = false
		sw["level"] = "SWORD  LV %d > %d" % [sword_lv, nx]
	else:
		sw["name"] = SWORD_NAMES[4]
		sw["desc"] = "The finest blade in Eldermoor."
		sw["price"] = 0
		sw["maxed"] = true
		sw["level"] = "SWORD  LV 4 (MAX)"
	out.append(sw)
	# --- armor
	var ar := {"id": "armor", "icon": 1, "maxed_text": "MAX"}
	if armor_lv < 3:
		var nx2 := armor_lv + 1
		ar["name"] = ARMOR_NAMES[nx2]
		ar["desc"] = "Absorbs %d hits before hearts are lost (refills at save points)" % ARMOR_PIPS[nx2]
		ar["price"] = ARMOR_COST[nx2]
		ar["maxed"] = false
		ar["level"] = "ARMOR  LV %d > %d" % [armor_lv, nx2]
	else:
		ar["name"] = ARMOR_NAMES[3]
		ar["desc"] = "Heavy plate that turns aside four blows."
		ar["price"] = 0
		ar["maxed"] = true
		ar["level"] = "ARMOR  LV 3 (MAX)"
	out.append(ar)
	# --- boots
	var bt := {"id": "boots", "icon": 2, "maxed_text": "MAX"}
	if boots_lv < 3:
		var nx3 := boots_lv + 1
		bt["name"] = BOOTS_NAMES[nx3]
		bt["desc"] = "+8% speed and +4% jump height per level"
		bt["price"] = BOOTS_COST[nx3]
		bt["maxed"] = false
		bt["level"] = "BOOTS  LV %d > %d" % [boots_lv, nx3]
	else:
		bt["name"] = BOOTS_NAMES[3]
		bt["desc"] = "Light as a feather."
		bt["price"] = 0
		bt["maxed"] = true
		bt["level"] = "BOOTS  LV 3 (MAX)"
	out.append(bt)
	out.append({"id": "crystal", "icon": 3, "name": "HEART CRYSTAL", "desc": "+1 max heart and a full heal (up to %d)" % HEART_CAP,
		"price": 80, "maxed": max_lives >= HEART_CAP, "maxed_text": "MAX", "level": "HEARTS  %d / %d" % [max_lives, HEART_CAP]})
	out.append({"id": "flask", "icon": 4, "name": "HEALING FLASK", "desc": "Restores all hearts right now",
		"price": 20, "maxed": lives >= max_lives, "maxed_text": "FULL", "level": "HEARTS  %d / %d" % [lives, max_lives]})
	out.append({"id": "potion", "icon": 5, "name": "POWER POTION", "desc": "Carry up to %d. Drink with Q (%d s of power)" % [POTION_MAX, int(POWER_TIME)],
		"price": 25, "maxed": potions >= POTION_MAX, "maxed_text": "FULL", "level": "OWNED  %d / %d" % [potions, POTION_MAX]})
	out.append({"id": "magnet", "icon": 6, "name": "COIN MAGNET", "desc": "Pulls nearby coins straight to you",
		"price": 50, "maxed": magnet, "maxed_text": "OWNED", "level": "OWNED" if magnet else "NOT OWNED"})
	out.append({"id": "repair", "icon": 7, "name": "ARMOR POLISH", "desc": "Repairs all armor plates right now",
		"price": 15, "maxed": armor_cap() == 0 or armor >= armor_cap(), "maxed_text": "NONE NEEDED" if armor_cap() == 0 else "FULL",
		"level": "PLATES  %d / %d" % [armor, armor_cap()]})
	return out


func shop_buy(id: String) -> Dictionary:
	var price := 0
	for e in shop_entries():
		if e["id"] == id:
			if e["maxed"]:
				return {"ok": false, "msg": "Nothing more to buy here."}
			price = e["price"]
	if coins < price:
		return {"ok": false, "msg": "Not enough coins."}
	coins -= price
	spent += price
	var msg := ""
	var up := false
	match id:
		"sword":
			sword_lv += 1
			up = true
			msg = "%s equipped!" % SWORD_NAMES[sword_lv]
		"armor":
			armor_lv += 1
			armor = armor_cap()
			up = true
			msg = "%s equipped!" % ARMOR_NAMES[armor_lv]
		"boots":
			boots_lv += 1
			up = true
			msg = "%s on your feet!" % BOOTS_NAMES[boots_lv]
		"crystal":
			max_lives += 1
			lives = max_lives
			up = true
			msg = "Heart Crystal! Max hearts: %d" % max_lives
		"flask":
			lives = max_lives
			msg = "You feel renewed."
		"potion":
			potions += 1
			msg = "Power Potion added. Press Q to drink."
		"magnet":
			magnet = true
			up = true
			msg = "Coins are drawn to you now."
		"repair":
			armor = armor_cap()
			msg = "Armor polished and mended."
	_apply_upgrades()
	_update_hud()
	return {"ok": true, "msg": msg, "up": up}


func use_potion() -> void:
	if potions <= 0 or not is_instance_valid(player) or player.dead:
		return
	if player.power > 0.0:
		toast("ALREADY POWERED UP")
		return
	potions -= 1
	player.power = POWER_TIME
	audio.play_sfx("power")
	toast("POWER POTION!  STRONGER FOR %d SECONDS" % int(POWER_TIME))
	_update_hud()


func popup_text(text: String, pos: Vector2, col: Color = Color("ffe680")) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos - Vector2(50, 0)
	l.size = Vector2(100, 24)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color("1c1c28"))
	l.add_theme_constant_override("outline_size", 6)
	l.z_index = 50
	add_child(l)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 44.0, 0.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.chain().tween_callback(l.queue_free)


func dmg_popup(pos: Vector2, amount: int) -> void:
	var col := Color("ffffff")
	if amount >= 6:
		col = Color("ff6a4a")
	elif amount >= 3:
		col = Color("ffd23a")
	popup_text(str(amount), pos, col)


func add_coins(n: int) -> void:
	coins += n
	if is_instance_valid(player):
		popup_text("+%d COINS" % n, player.global_position + Vector2(0, -60))
	get_tree().call_group("audio", "play_sfx", "coin")
	_update_hud()


func bosses_defeated() -> int:
	var n := 0
	for a in arenas:
		if a.state == "done":
			n += 1
	return n


func show_map_after_boss(done: int) -> void:
	await get_tree().create_timer(2.6).timeout
	if is_inside_tree() and not won and not respawning and is_instance_valid(player) and not player.dead:
		map_ui.open(done, true)


func _open_map_manual() -> void:
	if respawning or won or dialog.active or shop_ui.active or map_ui.active:
		return
	map_ui.open(bosses_defeated(), false)


func _key_down(keys: Array) -> bool:
	for k in keys:
		if Input.is_physical_key_pressed(k) or Input.is_key_pressed(k):
			return true
	return false


# ---------------------------------------------------------------- player / state
func _spawn_player() -> void:
	player = PlayerScript.new()
	player.position = Vector2(checkpoint_x, GROUND_Y - 22)
	player.got_hit.connect(_on_player_hit)
	player.died.connect(_on_player_died)
	player.fell.connect(_on_player_fell)
	add_child(player)
	_apply_upgrades()


func _on_player_hit() -> void:
	if armor > 0:
		armor -= 1
		audio.play_sfx("clang")
		_update_hud()
		return
	audio.play_sfx("hurt")
	lives -= 1
	_update_hud()
	if lives <= 0:
		player.die()


func _on_player_died() -> void:
	if respawning:
		return
	respawning = true
	deaths += 1
	msg_label.text = "YOU DIED"
	audio.play_jingle("death")
	await get_tree().create_timer(1.6).timeout
	if not is_inside_tree():
		return
	lives = max_lives
	armor = armor_cap()
	_respawn()
	respawning = false


func _on_player_fell() -> void:
	if respawning:
		return
	respawning = true
	lives -= 1
	_update_hud()
	if lives <= 0:
		deaths += 1
		msg_label.text = "YOU DIED"
		audio.play_jingle("death")
		await get_tree().create_timer(1.6).timeout
		lives = max_lives
		armor = armor_cap()
	else:
		msg_label.text = "YOU FELL"
		await get_tree().create_timer(0.9).timeout
	if not is_inside_tree():
		return
	_respawn()
	respawning = false


func _respawn() -> void:
	if is_instance_valid(player):
		player.queue_free()
	for a in arenas:
		a.reset()
	clear_hazards()
	hide_boss_bar()
	msg_label.text = ""
	audio.play_music("level")
	_spawn_player()
	player.invul = 1.5
	_update_hud()


func _win() -> void:
	start_ending()
