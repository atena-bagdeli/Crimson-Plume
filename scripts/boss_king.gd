extends "res://scripts/boss.gd"
## الف) پادشاه توخالی: باس آخر. سه فاز، تاریکی، تنتاکل، موج شوک، تلپورت و گلوله‌های بنفش.

const FireballScript2 = preload("res://scripts/fireball.gd")
const TendrilScript = preload("res://scripts/tendril.gd")
const ShockScript = preload("res://scripts/shockwave.gd")
const EnemyScript2 = preload("res://scripts/enemy.gd")

var cur_phase := 1
var attack := ""
var last_attack := ""
var atk_t := 0.0
var atk_stage := 0
var cd := 1.0
var fan_done := 0
var fade := 0.0
var tele_a := 1.0
var kneel := false
var kneel_t := 0.0
var dark_t := 0.0
var hit_shape: CollisionShape2D
var eyes_layer: CanvasLayer
var eyes: Array = []
var shadow: Polygon2D
var slam_x := 0.0


func setup(k: int, left: float, right: float, ground: float) -> void:
	kind = 3
	arena_left = left
	arena_right = right
	ground_y = ground
	max_hp = 44
	base_hp = 8
	foot = 80.0
	hp = max_hp


func start_position() -> Vector2:
	return Vector2(arena_right - 260.0, ground_y - foot)


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/boss_king.png")
	sprite.hframes = 3
	sprite.scale = Vector2(2, 2)
	sprite.modulate.a = 0.0
	add_child(sprite)
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(70, 140)
	cs.shape = shape
	cs.position = Vector2(0, 10)
	add_child(cs)
	hitbox = Area2D.new()
	hitbox.collision_layer = 0
	hitbox.collision_mask = 2
	hit_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(84, 150)
	hit_shape.shape = r
	hit_shape.position = Vector2(0, 5)
	hitbox.add_child(hit_shape)
	add_child(hitbox)
	hit_top = -70.0
	eyes_layer = CanvasLayer.new()
	eyes_layer.layer = 5
	add_child(eyes_layer)
	for i in 2:
		var e := ColorRect.new()
		e.size = Vector2(8, 6)
		e.color = Color(1.0, 0.1, 0.15, 0.0)
		e.mouse_filter = Control.MOUSE_FILTER_IGNORE
		eyes_layer.add_child(e)
		eyes.append(e)


func _exit_tree() -> void:
	if is_inside_tree():
		get_tree().call_group("game", "set_darkness", 0.0)


func activate() -> void:
	active = true
	state = "enter"
	st = 2.2
	get_tree().call_group("audio", "play_sfx", "roar")
	get_tree().call_group("player", "shake", 5.0, 2.0)


func _phase() -> int:
	var f := float(hp) / float(max_hp)
	return 1 if f > 0.66 else (2 if f > 0.33 else 3)


func _physics_process(delta: float) -> void:
	t += delta
	if dead:
		return
	invul = maxf(invul - delta, 0.0)
	var blink := 0.5 if (invul > 0.0 and state != "roar" and int(invul * 16.0) % 2 == 0) else 1.0
	sprite.modulate.a = fade * tele_a * blink
	_update_eyes()
	if not active:
		return
	_ai(delta)
	_check_contacts()


func _update_eyes() -> void:
	var tr := get_viewport().get_canvas_transform()
	var ey := -46.0 + (sprite.position.y if kneel else 0.0) * 0.5
	var xs := [-12.0, 6.0]
	for i in 2:
		var sp: Vector2 = tr * (global_position + Vector2(xs[i] + (4.0 if sprite.flip_h else 0.0), ey))
		eyes[i].position = sp - Vector2(4, 3)
		var pulse := 0.65 + 0.35 * sin(t * 5.0 + i)
		eyes[i].color.a = fade * tele_a * pulse
		eyes[i].color.g = 0.1 + 0.2 * float(cur_phase - 1)


func _check_contacts() -> void:
	if tele_a < 0.5:
		return
	super._check_contacts()


func take_damage(dmg: int = 1) -> void:
	super.take_damage(dmg)
	if dead:
		return
	if kneel:
		kneel_t = minf(kneel_t, 0.35)
	var ph := _phase()
	if ph > cur_phase:
		cur_phase = ph
		_roar()


func _roar() -> void:
	state = "roar"
	atk_t = 0.0
	invul = maxf(invul, 1.4)
	_end_kneel()
	tele_a = 1.0
	dark_t = 0.0
	get_tree().call_group("game", "set_darkness", 0.0)
	get_tree().call_group("audio", "play_sfx", "roar")
	get_tree().call_group("player", "shake", 11.0, 1.1)
	get_tree().call_group("game", "flash", 0.8)


func _pick_attack(phase: int) -> void:
	var pool: Array
	if phase == 1:
		pool = ["orbs", "tendrils", "summon"]
	elif phase == 2:
		pool = ["orbs", "tendrils", "slam", "teleport", "dark", "summon"]
	else:
		pool = ["orbs", "tendrils", "slam", "teleport", "dark", "tendrils"]
	pool.erase(last_attack)
	attack = pool[randi() % pool.size()]
	state = attack
	atk_t = 0.0
	atk_stage = 0
	fan_done = 0


