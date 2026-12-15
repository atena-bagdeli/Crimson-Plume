extends Area2D
## فواره‌ی آتش زمینی: مکث، هشدار (شعله‌ی کوچک)، شعله‌ی کامل که می‌سوزونه

const IDLE := 1.6
const WARN := 0.7
const BURN := 1.0

var phase := 0.0
var clock := 0.0
var flame: Sprite2D
var vent: Sprite2D
var was_burn := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(22, 84)
	cs.shape = sh
	cs.position = Vector2(0, -42)
	add_child(cs)
	vent = Sprite2D.new()
	vent.texture = load("res://assets/vent.png")
	vent.scale = Vector2(2, 2)
	vent.position = Vector2(0, -6)
	add_child(vent)
	flame = Sprite2D.new()
	flame.texture = load("res://assets/fire.png")
	flame.hframes = 3
	flame.scale = Vector2(2, 2)
	flame.visible = false
	add_child(flame)
	clock = phase


func _physics_process(delta: float) -> void:
	clock += delta
	var c := fposmod(clock, IDLE + WARN + BURN)
	if c < IDLE:
		flame.visible = false
		was_burn = false
		var g := clampf((c - (IDLE - 0.5)) / 0.5, 0.0, 1.0)
		vent.self_modulate = Color(1.0 + g * 1.4, 1.0 + g * 0.3, 1.0)
	elif c < IDLE + WARN:
		vent.self_modulate = Color(2.4, 1.3, 1.0)
		flame.visible = true
		flame.scale = Vector2(1.4, 0.5)
		flame.position.y = -10.0
		flame.frame = int(clock * 16.0) % 3
	else:
		vent.self_modulate = Color(2.4, 1.3, 1.0)
		flame.visible = true
		flame.scale = Vector2(2.0, 2.0)
		flame.position.y = -40.0
		flame.frame = int(clock * 16.0) % 3
		if not was_burn:
			was_burn = true
			var p := get_tree().get_first_node_in_group("player") as Node2D
			if p and absf(p.global_position.x - global_position.x) < 700.0:
				get_tree().call_group("audio", "play_sfx", "fire")
		for b in get_overlapping_bodies():
			if b.is_in_group("player") and not b.dead:
				b.take_hit(global_position.x)
