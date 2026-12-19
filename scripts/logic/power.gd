class_name Power
extends RefCounted

## พลังงานไฟฟ้าของร้าน (GDD หัวข้อ 16.1–16.2)
## ตรรกะล้วน ไม่เรียก node หรือ autoload

const MAX_ENERGY: float = 100.0
const DAY_SECONDS: float = 240.0
const DRAIN_PER_SECOND: float = MAX_ENERGY / DAY_SECONDS  # ≈ 0.417
const CORRECT_BONUS: float = 20.0
const WARNING_LEVEL: float = 20.0

var energy: float = MAX_ENERGY
## true = ยังไม่ได้เตือนในรอบนี้ (เติมจนได้ 20 ขึ้นไปแล้ว พร้อมเตือนใหม่)
var warning_armed: bool = true


func _init(start_energy: float = MAX_ENERGY) -> void:
	energy = clampf(start_energy, 0.0, MAX_ENERGY)
	warning_armed = energy >= WARNING_LEVEL


## ให้เวลาเดิน delta วินาที (เรียกเฉพาะตอนเวลาของวันเดิน)
## คืน true ถ้าพลังงานเพิ่งลดลงต่ำกว่า 20 = ถึงเวลาเตือน
## เตือนทุกครั้งที่ลดข้ามเส้นนี้ (GDD 16.1)
func tick(delta: float) -> bool:
	energy -= DRAIN_PER_SECOND * delta
	if energy < 0.000001:
		energy = 0.0
	return _check_warning()


## ตอบคำถามถูก: +20 ไม่เกิน 100
func add_correct() -> void:
	energy = minf(energy + CORRECT_BONUS, MAX_ENERGY)
	if energy >= WARNING_LEVEL:
		warning_armed = true


## ไฟดับเมื่อพลังงาน = 0
func is_blackout() -> bool:
	return energy <= 0.0


func is_full() -> bool:
	return energy >= MAX_ENERGY


## ตัวเลขที่แสดงบน HUD เช่น 63 (ปัดขึ้น เพื่อไม่ให้ขึ้น 0 ก่อนไฟดับจริง)
func display_value() -> int:
	return int(ceil(energy - 0.000001))


func _check_warning() -> bool:
	if warning_armed and energy < WARNING_LEVEL:
		warning_armed = false
		return true
	return false


## ระดับสีของแถบพลังงาน (GDD 16.1): "green" มากกว่า 50, "yellow" 21–50, "red" 20 ลงมา
func color_level() -> String:
	var v: int = display_value()
	if v > 50:
		return "green"
	if v > 20:
		return "yellow"
	return "red"
