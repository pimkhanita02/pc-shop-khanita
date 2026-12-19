extends CanvasLayer

## หน้าต่างสั่งชิ้นส่วน (GDD หัวข้อ 11.3 ข้อ 3) เปิดด้วยการกด E ที่เคาน์เตอร์
## แท็บตามหมวด แต่ละรายการ: ไอคอน ชื่อ ข้อมูลเทคนิค ราคาวันนี้ จำนวนในคลัง ปุ่มซื้อ
## ราคาและการซื้อเรียกผ่าน GameState เท่านั้น

signal closed

const WINDOW_SIZE: Vector2 = Vector2(920, 600)

var current_category: String = "case"
var _tabs: Dictionary = {}
var _list: VBoxContainer
var _money_label: Label
var _message: Label


func _ready() -> void:
	layer = 10
	var vbox: VBoxContainer = UIStyle.build_window(self, WINDOW_SIZE, "สั่งชิ้นส่วน", close)
	var header: HBoxContainer = vbox.get_node("Header")
	_money_label = UIStyle.label("", 24, UIStyle.MONEY, true)
	header.add_child(_money_label)
	header.move_child(_money_label, 1)
	header.add_theme_constant_override("separation", 20)

	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	vbox.add_child(tab_row)
	var group: ButtonGroup = ButtonGroup.new()
	for cat: String in PCBuild.CATEGORIES:
		var b: Button = Button.new()
		b.text = String(PCBuild.CATEGORY_NAMES[cat])
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIStyle.make_toggle(b)
		b.button_group = group
		b.pressed.connect(show_category.bind(cat))
		tab_row.add_child(b)
		_tabs[cat] = b

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)

	_message = UIStyle.label("", 20, UIStyle.OK_GREEN, true)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_message)

	show_category(current_category)


func close() -> void:
	closed.emit()
	queue_free()


func show_category(category: String) -> void:
	current_category = category
	(_tabs[category] as Button).button_pressed = true
	refresh()


## วาดรายการของหมวดที่เลือกใหม่ (เรียกหลังซื้อ เพื่ออัปเดตเงิน จำนวนในคลัง และปุ่ม)
func refresh() -> void:
	_money_label.text = "เงิน " + TextFormat.money(GameState.money)
	for c: Node in _list.get_children():
		c.queue_free()
	for id: String in GameState.parts:
		var part: Dictionary = GameState.parts[id]
		if String(part["category"]) == current_category:
			_list.add_child(_make_row(id, part))


func _make_row(id: String, part: Dictionary) -> Control:
	var unlocked: bool = GameState.is_part_unlocked(id)
	var row: PanelContainer = PanelContainer.new()
	row.add_theme_stylebox_override("panel", UIStyle.box(Color.WHITE if unlocked else Color("ECEAF2")))
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	row.add_child(h)

	var icon: Control = UIStyle.part_icon(String(part["category"]), 56)
	if not unlocked:
		icon.modulate = Color(1, 1, 1, 0.5)
	h.add_child(icon)

	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	info.add_child(UIStyle.label(String(part["name"]), 22, UIStyle.INK, true))
	var tech: String = "ข้อมูลเทคนิค: " + PCBuild.tech_info(part)
	if int(part["tier"]) >= 2:
		tech += "   (ระดับ 2)"
	info.add_child(UIStyle.label(tech, 18, UIStyle.MUTED))
	h.add_child(info)

	var price: Label = UIStyle.label(TextFormat.money(GameState.part_price(id)), 22, UIStyle.MONEY, true)
	price.custom_minimum_size = Vector2(130, 0)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(price)

	var stock: Label = UIStyle.label("ในคลัง %d" % GameState.inventory_count(id), 18, UIStyle.INK)
	stock.custom_minimum_size = Vector2(80, 0)
	stock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(stock)

	if unlocked:
		var buy: Button = Button.new()
		buy.text = "ซื้อ"
		buy.focus_mode = Control.FOCUS_NONE
		buy.custom_minimum_size = Vector2(110, 44)
		buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		buy.disabled = not GameState.can_buy(id)
		if buy.disabled:
			buy.tooltip_text = "เงินไม่พอ"
		buy.pressed.connect(_on_buy.bind(id))
		h.add_child(buy)
	else:
		var lock: Label = UIStyle.label("ต้องมีใบตัวแทนรุ่นสูง", 16, UIStyle.ERROR_RED, true)
		lock.custom_minimum_size = Vector2(110, 0)
		lock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(lock)
	return row


func _on_buy(id: String) -> void:
	if GameState.buy_part(id):
		Sound.play_sfx("buy")
		_message.add_theme_color_override("font_color", UIStyle.OK_GREEN)
		_message.text = "ซื้อ %s แล้ว (ในคลัง %d ชิ้น)" % [GameState.parts[id]["name"], GameState.inventory_count(id)]
	else:
		_message.add_theme_color_override("font_color", UIStyle.ERROR_RED)
		_message.text = "ซื้อไม่ได้ เงินไม่พอ"
	refresh()
