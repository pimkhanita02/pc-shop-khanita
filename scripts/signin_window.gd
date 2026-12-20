extends CanvasLayer

## หน้าลงชื่อผู้เล่น (GDD หัวข้อ 15.2) แสดงหลังกด "เริ่มใหม่" ก่อนเข้าร้าน
## ห้อง (1–20 ตัว) / เลขที่ (1–99) / ชื่อเล่น (1–30 ตัว)
## ไม่ถามชื่อจริง เลขประจำตัวประชาชน หรือรหัสนักเรียน
## ตรวจรูปแบบด้วย PlayerInfo (scripts/logic/player_info.gd)

signal closed
## กด "เริ่มเล่น" แล้ว (info = PlayerInfo.make(...))
signal confirmed(info: Dictionary)

const WINDOW_SIZE: Vector2 = Vector2(700, 600)

var room_edit: LineEdit
var no_edit: LineEdit
var nick_edit: LineEdit
var start_button: Button
## ตัวละครที่เลือก (รหัสจาก PlayerSkins)
var skin: String = PlayerSkins.DEFAULT
var skin_buttons: Dictionary = {}
var _hints: Dictionary = {}


func _ready() -> void:
	layer = 10
	var vbox: VBoxContainer = UIStyle.build_window(self, WINDOW_SIZE, "ลงชื่อผู้เล่น", close)
	vbox.add_theme_constant_override("separation", 10)
	var intro: Label = UIStyle.label("ครูใช้ห้องและเลขที่จับคู่กับรายชื่อ ไม่ต้องใส่ชื่อจริง", 18, UIStyle.MUTED)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(intro)

	room_edit = _field(vbox, "room", "ห้อง", "เช่น ปวช.3/1", PlayerInfo.ROOM_MAX, "ตัวอักษร 1–20 ตัว")
	no_edit = _field(vbox, "no", "เลขที่", "เช่น 12", 2, "ตัวเลข 1–99")
	nick_edit = _field(vbox, "nick", "ชื่อเล่น", "เช่น ต้น", PlayerInfo.NICKNAME_MAX, "ตัวอักษร 1–30 ตัว")
	_skin_row(vbox)

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	start_button = Button.new()
	start_button.name = "StartButton"
	start_button.text = "เริ่มเล่น"
	start_button.focus_mode = Control.FOCUS_NONE
	start_button.custom_minimum_size = Vector2(0, 60)
	UIStyle.make_accent(start_button)
	start_button.pressed.connect(confirm)
	vbox.add_child(start_button)
	validate()
	room_edit.grab_focus.call_deferred()


func _field(parent: VBoxContainer, key: String, title: String, placeholder: String, max_len: int, rule: String) -> LineEdit:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var t: Label = UIStyle.label(title, 22, UIStyle.INK, true)
	t.custom_minimum_size = Vector2(110, 0)
	row.add_child(t)
	var edit: LineEdit = LineEdit.new()
	edit.name = key.capitalize() + "Edit"
	edit.placeholder_text = placeholder
	edit.max_length = max_len
	edit.custom_minimum_size = Vector2(0, 50)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.add_theme_font_size_override("font_size", 22)
	edit.add_theme_stylebox_override("normal", UIStyle.box(Color.WHITE, UIStyle.INK, 2, 12))
	edit.add_theme_stylebox_override("focus", UIStyle.box(Color.WHITE, UIStyle.BLUE, 3, 12))
	edit.add_theme_color_override("font_color", UIStyle.INK)
	edit.add_theme_color_override("font_placeholder_color", Color(UIStyle.MUTED, 0.7))
	edit.text_changed.connect(func(_t: String) -> void: validate())
	edit.text_submitted.connect(func(_t: String) -> void: confirm())
	row.add_child(edit)
	var hint: Label = UIStyle.label(rule, 16, UIStyle.MUTED)
	hint.custom_minimum_size = Vector2(0, 0)
	var hint_row: MarginContainer = MarginContainer.new()
	hint_row.add_theme_constant_override("margin_left", 122)
	hint_row.add_theme_constant_override("margin_top", -6)
	hint_row.add_child(hint)
	parent.add_child(hint_row)
	_hints[key] = hint
	return edit


## แถวเลือกตัวละคร 4 ปุ่ม เลือกได้ทีละตัว (GDD 15.2)
func _skin_row(parent: VBoxContainer) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "SkinRow"
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var t: Label = UIStyle.label("ตัวละคร", 22, UIStyle.INK, true)
	t.custom_minimum_size = Vector2(110, 0)
	row.add_child(t)
	var group: ButtonGroup = ButtonGroup.new()
	for id: String in PlayerSkins.IDS:
		var b: Button = Button.new()
		b.name = "Skin_" + id
		b.text = PlayerSkins.display_name(id)
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 50)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 17)
		UIStyle.make_toggle(b)
		b.button_group = group
		b.button_pressed = id == skin
		b.pressed.connect(select_skin.bind(id))
		row.add_child(b)
		skin_buttons[id] = b


## เลือกตัวละคร (ใช้กับปุ่ม debug และเทสต์)
func select_skin(id: String) -> void:
	skin = PlayerSkins.or_default(id)
	var b: Button = skin_buttons.get(skin) as Button
	if b != null and not b.button_pressed:
		b.button_pressed = true


## ตรวจรูปแบบทุกช่อง ช่องที่กรอกแล้วแต่ผิดรูปแบบ คำอธิบายเป็นสีแดง
func validate() -> bool:
	_mark("room", room_edit.text, PlayerInfo.valid_room(room_edit.text))
	_mark("no", no_edit.text, PlayerInfo.valid_student_no(no_edit.text))
	_mark("nick", nick_edit.text, PlayerInfo.valid_nickname(nick_edit.text))
	var ok: bool = PlayerInfo.is_valid(room_edit.text, no_edit.text, nick_edit.text)
	start_button.disabled = not ok
	return ok


func _mark(key: String, text: String, ok: bool) -> void:
	var hint: Label = _hints[key]
	var bad: bool = text.strip_edges() != "" and not ok
	hint.add_theme_color_override("font_color", UIStyle.ERROR_RED if bad else UIStyle.MUTED)


## กรอกค่าในช่อง (ใช้กับ debug และเทสต์)
func fill(room: String, student_no: String, nickname: String) -> void:
	room_edit.text = room
	no_edit.text = student_no
	nick_edit.text = nickname
	validate()


func confirm() -> void:
	if not validate():
		return
	var info: Dictionary = PlayerInfo.make(room_edit.text, no_edit.text, nick_edit.text)
	info["skin"] = skin
	confirmed.emit(info)


func close() -> void:
	closed.emit()
	queue_free()
