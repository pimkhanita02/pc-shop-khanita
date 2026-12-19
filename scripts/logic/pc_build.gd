class_name PCBuild
extends RefCounted

## กฎการประกอบ R1–R4 ชนิดเครื่อง และราคากลาง (GDD หัวข้อ 4 และ 5)
## เครื่อง 1 เครื่อง = Dictionary หมวด -> id ชิ้นส่วน เช่น {"case": "case_std", "cpu": "cpu_a3", ...}
## parts = Dictionary id -> ข้อมูลชิ้นส่วน (จาก load_parts)
## ตรรกะล้วน ไม่เรียก node หรือ autoload

const CATEGORIES: Array[String] = ["case", "mainboard", "cpu", "ram", "gpu", "storage", "psu"]
const CATEGORY_NAMES: Dictionary = {
	"case": "เคส",
	"mainboard": "เมนบอร์ด",
	"cpu": "CPU",
	"ram": "RAM",
	"gpu": "การ์ดจอ",
	"storage": "SSD",
	"psu": "PSU",
}
const REQUIRED: Array[String] = ["case", "mainboard", "cpu", "ram", "storage", "psu"]
const OTHER_PARTS_WATT: int = 100
const LABOR_MULTIPLIER: float = 1.20
const TYPE_GAMING: String = "เครื่องเล่นเกม"
const TYPE_OFFICE: String = "เครื่องทำงาน"


## โหลด data/parts.json คืน Dictionary id -> ข้อมูลชิ้นส่วน
static func load_parts(path: String = "res://data/parts.json") -> Dictionary:
	var result: Dictionary = {}
	var text: String = FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(text)
	if not (data is Array):
		push_error("อ่านไฟล์ชิ้นส่วนไม่ได้: " + path)
		return result
	for p: Variant in data:
		var part: Dictionary = p
		result[String(part["id"])] = part
	return result


## ดึงข้อมูลชิ้นส่วนในหมวดนั้นของเครื่อง (ไม่มี = Dictionary ว่าง)
static func get_part(build: Dictionary, category: String, parts: Dictionary) -> Dictionary:
	var id: String = String(build.get(category, ""))
	if id == "" or not parts.has(id):
		return {}
	return parts[id]


## ข้อมูลเทคนิคตามตาราง GDD หัวข้อ 3 เช่น "Socket A, DDR4" "Socket A, 65W" "จ่ายไฟ 450W" ไม่มี = "-"
static func tech_info(part: Dictionary) -> String:
	match String(part.get("category", "")):
		"mainboard":
			return "Socket %s, %s" % [part["socket"], part["ram_type"]]
		"cpu":
			return "Socket %s, %dW" % [part["socket"], int(part["watt"])]
		"ram":
			return String(part["ram_type"])
		"gpu":
			return "%dW" % int(part["watt"])
		"psu":
			return "จ่ายไฟ %dW" % int(part["supply_watt"])
	return "-"


## สเปกย่อของเครื่อง เช่น "CPU A3, RAM DDR4 16GB, SSD 512GB, PSU 450W"
static func short_spec(build: Dictionary, parts: Dictionary) -> String:
	var names: Array[String] = []
	for cat: String in ["cpu", "ram", "gpu", "storage", "psu"]:
		var part: Dictionary = get_part(build, cat, parts)
		if not part.is_empty():
			names.append(String(part["name"]))
	return ", ".join(names)


## ไฟที่เครื่องใช้จริง = W ของ CPU + W ของการ์ดจอ + 100
static func used_watts(build: Dictionary, parts: Dictionary) -> int:
	var cpu: Dictionary = get_part(build, "cpu", parts)
	var gpu: Dictionary = get_part(build, "gpu", parts)
	return int(cpu.get("watt", 0)) + int(gpu.get("watt", 0)) + OTHER_PARTS_WATT


