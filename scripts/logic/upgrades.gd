class_name Upgrades
extends RefCounted

## อัปเกรดร้าน (GDD หัวข้อ 9) ตรรกะล้วน ไม่เรียก node หรือ autoload
## สถานะอัปเกรดเก็บเป็น Dictionary: {"shelf_extra": 0–2, "shop_sign": bool, "dealer_license": bool}

## ราคาชั้นวางเพิ่ม ครั้งที่ 1 และครั้งที่ 2
const SHELF_PRICES: Array[int] = [8000, 15000]
const SIGN_PRICE: int = 10000
const LICENSE_PRICE: int = 12000
const IDS: Array[String] = ["shelf", "shop_sign", "dealer_license"]


static func new_state() -> Dictionary:
	return {"shelf_extra": 0, "shop_sign": false, "dealer_license": false}


## ซื้อครบแล้วหรือยัง
static func is_owned(state: Dictionary, id: String) -> bool:
	match id:
		"shelf":
			return int(state.get("shelf_extra", 0)) >= SHELF_PRICES.size()
		"shop_sign":
			return bool(state.get("shop_sign", false))
		"dealer_license":
			return bool(state.get("dealer_license", false))
	return true


## ราคาของครั้งถัดไป (ซื้อครบแล้ว = 0)
static func price(state: Dictionary, id: String) -> int:
	if is_owned(state, id):
		return 0
	match id:
		"shelf":
			return SHELF_PRICES[int(state.get("shelf_extra", 0))]
		"shop_sign":
			return SIGN_PRICE
		"dealer_license":
			return LICENSE_PRICE
	return 0


## ชื่อที่แสดงบนปุ่ม เช่น "ชั้นวางเพิ่ม (ครั้งที่ 1)"
static func title(state: Dictionary, id: String) -> String:
	match id:
		"shelf":
			var n: int = int(state.get("shelf_extra", 0))
			return "ชั้นวางเพิ่ม" if n >= SHELF_PRICES.size() else "ชั้นวางเพิ่ม (ครั้งที่ %d)" % (n + 1)
		"shop_sign":
			return "ป้ายร้าน"
		"dealer_license":
			return "ใบตัวแทนรุ่นสูง"
	return id


## ผลของอัปเกรด (ข้อความตามตาราง GDD หัวข้อ 9)
static func effect(state: Dictionary, id: String) -> String:
	match id:
		"shelf":
			var n: int = mini(int(state.get("shelf_extra", 0)), SHELF_PRICES.size() - 1)
			return "ชั้นวาง %d → %d ช่อง" % [2 + n, 3 + n]
		"shop_sign":
			return "ลูกค้ามาทุก 3 วินาที"
		"dealer_license":
			return "ซื้อชิ้นส่วนระดับ 2 ได้"
	return ""


## ซื้อได้ไหม: ยังไม่ครบ และเงินพอ
static func can_buy(state: Dictionary, id: String, money: int) -> bool:
	return IDS.has(id) and not is_owned(state, id) and money >= price(state, id)


## ใส่ผลของอัปเกรดลงใน state (ไม่หักเงิน)
static func apply(state: Dictionary, id: String) -> void:
	match id:
		"shelf":
			state["shelf_extra"] = mini(int(state.get("shelf_extra", 0)) + 1, SHELF_PRICES.size())
		"shop_sign":
			state["shop_sign"] = true
		"dealer_license":
			state["dealer_license"] = true
