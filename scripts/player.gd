extends CharacterBody2D

signal got_hit
signal died
signal fell

const WALK_SPEED := 240.0
const RUN_SPEED := 360.0
const ACCEL := 1600.0
const FRICTION := 1800.0
const JUMP_VELOCITY := -600.0
const GRAVITY := 1600.0
const COYOTE_TIME := 0.1
const JUMP_BUFFER := 0.1
const WALK_SEQ := [1, 2, 1, 3]
const LEVEL_END := 11700
const POWER_MULT := 1.2
const TouchScript = preload("res://scripts/touch_controls.gd")

# کلیدها مستقیم خونده می‌شن (مستقل از InputMap و از زبان کیبورد)
const LEFT_KEYS := [KEY_A, KEY_LEFT]
const RIGHT_KEYS := [KEY_D, KEY_RIGHT]
const JUMP_KEYS := [KEY_SPACE, KEY_W, KEY_UP, KEY_Z]
const RUN_KEYS := [KEY_SHIFT, KEY_X]
const ATTACK_KEYS := [KEY_J, KEY_K, KEY_F]

# جدول شمشیر (سطح 1 تا 4)
const SWORD_DMG := [0, 5, 10, 15, 20]
const SWORD_REACH := [0, 46, 56, 66, 78]
const SWORD_CD := [0.0, 0.38, 0.34, 0.31, 0.27]
const SWORD_TINT := [Color.WHITE, Color.WHITE, Color("9fd8ff"), Color("ffd23a"), Color("ff7a4a")]

var coyote := 0.0
var buffer := 0.0
var dead := false
var frozen := false
var invul := 0.0
var stun := 0.0
var power := 0.0
var aura: CPUParticles2D
var jump_prev := false
var anim_t := 0.0
var sprite: Sprite2D
var cam: Camera2D
var shake_t := 0.0
var shake_amp := 0.0
var sword_lv := 1
var boots_lv := 0
var atk_prev := false
var atk_cd := 0.0
var atk_t := 0.0
var swing_hit: Array = []
var slash_area: Area2D
var slash_shape: CollisionShape2D
var slash_sprite: Sprite2D


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	add_to_group("player")

	var shape := RectangleShape2D.new()
	shape.size = Vector2(26, 40)
	var cs := CollisionShape2D.new()
	cs.shape = shape
	add_child(cs)

	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/knight.png")
	sprite.hframes = 5
	sprite.scale = Vector2(2, 2)
	add_child(sprite)

	aura = CPUParticles2D.new()
	aura.emitting = false
	aura.amount = 16
	aura.lifetime = 0.7
	aura.direction = Vector2(0, -1)
	aura.spread = 35.0
	aura.gravity = Vector2(0, -60)
	aura.initial_velocity_min = 20.0
	aura.initial_velocity_max = 50.0
	aura.scale_amount_min = 3.0
	aura.scale_amount_max = 4.0
	aura.color = Color("ff5a4a")
	aura.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	aura.emission_rect_extents = Vector2(12, 16)
	add_child(aura)

	slash_area = Area2D.new()
	slash_area.collision_layer = 0
	slash_area.collision_mask = 12
	slash_area.monitoring = false
	slash_shape = CollisionShape2D.new()
	slash_shape.shape = RectangleShape2D.new()
	slash_area.add_child(slash_shape)
	add_child(slash_area)
	slash_sprite = Sprite2D.new()
	slash_sprite.texture = load("res://assets/slash.png")
	slash_sprite.hframes = 3
	slash_sprite.visible = false
	add_child(slash_sprite)

	cam = Camera2D.new()
	cam.limit_left = 0
	cam.limit_right = LEVEL_END
	cam.limit_top = 0
	cam.limit_bottom = 540
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	add_child(cam)
	cam.make_current()


func _down(keys: Array) -> bool:
	for k in keys:
		if Input.is_physical_key_pressed(k) or Input.is_key_pressed(k):
			return true
	return false


func _pad_axis() -> float:
	for id in Input.get_connected_joypads():
		var v := Input.get_joy_axis(id, JOY_AXIS_LEFT_X)
		if absf(v) > 0.35:
			return v
		if Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_LEFT):
			return -1.0
		if Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_RIGHT):
			return 1.0
	return 0.0


func _pad_btn(buttons: Array) -> bool:
	for id in Input.get_connected_joypads():
		for b in buttons:
			if Input.is_joy_button_pressed(id, b):
				return true
	return false


func _sfx(sfx_name: String) -> void:
	get_tree().call_group("audio", "play_sfx", sfx_name)


func shake(amp: float, dur: float) -> void:
	shake_amp = amp
	shake_t = maxf(shake_t, dur)


func _process(delta: float) -> void:
	if shake_t > 0.0:
		shake_t -= delta
		cam.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_amp
	elif cam.offset != Vector2.ZERO:
		cam.offset = Vector2.ZERO


func lock_camera(left: float, right: float) -> void:
	cam.limit_left = int(left)
	cam.limit_right = int(right)


func unlock_camera() -> void:
	cam.limit_left = 0
	cam.limit_right = LEVEL_END


