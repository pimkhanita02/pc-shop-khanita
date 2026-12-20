extends CanvasLayer

## หน้าจบเกม (GDD หัวข้อ 10)
## ชนะ: "ร้านของคุณประสบความสำเร็จ!" / ครบ 10 วัน: สรุปผล เงินสูงสุด จำนวนเครื่องที่ขาย / ปุ่มเล่นใหม่
## ปุ่มดาวน์โหลดคะแนนเป็น CSV (GDD หัวข้อ 15.5.1)

signal closed
signal play_again_pressed
signal main_menu_pressed

const WINDOW_SIZE: Vector2 = Vector2(680, 560)

var csv_status: Label

## "win" หรือ "time_up" (จาก GameState.end_day())
var result: String = "win"


func _ready() -> void:
	layer = 13
	var win: bool = result == "win"
	var title: String = "ร้านของคุณประสบความสำเร็จ!" if win else "ครบ %d วันแล้ว" % GameState.MAX_DAYS
	var vbox: VBoxContainer = UIStyle.build_window(self, WINDOW_SIZE, title, close)
	(vbox.get_node("Header") as HBoxContainer).get_child(1).visible = false
	vbox.add_theme_constant_override("separation", 14)

	var msg: String
	if win:
		msg = "เก็บเงินได้ถึง %s ในวันที่ %d" % [TextFormat.money(GameState.GOAL_MONEY), GameState.day]
	else:
		msg = "ยังไม่ถึงเป้า %s ลองใหม่อีกครั้งนะ" % TextFormat.money(GameState.GOAL_MONEY)
	var head: Label = UIStyle.label(msg, 22, UIStyle.OK_GREEN if win else UIStyle.INK, true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(head)

	var table: PanelContainer = PanelContainer.new()
	table.add_theme_stylebox_override("panel", UIStyle.box(Color.WHITE, UIStyle.PASTEL_BLUE, 3, 16))
	vbox.add_child(table)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 8)
	table.add_child(grid)
	_row(grid, "เงินคงเหลือ", TextFormat.money(GameState.money), UIStyle.MONEY)
	_row(grid, "เงินสูงสุด", TextFormat.money(GameState.max_money), UIStyle.MONEY)
	_row(grid, "เครื่องที่ขายได้ทั้งหมด", "%d เครื่อง" % GameState.pcs_sold, UIStyle.INK)
	_row(grid, "กำไรรวมทุกวัน", TextFormat.money(GameState.profit_total),
		UIStyle.OK_GREEN if GameState.profit_total >= 0 else UIStyle.ERROR_RED)
	_row(grid, "ตอบคำถามถูก", "%d ข้อ" % GameState.quiz.quiz_correct, UIStyle.INK)

	var csv_button: Button = Button.new()
	csv_button.name = "CsvButton"
	csv_button.text = "ดาวน์โหลดคะแนน (.csv)"
	csv_button.focus_mode = Control.FOCUS_NONE
	csv_button.custom_minimum_size = Vector2(0, 52)
	csv_button.pressed.connect(download_csv)
	vbox.add_child(csv_button)
	csv_status = UIStyle.label("", 17, UIStyle.MUTED)
	csv_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	csv_status.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	vbox.add_child(csv_status)

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	vbox.add_child(buttons)
	var menu: Button = Button.new()
	menu.text = "กลับเมนูหลัก"
	menu.focus_mode = Control.FOCUS_NONE
	menu.custom_minimum_size = Vector2(0, 58)
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.pressed.connect(func() -> void: main_menu_pressed.emit())
	buttons.add_child(menu)
	var again: Button = Button.new()
	again.name = "PlayAgainButton"
	again.text = "เล่นใหม่"
	again.focus_mode = Control.FOCUS_NONE
	again.custom_minimum_size = Vector2(0, 58)
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle.make_accent(again)
	again.pressed.connect(func() -> void: play_again_pressed.emit())
	buttons.add_child(again)


func _row(grid: GridContainer, title: String, value: String, color: Color) -> void:
	var t: Label = UIStyle.label(title, 21, UIStyle.INK)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(t)
	var v: Label = UIStyle.label(value, 21, color, true)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(v)


## เว็บ: ให้เบราว์เซอร์ดาวน์โหลดไฟล์ / exe: บันทึกที่ Desktop (ไม่มีใช้ Documents)
func download_csv() -> void:
	var text: String = ScoreCsv.make(GameState.score_history)
	var csv_name: String = ScoreCsv.file_name(GameState.player)
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(text.to_utf8_buffer(), csv_name, "text/csv")
		_show_csv_status("ดาวน์โหลดแล้ว: %s (ดูในโฟลเดอร์ Downloads)" % csv_name, UIStyle.OK_GREEN)
		return
	var dir: String = OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP)
	if dir == "" or not DirAccess.dir_exists_absolute(dir):
		dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	save_csv_to(dir)


## เขียนไฟล์ CSV ลงโฟลเดอร์ที่กำหนด แสดงผลใต้ปุ่ม คืน path ของไฟล์ ("" ถ้าเขียนไม่ได้)
func save_csv_to(dir: String) -> String:
	DirAccess.make_dir_recursive_absolute(dir)
	var path: String = dir.path_join(ScoreCsv.file_name(GameState.player))
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_show_csv_status("บันทึกไฟล์ไม่ได้ ลองกดอีกครั้ง", UIStyle.ERROR_RED)
		return ""
	file.store_string(ScoreCsv.make(GameState.score_history))
	file.close()
	_show_csv_status("บันทึกแล้วที่ " + path, UIStyle.OK_GREEN)
	return path


func _show_csv_status(text: String, color: Color) -> void:
	if csv_status != null:
		csv_status.text = text
		csv_status.add_theme_color_override("font_color", color)


func close() -> void:
	closed.emit()
	queue_free()
