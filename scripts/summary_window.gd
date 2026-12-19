extends CanvasLayer

## หน้าสรุปวัน (GDD หัวข้อ 7)
## จำนวนเครื่องที่ขาย รายรับ เงินที่ใช้ซื้อชิ้นส่วน เงินที่ใช้ซื้ออัปเกรด กำไรวันนี้ เงินคงเหลือ
## ปุ่ม "เปิดร้านวันใหม่" (ปุ่มอัปเกรดเพิ่มในขั้น 6)

signal closed
signal next_day_pressed

const WINDOW_SIZE: Vector2 = Vector2(620, 560)

## ข้อมูลจาก GameState.end_day()
var summary: Dictionary = {}


func _ready() -> void:
	layer = 12
	var vbox: VBoxContainer = UIStyle.build_window(self, WINDOW_SIZE, "สรุปวันที่ %d" % int(summary.get("day", 1)), close)
	# หน้าสรุปวันปิดด้วยปุ่ม "เปิดร้านวันใหม่" เท่านั้น
	(vbox.get_node("Header") as HBoxContainer).get_child(1).visible = false
	vbox.add_theme_constant_override("separation", 12)

	var table: PanelContainer = PanelContainer.new()
	table.add_theme_stylebox_override("panel", UIStyle.box(Color.WHITE, UIStyle.PASTEL_BLUE, 3, 16))
	vbox.add_child(table)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 8)
	table.add_child(grid)

	_row(grid, "เครื่องที่ขายได้", "%d เครื่อง" % int(summary.get("sold", 0)), UIStyle.INK)
	_row(grid, "รายรับ", TextFormat.money(int(summary.get("revenue", 0))), UIStyle.OK_GREEN)
	_row(grid, "เงินที่ใช้ซื้อชิ้นส่วน", TextFormat.money(int(summary.get("parts_spent", 0))), UIStyle.ERROR_RED)
	_row(grid, "เงินที่ใช้ซื้ออัปเกรด", TextFormat.money(int(summary.get("upgrade_spent", 0))), UIStyle.ERROR_RED)
	var profit: int = int(summary.get("profit", 0))
	_row(grid, "กำไรวันนี้", TextFormat.money(profit), UIStyle.OK_GREEN if profit >= 0 else UIStyle.ERROR_RED, true)
	_row(grid, "เงินคงเหลือ", TextFormat.money(int(summary.get("money", 0))), UIStyle.MONEY, true)

	var note: Label = UIStyle.label("วันใหม่ราคาตลาดจะเปลี่ยน ลองเปิดมือถือดูราคาก่อนซื้อ", 18, UIStyle.MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(note)

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	var next: Button = Button.new()
	next.name = "NextDayButton"
	next.text = "เปิดร้านวันใหม่"
	next.focus_mode = Control.FOCUS_NONE
	next.custom_minimum_size = Vector2(0, 60)
	UIStyle.make_accent(next)
	next.pressed.connect(_on_next)
	vbox.add_child(next)


func _row(grid: GridContainer, title: String, value: String, color: Color, big: bool = false) -> void:
	var t: Label = UIStyle.label(title, 24 if big else 21, UIStyle.INK, big)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(t)
	var v: Label = UIStyle.label(value, 24 if big else 21, color, true)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(v)


func close() -> void:
	closed.emit()
	queue_free()


func _on_next() -> void:
	next_day_pressed.emit()
	close()
