extends Node
## اتفاق‌های وسط مسیر: NPCها، باران اسلایم، خفاش‌ها، صندوق گنج، تله‌ها و سکوهای خاص

const FireJetScript = preload("res://scripts/firejet.gd")
const CrumbleScript = preload("res://scripts/crumble.gd")
const MoverScript = preload("res://scripts/mover.gd")
const ChestScript = preload("res://scripts/chest.gd")

const NPC_DATA := {
	"soldier": {
		"title": "WOUNDED SOLDIER", "tex": "npc_soldier", "frames": 1, "scale": 5.0,
		"pages": [
			"Sir Knight... is that really you? Back from beyond the mountains?",
			"Three moons ago the slimes rose from the sewers. They swallowed the gate, the keep, the throne room. Everything.",
			"Take heart. Swing your sword with J, and stomp the soft ones. But beware the spiked ones, and the armored ones.",
			"Coins buy steel. Find a merchant's stall and press E. Press TAB any time to read the map. Go, knight. Eldermoor is counting on you.",
		],
	},
	"ghost": {
		"title": "THE GHOST OF KING ALDRIC", "tex": "npc_ghost", "frames": 1, "scale": 4.0,
		"pages": [
			"You carry the shield of my old guard... Then it is you, at last.",
			"I am Aldric, king of Eldermoor. Or the last warm part of him.",
			"Grief hollowed my court, my guard, my drake. Now it hollows me. What sits upon my throne wears my face, but it is not me.",
			"End it, knight. Free my realm, and free me. Take what strength I have left.",
		],
	},
}

var game
var fired := {}


func _ready() -> void:
	_add_npc("soldier", 640.0, "npc_soldier", 20, 0.0)
	_add_npc("ghost", 7470.0, "npc_ghost", 32, 6.0)

	_trigger(1750.0, "rain1", _slime_rain)
	_trigger(5050.0, "bats1", _bat_swarm)
	_trigger(6100.0, "rain2", _slime_rain)

	# سکوهای فروریزنده روی چاله‌ی پهن بعد از باس دوم
	for x in [7585.0, 7690.0, 7795.0]:
		var c = CrumbleScript.new()
		c.w = 70.0
		c.position = Vector2(x, 447.0)
		game.add_child(c)
		game._add_coin(Vector2(x, 396.0))

	# سکوی متحرک عمودی به لبه‌ی مخفی
	var m = MoverScript.new()
	m.w = 80.0
	m.position = Vector2(4840.0, 330.0)
	m.amp = Vector2(0, 90)
	m.speed = 1.1
	game.add_child(m)

	# صندوق‌های گنج
	_chest(1870.0, 246.0, 30, false)
	_chest(4990.0, 186.0, 50, false)
	_chest(8335.0, 246.0, 80, true)

	# فواره‌های آتش زیر سکوها (مسیر بالا امنه)
	var phases := [0.0, 0.9, 1.8]
	var xs := [8190.0, 8300.0, 8410.0]
	for i in 3:
		var j = FireJetScript.new()
		j.position = Vector2(xs[i], 440.0)
		j.phase = phases[i]
		game.add_child(j)


func _add_npc(id: String, x: float, tex_name: String, tex_h: int, lift: float) -> void:
	var root := Node2D.new()
	root.position = Vector2(x, 440)
	root.z_index = -2
	root.set_meta("type", "npc")
	root.set_meta("id", id)
	var s := Sprite2D.new()
	s.texture = load("res://assets/%s.png" % tex_name)
	s.scale = Vector2(2, 2)
	s.position = Vector2(0, -tex_h - lift)
	root.add_child(s)
	var lbl := Label.new()
	lbl.name = "Prompt"
	lbl.text = "[E] TALK"
	lbl.position = Vector2(-60, -tex_h * 2.0 - lift - 34.0)
	lbl.size = Vector2(120, 24)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", Color("ffd23a"))
	lbl.add_theme_color_override("font_outline_color", Color("1c1c28"))
	lbl.add_theme_constant_override("outline_size", 6)
	lbl.visible = false
	root.add_child(lbl)
	game.add_child(root)
	game.interactables.append(root)
	if lift > 0.0:
		var tw := s.create_tween().set_loops()
		tw.tween_property(s, "position:y", s.position.y - 8.0, 1.2)
		tw.tween_property(s, "position:y", s.position.y, 1.2)
		s.modulate.a = 0.85


func _chest(x: float, y: float, coins: int, potion: bool) -> void:
	var c = ChestScript.new()
	c.game = game
	c.coins = coins
	c.potion = potion
	c.position = Vector2(x, y)
	game.add_child(c)


func _trigger(x: float, id: String, cb: Callable) -> void:
	var a := Area2D.new()
	a.collision_layer = 0
	a.collision_mask = 2
	a.position = Vector2(x, 300)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(30, 600)
	cs.shape = sh
	a.add_child(cs)
	a.body_entered.connect(func(b):
		if b.is_in_group("player") and not fired.has(id):
			fired[id] = true
			cb.call()
	)
	game.add_child(a)


func _slime_rain() -> void:
	await get_tree().create_timer(0.1).timeout
	game.toast("SLIMES FALL FROM THE SKY!")
	get_tree().call_group("audio", "play_sfx", "windup")
	var kinds := [0, 0, 1, 0, 2, 1, 0]
	for i in kinds.size():
		await get_tree().create_timer(0.45).timeout
		var p = game.player
		if not is_instance_valid(p) or p.dead:
			return
		game.spawn_enemy(Vector2(p.global_position.x + randf_range(-300.0, 300.0), -40.0), kinds[i])


func _bat_swarm() -> void:
	await get_tree().create_timer(0.1).timeout
	game.toast("A SWARM OF BATS!")
	get_tree().call_group("audio", "play_sfx", "screech")
	for i in 5:
		await get_tree().create_timer(0.35).timeout
		var p = game.player
		if not is_instance_valid(p) or p.dead:
			return
		game.spawn_enemy(Vector2(p.global_position.x + 560.0 + i * 30.0, randf_range(150.0, 300.0)), 3)


func npc_reward(id: String) -> void:
	match id:
		"soldier":
			game.add_coins(10)
			game.toast("THE SOLDIER PRESSES 10 COINS INTO YOUR HAND")
		"ghost":
			game.potions = mini(game.potions + 1, game.POTION_MAX)
			game.lives = game.max_lives
			game.armor = game.armor_cap()
			game._update_hud()
			get_tree().call_group("audio", "play_sfx", "up")
			game.toast("THE KING'S BLESSING: HEARTS RESTORED, +1 POTION")
