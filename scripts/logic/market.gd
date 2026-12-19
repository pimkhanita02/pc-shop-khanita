class_name Market
extends RefCounted

## ตลาดชิ้นส่วน (GDD หัวข้อ 5): ตัวคูณราคา 7 หมวด เปลี่ยนทุกวันใหม่ และเก็บประวัติ 7 วัน
## ตรรกะล้วน ไม่เรียก node หรือ autoload

const CATEGORIES: Array[String] = ["case", "mainboard", "cpu", "ram", "gpu", "storage", "psu"]
const START_MULTIPLIER: float = 1.0
const DAILY_CHANGE: float = 0.08
const MIN_MULTIPLIER: float = 0.75
const MAX_MULTIPLIER: float = 1.35
const HISTORY_DAYS: int = 7

## หมวด -> ตัวคูณวันนี้
var multipliers: Dictionary = {}
## หมวด -> Array ของตัวคูณย้อนหลัง (ตัวสุดท้าย = วันนี้) ไม่เกิน 7 ค่า
var history: Dictionary = {}


func _init() -> void:
	reset()


## เริ่มตลาดใหม่ ทุกหมวดตัวคูณ 1.00
func reset() -> void:
	multipliers.clear()
	history.clear()
	for cat: String in CATEGORIES:
		multipliers[cat] = START_MULTIPLIER
		history[cat] = [START_MULTIPLIER]


## ขึ้นวันใหม่: ตัวคูณ + สุ่ม -0.08 ถึง +0.08 แล้วจำกัดไว้ในช่วง 0.75–1.35
func new_day(rng: RandomNumberGenerator) -> void:
	for cat: String in CATEGORIES:
		var m: float = float(multipliers[cat]) + rng.randf_range(-DAILY_CHANGE, DAILY_CHANGE)
		m = clampf(m, MIN_MULTIPLIER, MAX_MULTIPLIER)
		multipliers[cat] = m
		var h: Array = history[cat]
		h.append(m)
		while h.size() > HISTORY_DAYS:
			h.pop_front()


func get_multiplier(category: String) -> float:
	return float(multipliers.get(category, START_MULTIPLIER))


## ตัวคูณเมื่อวาน (ถ้ายังไม่มีประวัติ ใช้ค่าวันนี้)
func get_yesterday_multiplier(category: String) -> float:
	var h: Array = history.get(category, [])
	if h.size() >= 2:
		return float(h[h.size() - 2])
	return get_multiplier(category)


## ราคาชิ้นส่วนวันนี้ = ราคาฐาน × ตัวคูณของหมวด ปัดเป็นหลักสิบ
func part_price(part: Dictionary) -> int:
	return round_to_ten(float(part["base_price"]) * get_multiplier(String(part["category"])))


## ปัดเป็นหลักสิบ (ใกล้ที่สุด)
static func round_to_ten(value: float) -> int:
	return int(roundf(value / 10.0)) * 10
