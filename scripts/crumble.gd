extends StaticBody2D
## سکوی فروریزنده: چند لحظه بعد از ایستادن روش می‌لرزه، می‌افته و بعد از چند ثانیه برمی‌گرده

var w := 80.0
var h := 30.0
var origin := Vector2.ZERO
var state := "idle"
var st := 0.0
var vy := 0.0
var tile: TextureRect
var sensor: Area2D
var shape_node: CollisionShape2D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	origin = position
	shape_node = CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(w, h)
	shape_node.shape = sh
	add_child(shape_node)
	tile = TextureRect.new()
	tile.texture = load("res://assets/brick.png")
	tile.stretch_mode = TextureRect.STRETCH_TILE
	tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tile.scale = Vector2(2, 2)
	tile.position = Vector2(-w / 2.0, -h / 2.0)
	tile.size = Vector2(w, h) / 2.0
	add_child(tile)
	sensor = Area2D.new()
	sensor.collision_layer = 0
	sensor.collision_mask = 2
	var ss := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(w - 6.0, 10.0)
	ss.shape = r
	ss.position = Vector2(0, -h / 2.0 - 6.0)
	sensor.add_child(ss)
	add_child(sensor)


func _physics_process(delta: float) -> void:
	match state:
		"idle":
			for b in sensor.get_overlapping_bodies():
				if b.is_in_group("player") and not b.dead:
					state = "shake"
					st = 0.55
					get_tree().call_group("audio", "play_sfx", "creak")
					break
		"shake":
			st -= delta
			tile.position.x = -w / 2.0 + sin(st * 70.0) * 1.6
			if st <= 0.0:
				tile.position.x = -w / 2.0
				state = "fall"
				st = 2.8
				vy = 0.0
				shape_node.set_deferred("disabled", true)
		"fall":
			vy += 1500.0 * delta
			position.y += vy * delta
			tile.modulate.a = clampf(st / 1.2, 0.0, 1.0)
			st -= delta
			if st <= 0.0:
				position = origin
				tile.modulate.a = 1.0
				shape_node.set_deferred("disabled", false)
				state = "idle"
