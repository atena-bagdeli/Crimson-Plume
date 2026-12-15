extends Node2D
## صاعقه: اول هشدار (خط چشمک‌زن)، بعد برخورد که روی زمین آسیب می‌زنه

var ground_y := 440.0
var warn := 1.0
var t := 0.0
var struck := false
var marker: Line2D
var glow: Polygon2D
var bolt: Line2D


func _ready() -> void:
	z_index = 40
	marker = Line2D.new()
	marker.width = 3.0
	marker.default_color = Color(1, 1, 0.7, 0.6)
	marker.add_point(Vector2(0, -430))
	marker.add_point(Vector2(0, 0))
	add_child(marker)
	glow = Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(Vector2(cos(a) * 30.0, sin(a) * 8.0))
	glow.polygon = pts
	glow.color = Color(1, 0.9, 0.5, 0.5)
	add_child(glow)


func _physics_process(delta: float) -> void:
	t += delta
	if t < warn:
		var a := 0.25 + 0.5 * absf(sin(t * 14.0))
		marker.modulate.a = a
		glow.modulate.a = a
	elif not struck:
		struck = true
		marker.visible = false
		bolt = Line2D.new()
		bolt.width = 8.0
		bolt.default_color = Color(1, 1, 0.85, 1)
		var y := -460.0
		var x := 0.0
		while y < 0.0:
			bolt.add_point(Vector2(x, y))
			y += 46.0
			x = randf_range(-26.0, 26.0)
		bolt.add_point(Vector2(0, 0))
		add_child(bolt)
		glow.scale = Vector2(2.2, 2.2)
		glow.modulate.a = 1.0
		get_tree().call_group("audio", "play_sfx", "zap")
		get_tree().call_group("game", "flash", 0.7)
		get_tree().call_group("player", "shake", 6.0, 0.25)
		var p := get_tree().get_first_node_in_group("player") as Node2D
		if p and not p.get("dead") and absf(p.global_position.x - global_position.x) < 30.0:
			p.take_hit(global_position.x)
	elif t > warn + 0.3:
		queue_free()
	else:
		bolt.modulate.a = maxf(0.0, 1.0 - (t - warn) / 0.3)
