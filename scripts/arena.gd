extends Node2D

var game
var kind := 0
var left := 0.0
var right := 0.0
var ground_y := 440.0
var boss_name := ""
var pages: Array = []
var portrait: Texture2D
var portrait_frames := 1
var portrait_scale := 3.0
var state := "idle"
var boss = null
var gate: StaticBody2D = null
var left_wall: StaticBody2D = null
var trigger: Area2D


func _ready() -> void:
	gate = _make_wall(right)
	add_child(gate)

	trigger = Area2D.new()
	trigger.collision_layer = 0
	trigger.collision_mask = 2
	trigger.position = Vector2(left + 60.0, ground_y - 200.0)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(20, 600)
	cs.shape = sh
	trigger.add_child(cs)
	trigger.body_entered.connect(_on_enter)
	add_child(trigger)


func _make_wall(x: float) -> StaticBody2D:
	var w := StaticBody2D.new()
	w.collision_layer = 1
	w.collision_mask = 0
	w.position = Vector2(x + 20.0, ground_y - 320.0)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(40, 640)
	cs.shape = sh
	w.add_child(cs)
	var t := TextureRect.new()
	t.texture = load("res://assets/gate.png")
	t.stretch_mode = TextureRect.STRETCH_TILE
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.scale = Vector2(2, 2)
	t.position = Vector2(-20, -320)
	t.size = Vector2(20, 320)
	w.add_child(t)
	return w


func _on_enter(body: Node) -> void:
	if state != "idle" or not body.is_in_group("player") or body.dead:
		return
	_start.call_deferred()


func _start() -> void:
	if state != "idle":
		return
	state = "lore"
	var p = game.player
	p.frozen = true
	p.lock_camera(left, right)

	boss = load("res://scripts/boss_king.gd" if kind == 3 else "res://scripts/boss.gd").new()
	boss.setup(kind, left, right, ground_y)
	boss.position = boss.start_position()
	boss.defeated.connect(_on_boss_defeated)
	boss.hp_changed.connect(func(h, m):
		game.set_boss_ratio(float(h) / float(m))
	)
	add_child(boss)

	get_tree().call_group("audio", "duck", true)
	game.dialog.play(boss_name, pages, portrait, portrait_frames, portrait_scale)
	await game.dialog.finished
	get_tree().call_group("audio", "duck", false)
	if state != "lore":
		return

	left_wall = _make_wall(left - 40.0)
	left_wall.position.y -= 500.0
	add_child(left_wall)
	var tw := create_tween()
	tw.tween_property(left_wall, "position:y", ground_y - 320.0, 0.35)
	tw.tween_callback(func(): get_tree().call_group("audio", "play_sfx", "gate_slam"))
	get_tree().call_group("audio", "play_music", "boss%d" % kind)

	state = "fight"
	game.set_boss_bar(boss_name, 1.0)
	if kind == 3:
		game.set_arena_tint(Color(0.74, 0.56, 0.82))
	boss.activate()
	await get_tree().create_timer(0.3).timeout
	if state == "fight" and is_instance_valid(p):
		p.frozen = false


func _on_boss_defeated() -> void:
	state = "done"
	boss = null
	game.clear_hazards()
	game.add_score(1000)
	game.hide_boss_bar()
	game.toast("%s DEFEATED" % boss_name)
	game.audio_boss_clear()
	game.add_coins([40, 70, 100, 150][kind])
	game.set_arena_tint(Color.WHITE)
	game.set_darkness(0.0)
	if kind == 3:
		game.dawn_begin()
	game.show_map_after_boss(kind + 1)
	get_tree().call_group("audio", "play_sfx", "gate_open")
	if is_instance_valid(left_wall):
		left_wall.queue_free()
	left_wall = null
	var p = game.player
	if is_instance_valid(p):
		p.unlock_camera()
	gate.get_child(0).set_deferred("disabled", true)
	var tw := create_tween()
	tw.tween_property(gate, "position:y", gate.position.y - 700.0, 0.9)
	tw.tween_callback(gate.queue_free)


func reset() -> void:
	if state == "done":
		return
	state = "idle"
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null
	game.set_arena_tint(Color.WHITE)
	game.set_darkness(0.0)
	if is_instance_valid(left_wall):
		left_wall.queue_free()
	left_wall = null
