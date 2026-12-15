extends CharacterBody2D

signal defeated
signal hp_changed(hp: int, max_hp: int)

const FireballScript = preload("res://scripts/fireball.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const GRAVITY := 1600.0
const HOVER_Y := 190.0

var kind := 0
var arena_left := 0.0
var arena_right := 0.0
var ground_y := 440.0
var hp := 3
var max_hp := 3
var base_hp := 3
var foot := 28.0
var hit_top := -23.0
var invul := 0.0
var state := "idle"
var st := 0.0
var t := 0.0
var facing := -1
var active := false
var dead := false
var fired := 0
var dive_x := 0.0
var sprite: Sprite2D
var hitbox: Area2D


func setup(k: int, left: float, right: float, ground: float) -> void:
	kind = k
	arena_left = left
	arena_right = right
	ground_y = ground
	match kind:
		0:
			max_hp = 8
			base_hp = 3
			foot = 28.0
		1:
			max_hp = 16
			base_hp = 5
			foot = 30.0
		_:
			max_hp = 26
			base_hp = 7
			foot = 36.0
	hp = max_hp


func _lost() -> int:
	return int(float(max_hp - hp) / float(max_hp) * float(base_hp))


func start_position() -> Vector2:
	if kind == 2:
		return Vector2(arena_right - 200.0, HOVER_Y)
	return Vector2(arena_right - 200.0, ground_y - foot)


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	sprite = Sprite2D.new()
	var shape_size := Vector2(48, 46)
	var shape_off := Vector2(0, 5)
	var hit_size := Vector2(54, 50)
	var hit_off := Vector2(0, 2)
	match kind:
		0:
			sprite.texture = load("res://assets/boss_slime.png")
			sprite.scale = Vector2(2, 2)
		1:
			sprite.texture = load("res://assets/boss_knight.png")
			sprite.hframes = 5
			sprite.scale = Vector2(3, 3)
			shape_size = Vector2(40, 56)
			shape_off = Vector2(0, 2)
			hit_size = Vector2(50, 60)
			hit_off = Vector2(0, 0)
		_:
			sprite.texture = load("res://assets/boss_drake.png")
			sprite.hframes = 3
			sprite.scale = Vector2(2, 2)
			shape_size = Vector2(64, 44)
			shape_off = Vector2(0, 14)
			hit_size = Vector2(72, 52)
			hit_off = Vector2(0, 10)
	add_child(sprite)

	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = shape_size
	cs.shape = shape
	cs.position = shape_off
	add_child(cs)

	hitbox = Area2D.new()
	hitbox.collision_layer = 0
	hitbox.collision_mask = 2
	var hs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = hit_size
	hs.shape = r
	hs.position = hit_off
	hitbox.add_child(hs)
	add_child(hitbox)
	hit_top = hit_off.y - hit_size.y / 2.0


func activate() -> void:
	active = true
	match kind:
		0:
			state = "wait"
			st = 1.0
		1:
			state = "chase"
			st = 1.5
		_:
			state = "enter"
			st = 1.0


func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D


func _player_x() -> float:
	var p := _player()
	if p:
		return p.global_position.x
	return global_position.x


func _physics_process(delta: float) -> void:
	t += delta
	if dead:
		return

	invul = maxf(invul - delta, 0.0)
	if invul > 0.0 and int(invul * 16.0) % 2 == 0:
		sprite.modulate.a = 0.4
	else:
		sprite.modulate.a = 1.0

	if not active:
		if kind == 2:
			sprite.position.y = sin(t * 3.0) * 4.0
			sprite.frame = int(t * 4.0) % 2
		return

	match kind:
		0:
			_slime(delta)
		1:
			_knight(delta)
		_:
			_drake(delta)
	_check_contacts()


# ------------------------------------------------------------ contact / damage
func _check_contacts() -> void:
	if dead:
		return
	for b in hitbox.get_overlapping_bodies():
		if not b.is_in_group("player") or b.dead:
			continue
		var top := global_position.y + hit_top
		if b.velocity.y > 0.0 and b.global_position.y < top:
			if invul <= 0.0:
				take_damage(3 if b.power > 0.0 else 2)
			b.bounce()
		else:
			b.take_hit(global_position.x)
		if dead:
			return


func sword_hit(dmg: int, _from_x: float) -> void:
	if dead or not active or invul > 0.0:
		return
	take_damage(dmg)


func take_damage(dmg: int = 1) -> void:
	hp = maxi(hp - dmg, 0)
	get_tree().call_group("audio", "play_sfx", "boss_hit")
	invul = 0.55
	get_tree().call_group("game", "dmg_popup", global_position + Vector2(0, hit_top - 10.0), dmg)
	hp_changed.emit(hp, max_hp)
	if hp <= 0:
		_die()
		return
	match kind:
		1:
			state = "rest"
			st = 0.6
			velocity.x = 0.0
			sprite.self_modulate = Color.WHITE
		2:
			state = "rise"
			sprite.self_modulate = Color.WHITE


func _die() -> void:
	dead = true
	get_tree().call_group("audio", "play_sfx", "boss_die")
	velocity = Vector2.ZERO
	sprite.self_modulate = Color(2.5, 2.5, 2.5)
	hitbox.set_deferred("monitoring", false)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate:a", 0.0, 1.1)
	await tw.finished
	defeated.emit()
	queue_free()


# ------------------------------------------------------------ boss 1: Slime King
func _slime(delta: float) -> void:
	var lost := _lost()
	var spd := 180.0 + 60.0 * lost
	velocity.y += GRAVITY * delta
	match state:
		"wait":
			velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
			st -= delta
			var sy := 2.0
			if st < 0.3:
				sy = 1.65
			sprite.scale = Vector2(4.0 - sy, sy)
			sprite.position.y = foot - 14.0 * sy
			if st <= 0.0:
				facing = 1 if _player_x() > global_position.x else -1
				velocity = Vector2(facing * spd, -650.0 - 30.0 * lost)
				state = "air"
				sprite.scale = Vector2(1.8, 2.2)
				sprite.position.y = foot - 14.0 * 2.2
		"air":
			if is_on_floor() and velocity.y >= 0.0:
				state = "wait"
				st = maxf(1.1 - 0.25 * lost, 0.5)
				get_tree().call_group("audio", "play_sfx", "thud")
				if lost >= 1:
					_spawn_minion()
	move_and_slide()
	if is_on_wall():
		velocity.x = -velocity.x * 0.5
	global_position.x = clampf(global_position.x, arena_left + 40.0, arena_right - 40.0)


func _spawn_minion() -> void:
	if get_tree().get_nodes_in_group("hazards").size() >= 2:
		return
	var m = EnemyScript.new()
	m.add_to_group("hazards")
	m.position = global_position + Vector2(facing * 60.0, 0.0)
	m.dir = facing
	get_parent().add_child(m)


# ------------------------------------------------------------ boss 2: Black Knight
func _knight(delta: float) -> void:
	var lost := _lost()
	var px := _player_x()
	velocity.y += GRAVITY * delta
	match state:
		"chase":
			facing = 1 if px > global_position.x else -1
			velocity.x = facing * (110.0 + 20.0 * lost)
			st -= delta
			if lost >= 2 and is_on_floor() and absf(px - global_position.x) < 160.0 and randf() < 0.02:
				velocity.y = -620.0
			if st <= 0.0:
				state = "windup"
				st = 0.6
				get_tree().call_group("audio", "play_sfx", "windup")
				velocity.x = 0.0
		"windup":
			velocity.x = 0.0
			st -= delta
			if int(t * 20.0) % 2 == 0:
				sprite.self_modulate = Color(2.0, 1.4, 1.4)
			else:
				sprite.self_modulate = Color.WHITE
			if st <= 0.0:
				sprite.self_modulate = Color.WHITE
				state = "dash"
				st = 0.7
		"dash":
			velocity.x = facing * (430.0 + 40.0 * lost)
			st -= delta
			if st <= 0.0 or is_on_wall():
				state = "rest"
				st = maxf(1.0 - 0.12 * lost, 0.5)
				velocity.x = 0.0
		"rest":
			velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
			st -= delta
			if st <= 0.0:
				state = "chase"
				st = 1.6
	move_and_slide()
	global_position.x = clampf(global_position.x, arena_left + 40.0, arena_right - 40.0)

	sprite.flip_h = facing < 0
	if not is_on_floor():
		sprite.frame = 4
	elif state == "chase" or state == "dash":
		var speed_mul := 14.0 if state == "dash" else 8.0
		sprite.frame = [1, 2, 1, 3][int(t * speed_mul) % 4]
	else:
		sprite.frame = 0


# ------------------------------------------------------------ boss 3: Ember Drake
func _drake(delta: float) -> void:
	var lost := _lost()
	var px := _player_x()
	var rest_y := ground_y - foot
	sprite.flip_h = facing < 0
	match state:
		"enter":
			facing = 1 if px > global_position.x else -1
			position.y = HOVER_Y + sin(t * 3.0) * 10.0
			sprite.frame = int(t * 6.0) % 2
			st -= delta
			if st <= 0.0:
				state = "hover"
				st = 2.4 - 0.25 * lost
		"hover":
			facing = 1 if px > global_position.x else -1
			var target_x := clampf(px, arena_left + 80.0, arena_right - 80.0)
			position.x = move_toward(position.x, target_x, (110.0 + 20.0 * lost) * delta)
			position.y = HOVER_Y + sin(t * 3.0) * 14.0
			sprite.frame = int(t * 6.0) % 2
			st -= delta
			if st <= 0.0:
				state = "fire"
				st = 0.0
				fired = 0
		"fire":
			facing = 1 if px > global_position.x else -1
			position.y = HOVER_Y + sin(t * 3.0) * 6.0
			sprite.frame = 0
			st += delta
			var volleys := 1 + (1 if lost >= 2 else 0) + (1 if lost >= 5 else 0)
			if fired < volleys and st >= 0.35 + 0.7 * fired:
				_fire_fan(3 + lost / 2)
				fired += 1
			if fired >= volleys and st > 0.35 + 0.7 * volleys:
				state = "dive_wait"
				st = 0.7
				get_tree().call_group("audio", "play_sfx", "windup")
				dive_x = clampf(px, arena_left + 80.0, arena_right - 80.0)
		"dive_wait":
			position.x = move_toward(position.x, dive_x, 320.0 * delta)
			position.y = HOVER_Y
			sprite.frame = int(t * 10.0) % 2
			if int(t * 20.0) % 2 == 0:
				sprite.self_modulate = Color(2.0, 1.4, 1.4)
			else:
				sprite.self_modulate = Color.WHITE
			st -= delta
			if st <= 0.0:
				sprite.self_modulate = Color.WHITE
				state = "dive"
		"dive":
			sprite.frame = 1
			position.x = move_toward(position.x, dive_x, 200.0 * delta)
			position.y += 780.0 * delta
			if position.y >= rest_y:
				position.y = rest_y
				state = "ground"
				st = maxf(1.6 - 0.1 * lost, 0.9)
				get_tree().call_group("audio", "play_sfx", "thud")
		"ground":
			sprite.frame = 2
			st -= delta
			if st <= 0.0:
				state = "rise"
		"rise":
			sprite.frame = int(t * 8.0) % 2
			position.y -= 320.0 * delta
			if position.y <= HOVER_Y:
				position.y = HOVER_Y
				state = "hover"
				st = 2.4 - 0.25 * lost
	position.x = clampf(position.x, arena_left + 60.0, arena_right - 60.0)


func _fire_fan(count: int) -> void:
	var p := _player()
	if p == null:
		return
	var from := global_position + Vector2(facing * 40.0, 6.0)
	var base: Vector2 = (p.global_position - from).normalized()
	var speed := 280.0 + 25.0 * _lost()
	get_tree().call_group("audio", "play_sfx", "fireball")
	for i in count:
		var ang := (i - (count - 1) / 2.0) * 0.3
		var f = FireballScript.new()
		f.position = from
		f.vel = base.rotated(ang) * speed
		f.ground_y = ground_y
		get_parent().add_child(f)
