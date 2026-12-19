extends CanvasLayer

## โทรศัพท์มือถือ (GDD หัวข้อ 8): กด Tab หรือปุ่ม "มือถือ" เลื่อนขึ้นจากด้านล่าง
## 3 แอป: ราคาตลาด / เครื่องในร้าน / บัญชี (ไม่มีกราฟเส้น ตัดตาม GDD หัวข้อ 14 ข้อ 1)
## ระหว่างเปิด ผู้เล่นหยุดเดิน แต่เวลาของวันยังเดินต่อ

signal closed

const PHONE_TEXTURE: String = "res://Game-Asset/UX-UI/phone.svg"
const SCALE: float = 0.86
## ขนาดภาพมือถือ 360 x 720 และจอว่างที่ (30, 80) ขนาด 300 x 560 (จาก phone.svg)
const PHONE_SIZE: Vector2 = Vector2(360, 720) * SCALE
const SCREEN_POS: Vector2 = Vector2(30, 80) * SCALE
const SCREEN_SIZE: Vector2 = Vector2(300, 560) * SCALE
const MARGIN_RIGHT: float = 40.0
## ขอบบนของมือถือตอนเปิด (ต่ำกว่าแถบบนของ HUD ไม่บังเงิน)
const OPEN_TOP: float = 78.0
const SLIDE_SECONDS: float = 0.3
const UP: Color = Color("2E9A6E")
const DOWN: Color = Color("D9455F")

var current_app: String = "market"
var _phone: Control
var _content: VBoxContainer
var _app_buttons: Dictionary = {}
var _closing: bool = false


func _ready() -> void:
	layer = 11
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UIStyle.make_theme()
	add_child(root)

	_phone = Control.new()
	_phone.name = "Phone"
	_phone.size = PHONE_SIZE
	root.add_child(_phone)
	var view: Vector2 = get_viewport().get_visible_rect().size
	_phone.position = Vector2(view.x - PHONE_SIZE.x - MARGIN_RIGHT, view.y)

	var frame: TextureRect = TextureRect.new()
	frame.texture = load(PHONE_TEXTURE) as Texture2D
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.size = PHONE_SIZE
	if frame.texture == null:
		push_warning("ไม่พบภาพมือถือ: " + PHONE_TEXTURE)
		var fallback: Panel = Panel.new()
		fallback.size = PHONE_SIZE
		fallback.add_theme_stylebox_override("panel", UIStyle.box(UIStyle.INK, UIStyle.PINK, 6, 40))
		_phone.add_child(fallback)
	_phone.add_child(frame)

	var screen: VBoxContainer = VBoxContainer.new()
	screen.position = SCREEN_POS + Vector2(6, 6)
	screen.size = SCREEN_SIZE - Vector2(12, 12)
	screen.add_theme_constant_override("separation", 6)
	_phone.add_child(screen)

	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 3)
	screen.add_child(tabs)
	var group: ButtonGroup = ButtonGroup.new()
	for app: Array in [["market", "ราคาตลาด"], ["shop", "เครื่องในร้าน"], ["account", "บัญชี"]]:
		var b: Button = Button.new()
		b.text = String(app[1])
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 14)
		UIStyle.make_toggle(b)
		for s: String in ["normal", "hover", "pressed", "hover_pressed"]:
			var sb: StyleBox = b.get_theme_stylebox(s).duplicate()
			sb.content_margin_left = 4
			sb.content_margin_right = 4
			b.add_theme_stylebox_override(s, sb)
		b.button_group = group
		b.pressed.connect(show_app.bind(String(app[0])))
		tabs.add_child(b)
		_app_buttons[app[0]] = b

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	screen.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 6)
	scroll.add_child(_content)

	var close_btn: Button = Button.new()
	close_btn.text = "ปิดมือถือ (Tab)"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.add_theme_font_size_override("font_size", 16)
	close_btn.pressed.connect(close)
	screen.add_child(close_btn)

	show_app(current_app)
	# เลื่อนขึ้นจากด้านล่าง
	var tw: Tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_phone, "position:y", OPEN_TOP, SLIDE_SECONDS)


## ปิดมือถือ: ผู้เล่นเดินได้ทันที แล้วมือถือเลื่อนลง
func close() -> void:
	if _closing:
		return
	_closing = true
	closed.emit()
	var view: Vector2 = get_viewport().get_visible_rect().size
	var tw: Tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_phone, "position:y", view.y, SLIDE_SECONDS * 0.8)
	tw.tween_callback(queue_free)


func show_app(app: String) -> void:
	current_app = app
	(_app_buttons[app] as Button).set_pressed_no_signal(true)
	refresh()


## วาดแอปที่เลือกใหม่ (เรียกได้ทุกเมื่อ เช่น หลังขายเครื่อง)
func refresh() -> void:
	for c: Node in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	match current_app:
		"market":
			_build_market()
		"shop":
			_build_shop()
		"account":
			_build_account()


