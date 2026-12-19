extends CanvasLayer

## หน้าสรุปวัน (GDD หัวข้อ 7)
## ซ้าย: จำนวนเครื่องที่ขาย รายรับ เงินที่ใช้ซื้อชิ้นส่วน เงินที่ใช้ซื้ออัปเกรด กำไรวันนี้ เงินคงเหลือ
## ขวา: ปุ่มอัปเกรด (GDD หัวข้อ 9) ซื้อแล้วตัวเลขทางซ้ายอัปเดตทันที
## ล่าง: ปุ่ม "เปิดร้านวันใหม่" (ถ้าเกมจบแล้ว = "ดูผลจบเกม" และไม่มีปุ่มอัปเกรด)

signal closed
signal next_day_pressed
## ซื้ออัปเกรดแล้ว (ให้ฉากอัปเดตร้าน 3 มิติ)
signal upgraded(id: String)

const WINDOW_SIZE: Vector2 = Vector2(1060, 580)

## ข้อมูลจาก GameState.end_day() (มี "result")
var summary: Dictionary = {}

var _grid: GridContainer
var _upgrade_list: VBoxContainer
var _score_label: Label


func _ready() -> void:
	layer = 12
	var vbox: VBoxContainer = UIStyle.build_window(self, WINDOW_SIZE, "สรุปวันที่ %d" % int(summary.get("day", 1)), close)
	# หน้าสรุปวันปิดด้วยปุ่มด้านล่างเท่านั้น
	(vbox.get_node("Header") as HBoxContainer).get_child(1).visible = false
	vbox.add_theme_constant_override("separation", 12)
	var game_over: bool = String(summary.get("result", "")) != ""

	var cols: HBoxContainer = HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(cols)

	var left: VBoxContainer = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	cols.add_child(left)
	var table: PanelContainer = PanelContainer.new()
	table.add_theme_stylebox_override("panel", UIStyle.box(Color.WHITE, UIStyle.PASTEL_BLUE, 3, 16))
	left.add_child(table)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 24)
	_grid.add_theme_constant_override("v_separation", 8)
	table.add_child(_grid)
	var note_text: String = "เกมจบแล้ว กดปุ่มด้านล่างเพื่อดูผล" if game_over \
		else "วันใหม่ราคาตลาดจะเปลี่ยน ลองเปิดมือถือดูราคาก่อนซื้อ"
	var note: Label = UIStyle.label(note_text, 18, UIStyle.MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(note)
	# สถานะการส่งคะแนน (GDD 15.4)
	_score_label = UIStyle.label("", 17, UIStyle.MUTED, true)
	_score_label.name = "ScoreStatus"
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(_score_label)
	ScoreSender.status_changed.connect(_on_score_status)
	_on_score_status(ScoreSender.status)

	if not game_over:
		var right: VBoxContainer = VBoxContainer.new()
		right.custom_minimum_size = Vector2(430, 0)
		right.add_theme_constant_override("separation", 8)
		cols.add_child(right)
		right.add_child(UIStyle.label("อัปเกรดร้าน", 24, UIStyle.INK, true))
		_upgrade_list = VBoxContainer.new()
		_upgrade_list.add_theme_constant_override("separation", 8)
		right.add_child(_upgrade_list)

	var next: Button = Button.new()
	next.name = "NextDayButton"
	next.text = "ดูผลจบเกม" if game_over else "เปิดร้านวันใหม่"
	next.focus_mode = Control.FOCUS_NONE
	next.custom_minimum_size = Vector2(0, 60)
	UIStyle.make_accent(next)
	next.pressed.connect(_on_next)
	vbox.add_child(next)
	refresh()


## วาดตัวเลขและปุ่มอัปเกรดใหม่ (หลังซื้ออัปเกรด)
func refresh() -> void:
	if not GameState.last_summary.is_empty():
		summary = GameState.last_summary
	for c: Node in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	_row("เครื่องที่ขายได้", "%d เครื่อง" % int(summary.get("sold", 0)), UIStyle.INK)
	_row("รายรับ", TextFormat.money(int(summary.get("revenue", 0))), UIStyle.OK_GREEN)
	_row("เงินที่ใช้ซื้อชิ้นส่วน", TextFormat.money(int(summary.get("parts_spent", 0))), UIStyle.ERROR_RED)
	_row("เงินที่ใช้ซื้ออัปเกรด", TextFormat.money(int(summary.get("upgrade_spent", 0))), UIStyle.ERROR_RED)
	var profit: int = int(summary.get("profit", 0))
	_row("กำไรวันนี้", TextFormat.money(profit), UIStyle.OK_GREEN if profit >= 0 else UIStyle.ERROR_RED, true)
	_row("เงินคงเหลือ", TextFormat.money(int(summary.get("money", 0))), UIStyle.MONEY, true)
	if _upgrade_list == null:
		return
	for c: Node in _upgrade_list.get_children():
		_upgrade_list.remove_child(c)
		c.queue_free()
	for id: String in Upgrades.IDS:
		_upgrade_list.add_child(_upgrade_row(id))


## ซื้ออัปเกรด id ผ่าน GameState
func buy(id: String) -> void:
	if GameState.buy_upgrade(id):
		upgraded.emit(id)
		refresh()


func _upgrade_row(id: String) -> Control:
	var state: Dictionary = GameState.upgrades
	var owned: bool = Upgrades.is_owned(state, id)
	var row: PanelContainer = PanelContainer.new()
	row.name = "Upgrade_" + id
	var sb: StyleBoxFlat = UIStyle.box(Color("F6F9FD"), UIStyle.PASTEL_BLUE, 2, 12)
	sb.content_margin_left = 12
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	row.add_theme_stylebox_override("panel", sb)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	row.add_child(h)
	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", -2)
	info.add_child(UIStyle.label(Upgrades.title(state, id), 19, UIStyle.INK, true))
	info.add_child(UIStyle.label(Upgrades.effect(state, id), 16, UIStyle.MUTED))
	h.add_child(info)
	var b: Button = Button.new()
	b.name = "BuyButton"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(150, 48)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 18)
	if owned:
		b.text = "ซื้อแล้ว"
		b.disabled = true
	else:
		b.text = TextFormat.money(Upgrades.price(state, id))
		b.disabled = not GameState.can_buy_upgrade(id)
		b.pressed.connect(buy.bind(id))
	h.add_child(b)
	return row


func _row(title: String, value: String, color: Color, big: bool = false) -> void:
	var t: Label = UIStyle.label(title, 24 if big else 21, UIStyle.INK, big)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_child(t)
	var v: Label = UIStyle.label(value, 24 if big else 21, color, true)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_grid.add_child(v)


func close() -> void:
	closed.emit()
	queue_free()


func _on_next() -> void:
	next_day_pressed.emit()
	close()


func _on_score_status(s: String) -> void:
	_score_label.text = ScoreSender.status_text(s)
	var colors: Dictionary = {"sent": UIStyle.OK_GREEN, "failed": UIStyle.ERROR_RED}
	_score_label.add_theme_color_override("font_color", colors.get(s, UIStyle.MUTED))
