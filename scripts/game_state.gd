extends Node

## สถานะเกมทั้งหมด (autoload ชื่อ GameState)
## หน้าจอและฉากเรียกใช้ตรงนี้ สูตรทั้งหมดอยู่ใน scripts/logic/

const START_MONEY: int = 30000
const MAX_DAYS: int = 10
const BASE_SHELVES: int = 2
const MAX_SHELVES: int = 4
const DAY_SECONDS: float = 240.0
const GOAL_MONEY: int = 100000
const BLACKOUT_MESSAGE: String = "ไฟดับ ใช้งานไม่ได้"

var rng: RandomNumberGenerator = RandomNumberGenerator.new()

## ข้อมูลชิ้นส่วน id -> Dictionary (จาก data/parts.json)
var parts: Dictionary = {}

var money: int = START_MONEY
var day: int = 1
## คลังชิ้นส่วน id -> จำนวน
var inventory: Dictionary = {}
## เครื่องรอวาง: Array ของเครื่อง (Dictionary หมวด -> id ชิ้นส่วน)
var pending_pcs: Array = []
## ชั้นวาง 4 ช่อง: แต่ละช่องเป็นเครื่อง (Dictionary) หรือ null = ว่าง
var shelves: Array = [null, null, null, null]
var market: Market = Market.new()
## อัปเกรดร้าน (GDD หัวข้อ 9)
var upgrades: Dictionary = {"shelf_extra": 0, "shop_sign": false, "dealer_license": false}
var power: Power = Power.new()
var quiz: Quiz = Quiz.new()
## สถิติการประกอบ: builds_ok, builds_fail, fail_r1 – fail_r4 (GDD หัวข้อ 4)
var build_stats: Dictionary = PCBuild.new_stats()
## ชิ้นส่วนที่ใส่ไว้บนโต๊ะประกอบ: หมวด -> id (ยังอยู่ในคลังจนกว่าจะประกอบผ่าน)
var desk_build: Dictionary = {}
## เครื่องที่ขายได้รวมทุกวัน
var pcs_sold: int = 0
## กำไรรวมทุกวัน (ผลรวมกำไรวันนี้ของทุกวันที่จบแล้ว)
var profit_total: int = 0
## เวลาที่เหลือของวันนี้ (วินาที)
var time_left: float = DAY_SECONDS
## ตัวเลขของวันนี้ (ใช้ในหน้าสรุปวัน)
var today: Dictionary = _new_today()


func _ready() -> void:
	rng.randomize()
	parts = PCBuild.load_parts()
	new_game()


## เริ่มเกมใหม่ทั้งหมด
func new_game() -> void:
	if parts.is_empty():
		parts = PCBuild.load_parts()
	money = START_MONEY
	day = 1
	inventory = {}
	pending_pcs = []
	shelves = [null, null, null, null]
	market = Market.new()
	upgrades = {"shelf_extra": 0, "shop_sign": false, "dealer_license": false}
	power = Power.new()
	quiz = Quiz.new(Quiz.load_questions())
	quiz.shuffle(rng)
	build_stats = PCBuild.new_stats()
	desk_build = {}
	pcs_sold = 0
	profit_total = 0
	time_left = DAY_SECONDS
	today = _new_today()


static func _new_today() -> Dictionary:
	return {"sold": 0, "revenue": 0, "parts_spent": 0, "upgrade_spent": 0}


# ---------- วันและการปิดร้าน (GDD หัวข้อ 7) ----------

## ให้เวลาของวันเดิน delta วินาที (เรียกเฉพาะตอนอยู่ในร้านระหว่างวัน)
## พลังงานลด และนับถอยหลังคำถามไปพร้อมกัน
## คืนเหตุการณ์: warning (พลังงานเพิ่งต่ำกว่า 20), blackout (เพิ่งไฟดับ), day_over (หมดเวลา)
func tick_day(delta: float) -> Dictionary:
	var was_blackout: bool = power.is_blackout()
	time_left = maxf(time_left - delta, 0.0)
	var warning: bool = power.tick(delta)
	quiz.tick(delta)
	return {
		"warning": warning,
		"blackout": power.is_blackout() and not was_blackout,
		"day_over": time_left <= 0.0,
	}


## ปิดร้าน: คิดกำไรวันนี้ รวมเข้ากำไรรวม แล้วคืนข้อมูลหน้าสรุปวัน
func end_day() -> Dictionary:
	time_left = 0.0
	var summary: Dictionary = DaySummary.make(day, int(today["sold"]), int(today["revenue"]),
		int(today["parts_spent"]), int(today["upgrade_spent"]), money)
	profit_total += int(summary["profit"])
	return summary


## เปิดร้านวันใหม่: วัน +1 ตลาดเปลี่ยนราคา เวลาเริ่มใหม่ พลังงานยกไปจากเมื่อวาน
func start_new_day() -> void:
	day += 1
	market.new_day(rng)
	time_left = DAY_SECONDS
	today = _new_today()


# ---------- ไฟฟ้าและคำถาม (GDD หัวข้อ 16) ----------

func is_blackout() -> bool:
	return power.is_blackout()


## ตอบคำถามข้อปัจจุบัน: ถูก = พลังงาน +20 (ไม่เกิน 100)
func answer_quiz(choice: int) -> bool:
	var correct: bool = quiz.answer(choice)
	if correct:
		power.add_correct()
	return correct


## ไปคำถามข้อต่อไป (ต้องตอบแล้ว นับถอยหลังครบ และพลังงานยังไม่เต็ม)
func next_question() -> bool:
	if power.is_full():
		return false
	return quiz.next(rng)