func _end_attack(phase: int) -> void:
	last_attack = state
	state = "idle"
	cd = [1.7, 1.2, 0.8][phase - 1]


func _end_kneel() -> void:
	if not kneel:
		return
	kneel = false
	sprite.scale = Vector2(2, 2)
	sprite.position.y = 0.0
	hit_shape.shape.size = Vector2(84, 150)
	hit_shape.position = Vector2(0, 5)
	hit_top = -70.0


func _ai(delta: float) -> void:
	var phase := _phase()
	var px := _player_x()
	var rest_y := ground_y - foot
	facing = 1 if px > global_position.x else -1
	sprite.flip_h = facing < 0
	match state:
		"enter":
			fade = clampf(1.0 - st / 2.2, 0.0, 1.0)
			sprite.frame = 2
			st -= delta
			if st <= 0.0:
				fade = 1.0
				state = "idle"
				cd = 0.9
		"roar":
			sprite.frame = 2
			atk_t += delta
			if atk_t >= 1.4:
				state = "idle"
				cd = 0.8
		"idle":
			sprite.frame = int(t * 2.0) % 2
			position.y = rest_y + sin(t * 2.0) * 4.0
			var spd := 50.0 + 15.0 * phase
			var target := clampf(px, arena_left + 100.0, arena_right - 100.0)
			var dx := target - position.x
			if absf(dx) > 230.0:
				position.x += signf(dx) * spd * delta
			cd -= delta
			if cd <= 0.0:
				_pick_attack(phase)
		"orbs":
			atk_t += delta
			sprite.frame = 2
			var shots := phase
			if fan_done < shots and atk_t >= 0.7 + 0.6 * fan_done:
				_fan(5 + phase * 2 - (phase - 1) * 0 , 280.0 + 30.0 * phase)
				fan_done += 1
			if fan_done >= shots and atk_t >= 0.7 + 0.6 * shots + 0.3:
				_end_attack(phase)
		"tendrils":
			atk_t += delta
			sprite.frame = 2
			if atk_stage == 0 and atk_t >= 0.5:
				atk_stage = 1
				var count := 3 + phase * 1
				for i in count:
					var x := clampf(px + (i - (count - 1) / 2.0) * 110.0, arena_left + 60.0, arena_right - 60.0)
					var tn = TendrilScript.new()
					tn.position = Vector2(x, ground_y)
					tn.delay = 0.28 * i
					tn.warn = 0.9 - 0.08 * phase
					tn.ground_y = ground_y
					get_parent().add_child(tn)
			if atk_t >= 2.8 - 0.2 * phase:
				_end_attack(phase)
		"summon":
			atk_t += delta
			sprite.frame = 2
			if atk_stage == 0 and atk_t >= 0.8:
				atk_stage = 1
				get_tree().call_group("audio", "play_sfx", "roar")
				if get_tree().get_nodes_in_group("hazards").size() < 5:
					for i in 1 + phase / 2:
						var m = EnemyScript2.new()
						m.kind = 1 + (i % 2)
						m.add_to_group("hazards")
						m.position = Vector2(randf_range(arena_left + 120.0, arena_right - 120.0), ground_y - 40.0)
						get_parent().add_child(m)
					if phase >= 3:
						for i in 2:
							var bt = EnemyScript2.new()
							bt.kind = 3
							bt.add_to_group("hazards")
							bt.position = Vector2(arena_right - 60.0, 200.0 + i * 70.0)
							get_parent().add_child(bt)
			if atk_t >= 1.9:
				_end_attack(phase)
		"slam":
			atk_t += delta
			if atk_stage == 0:
				# بلند شدن
				sprite.frame = 2
				position.y = lerpf(rest_y, rest_y - 230.0, clampf(atk_t / 0.55, 0.0, 1.0))
				position.x = move_toward(position.x, clampf(px, arena_left + 90.0, arena_right - 90.0), 420.0 * delta)
				if atk_t >= 0.55:
					atk_stage = 1
					atk_t = 0.0
					slam_x = position.x
					shadow = Polygon2D.new()
					var pts := PackedVector2Array()
					for i in 20:
						var a := TAU * i / 20.0
						pts.append(Vector2(cos(a) * 58.0, sin(a) * 10.0))
					shadow.polygon = pts
					shadow.color = Color(0, 0, 0, 0.55)
					shadow.position = Vector2(slam_x, ground_y - 4.0)
					shadow.z_index = 20
					get_parent().add_child(shadow)
			elif atk_stage == 1:
				sprite.frame = 2
				if atk_t >= 0.45:
					atk_stage = 2
					atk_t = 0.0
			elif atk_stage == 2:
				position.y += 1900.0 * delta
				if position.y >= rest_y:
					position.y = rest_y
					atk_stage = 3
					atk_t = 0.0
					if is_instance_valid(shadow):
						shadow.queue_free()
					get_tree().call_group("audio", "play_sfx", "thud")
					get_tree().call_group("player", "shake", 12.0, 0.45)
					for d in [-1, 1]:
						var sw = ShockScript.new()
						sw.position = Vector2(position.x + d * 50.0, ground_y)
						sw.dir = d
						sw.speed = 300.0 + 30.0 * phase
						sw.left_x = arena_left
						sw.right_x = arena_right
						get_parent().add_child(sw)
					kneel = true
					kneel_t = 1.8
					sprite.scale = Vector2(2.2, 1.5)
					sprite.position.y = 80.0 - 40.0 * 1.5
					sprite.frame = 0
					hit_shape.shape.size = Vector2(90, 100)
					hit_shape.position = Vector2(0, 30)
					hit_top = -20.0
			else:
				kneel_t -= delta
				if kneel_t <= 0.0:
					_end_kneel()
					_end_attack(phase)
		"teleport":
			atk_t += delta
			if atk_stage == 0:
				sprite.frame = 2
				tele_a = clampf(1.0 - atk_t / 0.35, 0.0, 1.0)
				if atk_t >= 0.45:
					atk_stage = 1
					atk_t = 0.0
					var side := -facing
					position.x = clampf(px + side * 250.0, arena_left + 90.0, arena_right - 90.0)
					get_tree().call_group("audio", "play_sfx", "teleport")
			elif atk_stage == 1:
				tele_a = clampf(atk_t / 0.3, 0.0, 1.0)
				if atk_t >= 0.35:
					atk_stage = 2
					atk_t = 0.0
					_fan(7, 320.0)
			else:
				sprite.frame = 2
				if atk_t >= 0.9:
					_end_attack(phase)
		"dark":
			atk_t += delta
			sprite.frame = 2
			if atk_stage == 0:
				if atk_t >= 0.6:
					atk_stage = 1
					atk_t = 0.0
					dark_t = 7.0
					get_tree().call_group("game", "set_darkness", 1.0)
					get_tree().call_group("audio", "play_sfx", "roar")
			else:
				dark_t -= delta
				# هر ۱٫۶ ثانیه: غیب‌شدن + چند گلوله
				var cycle := fposmod(atk_t, 1.8)
				if cycle < delta and atk_t > 0.2:
					position.x = clampf(px + (-250.0 if randf() < 0.5 else 250.0), arena_left + 90.0, arena_right - 90.0)
					tele_a = 0.0
					get_tree().call_group("audio", "play_sfx", "teleport")
				tele_a = clampf(cycle / 0.35, 0.0, 1.0)
				if absf(cycle - 0.8) < delta:
					_fan(5, 300.0)
				if dark_t <= 0.0:
					tele_a = 1.0
					get_tree().call_group("game", "set_darkness", 0.0)
					_end_attack(phase)


