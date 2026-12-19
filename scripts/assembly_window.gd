extends CanvasLayer

## หน้าต่างโต๊ะประกอบ (GDD หัวข้อ 11.3 ข้อ 4) เปิดด้วยการกด E ที่โต๊ะ
## 7 ช่องตามหมวด คลิกช่องแล้วเลือกจากคลัง แสดงไฟที่ต้องการเทียบ PSU แบบสด ปุ่ม ประกอบ / ล้างโต๊ะ
## กฎการประกอบและราคาเรียกผ่าน GameState และ PCBuild เท่านั้น

signal closed
## ชิ้นส่วนบนโต๊ะเปลี่ยน (ให้ฉากอัปเดตโมเดลบนโต๊ะ)
signal desk_changed

const WINDOW_SIZE: Vector2 = Vector2(1140, 580)
const COLUMN_WIDTH: float = 340.0

var selected_category: String = ""
var _slot_buttons: Dictionary = {}
var _picker_title: Label
var _picker_list: VBoxContainer
var _power_formula: Label
var _power_psu: Label
var _result: Label


func _ready() -> void:
	layer = 10
	var vbox: VBoxContainer = UIStyle.build_window(self, WINDOW_SIZE, "โต๊ะประกอบ", close)
	var columns: HBoxContainer = HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 18)
	vbox.add_child(columns)

	# ซ้าย: 7 ช่อง
	var left: VBoxContainer = VBoxContainer.new()
	left.custom_minimum_size = Vector2(COLUMN_WIDTH, 0)
	left.add_theme_constant_override("separation", 6)
	columns.add_child(left)
	left.add_child(UIStyle.label("ช่องประกอบ (คลิกเพื่อเลือก)", 18, UIStyle.MUTED, true))
	var group: ButtonGroup = ButtonGroup.new()
	group.allow_unpress = true
	for cat: String in PCBuild.CATEGORIES:
		var b: Button = Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(COLUMN_WIDTH, 58)
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 44)
		b.add_theme_font_size_override("font_size", 17)
		var tex: Texture2D = load(UIStyle.ICON_DIR + cat + ".svg") as Texture2D
		if tex != null:
			b.icon = tex
		UIStyle.make_toggle(b)
		b.button_group = group
		b.pressed.connect(select_slot.bind(cat))
		left.add_child(b)
		_slot_buttons[cat] = b

	# กลาง: เลือกจากคลัง
	var middle: PanelContainer = PanelContainer.new()
	middle.custom_minimum_size = Vector2(COLUMN_WIDTH, 0)
	middle.add_theme_stylebox_override("panel", UIStyle.box(Color.WHITE, UIStyle.PASTEL_BLUE, 3, 16))
	columns.add_child(middle)
	var mid_box: VBoxContainer = VBoxContainer.new()
	mid_box.add_theme_constant_override("separation", 8)
	middle.add_child(mid_box)
	_picker_title = UIStyle.label("", 20, UIStyle.INK, true)
	_picker_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mid_box.add_child(_picker_title)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mid_box.add_child(scroll)
	_picker_list = VBoxContainer.new()
	_picker_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_picker_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_picker_list)

	# ขวา: ไฟที่ต้องการ ผลการประกอบ ปุ่ม
	var right: VBoxContainer = VBoxContainer.new()
	right.custom_minimum_size = Vector2(COLUMN_WIDTH, 0)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	columns.add_child(right)

	var power_box: PanelContainer = PanelContainer.new()
	power_box.add_theme_stylebox_override("panel", UIStyle.box(Color("EEF6FC"), UIStyle.PASTEL_BLUE, 3, 16))
	right.add_child(power_box)
	var pv: VBoxContainer = VBoxContainer.new()
	pv.add_theme_constant_override("separation", 2)
	power_box.add_child(pv)
	pv.add_child(UIStyle.label("ไฟที่ต้องการ: (CPU + การ์ดจอ + 100) × 1.2", 17, UIStyle.MUTED, true))
	_power_formula = UIStyle.label("", 22, UIStyle.INK, true)
	_power_formula.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pv.add_child(_power_formula)
	_power_psu = UIStyle.label("", 22, UIStyle.OK_GREEN, true)
	pv.add_child(_power_psu)

	var result_scroll: ScrollContainer = ScrollContainer.new()
	result_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	result_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(result_scroll)
	_result = UIStyle.label("", 18, UIStyle.INK, true)
	_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_result.custom_minimum_size = Vector2(COLUMN_WIDTH - 20, 0)
	result_scroll.add_child(_result)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	right.add_child(buttons)
	var clear: Button = Button.new()
	clear.text = "ล้างโต๊ะ"
	clear.focus_mode = Control.FOCUS_NONE
	clear.custom_minimum_size = Vector2(0, 52)
	clear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clear.pressed.connect(clear_desk)
	buttons.add_child(clear)
	var build: Button = Button.new()
	build.text = "ประกอบ"
	build.focus_mode = Control.FOCUS_NONE
	build.custom_minimum_size = Vector2(0, 52)
	build.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle.make_accent(build)
	build.pressed.connect(assemble)
	buttons.add_child(build)

	select_slot("")
	refresh()


func close() -> void:
	closed.emit()
	queue_free()


## เลือกช่อง แล้วแสดงชิ้นส่วนในคลังเฉพาะหมวดนั้น ("" = ยังไม่เลือก)
func select_slot(category: String) -> void:
	if category == selected_category and category != "":
		category = ""
	selected_category = category
	for cat: String in _slot_buttons:
		(_slot_buttons[cat] as Button).set_pressed_no_signal(cat == category)
	_refresh_picker()


