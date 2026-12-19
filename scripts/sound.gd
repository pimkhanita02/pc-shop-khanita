extends Node

## เสียงทั้งเกม (autoload ชื่อ Sound) ตาม GDD หัวข้อ 17
## ส่วนอื่นของเกมห้ามสร้าง AudioStreamPlayer เอง ให้เรียกที่นี่
## ไฟล์เสียงหาย = เงียบเฉย ๆ ไม่ error

## ถูกเปิด/ปิดเสียง (ให้ปุ่ม "เสียง: เปิด / ปิด" อัปเดตข้อความ)
signal sound_toggled(on: bool)

const SFX_DIR: String = "res://Game-Asset/Sound/sfx/"
const MUSIC_PATH: String = "res://Game-Asset/Sound/music/bgm_shop.ogg"
const AMBIENCE_PATH: String = "res://Game-Asset/Sound/ambience/wind.ogg"
## ชื่อเอฟเฟกต์ตาราง GDD 17.1 (ไฟล์ = SFX_DIR + ชื่อ + ".ogg")
const SFX_NAMES: Array[String] = [
	"ui_click", "ui_open", "ui_close", "buy", "part_insert", "build_ok", "build_fail", "place",
	"door_open", "door_close", "sell", "quiz_correct", "quiz_wrong", "power_warning",
	"blackout", "power_on", "day_end", "win",
]
const FOOTSTEP_COUNT: int = 5
const FOOTSTEP_INTERVAL: float = 0.35
const FOOTSTEP_DB: float = -8.0
const FOOTSTEP_PITCH: float = 0.05
## เอฟเฟกต์ซ้อนกันได้พร้อมกัน
const SFX_VOICES: int = 8
## เสียงเดียวกันเล่นซ้ำได้ไม่ถี่กว่านี้ (มิลลิวินาที)
const REPEAT_MS: int = 50
## ไฟดับ: เพลงเบาลงอีก 12 dB
const BLACKOUT_MUSIC_DB: float = -12.0
const BUS_LAYOUT: Dictionary = {"Music": -10.0, "Ambience": -16.0, "SFX": -4.0}

var sound_on: bool = true
var _streams: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _last_played: Dictionary = {}
var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _want_music: bool = false
var _want_ambience: bool = false
## บนเว็บ เบราว์เซอร์ยอมเล่นเสียงหลังผู้เล่นคลิกหรือกดปุ่มครั้งแรกเท่านั้น
var _unlocked: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_ensure_buses()
	# บนเว็บรอคลิกแรก / โหมด headless (เทสต์) ไม่มีลำโพง จึงไม่เล่นเสียง
	_unlocked = not OS.has_feature("web") and DisplayServer.get_name() != "headless"
	for i: int in SFX_VOICES:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_voices.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	_ambience = AudioStreamPlayer.new()
	_ambience.bus = "Ambience"
	add_child(_ambience)
	# ปุ่มทุกปุ่มในหน้าต่าง 2 มิติ: เสียงคลิก
	get_tree().node_added.connect(_on_node_added)


## สร้าง bus ที่ขาด (เผื่อไม่มีไฟล์ default_bus_layout.tres)
func _ensure_buses() -> void:
	for bus_name: String in BUS_LAYOUT:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_volume_db(idx, BUS_LAYOUT[bus_name])
			AudioServer.set_bus_send(idx, "Master")


func _input(event: InputEvent) -> void:
	if _unlocked:
		return
	if (event is InputEventMouseButton or event is InputEventKey) and event.is_pressed():
		_unlocked = true
		if _want_music:
			play_music()
		if _want_ambience:
			play_ambience()


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		(node as BaseButton).pressed.connect(play_sfx.bind("ui_click"))


## โหลดเสียงตาม path (ไม่มีไฟล์ = null ไม่ error)
func _load(path: String) -> AudioStream:
	if _streams.has(path):
		return _streams[path]
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path) as AudioStream
	_streams[path] = s
	return s


static func sfx_path(sfx_name: String) -> String:
	return SFX_DIR + sfx_name + ".ogg"


static func footstep_path(i: int) -> String:
	return SFX_DIR + "footstep_%d.ogg" % i


