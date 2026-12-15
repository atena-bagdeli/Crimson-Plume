extends Area2D
## تنتاکل زیرزمینی: دایره‌ی هشدار روی زمین، بعد جهش و آسیب

var delay := 0.0
var warn := 0.9
var t := 0.0
var ground_y := 440.0
var spr: Sprite2D
var ring: Polygon2D
var erupted := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	add_to_group("hazards")
	z_index = 30
	ring = Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(Vector2(cos(a) * 24.0, sin(a) * 6.0))
	ring.polygon = pts
	ring.color = Color(0.6, 0.2, 0.9, 0.0)
	ring.position = Vector2(0, -3)
	add_child(ring)
	spr = Sprite2D.new()
	spr.texture = load("res://assets/tendril.png")
	spr.scale = Vector2(2, 0.01)
	spr.position = Vector2(0, 0)
	spr.visible = false
	add_child(spr)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(20, 76)
	cs.shape = sh
	cs.position = Vector2(0, -40)
	cs.disabled = true
	cs.name = "Hit"
	add_child(cs)


func _physics_process(delta: float) -> void:
	t += delta
	if t < delay:
		return
	var k := t - delay
	if k < warn:
		ring.color.a = 0.35 + 0.4 * absf(sin(k * 12.0))
		ring.scale = Vector2(1.0 + k * 0.3, 1.0)
	elif k < warn + 0.55:
		if not erupted:
			erupted = true
			get_tree().call_group("audio", "play_sfx", "tendril")
			spr.visible = true
			get_node("Hit").set_deferred("disabled", false)
		var e := clampf((k - warn) / 0.12, 0.0, 1.0)
		spr.scale = Vector2(2, 2.0 * e)
		spr.position.y = -44.0 * e
		ring.color.a = 0.8
		for b in get_overlapping_bodies():
			if b.is_in_group("player") and not b.dead:
				b.take_hit(global_position.x)
	elif k < warn + 0.85:
		get_node("Hit").set_deferred("disabled", true)
		spr.modulate.a = 1.0 - (k - warn - 0.55) / 0.3
		ring.color.a = 0.0
	else:
		queue_free()
