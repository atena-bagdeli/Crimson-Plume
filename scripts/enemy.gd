extends CharacterBody2D
## دشمن‌ها: 0 اسلایم، 1 اسلایم زره‌دار، 2 اسلایم تیغ‌دار (روش نمی‌شه پرید)، 3 خفاش، 4 اسلایم طلایی (فراری)

signal stomped   # هنگام مرگ

const GRAVITY := 1600.0
const HP := [1, 4, 2, 1, 3]
const SPEED := [60.0, 40.0, 70.0, 90.0, 150.0]
const REWARD := [2, 4, 3, 2, 12]
const TEX := ["slime", "slime_armor", "slime_spike", "bat", "slime_gold"]

var kind := 0
var hp := 1
var reward := 2
var dir := -1
var dead := false
var t := 0.0
var flash := 0.0
var sprite: Sprite2D
var hitbox: Area2D
var body_shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0 if kind == 3 else 1
	t = randf() * 6.0
	hp = HP[kind]
	reward = REWARD[kind]

	var shape := RectangleShape2D.new()
	shape.size = Vector2(22, 16) if kind == 3 else Vector2(28, 26)
	body_shape = CollisionShape2D.new()
	body_shape.shape = shape
	body_shape.position = Vector2(0, 0) if kind == 3 else Vector2(0, 3)
	add_child(body_shape)

	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/%s.png" % TEX[kind])
	if kind == 3:
		sprite.hframes = 2
	sprite.scale = Vector2(2, 2)
	add_child(sprite)

	hitbox = Area2D.new()
	hitbox.collision_layer = 0
	hitbox.collision_mask = 2
	var hs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(26, 18) if kind == 3 else Vector2(34, 28)
	hs.shape = r
	hs.position = Vector2(0, 0) if kind == 3 else Vector2(0, 2)
	hitbox.add_child(hs)
	add_child(hitbox)


func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	flash = maxf(flash - delta, 0.0)
	sprite.self_modulate = Color(3, 3, 3) if flash > 0.0 else Color.WHITE
	if kind == 3:
		_bat(delta)
	else:
		_walker(delta)
	if global_position.y > 900.0:
		queue_free()
		return
	for b in hitbox.get_overlapping_bodies():
		if b.is_in_group("player") and not b.dead:
			_touch(b)
			if dead:
				return


func _walker(delta: float) -> void:
	var sy := 2.0 + sin(t * 8.0) * 0.12
	sprite.scale = Vector2(4.0 - sy, sy)
	sprite.position.y = 16.0 - 8.0 * sy
	velocity.y += GRAVITY * delta
	if kind == 4:
		# اسلایم طلایی: از بازیکن فرار می‌کنه و بالا و پایین می‌پره
		var p := _player()
		if p and absf(p.global_position.x - global_position.x) < 340.0:
			dir = 1 if global_position.x > p.global_position.x else -1
		if is_on_floor() and randf() < 0.025:
			velocity.y = -430.0
	velocity.x = dir * SPEED[kind]
	move_and_slide()
	if is_on_wall():
		dir = -dir


func _bat(_delta: float) -> void:
	var p := _player()
	var spd: float = SPEED[3]
	if p and absf(p.global_position.x - global_position.x) < 520.0:
		var target := p.global_position + Vector2(0, -26)
		var v := (target - global_position)
		global_position += v.normalized() * spd * _delta
		dir = 1 if v.x > 0.0 else -1
	else:
		global_position.x += dir * spd * _delta
	global_position.y += sin(t * 7.0) * 36.0 * _delta
	sprite.frame = int(t * 10.0) % 2
	sprite.flip_h = dir > 0
	if p and absf(p.global_position.x - global_position.x) > 1300.0:
		queue_free()


func _touch(body: Node) -> void:
	if body.power > 0.0:
		damage(3, body.global_position.x)
		return
	var from_above: bool = body.velocity.y > 0.0 and body.global_position.y < global_position.y - 12.0
	if from_above and kind != 2:
		damage(2, body.global_position.x)
		body.bounce()
	else:
		body.take_hit(global_position.x)


func sword_hit(dmg: int, from_x: float) -> void:
	damage(dmg, from_x)


func damage(dmg: int, _from_x: float) -> void:
	if dead:
		return
	hp -= dmg
	flash = 0.12
	get_tree().call_group("game", "dmg_popup", global_position + Vector2(0, -26), dmg)
	if hp <= 0:
		stomp()
	else:
		get_tree().call_group("audio", "play_sfx", "stomp")


func stomp() -> void:
	if dead:
		return
	dead = true
	stomped.emit()
	get_tree().call_group("audio", "play_sfx", "stomp")
	sprite.scale = Vector2(2.6, 0.7)
	if kind != 3:
		sprite.position.y = 16.0 - 8.0 * 0.7
	body_shape.set_deferred("disabled", true)
	hitbox.set_deferred("monitoring", false)
	await get_tree().create_timer(0.4).timeout
	queue_free()
