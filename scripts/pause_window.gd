extends CanvasLayer

## หน้าต่างหยุดเกม (GDD หัวข้อ 11.4)
## ซ้อนทับหน้าต่างอื่นได้ ระหว่างเปิด SceneTree หยุด (ทุกอย่างหยุด) หน้าต่างนี้ทำงานต่อได้เพราะ PROCESS_MODE_ALWAYS
## P / Esc / ปุ่มเล่นต่อ = เล่นต่อ / ปุ่มกลับเมนูหลัก ต้องกด 2 ครั้ง (ไม่เซฟกลางวัน)
## ปุ่ม "เสียง: เปิด / ปิด" (GDD 17.2)

signal closed
signal main_menu_pressed

const WINDOW_SIZE: Vector2 = Vector2(560, 420)
const MENU_TEXT: String = "กลับเมนูหลัก"
const MENU_CONFIRM_TEXT: String = "กดอีกครั้งเพื่อกลับเมนูหลัก"

var _menu_button: Button
var _warning: Label
var _confirm: bool = false


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var vbox: VBoxContainer = UIStyle.build_window(self, WINDOW_SIZE, "หยุดเกมชั่วคราว", close)
	# ปิดด้วย "เล่นต่อ" แทนปุ่มปิดมุมขวา
	(vbox.get_node("Header") as HBoxContainer).get_child(1).visible = false
	vbox.add_theme_constant_override("separation", 14)

	var hint: Label = UIStyle.label("เวลาของวัน พลังงาน และลูกค้าหยุดทั้งหมด", 19, UIStyle.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(hint)

	var resume: Button = Button.new()
	resume.name = "ResumeButton"
	resume.text = "เล่นต่อ (P)"
	resume.focus_mode = Control.FOCUS_NONE
	resume.custom_minimum_size = Vector2(0, 60)
	UIStyle.make_accent(resume)
	resume.pressed.connect(close)
	vbox.add_child(resume)

	var sound_button: Button = Sound.make_toggle_button()
	sound_button.custom_minimum_size = Vector2(0, 52)
	vbox.add_child(sound_button)

	_menu_button = Button.new()
	_menu_button.name = "MainMenuButton"
	_menu_button.text = MENU_TEXT
	_menu_button.focus_mode = Control.FOCUS_NONE
	_menu_button.custom_minimum_size = Vector2(0, 56)
	_menu_button.pressed.connect(press_main_menu)
	vbox.add_child(_menu_button)

	_warning = UIStyle.label("ของที่ทำในวันนี้จะไม่ถูกเซฟ\nกด \"เล่นต่อ\" ที่เมนูหลักจะเริ่มวันนี้ใหม่ตั้งแต่ต้น", 18, UIStyle.ERROR_RED, true)
	_warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warning.visible = false
	vbox.add_child(_warning)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


## กดครั้งแรก = ถามยืนยัน / กดครั้งที่สอง = กลับเมนูหลัก
func press_main_menu() -> void:
	if not _confirm:
		_confirm = true
		_menu_button.text = MENU_CONFIRM_TEXT
		UIStyle.make_accent(_menu_button)
		_warning.visible = true
		return
	main_menu_pressed.emit()


func close() -> void:
	closed.emit()
	queue_free()
