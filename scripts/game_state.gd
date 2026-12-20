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
const SAVE_PATH: String = "user://save.json"
const GAME_VERSION: String = "1.0"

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
var upgrades: Dictionary = Upgrades.new_state()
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
## เงินสูงสุดตอนจบวัน (แสดงในหน้าจบเกม)
var max_money: int = START_MONEY
## หยุดเกมอยู่ไหม (GDD 11.4) ระหว่างหยุด เวลาของวันและพลังงานไม่เดิน
var paused: bool = false
## ข้อมูลหน้าสรุปวันล่าสุด (อัปเดตเมื่อซื้ออัปเกรด)
var last_summary: Dictionary = {}
## ผู้เล่น (GDD 15.2): {"room", "student_no", "nickname"}
var player: Dictionary = {}
## รหัสรอบเล่น (UUID) สร้างตอนกด "เริ่มเล่น"
var session_id: String = ""
## ตัวละครที่เลือกในหน้าลงชื่อ (GDD 15.2) รหัสจาก PlayerSkins เก็บในเซฟ ไม่ส่งให้ครู
var player_skin: String = PlayerSkins.DEFAULT
## เวลาเล่นจริงรวม (วินาที) ไม่นับตอนหยุดเกม
var play_seconds: float = 0.0
## แถวคะแนนทุกแถวของรอบเล่นนี้ ใช้ดาวน์โหลด CSV ตอนจบเกม (GDD 15.5.1) เก็บในเซฟ ล้างเมื่อเริ่มเกมใหม่
var score_history: Array = []
## แถวคะแนนที่ยังส่งไม่สำเร็จ (GDD 15.4) เก็บในเซฟ ไม่ถูกล้างเมื่อเริ่มเกมใหม่
var pending_scores: Array = []
## การตั้งค่าเปิด/ปิดเสียง (GDD 17.2) เก็บในเซฟ ไม่ถูกล้างเมื่อเริ่มเกมใหม่
var sound_on: bool = true


func _ready() -> void:
	rng.randomize()
	parts = PCBuild.load_parts()
	new_game()
	load_settings_from_save()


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
	upgrades = Upgrades.new_state()
	power = Power.new()
	quiz = Quiz.new(Quiz.load_questions())
	quiz.shuffle(rng)
	build_stats = PCBuild.new_stats()
	desk_build = {}
	pcs_sold = 0
	profit_total = 0
	time_left = DAY_SECONDS
	today = _new_today()
	max_money = START_MONEY
	paused = false
	last_summary = {}
	player = {}
	session_id = ""
	player_skin = PlayerSkins.DEFAULT
	play_seconds = 0.0
	score_history = []
	# pending_scores ไม่ล้าง: แถวที่ยังส่งไม่ได้ของรอบก่อนยังต้องส่งต่อ


## เริ่มเกมใหม่จากหน้าลงชื่อ: เก็บข้อมูลผู้เล่น สร้างรหัสรอบเล่น เริ่มนับเวลาเล่น
## info มี room, student_no, nickname และ skin (ตัวละคร ไม่ใส่ก็ได้ = ช่างคอม)
func start_session(info: Dictionary) -> void:
	new_game()
	player = info.duplicate()
	player_skin = PlayerSkins.or_default(player.get("skin", PlayerSkins.DEFAULT))
	player.erase("skin")
	session_id = PlayerInfo.new_uuid(rng)
	play_seconds = 0.0


## นับเวลาเล่นจริง (ไม่นับตอนหยุดเกม)
func add_play_time(delta: float) -> void:
	if not paused:
		play_seconds += delta


## สถานะเกมที่ใช้สร้างแถวคะแนน (ส่งให้ ScoreRow)
func score_state() -> Dictionary:
	return {
		"session_id": session_id,
		"player": player,
		"day": day,
		"money": money,
		"pcs_sold": pcs_sold,
		"profit_total": profit_total,
		"build_stats": build_stats,
		"quiz_correct": quiz.quiz_correct,
		"quiz_wrong": quiz.quiz_wrong,
		"play_seconds": int(play_seconds),
		"game_version": GAME_VERSION,
	}


