extends CanvasLayer

## หน้าต่างวางเครื่อง (GDD หัวข้อ 11.3 ข้อ 5) เปิดด้วยการกด E ที่ชั้นวางที่ว่าง
## เลือกเครื่องจาก "เครื่องรอวาง" แล้ววางลงช่องนั้น การวางเรียกผ่าน GameState

signal closed
## วางเครื่องแล้ว (ให้ฉากวาดเครื่องบนชั้นใหม่)
signal placed(slot: int)

const WINDOW_SIZE: Vector2 = Vector2(720, 500)

## ช่องชั้นวางที่จะวาง (0–3)
var slot: int = 0
var _list: VBoxContainer


func _ready() -> void:
	layer = 10
	var vbox: VBoxContainer = UIStyle.build_window(self, WINDOW_SIZE, "วางเครื่องบนชั้นที่ %d" % (slot + 1), close)
	vbox.add_child(UIStyle.label("เลือกเครื่องจาก \"เครื่องรอวาง\"", 20, UIStyle.MUTED, true))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	_refresh()


func close() -> void:
	closed.emit()
	queue_free()


func _refresh() -> void:
	for c: Node in _list.get_children():
		c.queue_free()
	if GameState.pending_pcs.is_empty():
		var empty: Label = UIStyle.label("ยังไม่มีเครื่องรอวาง\nไปประกอบเครื่องที่โต๊ะประกอบก่อน", 22, UIStyle.MUTED, true)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_list.add_child(empty)
		return
	for i: int in GameState.pending_pcs.size():
		_list.add_child(_make_row(i, GameState.pending_pcs[i]))


func _make_row(index: int, pc: Dictionary) -> Control:
	var row: PanelContainer = PanelContainer.new()
	row.add_theme_stylebox_override("panel", UIStyle.box(Color.WHITE))
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	row.add_child(h)
	h.add_child(UIStyle.part_icon("case", 52))
	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	info.add_child(UIStyle.label(PCBuild.machine_type(pc), 22, UIStyle.INK, true))
	var spec: Label = UIStyle.label(PCBuild.short_spec(pc, GameState.parts), 17, UIStyle.MUTED)
	spec.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(spec)
	h.add_child(info)
	var b: Button = Button.new()
	b.text = "วางเครื่องนี้"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(150, 48)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(choose.bind(index))
	h.add_child(b)
	return row


## วางเครื่องลำดับ index ลงช่องนี้ แล้วปิดหน้าต่าง
func choose(index: int) -> void:
	if GameState.place_pc(index, slot):
		placed.emit(slot)
		close()
