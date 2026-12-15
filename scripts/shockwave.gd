extends Area2D
## موج شوک روی زمین بعد از کوبیدن باس: باید ازش پرید

var dir := 1
var speed := 330.0
var left_x := 0.0
var right_x := 960.0
var life := 4.0
var spr: Sprite2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	add_to_group("hazards")
	z_index = 30
	spr = Sprite2D.new()
	spr.texture = load("res://assets/shockwave.png")
	spr.hframes = 2
	spr.scale = Vector2(2, 2)
	spr.flip_h = dir < 0
	spr.position = Vector2(0, -16)
	add_child(spr)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(30, 24)
	cs.shape = sh
	cs.position = Vector2(0, -14)
	add_child(cs)


func _physics_process(delta: float) -> void:
	position.x += dir * speed * delta
	life -= delta
	spr.frame = int(life * 12.0) % 2
	if life <= 0.0 or position.x < left_x - 20.0 or position.x > right_x + 20.0:
		queue_free()
		return
	for b in get_overlapping_bodies():
		if b.is_in_group("player") and not b.dead:
			b.take_hit(global_position.x)
