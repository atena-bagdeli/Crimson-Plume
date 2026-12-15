extends Node
## مدیر صدا: موسیقی (با کراس‌فید)، جلوه‌های صوتی و جینگل‌ها.
## از هر جای بازی: get_tree().call_group("audio", "play_sfx", "jump")

const SFX_NAMES := ["jump", "coin", "block", "stomp", "hurt", "power", "heart", "checkpoint",
	"boss_hit", "boss_die", "fireball", "gate_slam", "gate_open", "blip", "next", "thunder",
	"thud", "windup", "fall", "slash", "buy", "deny", "open", "map", "clang", "up",
	"roar", "tendril", "teleport", "chest", "creak", "fire", "zap", "screech"]
const MUSIC := {
	"intro": "music_intro", "level": "music_level",
	"boss0": "music_boss1", "boss1": "music_boss2", "boss2": "music_boss3",
	"shop": "music_shop", "map": "music_map", "boss3": "music_boss4", "ending": "music_ending",
}
const JINGLES := {"boss": "jingle_boss", "death": "jingle_death", "win": "jingle_win"}
const MUSIC_DB := -9.0
const SFX_DB := -3.0
const DUCK_DB := -15.0

var sfx := {}
var pool: Array = []
var pool_i := 0
var mus: Array = []
var active := 0
var current := ""
var jingle_player: AudioStreamPlayer
var muted := false
var ducked := false
var fade_tween: Tween
var duck_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("audio")
	for n in SFX_NAMES:
		sfx[n] = load("res://assets/audio/sfx_%s.wav" % n)
	for i in 10:
		pool.append(_new_player())
	for i in 2:
		mus.append(_new_player())
	jingle_player = _new_player()


func _new_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	add_child(p)
	return p


func _target_db() -> float:
	return MUSIC_DB + (DUCK_DB if ducked else 0.0)


func play_sfx(sfx_name: String, db: float = 0.0, pitch: float = 1.0) -> void:
	var st = sfx.get(sfx_name)
	if st == null:
		return
	var p: AudioStreamPlayer = pool[pool_i]
	pool_i = (pool_i + 1) % pool.size()
	p.stream = st
	p.volume_db = SFX_DB + db
	p.pitch_scale = pitch
	p.play()


func play_music(key: String) -> void:
	if key == current or not MUSIC.has(key):
		return
	current = key
	var st = load("res://assets/audio/%s.ogg" % MUSIC[key])
	if st == null:
		return
	if "loop" in st:
		st.loop = true
	var new_p: AudioStreamPlayer = mus[1 - active]
	var old_p: AudioStreamPlayer = mus[active]
	new_p.stream = st
	new_p.volume_db = -60.0
	new_p.play()
	if fade_tween:
		fade_tween.kill()
	fade_tween = create_tween().set_parallel(true)
	fade_tween.tween_property(new_p, "volume_db", _target_db(), 0.8)
	fade_tween.tween_property(old_p, "volume_db", -60.0, 0.8)
	fade_tween.chain().tween_callback(old_p.stop)
	active = 1 - active


func stop_music(fade: float = 0.3) -> void:
	current = ""
	if fade_tween:
		fade_tween.kill()
	fade_tween = create_tween().set_parallel(true)
	for p in mus:
		fade_tween.tween_property(p, "volume_db", -60.0, fade)
	fade_tween.chain().tween_callback(_stop_all)


func _stop_all() -> void:
	for p in mus:
		p.stop()


func duck(on: bool) -> void:
	ducked = on
	if duck_tween:
		duck_tween.kill()
	duck_tween = create_tween()
	duck_tween.tween_property(mus[active], "volume_db", _target_db(), 0.4)


func play_jingle(key: String) -> void:
	if not JINGLES.has(key):
		return
	stop_music(0.15)
	var st = load("res://assets/audio/%s.ogg" % JINGLES[key])
	if st == null:
		return
	jingle_player.stream = st
	jingle_player.volume_db = MUSIC_DB + 3.0
	jingle_player.play()


func toggle_mute() -> bool:
	muted = not muted
	AudioServer.set_bus_mute(0, muted)
	return muted
