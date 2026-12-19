class_name Customer
extends RefCounted

## ลูกค้า (GDD หัวข้อ 6): สุ่มประเภท และคำนวณราคาที่เสนอ
## ตรรกะล้วน ไม่เรียก node หรือ autoload

const STUDENT: String = "student"
const OFFICE: String = "office"
const GAMER: String = "gamer"
const TYPES: Array[String] = [STUDENT, OFFICE, GAMER]
const TYPE_NAMES: Dictionary = {
	STUDENT: "นักเรียน",
	OFFICE: "พนักงานออฟฟิศ",
	GAMER: "เกมเมอร์",
}


## สุ่มประเภทลูกค้าเท่า ๆ กัน
static func random_type(rng: RandomNumberGenerator) -> String:
	return TYPES[rng.randi_range(0, TYPES.size() - 1)]


## ช่วงข้อเสนอ (× ราคากลาง) คืน Vector2(ต่ำสุด, สูงสุด)
static func offer_range(customer_type: String, gaming: bool) -> Vector2:
	match customer_type:
		STUDENT:
			return Vector2(0.80, 1.00)
		OFFICE:
			return Vector2(0.85, 1.00) if gaming else Vector2(0.90, 1.10)
		GAMER:
			return Vector2(0.95, 1.25) if gaming else Vector2(0.70, 0.85)
	push_error("ไม่รู้จักประเภทลูกค้า: " + customer_type)
	return Vector2(1.0, 1.0)


## ราคาที่ลูกค้าเสนอ = ราคากลาง × สุ่มในช่วงของประเภท ปัดเป็นหลักสิบ
static func make_offer(customer_type: String, gaming: bool, fair_price: int, rng: RandomNumberGenerator) -> int:
	var r: Vector2 = offer_range(customer_type, gaming)
	var factor: float = rng.randf_range(r.x, r.y)
	return Market.round_to_ten(fair_price * factor)
