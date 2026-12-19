extends CanvasLayer

## HUD ระหว่างเล่น (GDD หัวข้อ 11.3 ข้อ 2)
## บน: วันที่ X/10 เวลาที่เหลือ เงิน / ล่าง: ปุ่มมือถือ ปิดร้าน และข้อความ "กด E ..."

signal phone_pressed
signal close_shop_pressed
signal pause_pressed

@onready var day_label: Label = %DayLabel
@onready var time_label: Label = %TimeLabel
@onready var money_label: Label = %MoneyLabel
@onready var prompt_box: Control = %PromptBox
@onready var prompt_label: Label = %PromptLabel
@onready var phone_button: Button = %PhoneButton
@onready var close_button: Button = %CloseShopButton
@onready var pause_button: Button = %PauseButton

const ENERGY_COLORS: Dictionary = {
	"green": Color("5CC49A"),
	"yellow": Color("FFC93C"),
	"red": Color("E5566F"),
}

var energy_label: Label
var energy_bar: ProgressBar
var _energy_fill: StyleBoxFlat
var _toast: Label
var _toast_tween: Tween
var _blackout_label: Label


func _ready() -> void:
	hide_prompt()
	phone_button.pressed.connect(func() -> void: phone_pressed.emit())
	close_button.pressed.connect(func() -> void: close_shop_pressed.emit())
	pause_button.pressed.connect(func() -> void: pause_pressed.emit())
	_build_energy()
	_build_messages()
	_build_offline()
	# ปุ่ม "เสียง: เปิด / ปิด" (GDD 17.2)
	var sound_button: Button = Sound.make_toggle_button()
	sound_button.custom_minimum_size = Vector2(140, 52)
	phone_button.get_parent().add_child(sound_button)
	phone_button.get_parent().move_child(sound_button, 0)


## แถบพลังงานในแถบบน: "พลังงาน 63/100" + แถบสี
func _build_energy() -> void:
	var row: HBoxContainer = time_label.get_parent() as HBoxContainer
	var box: HBoxContainer = HBoxContainer.new()
	box.name = "Energy"
	box.add_theme_constant_override("separation", 8)
	row.add_child(box)
	row.move_child(box, time_label.get_index() + 1)
	energy_label = UIStyle.label("พลังงาน 100/100", 22, UIStyle.INK, true)
	energy_label.custom_minimum_size = Vector2(170, 0)
	energy_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(energy_label)
	energy_bar = ProgressBar.new()
	energy_bar.custom_minimum_size = Vector2(180, 22)
	energy_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	energy_bar.max_value = 100
	energy_bar.show_percentage = false
	energy_bar.add_theme_stylebox_override("background", UIStyle.box(Color("E8E4EE"), UIStyle.INK, 2, 10))
	_energy_fill = UIStyle.box(ENERGY_COLORS["green"], UIStyle.INK, 2, 10)
	energy_bar.add_theme_stylebox_override("fill", _energy_fill)
	box.add_child(energy_bar)


## ข้อความแจ้งเตือนกลางจอ และป้ายไฟดับสีแดง
func _build_messages() -> void:
	var root: Control = $Root
	_blackout_label = UIStyle.label("ไฟดับ! ร้านปิดบริการ ไปที่เครื่องปั่นไฟ", 30, Color.WHITE, true)
	var banner: PanelContainer = PanelContainer.new()
	banner.name = "BlackoutBanner"
	banner.add_theme_stylebox_override("panel", UIStyle.box(UIStyle.ERROR_RED, UIStyle.INK, 3, 16))
	_center_top(banner, 600.0, 90.0)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blackout_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_child(_blackout_label)
	banner.visible = false
	root.add_child(banner)

	_toast = UIStyle.label("", 24, UIStyle.INK, true)
	_center_top(_toast, 640.0, 160.0)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.add_theme_constant_override("outline_size", 10)
	_toast.add_theme_color_override("font_outline_color", UIStyle.CREAM)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.modulate.a = 0.0
	root.add_child(_toast)


## อัปเดตแถบพลังงาน (ตัวเลขและสีตาม Power)
func set_energy(value: int, level: String) -> void:
	energy_label.text = "พลังงาน %d/100" % value
	energy_bar.value = value
	_energy_fill.bg_color = ENERGY_COLORS.get(level, ENERGY_COLORS["green"])


func set_blackout(on: bool) -> void:
	_blackout_label.get_parent().visible = on


## ข้อความแจ้งเตือนชั่วคราว (แสดงแล้วค่อย ๆ จางหาย)
func show_toast(text: String, color: Color = UIStyle.INK, seconds: float = 2.5) -> void:
	_toast.text = text
	_toast.add_theme_color_override("font_color", color)
	if _toast_tween != null:
		_toast_tween.kill()
	_toast.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(seconds)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.6)


func set_day(day: int, max_days: int) -> void:
	day_label.text = "วันที่ %d/%d" % [day, max_days]


func set_time_left(seconds: float) -> void:
	time_label.text = "เวลาที่เหลือ " + TextFormat.clock(seconds)


func set_money(value: int) -> void:
	money_label.text = TextFormat.money(value)


## ปุ่มยังกดไม่ได้ในขั้นนี้ ขั้นต่อไปเปิดใช้
func set_buttons_enabled(phone: bool, close_shop: bool) -> void:
	phone_button.disabled = not phone
	close_button.disabled = not close_shop
	pause_button.disabled = not close_shop


func show_prompt(text: String) -> void:
	prompt_label.text = text
	prompt_box.visible = true


func hide_prompt() -> void:
	prompt_box.visible = false


## วาง Control กลางจอแนวนอน ห่างจากขอบบน top พิกเซล กว้าง width
func _center_top(c: Control, width: float, top: float) -> void:
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.anchor_top = 0.0
	c.anchor_bottom = 0.0
	c.offset_left = -width / 2.0
	c.offset_right = width / 2.0
	c.offset_top = top
	c.offset_bottom = top + 40.0
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH


## ป้าย "โหมดออฟไลน์" มุมขวาบน เมื่อยังไม่ได้ตั้งค่าส่งคะแนน (GDD 15.1)
func _build_offline() -> void:
	var row: HBoxContainer = time_label.get_parent() as HBoxContainer
	var tag: PanelContainer = PanelContainer.new()
	tag.name = "OfflineTag"
	var sb: StyleBoxFlat = UIStyle.box(Color("E8E4EE"), UIStyle.MUTED, 2, 10)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	tag.add_theme_stylebox_override("panel", sb)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tag.add_child(UIStyle.label("โหมดออฟไลน์", 18, UIStyle.MUTED, true))
	row.add_child(tag)
	row.move_child(tag, row.get_node("Money").get_index())
	tag.visible = not OnlineConfig.is_online()