func _fan(count: int, speed: float) -> void:
	var p := _player()
	if p == null:
		return
	var from := global_position + Vector2(0.0, -40.0)
	var base: Vector2 = (p.global_position - from).normalized()
	get_tree().call_group("audio", "play_sfx", "fireball")
	for i in count:
		var ang := (i - (count - 1) / 2.0) * 0.26
		var f = FireballScript2.new()
		f.purple = true
		f.position = from
		f.vel = base.rotated(ang) * speed
		f.ground_y = ground_y
		get_parent().add_child(f)


func _spark_burst(n: int) -> void:
	for i in n:
		var s := ColorRect.new()
		s.size = Vector2(6, 6)
		s.color = [Color("c39be6"), Color("ffd23a"), Color("ffffff")][randi() % 3]
		s.position = global_position + Vector2(randf_range(-60.0, 60.0), randf_range(-90.0, 60.0))
		s.z_index = 60
		get_parent().add_child(s)
		var tw := s.create_tween().set_parallel(true)
		tw.tween_property(s, "position:y", s.position.y - randf_range(60.0, 160.0), 1.1)
		tw.tween_property(s, "modulate:a", 0.0, 1.1)
		tw.chain().tween_callback(s.queue_free)


func _die() -> void:
	dead = true
	tele_a = 1.0
	_end_kneel()
	get_tree().call_group("game", "set_darkness", 0.0)
	hitbox.set_deferred("monitoring", false)
	for e in eyes:
		e.color.a = 0.0
	get_tree().call_group("audio", "play_sfx", "roar")
	get_tree().call_group("audio", "play_sfx", "boss_die")
	sprite.frame = 2
	for i in 9:
		get_tree().call_group("player", "shake", 8.0, 0.3)
		get_tree().call_group("game", "flash", 0.5)
		sprite.position = Vector2(randf_range(-4.0, 4.0), randf_range(-3.0, 3.0))
		sprite.self_modulate = Color(2.5, 2.0, 2.8) if i % 2 == 0 else Color.WHITE
		_spark_burst(6)
		await get_tree().create_timer(0.38).timeout
	sprite.self_modulate = Color(3, 3, 3)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate:a", 0.0, 1.6)
	_spark_burst(30)
	await tw.finished
	defeated.emit()
	queue_free()