## แถวคะแนนที่ต้องส่งตอนจบวัน (GDD 15.3): แถวจบวันเสมอ ถ้าเกมจบเพิ่มแถวจบเกมอีก 1 แถว (day เดียวกัน)
func score_rows_for(summary: Dictionary) -> Array:
	var rows: Array = [ScoreRow.make(score_state(), false, false)]
	var result: String = String(summary.get("result", ""))
	if result != "":
		rows.append(ScoreRow.make(score_state(), true, result == "win"))
	return rows


## เก็บแถวที่เพิ่งสร้างไว้ในประวัติของรอบเล่นนี้ (ใช้ทำไฟล์ CSV)
func record_score_rows(rows: Array) -> void:
	for r: Variant in rows:
		if r is Dictionary:
			score_history.append(ScoreRow.normalize(r))


static func _new_today() -> Dictionary:
	return {"sold": 0, "revenue": 0, "parts_spent": 0, "upgrade_spent": 0}


# ---------- วันและการปิดร้าน (GDD หัวข้อ 7) ----------

## ให้เวลาของวันเดิน delta วินาที (เรียกเฉพาะตอนอยู่ในร้านระหว่างวัน)
## พลังงานลด และนับถอยหลังคำถามไปพร้อมกัน
## คืนเหตุการณ์: warning (พลังงานเพิ่งต่ำกว่า 20), blackout (เพิ่งไฟดับ), day_over (หมดเวลา)
func tick_day(delta: float) -> Dictionary:
	if paused:
		return {"warning": false, "blackout": false, "day_over": false}
	var was_blackout: bool = power.is_blackout()
	time_left = maxf(time_left - delta, 0.0)
	var warning: bool = power.tick(delta)
	quiz.tick(delta)
	return {
		"warning": warning,
		"blackout": power.is_blackout() and not was_blackout,
		"day_over": time_left <= 0.0,
	}


## ปิดร้าน: คิดกำไรวันนี้ รวมเข้ากำไรรวม ตรวจเป้าหมาย (GDD 10) แล้วคืนข้อมูลหน้าสรุปวัน
## summary["result"]: "win" / "time_up" / "" (เล่นต่อ)
func end_day() -> Dictionary:
	time_left = 0.0
	paused = false
	var summary: Dictionary = DaySummary.make(day, int(today["sold"]), int(today["revenue"]),
		int(today["parts_spent"]), int(today["upgrade_spent"]), money)
	profit_total += int(summary["profit"])
	max_money = maxi(max_money, money)
	summary["result"] = DaySummary.game_result(money, day, GOAL_MONEY, MAX_DAYS)
	last_summary = summary
	return summary


## เปิดร้านวันใหม่: วัน +1 ตลาดเปลี่ยนราคา เวลาเริ่มใหม่ พลังงานยกไปจากเมื่อวาน
func start_new_day() -> void:
	day += 1
	market.new_day(rng)
	time_left = DAY_SECONDS
	today = _new_today()
	desk_build = {}
	last_summary = {}


# ---------- อัปเกรด (GDD หัวข้อ 9) ----------

func can_buy_upgrade(id: String) -> bool:
	return Upgrades.can_buy(upgrades, id, money)


## ซื้ออัปเกรดในหน้าสรุปวัน: หักเงิน หักจากกำไรของวันนั้น (รวมถึงกำไรรวม) และอัปเดตหน้าสรุปทันที
func buy_upgrade(id: String) -> bool:
	if not can_buy_upgrade(id):
		return false
	var cost: int = Upgrades.price(upgrades, id)
	Upgrades.apply(upgrades, id)
	money -= cost
	today["upgrade_spent"] = int(today["upgrade_spent"]) + cost
	profit_total -= cost
	if not last_summary.is_empty():
		last_summary["upgrade_spent"] = int(today["upgrade_spent"])
		last_summary["profit"] = DaySummary.profit(int(last_summary["revenue"]),
			int(last_summary["parts_spent"]), int(last_summary["upgrade_spent"]))
		last_summary["money"] = money
	return true