## เล่นเอฟเฟกต์ตามชื่อ เช่น play_sfx("buy") ชื่อที่ไม่มีหรือไฟล์หาย = เงียบ
func play_sfx(sfx_name: String) -> void:
	if not SFX_NAMES.has(sfx_name):
		return
	_play(sfx_path(sfx_name), sfx_name, 0.0, 1.0)


## เสียงเดิน 1 ก้าว สุ่มไฟล์และความสูงเสียง ±5% เบากว่าเอฟเฟกต์อื่น 8 dB
func play_footstep() -> void:
	var i: int = _rng.randi_range(0, FOOTSTEP_COUNT - 1)
	_play(footstep_path(i), "footstep", FOOTSTEP_DB, _rng.randf_range(1.0 - FOOTSTEP_PITCH, 1.0 + FOOTSTEP_PITCH))


func _play(path: String, key: String, db: float, pitch: float) -> void:
	if not _unlocked or _voices.is_empty():
		return
	var now: int = Time.get_ticks_msec()
	if _last_played.has(key) and now - int(_last_played[key]) < REPEAT_MS:
		return
	var stream: AudioStream = _load(path)
	if stream == null:
		return
	_last_played[key] = now
	var p: AudioStreamPlayer = _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	p.stream = stream
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


## เพลงพื้นหลังวนไม่หยุด (เรียกซ้ำได้ ถ้าเล่นอยู่แล้วไม่เริ่มใหม่)
func play_music() -> void:
	_want_music = true
	_start_loop(_music, MUSIC_PATH)


func stop_music() -> void:
	_want_music = false
	if _music != null:
		_music.stop()


## เสียงลมวนตอนอยู่ในร้าน
func play_ambience() -> void:
	_want_ambience = true
	_start_loop(_ambience, AMBIENCE_PATH)


func stop_ambience() -> void:
	_want_ambience = false
	if _ambience != null:
		_ambience.stop()


func _start_loop(player: AudioStreamPlayer, path: String) -> void:
	if player == null or not _unlocked or player.playing:
		return
	var stream: AudioStream = _load(path)
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	player.stream = stream
	player.play()


## ไฟดับ: เพลงเบาลง 12 dB เสียงลมดังเท่าเดิม / ไฟมา: เพลงกลับเหมือนเดิม
func set_blackout(on: bool) -> void:
	if _music != null:
		_music.volume_db = BLACKOUT_MUSIC_DB if on else 0.0


## เปิด/ปิดทุกเสียง ด้วยการ mute bus Master
func set_sound_on(on: bool) -> void:
	sound_on = on
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), not on)
	sound_toggled.emit(on)


## ปุ่ม "เสียง: เปิด / ปิด": สลับ แล้วจำค่าไว้ในเซฟ
func toggle() -> void:
	set_sound_on(not sound_on)
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null:
		gs.sound_on = sound_on
		gs.write_settings_to_save()


static func button_text(on: bool) -> String:
	return "เสียง: เปิด" if on else "เสียง: ปิด"


## สร้างปุ่ม "เสียง: เปิด / ปิด" ที่อัปเดตข้อความเอง (ใช้ที่เมนูหลัก HUD และหน้าต่างหยุดเกม)
func make_toggle_button() -> Button:
	var b: Button = Button.new()
	b.name = "SoundButton"
	b.focus_mode = Control.FOCUS_NONE
	b.text = button_text(sound_on)
	b.pressed.connect(toggle)
	var update: Callable = func(on: bool) -> void: b.text = button_text(on)
	sound_toggled.connect(update)
	b.tree_exiting.connect(func() -> void:
		if sound_toggled.is_connected(update):
			sound_toggled.disconnect(update))
	return b


## ปิดเกม: หยุดและปล่อยเสียงทั้งหมด (ไม่ให้เหลือเสียงค้างในหน่วยความจำ)
func _exit_tree() -> void:
	var players: Array[AudioStreamPlayer] = _voices.duplicate()
	players.append(_music)
	players.append(_ambience)
	for p: AudioStreamPlayer in players:
		if p != null:
			p.stop()
			p.stream = null
	_streams.clear()
	# ให้เธรดเสียงทำงานอีกรอบเพื่อปล่อยเสียงที่หยุดแล้ว (ไม่งั้นมีข้อความ resources still in use ตอนปิดเกม)
	OS.delay_msec(50)
