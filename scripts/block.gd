extends StaticBody2D

signal activated

var used := false
var sprite: Sprite2D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0

	var shape := RectangleShape2D.new()
	shape.size = Vector2(40, 40)
	var cs := CollisionShape2D.new()
	cs.shape = shape
	add_child(cs)

	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/block_q.png")
	sprite.scale = Vector2(2, 2)
	add_child(sprite)


func hit() -> void:
	if used:
		return
	used = true
	get_tree().call_group("audio", "play_sfx", "block")
	sprite.texture = load("res://assets/block_used.png")
	var base := position.y
	var t := create_tween()
	t.tween_property(self, "position:y", base - 10.0, 0.07)
	t.tween_property(self, "position:y", base, 0.09)
	activated.emit()
