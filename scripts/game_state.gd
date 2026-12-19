extends Node

## สถานะเกมทั้งหมด (autoload ชื่อ GameState)
## หน้าจอและฉากเรียกใช้ตรงนี้ สูตรทั้งหมดอยู่ใน scripts/logic/

const START_MONEY: int = 30000
const MAX_DAYS: int = 10
const BASE_SHELVES: int = 2
const MAX_SHELVES: int = 4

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


## ตรวจเครื่องตามกฎ R1–R4 และนับสถิติทุกครั้งที่กดประกอบ
## ผ่าน = หักชิ้นส่วนจากคลัง แล้วเครื่องไปอยู่ใน "เครื่องรอวาง" / ไม่ผ่าน = ไม่เสียชิ้นส่วน
func assemble(build: Dictionary) -> Dictionary:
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