# ---------- เซฟ (GDD หัวข้อ 12) ----------

## ข้อมูลที่เซฟ (ตอนเปิดวันใหม่ จึงไม่มีตัวเลขของวันนี้และตำแหน่งผู้เล่น)
func to_save_dict() -> Dictionary:
	return {
		"day": day,
		"money": money,
		"inventory": inventory.duplicate(),
		"shelves": shelves.duplicate(true),
		"pending_pcs": pending_pcs.duplicate(true),
		"market": {"multipliers": market.multipliers.duplicate(), "history": market.history.duplicate(true)},
		"upgrades": upgrades.duplicate(),
		"stats": {
			"pcs_sold": pcs_sold,
			"profit_total": profit_total,
			"max_money": max_money,
			"build": build_stats.duplicate(),
		},
		"power": {"energy": power.energy, "warning_armed": power.warning_armed},
		"quiz": {
			"order": Array(quiz.order),
			"index": quiz.index,
			"answered": quiz.answered,
			"quiz_correct": quiz.quiz_correct,
			"quiz_wrong": quiz.quiz_wrong,
		},
		"player": player.duplicate(),
		"session_id": session_id,
		"player_skin": player_skin,
		"play_seconds": play_seconds,
		"score_history": score_history.duplicate(true),
		"pending_scores": pending_scores.duplicate(true),
		"settings": {"sound_on": sound_on},
	}


## โหลดข้อมูลเซฟเข้า GameState แล้วเริ่มวันนั้นใหม่ตั้งแต่ต้น คืน false ถ้าข้อมูลใช้ไม่ได้
func apply_save_dict(d: Dictionary) -> bool:
	if not d.has("day") or not d.has("money"):
		return false
	new_game()
	day = int(d["day"])
	money = int(d["money"])
	inventory = SaveData.int_dict(d.get("inventory", {}))
	var saved_shelves: Array = d.get("shelves", [])
	for i: int in MAX_SHELVES:
		shelves[i] = SaveData.pc_or_null(saved_shelves[i]) if i < saved_shelves.size() else null
	pending_pcs = []
	for pc: Variant in d.get("pending_pcs", []):
		if SaveData.pc_or_null(pc) != null:
			pending_pcs.append(SaveData.pc_or_null(pc))
	var m: Dictionary = d.get("market", {})
	var mult: Dictionary = SaveData.float_dict(m.get("multipliers", {}))
	var hist: Dictionary = m.get("history", {})
	for cat: String in Market.CATEGORIES:
		if mult.has(cat):
			market.multipliers[cat] = mult[cat]
		if hist.has(cat):
			market.history[cat] = SaveData.float_array(hist[cat])
	var up: Dictionary = d.get("upgrades", {})
	upgrades = {
		"shelf_extra": int(up.get("shelf_extra", 0)),
		"shop_sign": bool(up.get("shop_sign", false)),
		"dealer_license": bool(up.get("dealer_license", false)),
	}
	var st: Dictionary = d.get("stats", {})
	pcs_sold = int(st.get("pcs_sold", 0))
	profit_total = int(st.get("profit_total", 0))
	max_money = int(st.get("max_money", money))
	var b: Dictionary = SaveData.int_dict(st.get("build", {}))
	for k: String in build_stats:
		build_stats[k] = int(b.get(k, 0))
	var p: Dictionary = d.get("power", {})
	power.energy = clampf(float(p.get("energy", Power.MAX_ENERGY)), 0.0, Power.MAX_ENERGY)
	power.warning_armed = bool(p.get("warning_armed", true))
	var q: Dictionary = d.get("quiz", {})
	var order: Array[int] = SaveData.int_array(q.get("order", []))
	if order.size() == quiz.questions.size():
		quiz.order = order
		quiz.index = clampi(int(q.get("index", 0)), 0, order.size() - 1)
		quiz.answered = bool(q.get("answered", false))
	quiz.quiz_correct = int(q.get("quiz_correct", 0))
	quiz.quiz_wrong = int(q.get("quiz_wrong", 0))
	var pl: Dictionary = d.get("player", {})
	player = {} if pl.is_empty() else {
		"room": String(pl.get("room", "")),
		"student_no": int(pl.get("student_no", 0)),
		"nickname": String(pl.get("nickname", "")),
	}
	session_id = String(d.get("session_id", ""))
	player_skin = PlayerSkins.or_default(d.get("player_skin", PlayerSkins.DEFAULT))
	play_seconds = maxf(float(d.get("play_seconds", 0.0)), 0.0)
	score_history = _rows_from(d.get("score_history", []))
	pending_scores = _rows_from(d.get("pending_scores", []))
	sound_on = bool((d.get("settings", {}) as Dictionary).get("sound_on", true))
	return true


