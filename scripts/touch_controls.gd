extends CanvasLayer
## دکمه‌های روی صفحه: با لمس یا کلیک ماوس کار می‌کنن (برای وقتی کیبورد در دسترس نیست)

static var left := false
static var right := false
static var jump := false
static var run := false
static var attack := false
static var interact := false

const RECTS := {
	"left": Rect2(20, 428, 88, 88),
	"right": Rect2(120, 428, 88, 88),
	"run": Rect2(632, 428, 88, 88),
	"attack": Rect2(742, 428, 88, 88),
	"jump": Rect2(852, 428, 88, 88),
	"interact": Rect2(852, 326, 88, 88),
}

var pointers := {}
var base_alpha := 0.5
var nodes := {}


func _ready() -> void:
	layer = 12
	for n in RECTS:
		var t := TextureRect.new()
		t.texture = load("res://assets/btn_%s.png" % n)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.size = Vector2(22, 22)
		t.scale = Vector2(4, 4)
		t.position = RECTS[n].position
		t.modulate.a = base_alpha
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(t)
		nodes[n] = t
	nodes["interact"].visible = false


func set_interact_visible(v: bool) -> void:
	if nodes.has("interact"):
		nodes["interact"].visible = v


func dim() -> void:
	if base_alpha > 0.3:
		base_alpha = 0.28
		_refresh()


func _exit_tree() -> void:
	left = false
	right = false
	jump = false
	run = false
	attack = false
	interact = false


func _hit(pos: Vector2) -> String:
	for n in RECTS:
		if n == "interact" and not nodes["interact"].visible:
			continue
		if RECTS[n].has_point(pos):
			return n
	return ""


func _refresh() -> void:
	var v := pointers.values()
	left = "left" in v
	right = "right" in v
	jump = "jump" in v
	run = "run" in v
	attack = "attack" in v
	interact = "interact" in v
	for n in nodes:
		nodes[n].modulate.a = 0.95 if (n in v) else base_alpha


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			pointers[event.index] = _hit(event.position)
		else:
			pointers.erase(event.index)
		_refresh()
	elif event is InputEventScreenDrag:
		pointers[event.index] = _hit(event.position)
		_refresh()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			pointers[-1] = _hit(event.position)
		else:
			pointers.erase(-1)
		_refresh()
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		pointers[-1] = _hit(event.position)
		_refresh()