# ---------- แอป 1: ราคาตลาด ----------
func _build_market() -> void:
	_content.add_child(_title("ราคาวันนี้ (วันที่ %d)" % GameState.day))
	_content.add_child(_small("รุ่นระดับ 1 ที่ถูกที่สุดในหมวด เทียบเมื่อวาน"))
	for cat: String in PCBuild.CATEGORIES:
		var id: String = Market.cheapest_tier1(GameState.parts, cat)
		if id == "":
			continue
		var row: PanelContainer = PanelContainer.new()
		row.name = "Market_" + cat
		row.add_theme_stylebox_override("panel", _row_box())
		var h: HBoxContainer = HBoxContainer.new()
		row.add_child(h)
		var left: VBoxContainer = VBoxContainer.new()
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left.add_theme_constant_override("separation", -4)
		left.add_child(UIStyle.label(String(PCBuild.CATEGORY_NAMES[cat]), 17, UIStyle.INK, true))
		left.add_child(_small(String(GameState.parts[id]["name"])))
		h.add_child(left)
		var right: VBoxContainer = VBoxContainer.new()
		right.add_theme_constant_override("separation", -4)
		var price: Label = UIStyle.label(TextFormat.money(GameState.part_price(id)), 17, UIStyle.MONEY, true)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		right.add_child(price)
		var change: Label = UIStyle.label(change_text(GameState.market.change_percent(cat)), 15, UIStyle.MUTED, true)
		change.name = "Change"
		change.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		change.add_theme_color_override("font_color", change_color(GameState.market.change_percent(cat)))
		right.add_child(change)
		h.add_child(right)
		_content.add_child(row)


## ข้อความลูกศรและ % เช่น "▲ 3.2%" "▼ 1.5%" "– 0.0%"
static func change_text(percent: float) -> String:
	if percent > 0.05:
		return "▲ %.1f%%" % percent
	if percent < -0.05:
		return "▼ %.1f%%" % absf(percent)
	return "– 0.0%"


static func change_color(percent: float) -> Color:
	if percent > 0.05:
		return UP
	if percent < -0.05:
		return DOWN
	return UIStyle.MUTED


# ---------- แอป 2: เครื่องในร้าน ----------
func _build_shop() -> void:
	_content.add_child(_title("เครื่องในร้าน"))
	var any: bool = false
	for i: int in GameState.shelf_count():
		if GameState.shelves[i] != null:
			_content.add_child(_pc_row("ชั้นที่ %d" % (i + 1), GameState.shelves[i]))
			any = true
	for pc: Variant in GameState.pending_pcs:
		_content.add_child(_pc_row("รอวาง", pc))
		any = true
	if not any:
		var empty: Label = _small("ยังไม่มีเครื่อง\nประกอบที่โต๊ะ แล้ววางบนชั้น")
		empty.add_theme_font_size_override("font_size", 16)
		_content.add_child(empty)


func _pc_row(where: String, pc: Dictionary) -> Control:
	var row: PanelContainer = PanelContainer.new()
	row.add_theme_stylebox_override("panel", _row_box())
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	row.add_child(v)
	v.add_child(UIStyle.label("%s: %s" % [where, PCBuild.machine_type(pc)], 16, UIStyle.INK, true))
	var spec: Label = _small(PCBuild.short_spec(pc, GameState.parts))
	spec.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(spec)
	v.add_child(UIStyle.label("ราคากลางวันนี้ " + TextFormat.money(GameState.fair_price(pc)), 16, UIStyle.MONEY, true))
	return row


# ---------- แอป 3: บัญชี ----------
func _build_account() -> void:
	_content.add_child(_title("บัญชีร้าน"))
	for item: Array in [
		["เงินคงเหลือ", TextFormat.money(GameState.money), UIStyle.MONEY],
		["กำไรรวมทุกวัน", TextFormat.money(GameState.profit_total), UIStyle.OK_GREEN if GameState.profit_total >= 0 else UIStyle.ERROR_RED],
		["เป้าหมาย", TextFormat.money(GameState.GOAL_MONEY), UIStyle.INK],
	]:
		var row: PanelContainer = PanelContainer.new()
		row.add_theme_stylebox_override("panel", _row_box())
		var v: VBoxContainer = VBoxContainer.new()
		v.add_theme_constant_override("separation", -2)
		row.add_child(v)
		v.add_child(_small(String(item[0])))
		v.add_child(UIStyle.label(String(item[1]), 22, item[2], true))
		_content.add_child(row)
	var bar: ProgressBar = ProgressBar.new()
	bar.max_value = GameState.GOAL_MONEY
	bar.value = clampi(GameState.money, 0, GameState.GOAL_MONEY)
	bar.custom_minimum_size = Vector2(0, 22)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", UIStyle.box(Color("E8E4EE"), UIStyle.INK, 2, 10))
	bar.add_theme_stylebox_override("fill", UIStyle.box(UIStyle.MINT, UIStyle.INK, 2, 10))
	_content.add_child(bar)
	_content.add_child(_small("ไปถึงเป้าแล้ว %d%% (ภายใน %d วัน)" % [
		int(100.0 * clampi(GameState.money, 0, GameState.GOAL_MONEY) / GameState.GOAL_MONEY), GameState.MAX_DAYS]))


func _title(text: String) -> Label:
	return UIStyle.label(text, 19, UIStyle.INK, true)


func _small(text: String) -> Label:
	return UIStyle.label(text, 14, UIStyle.MUTED)


func _row_box() -> StyleBoxFlat:
	var sb: StyleBoxFlat = UIStyle.box(Color("F6F9FD"), UIStyle.PASTEL_BLUE, 2, 10)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	return sb