## ไฟที่ต้องการ = ไฟใช้จริง × 1.2 (ปัดขึ้นเป็นจำนวนเต็ม คิดเป็นจำนวนเต็มเพื่อไม่ให้ทศนิยมเพี้ยน)
static func required_watts(build: Dictionary, parts: Dictionary) -> int:
	return int(ceil(used_watts(build, parts) * 12 / 10.0))


## ตรวจกฎ R1–R4 คืน {"ok": bool, "errors": Array[String] ข้อความภาษาไทย, "rules": Array[String] รหัสกฎที่ผิด}
static func check(build: Dictionary, parts: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	var rules: Array[String] = []

	# R1 ครบชิ้น
	var missing: Array[String] = []
	for cat: String in REQUIRED:
		if get_part(build, cat, parts).is_empty():
			missing.append(String(CATEGORY_NAMES[cat]))
	if not missing.is_empty():
		rules.append("R1")
		errors.append("ยังขาด: " + ", ".join(missing))

	var mb: Dictionary = get_part(build, "mainboard", parts)
	var cpu: Dictionary = get_part(build, "cpu", parts)
	var ram: Dictionary = get_part(build, "ram", parts)
	var psu: Dictionary = get_part(build, "psu", parts)

	# R2 Socket
	if not mb.is_empty() and not cpu.is_empty() and cpu["socket"] != mb["socket"]:
		rules.append("R2")
		errors.append("%s ใช้ Socket %s แต่%s เป็น Socket %s ใส่ด้วยกันไม่ได้" % [cpu["name"], cpu["socket"], mb["name"], mb["socket"]])

	# R3 RAM
	if not mb.is_empty() and not ram.is_empty() and ram["ram_type"] != mb["ram_type"]:
		rules.append("R3")
		errors.append("%s รองรับ %s แต่เลือก RAM %s" % [mb["name"], mb["ram_type"], ram["ram_type"]])

	# R4 กำลังไฟ
	if not psu.is_empty():
		var need: int = required_watts(build, parts)
		var supply: int = int(psu["supply_watt"])
		if supply < need:
			rules.append("R4")
			errors.append("ต้องการไฟอย่างน้อย %dW (ใช้จริง %dW + เผื่อ 20%%) แต่ PSU จ่ายได้ %dW" % [need, used_watts(build, parts), supply])

	return {"ok": errors.is_empty(), "errors": errors, "rules": rules}


## ชนิดเครื่อง: มีการ์ดจอ = เครื่องเล่นเกม ไม่มี = เครื่องทำงาน
static func machine_type(build: Dictionary) -> String:
	return TYPE_GAMING if String(build.get("gpu", "")) != "" else TYPE_OFFICE


static func is_gaming(build: Dictionary) -> bool:
	return String(build.get("gpu", "")) != ""


## ราคากลาง = ผลรวมราคาชิ้นส่วนวันนี้ × 1.20 ปัดเป็นหลักสิบ
static func fair_price(build: Dictionary, parts: Dictionary, market: Market) -> int:
	var total: int = 0
	for cat: String in CATEGORIES:
		var part: Dictionary = get_part(build, cat, parts)
		if not part.is_empty():
			total += market.part_price(part)
	return Market.round_to_ten(total * LABOR_MULTIPLIER)


## สถิติการประกอบเริ่มต้น
static func new_stats() -> Dictionary:
	return {"builds_ok": 0, "builds_fail": 0, "fail_r1": 0, "fail_r2": 0, "fail_r3": 0, "fail_r4": 0}


## นับสถิติทุกครั้งที่กดประกอบ (ผิดหลายข้อในครั้งเดียว นับทุกข้อ)
static func record_stats(stats: Dictionary, result: Dictionary) -> void:
	if bool(result["ok"]):
		stats["builds_ok"] = int(stats.get("builds_ok", 0)) + 1
		return
	stats["builds_fail"] = int(stats.get("builds_fail", 0)) + 1
	for rule: String in result["rules"]:
		var key: String = "fail_" + rule.to_lower()
		stats[key] = int(stats.get(key, 0)) + 1