## ใส่ชิ้นส่วนลงช่อง ("" = เอาออก)
func put_part(category: String, part_id: String) -> void:
	if GameState.set_desk_slot(category, part_id):
		Sound.play_sfx("part_insert")
		desk_changed.emit()
	_result.text = ""
	refresh()


func clear_desk() -> void:
	GameState.clear_desk()
	desk_changed.emit()
	_result.text = ""
	refresh()


## กดประกอบ: นับสถิติผ่าน GameState ทุกครั้ง
func assemble() -> void:
	var result: Dictionary = GameState.assemble_desk()
	if bool(result["ok"]):
		Sound.play_sfx("build_ok")
		var pc: Dictionary = GameState.pending_pcs.back()
		_result.add_theme_color_override("font_color", UIStyle.OK_GREEN)
		_result.text = "ประกอบสำเร็จ!\nได้ %s 1 เครื่อง\nราคากลางวันนี้ %s\nเครื่องไปอยู่ใน \"เครื่องรอวาง\" แล้ว (มี %d เครื่อง)" % [
			PCBuild.machine_type(pc), TextFormat.money(GameState.fair_price(pc)), GameState.pending_pcs.size()]
	else:
		_result.add_theme_color_override("font_color", UIStyle.ERROR_RED)
		Sound.play_sfx("build_fail")
		var lines: Array[String] = ["ประกอบไม่ผ่าน (ชิ้นส่วนยังอยู่ แก้แล้วกดใหม่ได้)"]
		for e: String in result["errors"]:
			lines.append("• " + e)
		_result.text = "\n".join(lines)
	desk_changed.emit()
	refresh()


## อัปเดตช่อง และไฟที่ต้องการแบบสด
func refresh() -> void:
	var build: Dictionary = GameState.desk_build
	for cat: String in PCBuild.CATEGORIES:
		var b: Button = _slot_buttons[cat]
		var cat_name: String = String(PCBuild.CATEGORY_NAMES[cat])
		var part: Dictionary = PCBuild.get_part(build, cat, GameState.parts)
		if part.is_empty():
			b.text = "%s%s\n(ว่าง)" % [cat_name, "" if PCBuild.REQUIRED.has(cat) else " (ไม่บังคับ)"]
		else:
			var tech: String = PCBuild.tech_info(part)
			b.text = "%s\n%s" % [cat_name, part["name"]] if tech == "-" else "%s\n%s · %s" % [cat_name, part["name"], tech]

	var cpu: Dictionary = PCBuild.get_part(build, "cpu", GameState.parts)
	var gpu: Dictionary = PCBuild.get_part(build, "gpu", GameState.parts)
	var psu: Dictionary = PCBuild.get_part(build, "psu", GameState.parts)
	var need: int = PCBuild.required_watts(build, GameState.parts)
	_power_formula.text = "(%d + %d + 100) × 1.2 = %dW" % [
		int(cpu.get("watt", 0)), int(gpu.get("watt", 0)), need]
	if psu.is_empty():
		_power_psu.text = "PSU: ยังไม่ได้ใส่"
		_power_psu.add_theme_color_override("font_color", UIStyle.MUTED)
	else:
		var supply: int = int(psu["supply_watt"])
		var enough: bool = supply >= need
		_power_psu.text = "PSU %dW  %s" % [supply, "(พอ)" if enough else "(ไม่พอ)"]
		_power_psu.add_theme_color_override("font_color", UIStyle.OK_GREEN if enough else UIStyle.ERROR_RED)
	_refresh_picker()


func _refresh_picker() -> void:
	for c: Node in _picker_list.get_children():
		c.queue_free()
	if selected_category == "":
		_picker_title.text = "คลิกช่องทางซ้าย\nเพื่อเลือกชิ้นส่วนจากคลัง"
		return
	var cat_name: String = String(PCBuild.CATEGORY_NAMES[selected_category])
	_picker_title.text = "เลือก %s จากคลัง" % cat_name
	var ids: Array[String] = GameState.inventory_in_category(selected_category)
	if ids.is_empty():
		var empty: Label = UIStyle.label("ไม่มี %s ในคลัง\nไปซื้อที่เคาน์เตอร์ก่อน" % cat_name, 18, UIStyle.MUTED)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_picker_list.add_child(empty)
	var current: String = String(GameState.desk_build.get(selected_category, ""))
	for id: String in ids:
		var part: Dictionary = GameState.parts[id]
		var b: Button = Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 17)
		b.custom_minimum_size = Vector2(0, 56)
		UIStyle.make_toggle(b)
		b.set_pressed_no_signal(id == current)
		var tech_text: String = PCBuild.tech_info(part)
		b.text = "%s (มี %d)" % [part["name"], GameState.inventory_count(id)] + ("" if tech_text == "-" else "\n" + tech_text)
		b.pressed.connect(put_part.bind(selected_category, id))
		_picker_list.add_child(b)
	if current != "":
		var remove: Button = Button.new()
		remove.text = "เอาออกจากช่อง"
		remove.focus_mode = Control.FOCUS_NONE
		remove.custom_minimum_size = Vector2(0, 46)
		UIStyle.make_accent(remove, UIStyle.ORANGE)
		remove.pressed.connect(put_part.bind(selected_category, ""))
		_picker_list.add_child(remove)
