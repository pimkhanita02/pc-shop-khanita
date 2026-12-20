extends Node3D

## เมนูหลัก (GDD หัวข้อ 11.3 ข้อ 1)
## ฉากหลังคือร้าน 3 มิติ กล้องค่อย ๆ หมุนรอบร้าน
## ปุ่ม เริ่มใหม่ / เล่นต่อ (มีเซฟจึงกดได้) / ออก (ซ่อนบนเว็บ)

const GAME_SCENE: String = "res://scenes/main.tscn"
const SIGNIN_WINDOW: PackedScene = preload("res://scenes/ui/signin_window.tscn")
## กล้องหมุนเป็นวงรีในห้อง (ห้องกว้าง 12 x 8 เมตร) ครบรอบใน 60 วินาที
const ORBIT_RADIUS: Vector2 = Vector2(4.2, 2.6)
const ORBIT_HEIGHT: float = 3.0
const ORBIT_SPEED: float = TAU / 60.0
const LOOK_AT: Vector3 = Vector3(0, 0.8, -0.5)

var _angle: float = 0.6
var start_button: Button
var continue_button: Button
var quit_button: Button
## หน้าลงชื่อผู้เล่น (null = ไม่ได้เปิด)
var signin: CanvasLayer = null

@onready var world: Node3D = $ShopWorld
@onready var camera: Camera3D = $OrbitCamera


func _ready() -> void:
	get_tree().paused = false
	world.set_shelf_count(GameState.BASE_SHELVES)
	world.set_sign_visible(false)
	camera.make_current()
	_update_camera()
	Sound.set_sound_on(GameState.sound_on)
	_build_ui()
	# เพลงพื้นหลังวนตั้งแต่เมนูหลัก (บนเว็บเริ่มหลังคลิกครั้งแรก) เสียงลมเฉพาะตอนอยู่ในร้าน
	Sound.play_music()
	Sound.stop_ambience()
	Sound.set_blackout(false)
	# เปิดเกม: ลองส่งคะแนนที่ค้างในเซฟ (GDD 15.4)
	ScoreSender.retry_on_start()


func _process(delta: float) -> void:
	_angle += ORBIT_SPEED * delta
	_update_camera()


func _update_camera() -> void:
	camera.position = Vector3(cos(_angle) * ORBIT_RADIUS.x, ORBIT_HEIGHT, sin(_angle) * ORBIT_RADIUS.y)
	camera.look_at(LOOK_AT, Vector3.UP)


func _build_ui() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "UI"
	add_child(layer)
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UIStyle.make_theme()
	layer.add_child(root)

	var panel: PanelContainer = PanelContainer.new()
	panel.name = "MenuPanel"
	panel.add_theme_stylebox_override("panel", UIStyle.panel_style())
	panel.anchor_left = 0.0
	panel.anchor_right = 0.0
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = 80
	panel.offset_right = 500
	panel.offset_top = -260
	panel.offset_bottom = 260
	root.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vbox)

	var title: Label = UIStyle.label("ร้านคอมมือใหม่", 52, UIStyle.INK, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	var sub: Label = UIStyle.label("ประกอบคอม ขายให้ลูกค้า\nเก็บเงินให้ถึง 100,000 บาท", 19, UIStyle.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(sub)

	start_button = _button("เริ่มใหม่", true)
	start_button.name = "StartButton"
	start_button.pressed.connect(open_signin)
	vbox.add_child(start_button)

	continue_button = _button("เล่นต่อ", false)
	continue_button.name = "ContinueButton"
	continue_button.disabled = not GameState.has_save()
	continue_button.pressed.connect(continue_game)
	vbox.add_child(continue_button)

	quit_button = _button("ออก", false)
	quit_button.name = "QuitButton"
	quit_button.visible = not OS.has_feature("web")
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	vbox.add_child(quit_button)

	var sound_button: Button = Sound.make_toggle_button()
	sound_button.custom_minimum_size = Vector2(0, 48)
	vbox.add_child(sound_button)


func _button(text: String, accent: bool) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 62)
	b.add_theme_font_size_override("font_size", 26)
	if accent:
		UIStyle.make_accent(b)
	return b


## เริ่มใหม่: เปิดหน้าลงชื่อผู้เล่นก่อนเข้าร้าน (GDD 15.2)
func open_signin() -> void:
	if signin != null:
		return
	signin = SIGNIN_WINDOW.instantiate()
	signin.confirmed.connect(start_new_game)
	signin.closed.connect(func() -> void: signin = null)
	add_child(signin)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and signin != null:
		get_viewport().set_input_as_handled()
		signin.close()


## กด "เริ่มเล่น": เกมใหม่วันที่ 1 พร้อมข้อมูลผู้เล่นและรหัสรอบเล่น แล้วเข้าร้าน
func start_new_game(info: Dictionary) -> void:
	GameState.start_session(info)
	GameState.save_game()
	get_tree().change_scene_to_file(GAME_SCENE)


## เล่นต่อ: โหลดเซฟ เริ่มวันที่เซฟไว้ใหม่ตั้งแต่ต้น
func continue_game() -> void:
	if GameState.load_game():
		get_tree().change_scene_to_file(GAME_SCENE)
	else:
		continue_button.disabled = true


# ---------- ฟังก์ชันจัดสถานะสำหรับถ่ายภาพ (tools/capture.gd) ----------

## เปิดหน้าลงชื่อ กรอกห้องและเลขที่ถูก แต่เลขที่ผิดรูปแบบ (เห็นคำอธิบายสีแดงและปุ่มกดไม่ได้)
func debug_signin_invalid() -> void:
	open_signin()
	signin.fill("ปวช.3/1", "0", "ต้น")


## เปิดหน้าลงชื่อ กรอกครบถูกรูปแบบ (ปุ่ม "เริ่มเล่น" กดได้)
func debug_signin() -> void:
	open_signin()
	signin.fill("ปวช.3/1", "12", "ต้น")


## หน้าลงชื่อ กรอกครบ และเลือกตัวละครไดโนเสาร์
func debug_signin_skin() -> void:
	debug_signin()
	signin.select_skin("dino")


## หน้าลงชื่อ เลือกตัวละครซานต้า
func debug_signin_santa() -> void:
	debug_signin()
	signin.select_skin("santa")
