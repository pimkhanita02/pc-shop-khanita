class_name UIStyle
extends RefCounted

## สีและสไตล์หน้าต่าง 2 มิติ ตาม Game-Asset/STYLE.md ใช้ร่วมกันทุกหน้าต่าง

const INK: Color = Color("3D3550")
const CREAM: Color = Color("FFF6E8")
const PASTEL_BLUE: Color = Color("BFDDF5")
const BLUE: Color = Color("6FA8E8")
const PINK: Color = Color("F59AB5")
const ORANGE: Color = Color("F7A03C")
const MINT: Color = Color("8ED8C0")
const OK_GREEN: Color = Color("2E9A6E")
const ERROR_RED: Color = Color("D9455F")
const MONEY: Color = Color("D97706")
const MUTED: Color = Color("7A7590")

const PANEL_TEXTURE: String = "res://Game-Asset/UX-UI/panel.svg"
const BOLD_FONT: String = "res://Game-Asset/Font/Sarabun-Bold.ttf"
const ICON_DIR: String = "res://Game-Asset/UX-UI/parts/"


static func bold_font() -> Font:
	return load(BOLD_FONT) as Font


## พื้นหลังหน้าต่าง (panel.svg ยืดได้)
static func panel_style() -> StyleBox:
	var tex: Texture2D = load(PANEL_TEXTURE) as Texture2D
	if tex == null:
		var flat: StyleBoxFlat = StyleBoxFlat.new()
		flat.bg_color = CREAM
		flat.set_border_width_all(4)
		flat.border_color = INK
		flat.set_corner_radius_all(24)
		flat.set_content_margin_all(24)
		return flat
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 36
	sb.texture_margin_top = 36
	sb.texture_margin_right = 36
	sb.texture_margin_bottom = 36
	sb.content_margin_left = 28
	sb.content_margin_top = 20
	sb.content_margin_right = 28
	sb.content_margin_bottom = 20
	return sb


## กล่องสีมุมมน (ใช้กับแถวรายการ ช่องบนโต๊ะ)
static func box(bg: Color, border: Color = INK, border_width: int = 2, radius: int = 12) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_border_width_all(border_width)
	sb.border_color = border
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


static func _button_box(bg: Color, border: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = box(bg, border, 3, 14)
	sb.border_width_bottom = 5
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	return sb


## Theme ของหน้าต่าง: ฟอนต์ไทย ปุ่มฟ้า ตัวหนังสือสีม่วงเข้ม
static func make_theme() -> Theme:
	var t: Theme = Theme.new()
	var bold: Font = bold_font()
	t.default_font_size = 20
	t.set_color("font_color", "Label", INK)
	t.set_font("font", "Button", bold)
	t.set_font_size("font_size", "Button", 20)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color("8A86A0"))
	t.set_stylebox("normal", "Button", _button_box(BLUE, INK))
	t.set_stylebox("hover", "Button", _button_box(BLUE.lightened(0.15), INK))
	t.set_stylebox("pressed", "Button", _button_box(BLUE.darkened(0.12), INK))
	t.set_stylebox("hover_pressed", "Button", _button_box(BLUE.darkened(0.12), INK))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("disabled", "Button", _button_box(Color("D6D8E2"), Color("9A97AC")))
	return t


## ปุ่มสีชมพู (ปุ่มเด่น เช่น ประกอบ)
static func make_accent(button: Button, color: Color = PINK) -> void:
	button.add_theme_stylebox_override("normal", _button_box(color, INK))
	button.add_theme_stylebox_override("hover", _button_box(color.lightened(0.15), INK))
	button.add_theme_stylebox_override("pressed", _button_box(color.darkened(0.12), INK))
	button.add_theme_stylebox_override("hover_pressed", _button_box(color.darkened(0.12), INK))


## ปุ่มแท็บ / ช่องที่เลือกอยู่ (พื้นฟ้าพาสเทล ตัวหนังสือเข้ม)
static func make_toggle(button: Button) -> void:
	button.toggle_mode = true
	button.add_theme_stylebox_override("normal", _button_box(CREAM, INK))
	button.add_theme_stylebox_override("hover", _button_box(PASTEL_BLUE.lightened(0.3), INK))
	button.add_theme_stylebox_override("pressed", _button_box(PASTEL_BLUE, INK))
	button.add_theme_stylebox_override("hover_pressed", _button_box(PASTEL_BLUE, INK))
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(c, INK)


static func label(text: String, size: int = 20, color: Color = INK, bold: bool = false) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", bold_font())
	return l


## ไอคอนชิ้นส่วนจาก Game-Asset/UX-UI/parts/ ไฟล์หาย = สี่เหลี่ยมสีพร้อมชื่อหมวดแทน
static func part_icon(category: String, size: float = 56.0) -> Control:
	var path: String = ICON_DIR + category + ".svg"
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	if tex == null:
		push_warning("ไม่พบภาพไอคอน: " + path)
		var p: PanelContainer = PanelContainer.new()
		p.custom_minimum_size = Vector2(size, size)
		p.add_theme_stylebox_override("panel", box(PASTEL_BLUE))
		p.add_child(label(String(PCBuild.CATEGORY_NAMES.get(category, category)), 12))
		return p
	var r: TextureRect = TextureRect.new()
	r.texture = tex
	r.custom_minimum_size = Vector2(size, size)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r


## สร้างโครงหน้าต่าง: พื้นมืดจาง ๆ เต็มจอ + กรอบกลางจอ ขนาดตามที่กำหนด คืน VBox ด้านในไว้ใส่เนื้อหา
static func build_window(layer: CanvasLayer, window_size: Vector2, title_text: String, on_close: Callable) -> VBoxContainer:
	var root: Control = Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = make_theme()
	layer.add_child(root)

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.15, 0.12, 0.2, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)

	var panel: PanelContainer = PanelContainer.new()
	panel.name = "Panel"
	panel.add_theme_stylebox_override("panel", panel_style())
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = window_size
	panel.position = -window_size / 2.0
	panel.size = window_size
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var header: HBoxContainer = HBoxContainer.new()
	header.name = "Header"
	vbox.add_child(header)
	var title: Label = label(title_text, 30, INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close: Button = Button.new()
	close.text = "ปิด (Esc)"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(on_close)
	header.add_child(close)
	return vbox
