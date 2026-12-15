extends Area2D
## صندوق گنج: با لمس باز می‌شه

var game
var coins := 30
var potion := false
var opened := false
var spr: Sprite2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(34, 28)
	cs.shape = sh
	add_child(cs)
	spr = Sprite2D.new()
	spr.texture = load("res://assets/chest.png")
	spr.hframes = 2
	spr.scale = Vector2(2, 2)
	add_child(spr)
	body_entered.connect(_on_body)


func _on_body(b: Node) -> void:
	if opened or not b.is_in_group("player") or b.dead:
		return
	opened = true
	spr.frame = 1
	game.chest_opened(self)