func _physics_process(delta: float) -> void:
	var jump_down := _down(JUMP_KEYS) or TouchScript.jump or _pad_btn([JOY_BUTTON_A])
	var jump_pressed := jump_down and not jump_prev
	var jump_released := jump_prev and not jump_down
	jump_prev = jump_down
	var atk_down := _down(ATTACK_KEYS) or TouchScript.attack or _pad_btn([JOY_BUTTON_X, JOY_BUTTON_Y])
	var atk_pressed := atk_down and not atk_prev
	atk_prev = atk_down

	if dead:
		aura.emitting = false
		velocity.y += GRAVITY * delta
		position += velocity * delta
		sprite.frame = 4
		sprite.rotation += 10.0 * delta
		return

	# چشمک زدن بعد از ضربه
	invul = maxf(invul - delta, 0.0)
	if invul > 0.0 and int(invul * 14.0) % 2 == 0:
		sprite.modulate.a = 0.35
	else:
		sprite.modulate.a = 1.0

	# معجون قدرت
	if power > 0.0 and not frozen:
		power = maxf(power - delta, 0.0)
	aura.emitting = power > 0.0
	if power > 0.0:
		var pk := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
		sprite.self_modulate = Color(1.0 + 0.7 * pk, 1.0 + 0.1 * pk, 1.0)
	else:
		sprite.self_modulate = Color.WHITE

	if stun > 0.0:
		stun -= delta
	else:
		var dir := 0.0
		var running := false
		if not frozen:
			if _down(RIGHT_KEYS) or TouchScript.right:
				dir += 1.0
			if _down(LEFT_KEYS) or TouchScript.left:
				dir -= 1.0
			if dir == 0.0:
				dir = signf(_pad_axis())
			running = _down(RUN_KEYS) or TouchScript.run or _pad_btn([JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER])
		var max_speed := RUN_SPEED if running else WALK_SPEED
		if power > 0.0:
			max_speed *= POWER_MULT
		max_speed *= 1.0 + 0.08 * boots_lv
		if dir != 0.0:
			velocity.x = move_toward(velocity.x, dir * max_speed, ACCEL * delta)
			sprite.flip_h = dir < 0.0
		else:
			velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)

	if is_on_floor():
		coyote = COYOTE_TIME
	else:
		coyote -= delta
	velocity.y += GRAVITY * delta

	if jump_pressed and not frozen:
		buffer = JUMP_BUFFER
	else:
		buffer -= delta
	if buffer > 0.0 and coyote > 0.0:
		velocity.y = JUMP_VELOCITY * (1.12 if power > 0.0 else 1.0) * (1.0 + 0.04 * boots_lv)
		_sfx("jump")
		buffer = 0.0
		coyote = 0.0
	# پرش بلند/کوتاه
	if jump_released and velocity.y < -200.0:
		velocity.y *= 0.5

	move_and_slide()

	# زدن سر به بلاک‌ها
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > 0.7 and c.get_collider().has_method("hit"):
			c.get_collider().hit()

	_animate(delta)
	_sword(delta, atk_pressed)

	position.x = maxf(position.x, 14.0)
	if global_position.y > 800.0:
		fall()


func _animate(delta: float) -> void:
	if not is_on_floor():
		sprite.frame = 4
		sprite.position.y = 0.0
	elif absf(velocity.x) > 20.0:
		anim_t += delta * (absf(velocity.x) / 28.0)
		sprite.frame = WALK_SEQ[int(anim_t) % 4]
		sprite.position.y = -2.0 if int(anim_t) % 2 == 1 else 0.0
	else:
		anim_t = 0.0
		sprite.frame = 0
		sprite.position.y = 0.0


func _sword(delta: float, pressed: bool) -> void:
	atk_cd = maxf(atk_cd - delta, 0.0)
	if pressed and atk_cd <= 0.0 and atk_t <= 0.0 and not frozen:
		atk_t = 0.18
		atk_cd = SWORD_CD[sword_lv]
		swing_hit.clear()
		slash_area.monitoring = true
		slash_sprite.visible = true
		slash_sprite.modulate = SWORD_TINT[sword_lv]
		var sc := float(SWORD_REACH[sword_lv]) / 28.0
		slash_sprite.scale = Vector2(sc, sc)
		_sfx("slash")
	if atk_t > 0.0:
		atk_t -= delta
		var reach: float = SWORD_REACH[sword_lv]
		var dirv := -1.0 if sprite.flip_h else 1.0
		slash_shape.shape.size = Vector2(reach, 44)
		slash_area.position = Vector2(dirv * (14.0 + reach / 2.0), -2.0)
		slash_sprite.position = Vector2(dirv * (8.0 + reach / 2.0), -2.0)
		slash_sprite.flip_h = dirv < 0.0
		slash_sprite.frame = clampi(int((1.0 - atk_t / 0.18) * 3.0), 0, 2)
		sprite.position.x = dirv * 3.0
		var dmg: int = SWORD_DMG[sword_lv] + (1 if power > 0.0 else 0)
		for b in slash_area.get_overlapping_bodies():
			if b in swing_hit or not b.has_method("sword_hit"):
				continue
			swing_hit.append(b)
			b.sword_hit(dmg, global_position.x)
		for a in slash_area.get_overlapping_areas():
			if a.is_in_group("hazards"):
				a.queue_free()
				_sfx("clang")
		if atk_t <= 0.0:
			slash_area.monitoring = false
			slash_sprite.visible = false
			sprite.position.x = 0.0


func bounce() -> void:
	velocity.y = -420.0
	invul = maxf(invul, 0.35)


func take_hit(from_x: float) -> void:
	if dead or invul > 0.0:
		return
	invul = 1.6
	stun = 0.25
	var s := signf(global_position.x - from_x)
	if s == 0.0:
		s = 1.0
	velocity = Vector2(s * 320.0, -380.0)
	got_hit.emit()


func fall() -> void:
	if dead:
		return
	dead = true
	aura.emitting = false
	_sfx("fall")
	set_physics_process(false)
	fell.emit()


func die() -> void:
	if dead:
		return
	dead = true
	velocity = Vector2(0, -500)
	collision_mask = 0
	died.emit()
