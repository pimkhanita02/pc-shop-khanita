extends CanvasLayer

## HUD ระหว่างเล่น (GDD หัวข้อ 11.3 ข้อ 2)
## บน: วันที่ X/10 เวลาที่เหลือ เงิน / ล่าง: ปุ่มมือถือ ปิดร้าน และข้อความ "กด E ..."

signal phone_pressed
signal close_shop_pressed

@onready var day_label: Label = %DayLabel
@onready var time_label: Label = %TimeLabel
@onready var money_label: Label = %MoneyLabel
@onready var prompt_box: Control = %PromptBox
@onready var prompt_label: Label = %PromptLabel
@onready var phone_button: Button = %PhoneButton
@onready var close_button: Button = %CloseShopButton


func _ready() -> void:
	hide_prompt()
	phone_button.pressed.connect(func() -> void: phone_pressed.emit())
	close_button.pressed.connect(func() -> void: close_shop_pressed.emit())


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


func show_prompt(text: String) -> void:
	prompt_label.text = text
	prompt_box.visible = true


func hide_prompt() -> void:
	prompt_box.visible = false
