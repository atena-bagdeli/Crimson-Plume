extends AnimatableBody2D
## سکوی متحرک که بازیکن رو با خودش می‌بره

var w := 80.0
var h := 24.0
var origin := Vector2.ZERO
var amp := Vector2.ZERO
var speed := 1.0
var t := 0.0


func _ready() -> void:
	sync_to_physics = true
	collision_layer = 1
	collision_mask = 0
	origin = position
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(w, h)
	cs.shape = sh
	add_child(cs)
	var tile := TextureRect.new()
	tile.texture = load("res://assets/ground_fill.png")
	tile.stretch_mode = TextureRect.STRETCH_TILE
	tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tile.scale = Vector2(2, 2)
	tile.position = Vector2(-w / 2.0, -h / 2.0)
	tile.size = Vector2(w, h) / 2.0
	add_child(tile)
	var trim := ColorRect.new()
	trim.color = Color("ffd23a")
	trim.position = Vector2(-w / 2.0, -h / 2.0)
	trim.size = Vector2(w, 3)
	add_child(trim)


func _physics_process(delta: float) -> void:
	t += delta
	position = origin + amp * sin(t * speed)