static func _rows_from(value: Variant) -> Array:
	var rows: Array = []
	if value is Array:
		for r: Variant in value:
			if r is Dictionary:
				rows.append(ScoreRow.normalize(r))
	return rows


## ตอนเปิดเกม: อ่านเฉพาะแถวคะแนนที่ค้างส่งจากเซฟ (เพื่อลองส่งใหม่)
func load_pending_from_save(path: String = SAVE_PATH) -> void:
	if not has_save(path):
		return
	var d: Dictionary = SaveData.from_json(FileAccess.get_file_as_string(path))
	for row: Variant in _rows_from(d.get("pending_scores", [])):
		if not pending_scores.has(row):
			pending_scores.append(row)


## เขียนเฉพาะรายการแถวค้างส่งลงไฟล์เซฟเดิม (ไม่เซฟความคืบหน้ากลางวัน ตาม GDD 11.4)
func write_pending_to_save(path: String = SAVE_PATH) -> void:
	if not has_save(path):
		return
	var d: Dictionary = SaveData.from_json(FileAccess.get_file_as_string(path))
	if d.is_empty():
		return
	d["pending_scores"] = pending_scores.duplicate(true)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(SaveData.to_json(d))
		file.close()


func save_game(path: String = SAVE_PATH) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("เซฟเกมไม่ได้: " + path)
		return false
	file.store_string(SaveData.to_json(to_save_dict()))
	file.close()
	return true


func has_save(path: String = SAVE_PATH) -> bool:
	return FileAccess.file_exists(path)


func load_game(path: String = SAVE_PATH) -> bool:
	if not has_save(path):
		return false
	return apply_save_dict(SaveData.from_json(FileAccess.get_file_as_string(path)))


func delete_save(path: String = SAVE_PATH) -> void:
	if has_save(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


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


# ---------- การตั้งค่าเสียง (GDD 17.2) ----------

## เขียนเฉพาะการตั้งค่าเสียงลงไฟล์เซฟเดิม (ถ้ายังไม่มีเซฟ ค่าจะถูกเก็บตอนเซฟครั้งถัดไป)
func write_settings_to_save(path: String = SAVE_PATH) -> void:
	if not has_save(path):
		return
	var d: Dictionary = SaveData.from_json(FileAccess.get_file_as_string(path))
	if d.is_empty():
		return
	d["settings"] = {"sound_on": sound_on}
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(SaveData.to_json(d))
		file.close()


## ตอนเปิดเกม: อ่านเฉพาะการตั้งค่าเสียงจากเซฟ
func load_settings_from_save(path: String = SAVE_PATH) -> void:
	if not has_save(path):
		return
	var d: Dictionary = SaveData.from_json(FileAccess.get_file_as_string(path))
	sound_on = bool((d.get("settings", {}) as Dictionary).get("sound_on", true))
