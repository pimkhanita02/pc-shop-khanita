extends CanvasLayer

## หน้าต่างข้อเสนอของลูกค้า (GDD หัวข้อ 6 และ 11.3 ข้อ 6)
## ข้อความ: "ขอซื้อ [ชนิดเครื่อง] เครื่องนี้ [ราคา] บาท ได้ไหมครับ/คะ" ชื่อเครื่องและสเปกย่อ ปุ่ม ขาย / ไม่ขาย
## ไม่แสดงราคากลาง (ผู้เล่นต้องเปิดมือถือดูเอง)

signal closed
signal sold
signal declined

const WINDOW_SIZE: Vector2 = Vector2(700, 340)

var customer_type: String = "student"
var pc: Dictionary = {}
var offer: int = 0
var shelf_slot: int = 0


func _ready() -> void:
	layer = 10
	var vbox: VBoxContainer = UIStyle.build_window(self, WINDOW_SIZE, "ลูกค้า: " + String(Customer.TYPE_NAMES.get(customer_type, "")), close)
	vbox.add_theme_constant_override("separation", 14)

	var bubble: PanelContainer = PanelContainer.new()
	bubble.add_theme_stylebox_override("panel", UIStyle.box(Color.WHITE, UIStyle.INK, 3, 18))
	vbox.add_child(bubble)
	var say: Label = UIStyle.label("ขอซื้อ %s เครื่องนี้ %s ได้ไหมครับ/คะ" % [PCBuild.machine_type(pc), TextFormat.money(offer)], 26, UIStyle.INK, true)
	say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble.add_child(say)

	var info: PanelContainer = PanelContainer.new()
	info.add_theme_stylebox_override("panel", UIStyle.box(Color("EEF6FC"), UIStyle.PASTEL_BLUE, 3, 16))
	vbox.add_child(info)
	var iv: VBoxContainer = VBoxContainer.new()
	info.add_child(iv)
	iv.add_child(UIStyle.label("%s (ชั้นที่ %d)" % [PCBuild.machine_type(pc), shelf_slot + 1], 22, UIStyle.INK, true))
	var spec: Label = UIStyle.label("สเปก: " + PCBuild.short_spec(pc, GameState.parts), 18, UIStyle.MUTED)
	spec.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	iv.add_child(spec)


	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	vbox.add_child(buttons)
	var no: Button = Button.new()
	no.text = "ไม่ขาย"
	no.focus_mode = Control.FOCUS_NONE
	no.custom_minimum_size = Vector2(0, 56)
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	no.pressed.connect(decline)
	buttons.add_child(no)
	var yes: Button = Button.new()
	yes.text = "ขาย %s" % TextFormat.money(offer)
	yes.focus_mode = Control.FOCUS_NONE
	yes.custom_minimum_size = Vector2(0, 56)
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle.make_accent(yes, UIStyle.MINT.darkened(0.15))
	yes.pressed.connect(sell)
	buttons.add_child(yes)


func close() -> void:
	closed.emit()
	queue_free()


func sell() -> void:
	sold.emit()
	close()


func decline() -> void:
	declined.emit()
	close()