## จำนวนช่องชั้นวางที่ใช้ได้ (2 + อัปเกรด)
func shelf_count() -> int:
	return BASE_SHELVES + int(upgrades["shelf_extra"])


## ราคาชิ้นส่วนวันนี้
func part_price(part_id: String) -> int:
	return market.part_price(parts[part_id])


## ชิ้นส่วนนี้ซื้อได้ไหม (ระดับ 2 ต้องมีใบตัวแทนรุ่นสูง)
func is_part_unlocked(part_id: String) -> bool:
	return int(parts[part_id]["tier"]) <= 1 or bool(upgrades["dealer_license"])


func inventory_count(part_id: String) -> int:
	return int(inventory.get(part_id, 0))


## ซื้อได้ไหม: ไฟไม่ดับ ปลดล็อกแล้ว และเงินพอ
func can_buy(part_id: String) -> bool:
	return not is_blackout() and parts.has(part_id) and is_part_unlocked(part_id) and money >= part_price(part_id)


## ซื้อชิ้นส่วน 1 ชิ้น ราคาตลาดวันนี้ เข้าคลังทันที คืน true ถ้าซื้อสำเร็จ
func buy_part(part_id: String) -> bool:
	if not can_buy(part_id):
		return false
	var price: int = part_price(part_id)
	money -= price
	today["parts_spent"] = int(today["parts_spent"]) + price
	inventory[part_id] = inventory_count(part_id) + 1
	return true


## ชิ้นส่วนในคลังของหมวดนั้น (Array ของ id เรียงตามข้อมูลชิ้นส่วน)
func inventory_in_category(category: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in parts:
		if String(parts[id]["category"]) == category and inventory_count(id) > 0:
			out.append(id)
	return out


## ใส่ชิ้นส่วนลงช่องบนโต๊ะ ("" = เอาออก) ต้องมีในคลังและหมวดตรง
func set_desk_slot(category: String, part_id: String) -> bool:
	if part_id == "":
		desk_build.erase(category)
		return true
	if not parts.has(part_id) or String(parts[part_id]["category"]) != category or inventory_count(part_id) <= 0:
		return false
	desk_build[category] = part_id
	return true


## ล้างโต๊ะ: คืนทุกช่อง (ชิ้นส่วนยังอยู่ในคลัง)
func clear_desk() -> void:
	desk_build = {}


## กดประกอบเครื่องบนโต๊ะ: ผ่านแล้วโต๊ะว่าง / ไม่ผ่าน ชิ้นส่วนยังอยู่บนโต๊ะให้แก้ใหม่
func assemble_desk() -> Dictionary:
	var result: Dictionary = assemble(desk_build)
	if bool(result["ok"]):
		desk_build = {}
	return result


## ช่องชั้นวางที่มีเครื่อง (เฉพาะช่องที่ปลดล็อกแล้ว) เลขช่องเริ่มที่ 0
func occupied_shelf_slots() -> Array[int]:
	var out: Array[int] = []
	for i: int in shelf_count():
		if shelves[i] != null:
			out.append(i)
	return out


## ช่องนี้วางเครื่องได้ไหม (ปลดล็อกแล้ว และว่าง)
func is_shelf_free(slot: int) -> bool:
	return slot >= 0 and slot < shelf_count() and shelves[slot] == null


## วางเครื่องรอวางลำดับที่ pending_index ลงช่อง slot คืน true ถ้าสำเร็จ
func place_pc(pending_index: int, slot: int) -> bool:
	if is_blackout() or not is_shelf_free(slot) or pending_index < 0 or pending_index >= pending_pcs.size():
		return false
	shelves[slot] = pending_pcs[pending_index]
	pending_pcs.remove_at(pending_index)
	return true


## ขายเครื่องบนช่อง slot ในราคา price: เงินเพิ่ม ชั้นว่าง นับเครื่องที่ขาย
func sell_pc(slot: int, price: int) -> bool:
	if slot < 0 or slot >= shelves.size() or shelves[slot] == null:
		return false
	money += price
	shelves[slot] = null
	pcs_sold += 1
	today["sold"] = int(today["sold"]) + 1
	today["revenue"] = int(today["revenue"]) + price
	return true


## ตรวจเครื่องตามกฎ R1–R4 และนับสถิติทุกครั้งที่กดประกอบ
## ผ่าน = หักชิ้นส่วนจากคลัง แล้วเครื่องไปอยู่ใน "เครื่องรอวาง" / ไม่ผ่าน = ไม่เสียชิ้นส่วน
## ไฟดับ = ประกอบไม่ได้ (ไม่นับสถิติ เพราะยังไม่ได้ตรวจกฎ)
func assemble(build: Dictionary) -> Dictionary:
	if is_blackout():
		return {"ok": false, "errors": [BLACKOUT_MESSAGE], "rules": [], "blackout": true}
	var result: Dictionary = PCBuild.check(build, parts)
	PCBuild.record_stats(build_stats, result)
	if bool(result["ok"]):
		var pc: Dictionary = {}
		for cat: String in PCBuild.CATEGORIES:
			var id: String = String(build.get(cat, ""))
			if id != "":
				pc[cat] = id
				inventory[id] = inventory_count(id) - 1
				if int(inventory[id]) <= 0:
					inventory.erase(id)
		pending_pcs.append(pc)
	return result


## ราคากลางวันนี้ของเครื่อง
func fair_price(pc: Dictionary) -> int:
	return PCBuild.fair_price(pc, parts, market)
