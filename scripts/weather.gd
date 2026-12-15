extends Node
## آب‌وهوا: طوفان (باران و رعد و برق) بعد از باس اول، مه بعد از باس دوم، و طلوع بعد از باس آخر

const LightningScript = preload("res://scripts/lightning.gd")
const STORM_A := 4180.0
const STORM_B := 6400.0
const FOG_A := 7450.0
const FOG_B := 8500.0

var game
var layer: CanvasLayer
var rain: Array = []
var fog_blobs: Array = []
var fog_rect: ColorRect
var flash_rect: ColorRect
var storm := 0.0
var fog := 0.0
var dawn := 0.0
var next_flash := 4.0
var next_strike := 5.0
var t := 0.0


func _ready() -> void:
	layer = CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	for i in 64:
		var r := ColorRect.new()
		r.size = Vector2(2, 14)
		r.color = Color(0.75, 0.85, 1.0, 0.0)
		r.rotation = 0.16
		r.position = Vector2(randf() * 1100.0, randf() * 540.0)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(r)
		rain.append(r)
	fog_rect = ColorRect.new()
	fog_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fog_rect.color = Color(0.8, 0.82, 0.9, 0.0)
	fog_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fog_rect)
	for i in 8:
		var b := Polygon2D.new()
		var pts := PackedVector2Array()
		var rad := randf_range(110.0, 200.0)
		for k in 20:
			var a := TAU * k / 20.0
			pts.append(Vector2(cos(a) * rad, sin(a) * rad * 0.45))
		b.polygon = pts
		b.color = Color(0.9, 0.92, 1.0, 0.0)
		b.position = Vector2(randf() * 960.0, 260.0 + randf() * 220.0)
		layer.add_child(b)
		fog_blobs.append(b)
	flash_rect = ColorRect.new()
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.color = Color(1, 1, 1, 0.0)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(flash_rect)


func flash(a: float) -> void:
	flash_rect.color.a = maxf(flash_rect.color.a, a)


func _band(x: float, a: float, b: float) -> float:
	return clampf((x - a) / 250.0, 0.0, 1.0) * clampf((b - x) / 250.0, 0.0, 1.0)


func _process(delta: float) -> void:
	t += delta
	var p = game.player
	var alive: bool = is_instance_valid(p) and not p.dead
	if alive:
		storm = _band(p.global_position.x, STORM_A, STORM_B)
		fog = _band(p.global_position.x, FOG_A, FOG_B)
	storm *= (1.0 - dawn)
	fog *= (1.0 - dawn)
	flash_rect.color.a = maxf(flash_rect.color.a - delta * 2.4, 0.0)
	for r in rain:
		r.color.a = storm * 0.55
		if storm > 0.02:
			r.position += Vector2(-120.0, 800.0) * delta
			if r.position.y > 540.0:
				r.position = Vector2(randf() * 1100.0, -20.0)
	fog_rect.color.a = fog * 0.16
	for b in fog_blobs:
		b.color.a = fog * 0.10
		b.position.x += 12.0 * delta
		if b.position.x > 1160.0:
			b.position.x = -200.0
	if storm > 0.6 and alive and not game.get_tree().paused:
		next_flash -= delta
		if next_flash <= 0.0:
			next_flash = randf_range(5.0, 9.0)
			flash(0.45)
			get_tree().call_group("audio", "play_sfx", "thunder")
		next_strike -= delta
		if next_strike <= 0.0:
			next_strike = randf_range(5.0, 8.0)
			var l = LightningScript.new()
			l.position = Vector2(p.global_position.x + randf_range(-170.0, 170.0), 440.0)
			game.add_child(l)
	var tint := Color.WHITE
	tint = tint.lerp(Color(0.6, 0.64, 0.82), storm)
	tint = tint.lerp(Color(0.82, 0.85, 0.93), fog)
	tint = tint.lerp(Color(1.0, 0.93, 0.84), dawn)
	game.weather_tint = tint
	game.update_ambient()
