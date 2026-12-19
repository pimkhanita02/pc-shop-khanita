class_name Quiz
extends RefCounted

## คำถามที่เครื่องปั่นไฟ (GDD หัวข้อ 16.3–16.4)
## สลับลำดับแบบสุ่ม ถามไล่ทีละข้อ ครบแล้วสลับใหม่ ตอบผิดต้องรอ 5 วินาที
## ตรรกะล้วน ไม่เรียก node หรือ autoload

const WRONG_WAIT_SECONDS: float = 5.0

## คำถามทั้งหมดจาก data/questions.json
var questions: Array = []
## ลำดับคำถาม (เก็บเป็นตำแหน่งใน questions)
var order: Array[int] = []
## ข้อที่กำลังถามอยู่ในลำดับ
var index: int = 0
## ตอบข้อปัจจุบันไปแล้วหรือยัง
var answered: bool = false
## เวลาที่ต้องรอก่อนไปข้อต่อไป (วินาที)
var cooldown: float = 0.0
var quiz_correct: int = 0
var quiz_wrong: int = 0


func _init(question_list: Array = []) -> void:
	questions = question_list


## โหลด data/questions.json
static func load_questions(path: String = "res://data/questions.json") -> Array:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (data is Array):
		push_error("อ่านไฟล์คำถามไม่ได้: " + path)
		return []
	return data


## สลับลำดับคำถามทั้งหมดแบบสุ่ม แล้วเริ่มข้อแรก
func shuffle(rng: RandomNumberGenerator) -> void:
	order.clear()
	for i: int in questions.size():
		order.append(i)
	# Fisher–Yates ใช้ rng จากภายนอก เพื่อกำหนด seed ในเทสต์ได้
	for i: int in range(order.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = order[i]
		order[i] = order[j]
		order[j] = tmp
	index = 0
	answered = false
	cooldown = 0.0


## คำถามข้อปัจจุบัน (Dictionary: id, question, choices, answer, explain)
func current() -> Dictionary:
	if order.is_empty():
		return {}
	return questions[order[index]]


## ตอบข้อปัจจุบัน (0–3 = ก ข ค ง) คืน true ถ้าถูก ตอบซ้ำข้อเดิมไม่นับ
func answer(choice: int) -> bool:
	var q: Dictionary = current()
	if q.is_empty() or answered:
		return false
	answered = true
	var correct: bool = choice == int(q["answer"])
	if correct:
		quiz_correct += 1
	else:
		quiz_wrong += 1
		cooldown = WRONG_WAIT_SECONDS
	return correct


## นับถอยหลังหลังตอบผิด
func tick(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)


## ไปข้อต่อไปได้หรือยัง (ต้องตอบแล้ว และนับถอยหลังครบ)
func can_next() -> bool:
	return answered and cooldown <= 0.0


## ไปข้อต่อไป ครบทุกข้อแล้วสลับใหม่
func next(rng: RandomNumberGenerator) -> bool:
	if not can_next():
		return false
	index += 1
	answered = false
	if index >= order.size():
		shuffle(rng)
	return true
