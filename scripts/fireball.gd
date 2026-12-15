extends Area2D

var vel := Vector2.ZERO
var life := 5.0
var purple := false
var ground_y := 440.0
var sprite: Sprite2D


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	add_to_group("hazards")
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 8.0
	cs.shape = sh
	add_child(cs)
	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/fireball_purple.png" if purple else "res://assets/fireball.png")
	sprite.hframes = 2
	sprite.scale = Vector2(2, 2)
	add_child(sprite)


func _physics_process(delta: float) -> void:
	position += vel * delta
	life -= delta
	sprite.frame = int(life * 12.0) % 2
	if life <= 0.0 or position.y > ground_y - 6.0:
		queue_free()
		return
	for b in get_overlapping_bodies():
		if b.is_in_group("player") and not b.dead:
			b.take_hit(global_position.x)
			queue_free()
			return
