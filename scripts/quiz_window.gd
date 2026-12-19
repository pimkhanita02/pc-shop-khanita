extends CanvasLayer

## หน้าต่างคำถามที่เครื่องปั่นไฟ (GDD หัวข้อ 16.3)
## แถบพลังงาน คำถาม 1 ข้อ ปุ่ม ก ข ค ง (เรียงตามคลังคำถาม ไม่สลับ)
## ตอบถูก "ถูกต้อง! +20 พลังงาน" / ตอบผิด "ยังไม่ถูก คำตอบคือ ..." พร้อมคำอธิบาย และรอ 5 วินาที
## ตรวจคำตอบและพลังงานผ่าน GameState เท่านั้น

signal closed
## ตอบแล้ว (true = ถูก) ให้ฉากเล่นเสียงหรืออัปเดตไฟได้
signal answered(correct: bool)

const WINDOW_SIZE: Vector2 = Vector2(900, 600)
const LETTERS: Array[String] = ["ก", "ข", "ค", "ง"]

var _energy_label: Label
var _energy_bar: ProgressBar
var _energy_fill: StyleBoxFlat
var _question: Label
var _choices: Array[Button] = []
var _feedback: Label
var _next: Button


func _ready() -> void:
	layer = 10
	var vbox: VBoxContainer = UIStyle.build_window(self, WINDOW_SIZE, "เครื่องปั่นไฟ: ตอบถูกได้ +20 พลังงาน", close)
	vbox.add_theme_constant_override("separation", 12)

	var energy: HBoxContainer = HBoxContainer.new()
	energy.add_theme_constant_override("separation", 12)
	vbox.add_child(energy)
	_energy_label = UIStyle.label("", 22, UIStyle.INK, true)
	_energy_label.custom_minimum_size = Vector2(190, 0)
	energy.add_child(_energy_label)
	_energy_bar = ProgressBar.new()
	_energy_bar.max_value = 100
	_energy_bar.show_percentage = false
	_energy_bar.custom_minimum_size = Vector2(0, 24)
	_energy_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_energy_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_energy_bar.add_theme_stylebox_override("background", UIStyle.box(Color("E8E4EE"), UIStyle.INK, 2, 10))
	_energy_fill = UIStyle.box(UIStyle.MINT, UIStyle.INK, 2, 10)
	_energy_bar.add_theme_stylebox_override("fill", _energy_fill)
	energy.add_child(_energy_bar)

	var qbox: PanelContainer = PanelContainer.new()
	qbox.add_theme_stylebox_override("panel", UIStyle.box(Color.WHITE, UIStyle.INK, 3, 16))
	vbox.add_child(qbox)
	_question = UIStyle.label("", 24, UIStyle.INK, true)
	_question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	qbox.add_child(_question)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(grid)
	for i: int in 4:
		var b: Button = Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 54)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 19)
		UIStyle.make_toggle(b)
		b.toggle_mode = false
		b.pressed.connect(_on_choice.bind(i))
		grid.add_child(b)
		_choices.append(b)

	_feedback = UIStyle.label("", 19, UIStyle.INK, true)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_feedback)

	_next = Button.new()
	_next.focus_mode = Control.FOCUS_NONE
	_next.custom_minimum_size = Vector2(0, 54)
	UIStyle.make_accent(_next)
	_next.pressed.connect(next_question)
	vbox.add_child(_next)

	# ตอบข้อเดิมไปแล้วและรอครบ = ขึ้นข้อใหม่ให้เลย
	if GameState.quiz.can_next() and not GameState.power.is_full():
		GameState.next_question()
	_show_question()


func _process(_delta: float) -> void:
	_update_live()


func close() -> void:
	closed.emit()
	queue_free()


## ตอบข้อ index (0–3 = ก ข ค ง)
func answer(index: int) -> void:
	_on_choice(index)


func next_question() -> void:
	if GameState.next_question():
		_show_question()


func _show_question() -> void:
	var q: Dictionary = GameState.quiz.current()
	_question.text = String(q.get("question", ""))
	var choices: Array = q.get("choices", [])
	for i: int in 4:
		var b: Button = _choices[i]
		b.text = "%s. %s" % [LETTERS[i], String(choices[i]) if i < choices.size() else ""]
		b.disabled = false
		_set_choice_color(b, UIStyle.CREAM)
	_feedback.text = ""
	if GameState.quiz.answered:
		_show_result(-1)
	_update_live()


func _on_choice(index: int) -> void:
	if GameState.quiz.answered:
		return
	var correct: bool = GameState.answer_quiz(index)
	Sound.play_sfx("quiz_correct" if correct else "quiz_wrong")
	_show_result(index)
	answered.emit(correct)


## แสดงผลหลังตอบ: ข้อถูกสีเขียว ข้อที่เลือกผิดสีแดง พร้อมคำอธิบาย
func _show_result(chosen: int) -> void:
	var q: Dictionary = GameState.quiz.current()
	var right: int = int(q.get("answer", 0))
	for i: int in 4:
		var b: Button = _choices[i]
		b.disabled = true
		if i == right:
			_set_choice_color(b, Color("BDEBD9"))
		elif i == chosen:
			_set_choice_color(b, Color("F8C6CF"))
	var choices: Array = q.get("choices", [])
	var explain: String = String(q.get("explain", ""))
	if chosen == right:
		_feedback.add_theme_color_override("font_color", UIStyle.OK_GREEN)
		_feedback.text = "ถูกต้อง! +20 พลังงาน\n" + explain
	elif chosen >= 0:
		_feedback.add_theme_color_override("font_color", UIStyle.ERROR_RED)
		_feedback.text = "ยังไม่ถูก คำตอบคือ %s. %s\n%s" % [LETTERS[right], choices[right], explain]
	else:
		_feedback.add_theme_color_override("font_color", UIStyle.INK)
		_feedback.text = "คำตอบคือ %s. %s\n%s" % [LETTERS[right], choices[right], explain]
	_update_live()


## แถบพลังงานและปุ่ม "ข้อต่อไป" (นับถอยหลังสด)
func _update_live() -> void:
	var p: Power = GameState.power
	_energy_label.text = "พลังงาน %d/100" % p.display_value()
	_energy_bar.value = p.display_value()
	var colors: Dictionary = {"green": Color("5CC49A"), "yellow": Color("FFC93C"), "red": Color("E5566F")}
	_energy_fill.bg_color = colors[p.color_level()]
	var quiz: Quiz = GameState.quiz
	if not quiz.answered:
		_next.text = "เลือกคำตอบก่อน"
		_next.disabled = true
	elif p.is_full():
		_next.text = "พลังงานเต็มแล้ว"
		_next.disabled = true
	elif quiz.cooldown > 0.0:
		_next.text = "ข้อต่อไป (รอ %d วินาที)" % int(ceil(quiz.cooldown))
		_next.disabled = true
	else:
		_next.text = "ข้อต่อไป"
		_next.disabled = false


func _set_choice_color(b: Button, color: Color) -> void:
	for s: String in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxFlat = UIStyle.box(color, UIStyle.INK, 3, 14)
		sb.border_width_bottom = 5
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		b.add_theme_stylebox_override(s, sb)
	b.add_theme_color_override("font_disabled_color", UIStyle.INK)
