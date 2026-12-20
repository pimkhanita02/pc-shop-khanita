extends SceneTree

## เทสต์ตรรกะเกม (ไม่มีหน้าจอ ไม่ต่ออินเทอร์เน็ต)
## รัน: godot --headless --path . -s res://tests/test_logic.gd
## ผ่านทั้งหมดพิมพ์ TESTS_PASS ไม่ผ่านพิมพ์ TESTS_FAIL และ quit(1)

var _failures: int = 0
var _checks: int = 0
var parts: Dictionary = {}

const BASIC: Dictionary = {
	"case": "case_std", "mainboard": "mb_a4", "cpu": "cpu_a3",
	"ram": "ram_d4_16", "storage": "ssd_512", "psu": "psu_450",
}
const GAMING_450: Dictionary = {
	"case": "case_std", "mainboard": "mb_a5", "cpu": "cpu_a7", "ram": "ram_d5_32",
	"gpu": "gpu_g5", "storage": "ssd_1t", "psu": "psu_450",
}


func _initialize() -> void:
	parts = PCBuild.load_parts()
	test_parts_data()
	test_build_examples()
	test_build_errors()
	test_build_stats()
	test_fair_price()
	test_market_range()
	test_customer_offers()
	test_questions_data()
	test_power()
	test_quiz()
	test_game_state()
	test_text_format()
	test_world_markers()
	test_buying()
	test_desk_assembly()
	test_tech_info()
	test_shelf_and_sell()
	test_customer_flow()
	test_day_cycle()
	test_blackout_and_quiz()
	test_phone_helpers()
	test_upgrades()
	test_save_load()
	test_goal()
	test_pause()
	test_player_info()
	test_score_row()
	test_pending_scores()
	test_sound()
	test_score_csv()
	test_snow_town()
	test_player_skins()
	test_night_market()
	test_santa_and_stars()

	if _failures == 0:
		print("ผ่าน %d ข้อตรวจ" % _checks)
		print("TESTS_PASS")
		quit(0)
	else:
		print("ไม่ผ่าน %d จาก %d ข้อตรวจ" % [_failures, _checks])
		print("TESTS_FAIL")
		quit(1)


func check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		print("  ✗ ไม่ผ่าน: " + label)


func check_eq(actual: Variant, expected: Variant, label: String) -> void:
	_checks += 1
	if actual != expected:
		_failures += 1
		print("  ✗ ไม่ผ่าน: %s (ได้ %s ควรเป็น %s)" % [label, str(actual), str(expected)])


func with_part(build: Dictionary, cat: String, id: String) -> Dictionary:
	var b: Dictionary = build.duplicate()
	if id == "":
		b.erase(cat)
	else:
		b[cat] = id
	return b


# ---------- ข้อมูลชิ้นส่วน ----------
func test_parts_data() -> void:
	print("ข้อมูลชิ้นส่วน")
	check_eq(parts.size(), 18, "มีชิ้นส่วน 18 ชิ้น")
	check_eq(int(parts["case_std"]["base_price"]), 1200, "ราคาเคส")
	check_eq(int(parts["cpu_b7"]["base_price"]), 10500, "ราคา CPU B7")
	check_eq(int(parts["cpu_b7"]["watt"]), 125, "วัตต์ CPU B7")
	check_eq(int(parts["gpu_g5"]["base_price"]), 14000, "ราคาการ์ดจอ G5")
	check_eq(int(parts["psu_750"]["supply_watt"]), 750, "PSU 750W")
	check_eq(String(parts["mb_b5"]["socket"]), "B", "MB-B5 Socket B")
	check_eq(String(parts["mb_b5"]["ram_type"]), "DDR5", "MB-B5 DDR5")
	check_eq(int(parts["ram_d5_32"]["tier"]), 2, "RAM DDR5 32GB ระดับ 2")
	check_eq(int(parts["ssd_1t"]["tier"]), 1, "SSD 1TB ระดับ 1")
	for id: String in parts:
		check(PCBuild.CATEGORIES.has(String(parts[id]["category"])), "หมวดของ " + id + " ถูกต้อง")


# ---------- ตัวอย่างในหัวข้อ 4 ----------
func test_build_examples() -> void:
	print("ตัวอย่างการประกอบ")
	var r: Dictionary = PCBuild.check(BASIC, parts)
	check(bool(r["ok"]), "เครื่องพื้นฐานผ่าน")
	check_eq(PCBuild.required_watts(BASIC, parts), 198, "เครื่องพื้นฐานต้องการไฟ 198W")
	check_eq(PCBuild.machine_type(BASIC), "เครื่องทำงาน", "เครื่องพื้นฐานเป็นเครื่องทำงาน")

	r = PCBuild.check(GAMING_450, parts)
	check(not bool(r["ok"]), "เครื่องเล่นเกมแรง + PSU 450W ไม่ผ่าน")
	check_eq(r["rules"], ["R4"], "ผิดเฉพาะ R4")
	check_eq(r["errors"], ["ต้องการไฟอย่างน้อย 510W (ใช้จริง 425W + เผื่อ 20%) แต่ PSU จ่ายได้ 450W"], "ข้อความ R4")
	var g750: Dictionary = with_part(GAMING_450, "psu", "psu_750")
	check(bool(PCBuild.check(g750, parts)["ok"]), "เปลี่ยนเป็น PSU 750W แล้วผ่าน")
	check_eq(PCBuild.machine_type(g750), "เครื่องเล่นเกม", "มีการ์ดจอเป็นเครื่องเล่นเกม")

	# ตัวเลขจากคลังคำถาม
	var b7g5: Dictionary = with_part(with_part(g750, "cpu", "cpu_b7"), "mainboard", "mb_b5")
	check_eq(PCBuild.required_watts(b7g5, parts), 534, "CPU B7 + G5 ต้องการ 534W")
	var a3g1: Dictionary = with_part(BASIC, "gpu", "gpu_g1")
	check_eq(PCBuild.required_watts(a3g1, parts), 288, "CPU A3 + G1 ต้องการ 288W")


# ---------- ข้อความเมื่อผิด ----------
func test_build_errors() -> void:
	print("ข้อความเมื่อประกอบผิด")
	var r: Dictionary = PCBuild.check(with_part(BASIC, "cpu", "cpu_b3"), parts)
	check_eq(r["rules"], ["R2"], "Socket ผิด = R2")
	check_eq(r["errors"], ["CPU B3 ใช้ Socket B แต่เมนบอร์ด MB-A4 เป็น Socket A ใส่ด้วยกันไม่ได้"], "ข้อความ R2")

	r = PCBuild.check(with_part(BASIC, "ram", "ram_d5_16"), parts)
	check_eq(r["rules"], ["R3"], "RAM ผิด = R3")
	check_eq(r["errors"], ["เมนบอร์ด MB-A4 รองรับ DDR4 แต่เลือก RAM DDR5"], "ข้อความ R3")

	r = PCBuild.check(with_part(with_part(BASIC, "ram", ""), "psu", ""), parts)
	check_eq(r["rules"], ["R1"], "ขาดชิ้น = R1")
	check_eq(r["errors"], ["ยังขาด: RAM, PSU"], "ข้อความ R1 (RAM, PSU)")

	r = PCBuild.check(with_part(with_part(with_part(BASIC, "case", ""), "ram", ""), "psu", ""), parts)
	check_eq(r["errors"], ["ยังขาด: เคส, RAM, PSU"], "ข้อความ R1 เรียงตามหมวด")

	r = PCBuild.check({}, parts)
	check_eq(r["errors"], ["ยังขาด: เคส, เมนบอร์ด, CPU, RAM, SSD, PSU"], "โต๊ะว่าง ขาดทุกชิ้นที่บังคับ")

	# ผิดหลายข้อพร้อมกัน: ขาดเคส + Socket ผิด + RAM ผิด + ไฟไม่พอ
	var multi: Dictionary = {
		"mainboard": "mb_a4", "cpu": "cpu_b7", "ram": "ram_d5_32",
		"gpu": "gpu_g5", "storage": "ssd_1t", "psu": "psu_450",
	}
	r = PCBuild.check(multi, parts)
	check(not bool(r["ok"]), "ผิดหลายข้อไม่ผ่าน")
	check_eq(r["rules"], ["R1", "R2", "R3", "R4"], "ผิดหลายข้อแสดงครบทุกข้อ")
	check_eq(r["errors"], [
		"ยังขาด: เคส",
		"CPU B7 ใช้ Socket B แต่เมนบอร์ด MB-A4 เป็น Socket A ใส่ด้วยกันไม่ได้",
		"เมนบอร์ด MB-A4 รองรับ DDR4 แต่เลือก RAM DDR5",
		"ต้องการไฟอย่างน้อย 534W (ใช้จริง 445W + เผื่อ 20%) แต่ PSU จ่ายได้ 450W",
	], "ข้อความผิดหลายข้อครบ")


# ---------- สถิติการประกอบ ----------
func test_build_stats() -> void:
	print("สถิติการประกอบ")
	var stats: Dictionary = PCBuild.new_stats()
	var multi: Dictionary = {
		"mainboard": "mb_a4", "cpu": "cpu_b7", "ram": "ram_d5_32",
		"gpu": "gpu_g5", "storage": "ssd_1t", "psu": "psu_450",
	}
	PCBuild.record_stats(stats, PCBuild.check(multi, parts))
	PCBuild.record_stats(stats, PCBuild.check(with_part(BASIC, "cpu", "cpu_b3"), parts))
	PCBuild.record_stats(stats, PCBuild.check(BASIC, parts))
	check_eq(stats["builds_ok"], 1, "ผ่าน 1 ครั้ง")
	check_eq(stats["builds_fail"], 2, "ไม่ผ่าน 2 ครั้ง")
	check_eq(stats["fail_r1"], 1, "ผิด R1 1 ครั้ง")
	check_eq(stats["fail_r2"], 2, "ผิด R2 2 ครั้ง")
	check_eq(stats["fail_r3"], 1, "ผิด R3 1 ครั้ง")
	check_eq(stats["fail_r4"], 1, "ผิด R4 1 ครั้ง")


# ---------- ราคากลาง ----------
func test_fair_price() -> void:
	print("ราคากลาง")
	var m: Market = Market.new()
	check_eq(PCBuild.fair_price(BASIC, parts, m), 13080, "เครื่องพื้นฐานที่ตัวคูณ 1.00 = 13,080")
	m.multipliers["ram"] = 1.10
	check_eq(m.part_price(parts["ram_d4_16"]), 1540, "RAM DDR4 ตัวคูณ 1.10 = 1,540")
	check_eq(Market.round_to_ten(1234.0), 1230, "ปัดหลักสิบลง")
	check_eq(Market.round_to_ten(1236.0), 1240, "ปัดหลักสิบขึ้น")


# ---------- ตลาด ----------
func test_market_range() -> void:
	print("ตลาด 1,000 วัน")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 12345
	var m: Market = Market.new()
	var in_range: bool = true
	var max_step_ok: bool = true
	for d: int in 1000:
		var before: Dictionary = m.multipliers.duplicate()
		m.new_day(rng)
		for cat: String in Market.CATEGORIES:
			var v: float = m.get_multiplier(cat)
			if v < 0.75 or v > 1.35:
				in_range = false
			if absf(v - float(before[cat])) > 0.08 + 0.000001:
				max_step_ok = false
	check(in_range, "ตัวคูณไม่หลุดช่วง 0.75–1.35")
	check(max_step_ok, "เปลี่ยนวันละไม่เกิน ±0.08")
	for cat: String in Market.CATEGORIES:
		check_eq((m.history[cat] as Array).size(), 7, "ประวัติ " + cat + " เก็บ 7 วัน")
		check_eq(float(m.history[cat][6]), m.get_multiplier(cat), "ประวัติวันสุดท้าย = วันนี้ (" + cat + ")")


# ---------- ลูกค้า ----------
func test_customer_offers() -> void:
	print("ข้อเสนอของลูกค้า")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 777
	var fair: int = 20000
	var cases: Array = [
		["student", false, 0.80, 1.00], ["student", true, 0.80, 1.00],
		["office", false, 0.90, 1.10], ["office", true, 0.85, 1.00],
		["gamer", true, 0.95, 1.25], ["gamer", false, 0.70, 0.85],
	]
	for c: Array in cases:
		var ok: bool = true
		for i: int in 500:
			var offer: int = Customer.make_offer(String(c[0]), bool(c[1]), fair, rng)
			if offer < roundi(fair * float(c[2])) or offer > roundi(fair * float(c[3])) or offer % 10 != 0:
				ok = false
		check(ok, "ข้อเสนอ %s (%s) อยู่ในช่วง %.2f–%.2f และปัดหลักสิบ" % [c[0], "เล่นเกม" if c[1] else "ทำงาน", c[2], c[3]])
	var counts: Dictionary = {"student": 0, "office": 0, "gamer": 0}
	for i: int in 3000:
		var t: String = Customer.random_type(rng)
		counts[t] = int(counts[t]) + 1
	for t: String in counts:
		check(int(counts[t]) > 850 and int(counts[t]) < 1150, "สุ่มลูกค้า " + t + " ใกล้เคียง 1 ใน 3")


# ---------- คลังคำถาม ----------
func test_questions_data() -> void:
	print("คลังคำถาม")
	var qs: Array = Quiz.load_questions()
	check_eq(qs.size(), 20, "มี 20 ข้อ")
	var ids: Dictionary = {}
	for q: Variant in qs:
		var d: Dictionary = q
		check(d.has("id") and d.has("question") and d.has("explain"), "ข้อ %s มี id question explain" % str(d.get("id")))
		check_eq((d["choices"] as Array).size(), 4, "ข้อ %s มี 4 ตัวเลือก" % str(d["id"]))
		var a: int = int(d["answer"])
		check(a >= 0 and a <= 3, "ข้อ %s answer อยู่ในช่วง 0–3" % str(d["id"]))
		ids[int(d["id"])] = true
	check_eq(ids.size(), 20, "id ไม่ซ้ำกัน")
	check_eq(String(qs[0]["question"]), "ข้อใดเป็นอุปกรณ์รับข้อมูล (Input)", "ข้อความข้อ 1")
	check_eq(int(qs[19]["answer"]), 0, "เฉลยข้อ 20 คือ ก")


# ---------- พลังงาน ----------
func test_power() -> void:
	print("พลังงาน")
	var p: Power = Power.new()
	check_eq(p.energy, 100.0, "เริ่มที่ 100")
	p.tick(240.0)
	check_eq(p.energy, 0.0, "100 ผ่านไป 240 วินาที เหลือ 0")
	check(p.is_blackout(), "พลังงาน 0 = ไฟดับ")

	# เดินทีละเฟรมก็ต้องหมดพอดีที่ 240 วินาที
	p = Power.new()
	for i: int in 240 * 60:
		p.tick(1.0 / 60.0)
	check(p.is_blackout(), "ทีละเฟรม 240 วินาทีก็ไฟดับ")

	p = Power.new(90.0)
	p.add_correct()
	check_eq(p.energy, 100.0, "ตอบถูกตอน 90 ได้ 100 ไม่ใช่ 110")
	check(p.is_full(), "พลังงานเต็ม")

	p = Power.new(0.0)
	p.add_correct()
	check(not p.is_blackout(), "ตอบถูกตอนไฟดับ ไฟกลับมา")
	check_eq(p.energy, 20.0, "ได้ +20")

	# เตือนทุกครั้งที่ลดลงต่ำกว่า 20 (GDD 16.1)
	p = Power.new(21.0)
	var warns: int = 0
	for i: int in 10:
		if p.tick(1.0):
			warns += 1
	check_eq(warns, 1, "ลดข้าม 20 เตือน 1 ครั้ง ไม่เตือนซ้ำทุกเฟรม")
	check(not p.tick(0.0), "ยังต่ำกว่า 20 ไม่เตือนซ้ำ")
	p.add_correct()  # กลับขึ้นไปเกิน 20
	warns = 0
	for i: int in 60:
		if p.tick(1.0):
			warns += 1
	check_eq(warns, 1, "เติมจนเกิน 20 แล้วลดต่ำกว่า 20 อีก เตือนใหม่")
	p = Power.new(20.0)
	check(not p.tick(0.0), "พลังงาน 20 พอดียังไม่เตือน (ต้องต่ำกว่า 20)")
	check(p.tick(0.1), "ต่ำกว่า 20 แล้วเตือน")


# ---------- คำถาม ----------
func test_quiz() -> void:
	print("คำถามที่เครื่องปั่นไฟ")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2024
	var q: Quiz = Quiz.new(Quiz.load_questions())
	q.shuffle(rng)
	var seen: Dictionary = {}
	for i: int in 20:
		var cur: Dictionary = q.current()
		seen[int(cur["id"])] = true
		q.answer(int(cur["answer"]))
		q.next(rng)
	check_eq(seen.size(), 20, "ถาม 20 ข้อแรกไม่ซ้ำกันเลย")
	check_eq(q.quiz_correct, 20, "ตอบถูก 20 ข้อ นับ quiz_correct = 20")
	check_eq(q.index, 0, "ครบ 20 ข้อแล้วสลับใหม่ เริ่มข้อแรก")

	# ตอบผิดต้องรอ 5 วินาที
	var cur2: Dictionary = q.current()
	var wrong: int = (int(cur2["answer"]) + 1) % 4
	check(not q.answer(wrong), "ตอบผิดได้ false")
	check_eq(q.quiz_wrong, 1, "นับ quiz_wrong = 1")
	check(not q.answer(int(cur2["answer"])), "ตอบซ้ำข้อเดิมไม่นับ")
	check_eq(q.quiz_correct, 20, "ตอบซ้ำไม่เพิ่ม quiz_correct")
	check(not q.can_next(), "ตอบผิดแล้วยังไปข้อต่อไปไม่ได้")
	q.tick(4.9)
	check(not q.can_next(), "ผ่านไป 4.9 วินาทียังไปไม่ได้")
	check(not q.next(rng), "กดข้อต่อไประหว่างนับถอยหลังไม่ได้")
	q.tick(0.1)
	check(q.can_next(), "ครบ 5 วินาทีไปข้อต่อไปได้")
	check(q.next(rng), "ไปข้อต่อไปสำเร็จ")
	check(not q.can_next(), "ข้อใหม่ต้องตอบก่อนจึงไปต่อได้")

	# ตอบถูกไปต่อได้ทันที
	var cur3: Dictionary = q.current()
	check(q.answer(int(cur3["answer"])), "ตอบถูกได้ true")
	check(q.can_next(), "ตอบถูกไปข้อต่อไปได้ทันที")

	# seed เดียวกันได้ลำดับเดียวกัน
	var r1: RandomNumberGenerator = RandomNumberGenerator.new()
	var r2: RandomNumberGenerator = RandomNumberGenerator.new()
	r1.seed = 99
	r2.seed = 99
	var qa: Quiz = Quiz.new(Quiz.load_questions())
	var qb: Quiz = Quiz.new(Quiz.load_questions())
	qa.shuffle(r1)
	qb.shuffle(r2)
	check_eq(qa.order, qb.order, "seed เดียวกันได้ลำดับคำถามเดียวกัน")


# ---------- GameState (สร้างโดยไม่ใส่ในต้นไม้ ไม่เรียก _ready) ----------
func test_game_state() -> void:
	print("GameState")
	var gs: Node = load("res://scripts/game_state.gd").new()
	gs.new_game()
	check_eq(gs.money, 30000, "เงินเริ่มต้น 30,000")
	check_eq(gs.day, 1, "เริ่มวันที่ 1")
	check_eq(gs.shelf_count(), 2, "ชั้นวางเริ่ม 2 ช่อง")
	check(not gs.is_part_unlocked("cpu_a7"), "ชิ้นส่วนระดับ 2 ยังซื้อไม่ได้")
	check(gs.is_part_unlocked("cpu_a3"), "ชิ้นส่วนระดับ 1 ซื้อได้")
	check_eq(gs.quiz.questions.size(), 20, "โหลดคำถาม 20 ข้อ")
	for cat: String in BASIC:
		gs.inventory[BASIC[cat]] = 1
	var bad: Dictionary = gs.assemble(with_part(BASIC, "cpu", "cpu_b3"))
	check(not bool(bad["ok"]), "ประกอบผิดไม่ผ่าน")
	check_eq(gs.inventory_count("cpu_a3"), 1, "ประกอบไม่ผ่านไม่เสียชิ้นส่วน")
	var good: Dictionary = gs.assemble(BASIC)
	check(bool(good["ok"]), "ประกอบเครื่องพื้นฐานผ่าน")
	check_eq(gs.inventory.size(), 0, "ประกอบผ่านแล้วชิ้นส่วนออกจากคลัง")
	check_eq(gs.pending_pcs.size(), 1, "เครื่องไปอยู่ในเครื่องรอวาง")
	check_eq(gs.fair_price(gs.pending_pcs[0]), 13080, "ราคากลางเครื่องรอวาง 13,080")
	check_eq(gs.build_stats["builds_ok"], 1, "GameState นับประกอบผ่าน")
	check_eq(gs.build_stats["fail_r2"], 1, "GameState นับผิด R2")
	gs.free()


# ---------- จัดรูปแบบตัวเลข ----------
func test_text_format() -> void:
	print("จัดรูปแบบตัวเลข")
	check_eq(TextFormat.money(30000), "30,000 บาท", "เงิน 30,000 บาท")
	check_eq(TextFormat.number(1234567), "1,234,567", "หลักล้าน")
	check_eq(TextFormat.number(-1500), "-1,500", "ติดลบ")
	check_eq(TextFormat.number(999), "999", "น้อยกว่าพัน")
	check_eq(TextFormat.clock(240.0), "4:00", "240 วินาที = 4:00")
	check_eq(TextFormat.clock(65.2), "1:06", "ปัดวินาทีขึ้น")


# ---------- ฉากโลก: Marker3D ตาม GDD หัวข้อ 11.1 ----------
## ตำแหน่งในโลกของ node (คูณ transform ขึ้นไปจนถึง root ของฉาก ไม่ต้องอยู่ใน tree)
func world_position(node: Node3D, scene_root: Node) -> Vector3:
	var xf: Transform3D = node.transform
	var p: Node = node.get_parent()
	while p != null and p != scene_root:
		if p is Node3D:
			xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf.origin


func test_world_markers() -> void:
	print("ฉากโลก Marker3D")
	var packed: PackedScene = load("res://scenes/world/shop_world.tscn")
	check(packed != null, "โหลดฉากโลกได้")
	if packed == null:
		return
	var w: Node = packed.instantiate()
	var expected: Dictionary = {
		"PlayerSpawn": Vector3(0, 0, 2),
		"OrderCounter": Vector3(-4.5, 0, -3),
		"AssemblyDesk": Vector3(-4.5, 0, 0.5),
		"DeskTop": Vector3(-4.5, 0.9, 0.5),
		"Shelf1": Vector3(-1.5, 0, -3.5),
		"Shelf2": Vector3(0, 0, -3.5),
		"Shelf3": Vector3(1.5, 0, -3.5),
		"Shelf4": Vector3(3, 0, -3.5),
		"ShelfSlot1": Vector3(-1.5, 1.0, -3.5),
		"ShelfSlot2": Vector3(0, 1.0, -3.5),
		"ShelfSlot3": Vector3(1.5, 1.0, -3.5),
		"ShelfSlot4": Vector3(3, 1.0, -3.5),
		"CustomerStand1": Vector3(-1.5, 0, -2.3),
		"CustomerStand2": Vector3(0, 0, -2.3),
		"CustomerStand3": Vector3(1.5, 0, -2.3),
		"CustomerStand4": Vector3(3, 0, -2.3),
		"CustomerSpawn": Vector3(4.5, 0, 3.5),
		"ShopSign": Vector3(4.5, 2.6, 4),
		"Generator": Vector3(5, 0, -3),
	}
	var script_names: Array = w.get("MARKER_NAMES")
	check_eq(script_names.size(), expected.size(), "รายชื่อ Marker3D ในสคริปต์ครบ 19 ชื่อ")
	for marker_name: String in expected:
		var m: Node = w.find_child(marker_name, true, false)
		check(m is Marker3D, "มี Marker3D ชื่อ " + marker_name)
		if m is Marker3D:
			var pos: Vector3 = world_position(m as Node3D, w)
			check(pos.is_equal_approx(expected[marker_name]), "%s อยู่ที่ %s (ได้ %s)" % [marker_name, str(expected[marker_name]), str(pos)])
	# PlayerSpawn หันหน้าไปทาง -z และ Generator หันหน้าไปทาง +z (โมเดลหันหน้า +z = ไม่หมุน)
	var spawn: Node3D = w.find_child("PlayerSpawn", true, false)
	check((-spawn.transform.basis.z).is_equal_approx(Vector3(0, 0, -1)), "PlayerSpawn หันหน้าไปทาง -z")
	var gen: Node3D = w.find_child("Generator", true, false)
	check(gen.transform.basis.z.is_equal_approx(Vector3(0, 0, 1)), "Generator หันหน้าไปทาง +z")
	# collision ต้องเป็นกล่องธรรมดาเท่านั้น
	var all_box: bool = true
	for s: Node in w.find_children("*", "CollisionShape3D", true, false):
		if not ((s as CollisionShape3D).shape is BoxShape3D):
			all_box = false
	check(all_box, "collision ในฉากโลกเป็น BoxShape3D ทั้งหมด")
	# ร้านกลางหิมะ (GDD 11.1.1)
	var snow: Node = w.find_child("Snowfall", true, false)
	check(snow is CPUParticles3D, "มีหิมะตก Snowfall เป็น CPUParticles3D")
	if snow is CPUParticles3D:
		var sp: CPUParticles3D = snow
		check(sp.emitting, "หิมะตกตลอด")
		check(sp.amount <= 700, "เกล็ดหิมะไม่เกิน 700 (เว็บลื่น)")
		check(sp.emission_shape == CPUParticles3D.EMISSION_SHAPE_RING, "ปล่อยหิมะเป็นวงแหวนรอบร้าน")
		# มุมร้านอยู่ห่างจุดกลาง sqrt(6² + 4²) ≈ 7.21 เมตร วงในต้องเลยมุมร้าน หิมะจึงไม่ตกในร้าน
		check(sp.emission_ring_inner_radius > Vector2(6, 4).length() + 0.5, "วงในของหิมะเลยมุมร้าน")
	var ground: Node = w.find_child("SnowGround", true, false)
	check(ground is MeshInstance3D, "มีพื้นหิมะ SnowGround")
	if ground is MeshInstance3D:
		check((ground as Node3D).position.y < 0.0, "พื้นหิมะต่ำกว่าพื้นร้าน")
		check(ground.find_children("*", "CollisionShape3D", true, false).is_empty(), "พื้นหิมะไม่มีกล่องชน")
	var inside: Node = w.find_child("SnowfallInside", true, false)
	check(inside is CPUParticles3D, "มีหิมะตกในร้าน SnowfallInside")
	if inside is CPUParticles3D and snow is CPUParticles3D:
		var ip: CPUParticles3D = inside
		check(ip.amount <= 150, "หิมะในร้านไม่เกิน 150 เกล็ด")
		check(ip.amount + (snow as CPUParticles3D).amount <= 850, "เกล็ดหิมะรวมไม่เกิน 850")
		check(ip.position.y > 3.2, "หิมะในร้านเริ่มเหนือผนัง (สูง 3.2 เมตร)")
		check(ip.emission_box_extents.x <= 6.0 and ip.emission_box_extents.z <= 4.0, "หิมะในร้านปล่อยภายในขอบร้าน")
	w.free()

	# เงย/ก้มกล้อง (GDD 11.2)
	var player_script: GDScript = load("res://scripts/player.gd")
	check(is_equal_approx(player_script.view_pitch_deg(0.0), -20.0), "มุมกล้องเริ่มต้นก้ม 20°")
	var up: float = player_script.tilted(0.0, deg_to_rad(200.0))
	check(is_equal_approx(player_script.view_pitch_deg(up), 35.0), "เงยได้สูงสุด 35°")
	var down: float = player_script.tilted(up, deg_to_rad(-300.0))
	check(is_equal_approx(player_script.view_pitch_deg(down), -40.0), "ก้มได้สุด 40°")
	var small: float = player_script.tilted(0.0, deg_to_rad(10.0))
	check(is_equal_approx(player_script.view_pitch_deg(small), -10.0), "เงยทีละนิดได้ตามที่ลาก")


# ---------- การซื้อชิ้นส่วนผ่าน GameState ----------
func new_game_state() -> Node:
	var gs: Node = load("res://scripts/game_state.gd").new()
	gs.new_game()
	return gs


func test_buying() -> void:
	print("การซื้อชิ้นส่วน")
	var gs: Node = new_game_state()
	check(gs.buy_part("ram_d4_16"), "ซื้อ RAM DDR4 16GB ได้")
	check_eq(gs.money, 30000 - 1400, "เงินลดตามราคาวันนี้ (1,400)")
	check_eq(gs.inventory_count("ram_d4_16"), 1, "คลังเพิ่ม 1")
	check(gs.buy_part("ram_d4_16"), "ซื้อชิ้นเดิมซ้ำได้")
	check_eq(gs.inventory_count("ram_d4_16"), 2, "คลังเพิ่มเป็น 2")

	# ราคาตามตลาดวันนี้
	gs.market.multipliers["ram"] = 1.10
	var before: int = gs.money
	gs.buy_part("ram_d4_16")
	check_eq(before - gs.money, 1540, "ซื้อตามราคาตลาด (ตัวคูณ 1.10 = 1,540)")

	# ระดับ 2 ซื้อไม่ได้จนกว่าจะมีใบตัวแทนรุ่นสูง
	before = gs.money
	check(not gs.can_buy("cpu_a7"), "CPU A7 (ระดับ 2) ยังซื้อไม่ได้")
	check(not gs.buy_part("cpu_a7"), "กดซื้อระดับ 2 ไม่สำเร็จ")
	check_eq(gs.money, before, "ซื้อระดับ 2 ไม่สำเร็จ เงินไม่ลด")
	check_eq(gs.inventory_count("cpu_a7"), 0, "ซื้อระดับ 2 ไม่สำเร็จ คลังไม่เพิ่ม")
	gs.upgrades["dealer_license"] = true
	check(gs.buy_part("cpu_a7"), "มีใบตัวแทนแล้วซื้อระดับ 2 ได้")

	# เงินไม่พอ
	gs.money = 1000
	check(not gs.can_buy("case_std"), "เงิน 1,000 ซื้อเคส 1,200 ไม่ได้")
	check(not gs.buy_part("case_std"), "กดซื้อตอนเงินไม่พอไม่สำเร็จ")
	check_eq(gs.money, 1000, "เงินไม่พอ เงินคงเดิม")
	check_eq(gs.inventory_count("case_std"), 0, "เงินไม่พอ คลังคงเดิม")
	gs.money = 1200
	check(gs.buy_part("case_std"), "เงินพอดีซื้อได้")
	check_eq(gs.money, 0, "เงินเหลือ 0")
	gs.free()


# ---------- โต๊ะประกอบผ่าน GameState ----------
func test_desk_assembly() -> void:
	print("โต๊ะประกอบ")
	var gs: Node = new_game_state()
	for cat: String in BASIC:
		gs.buy_part(BASIC[cat])
	gs.buy_part("cpu_b3")
	check(not gs.set_desk_slot("cpu", "gpu_g1"), "ใส่ชิ้นส่วนผิดหมวดไม่ได้")
	check(not gs.set_desk_slot("gpu", "gpu_g1"), "ใส่ชิ้นที่ไม่มีในคลังไม่ได้")
	for cat: String in BASIC:
		check(gs.set_desk_slot(cat, BASIC[cat]), "ใส่ " + String(BASIC[cat]) + " ลงช่อง")
	check(gs.set_desk_slot("cpu", "cpu_b3"), "เปลี่ยน CPU เป็น B3")

	# ผิด: คลังเท่าเดิม สถิติเพิ่ม
	var inv_before: Dictionary = gs.inventory.duplicate()
	var bad: Dictionary = gs.assemble_desk()
	check(not bool(bad["ok"]), "CPU B3 + MB-A4 ไม่ผ่าน")
	check_eq(bad["errors"], ["CPU B3 ใช้ Socket B แต่เมนบอร์ด MB-A4 เป็น Socket A ใส่ด้วยกันไม่ได้"], "บอกเหตุผล Socket")
	check_eq(gs.inventory, inv_before, "ประกอบผิด คลังเท่าเดิม")
	check_eq(gs.pending_pcs.size(), 0, "ประกอบผิด ไม่มีเครื่องรอวาง")
	check_eq(gs.build_stats["builds_fail"], 1, "สถิติไม่ผ่าน +1")
	check_eq(gs.build_stats["fail_r2"], 1, "สถิติ R2 +1")
	check_eq(gs.desk_build["cpu"], "cpu_b3", "ประกอบผิด ชิ้นส่วนยังอยู่บนโต๊ะ")

	# ถูก: คลังลด เครื่องรอวางเพิ่ม
	gs.set_desk_slot("cpu", "cpu_a3")
	var ok: Dictionary = gs.assemble_desk()
	check(bool(ok["ok"]), "เครื่องพื้นฐานผ่าน")
	check_eq(gs.pending_pcs.size(), 1, "เครื่องรอวาง +1")
	check_eq(gs.inventory_count("cpu_a3"), 0, "CPU A3 ออกจากคลัง")
	check_eq(gs.inventory_count("case_std"), 0, "เคสออกจากคลัง")
	check_eq(gs.inventory_count("cpu_b3"), 1, "CPU B3 ที่ไม่ได้ใช้ยังอยู่ในคลัง")
	check_eq(gs.desk_build.size(), 0, "ประกอบผ่านแล้วโต๊ะว่าง")
	check_eq(gs.build_stats["builds_ok"], 1, "สถิติผ่าน +1")
	check_eq(PCBuild.machine_type(gs.pending_pcs[0]), "เครื่องทำงาน", "ได้เครื่องทำงาน")
	check_eq(gs.fair_price(gs.pending_pcs[0]), 13080, "ราคากลางวันแรก 13,080")

	# ล้างโต๊ะ
	gs.set_desk_slot("cpu", "cpu_b3")
	gs.clear_desk()
	check_eq(gs.desk_build.size(), 0, "ล้างโต๊ะแล้วทุกช่องว่าง")
	check_eq(gs.inventory_count("cpu_b3"), 1, "ล้างโต๊ะไม่เสียชิ้นส่วน")
	gs.free()


func test_tech_info() -> void:
	print("ข้อมูลเทคนิค")
	check_eq(PCBuild.tech_info(parts["mb_a4"]), "Socket A, DDR4", "เมนบอร์ด")
	check_eq(PCBuild.tech_info(parts["cpu_b7"]), "Socket B, 125W", "CPU")
	check_eq(PCBuild.tech_info(parts["ram_d5_16"]), "DDR5", "RAM")
	check_eq(PCBuild.tech_info(parts["gpu_g1"]), "75W", "การ์ดจอ")
	check_eq(PCBuild.tech_info(parts["psu_750"]), "จ่ายไฟ 750W", "PSU")
	check_eq(PCBuild.tech_info(parts["ssd_512"]), "-", "SSD ไม่มีข้อมูลเทคนิค")


# ---------- ชั้นวางและการขาย ----------
func test_shelf_and_sell() -> void:
	print("ชั้นวางและการขาย")
	var gs: Node = new_game_state()
	gs.pending_pcs.append(BASIC.duplicate())
	gs.pending_pcs.append(with_part(BASIC, "gpu", "gpu_g1"))
	check(not gs.place_pc(0, 2), "ช่องที่ 3 ยังไม่ปลดล็อก วางไม่ได้")
	check(gs.place_pc(0, 0), "วางเครื่องบนช่องที่ 1")
	check_eq(gs.pending_pcs.size(), 1, "เครื่องรอวางเหลือ 1")
	check(not gs.place_pc(0, 0), "ช่องที่มีเครื่องแล้ววางซ้ำไม่ได้")
	check_eq(gs.occupied_shelf_slots(), [0], "ช่องที่มีเครื่อง = [0]")
	gs.upgrades["shelf_extra"] = 1
	check(gs.place_pc(0, 2), "อัปเกรดแล้ววางช่องที่ 3 ได้")
	check_eq(gs.pending_pcs.size(), 0, "เครื่องรอวางหมด")

	var offer: int = Customer.make_offer("student", false, gs.fair_price(gs.shelves[0]), gs.rng)
	var before: int = gs.money
	check(gs.sell_pc(0, offer), "ขายเครื่องช่องที่ 1")
	check_eq(gs.money, before + offer, "เงินเพิ่มตามข้อเสนอ")
	check(gs.shelves[0] == null, "ขายแล้วชั้นว่าง")
	check_eq(gs.pcs_sold, 1, "นับเครื่องที่ขาย +1")
	check(not gs.sell_pc(0, offer), "ชั้นว่างขายซ้ำไม่ได้")
	check_eq(gs.money, before + offer, "ขายซ้ำไม่ได้ เงินไม่เพิ่ม")
	check_eq(PCBuild.short_spec(BASIC, parts), "CPU A3, RAM DDR4 16GB, SSD 512GB, PSU 450W", "สเปกย่อ")
	gs.free()


# ---------- จังหวะลูกค้า ----------
func test_customer_flow() -> void:
	print("จังหวะลูกค้า")
	var f: CustomerFlow = CustomerFlow.new()
	var spawned: int = 0
	for i: int in 6000:
		if f.tick_spawn(1.0 / 60.0, 0, false):
			spawned += 1
	check_eq(spawned, 0, "ไม่มีเครื่องบนชั้น 100 วินาที ไม่มีลูกค้ามา")

	var t: float = 0.0
	while not f.tick_spawn(0.1, 1, false) and t < 100.0:
		t += 0.1
	check(absf(t + 0.1 - 6.0) < 0.15, "มีเครื่องบนชั้น ลูกค้ามาใน 6 วินาที")
	check(f.present, "มีลูกค้าในร้าน")
	spawned = 0
	for i: int in 600:
		if f.tick_spawn(0.1, 2, false):
			spawned += 1
	check_eq(spawned, 0, "มีลูกค้าอยู่แล้ว คนต่อไปไม่มา (ทีละคน)")

	# รอ 20 วินาที และหยุดนับตอนเปิดหน้าต่างข้อเสนอ
	f.start_waiting()
	check(not f.tick_wait(19.0), "รอ 19 วินาทียังไม่หมดเวลา")
	f.set_talking(true)
	check(not f.tick_wait(30.0), "เปิดหน้าต่างข้อเสนอ เวลารอหยุดนับ")
	f.set_talking(false)
	check(f.tick_wait(1.0), "ครบ 20 วินาที ลูกค้าเดินกลับ")
	f.customer_left()
	check(not f.present, "ลูกค้าออกจากร้านแล้ว")

	# นับใหม่หลังคนก่อนออก และป้ายร้าน = 3 วินาที
	t = 0.0
	while not f.tick_spawn(0.1, 1, true) and t < 100.0:
		t += 0.1
	check(absf(t + 0.1 - 3.0) < 0.15, "มีป้ายร้าน ลูกค้ามาใน 3 วินาที")

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var ok: bool = true
	for i: int in 200:
		var s: int = CustomerFlow.pick_shelf([1, 3], rng)
		if s != 1 and s != 3:
			ok = false
	check(ok, "ลูกค้าเลือกเฉพาะช่องที่มีเครื่อง")
	check_eq(CustomerFlow.pick_shelf([], rng), -1, "ไม่มีเครื่องบนชั้น = -1")


# ---------- วันและการปิดร้าน ----------
func test_day_cycle() -> void:
	print("วันและการปิดร้าน")
	var gs: Node = new_game_state()
	check_eq(gs.time_left, 240.0, "เริ่มวันมีเวลา 240 วินาที")
	for cat: String in BASIC:
		gs.buy_part(BASIC[cat])   # ใช้เงินซื้อชิ้นส่วน 10,900
	gs.shelves[0] = BASIC.duplicate()
	gs.sell_pc(0, 14000)
	gs.shelves[1] = BASIC.duplicate()
	gs.sell_pc(1, 12000)
	var ev: Dictionary = gs.tick_day(100.0)
	check(not bool(ev["day_over"]), "ผ่านไป 100 วินาทียังไม่หมดวัน")
	check_eq(gs.time_left, 140.0, "เวลาเหลือ 140")
	ev = gs.tick_day(140.0)
	check(bool(ev["day_over"]), "ครบ 240 วินาที หมดวัน")
	var s: Dictionary = gs.end_day()
	check_eq(s["sold"], 2, "สรุป: ขาย 2 เครื่อง")
	check_eq(s["revenue"], 26000, "สรุป: รายรับ 26,000")
	check_eq(s["parts_spent"], 10900, "สรุป: ซื้อชิ้นส่วน 10,900")
	check_eq(s["upgrade_spent"], 0, "สรุป: ซื้ออัปเกรด 0")
	check_eq(s["profit"], 26000 - 10900, "สรุป: กำไรวันนี้ = รายรับ − ชิ้นส่วน − อัปเกรด")
	check_eq(s["money"], 30000 - 10900 + 26000, "สรุป: เงินคงเหลือ")
	check_eq(gs.profit_total, 15100, "กำไรรวมเพิ่มตามกำไรวันนี้")
	check_eq(DaySummary.profit(5000, 3000, 4000), -2000, "กำไรติดลบได้ (ขาดทุน)")

	# ขึ้นวันใหม่: ราคาเปลี่ยน ประวัติไม่เกิน 7 วัน พลังงานยกไป ตัวเลขวันนี้เริ่มใหม่
	var energy_before: float = gs.power.energy
	var before: Dictionary = gs.market.multipliers.duplicate()
	gs.start_new_day()
	check_eq(gs.day, 2, "วัน +1")
	check_eq(gs.time_left, 240.0, "เวลาเริ่มใหม่ 240")
	check_eq(gs.power.energy, energy_before, "พลังงานยกไปวันใหม่ ไม่เติมฟรี")
	check_eq(gs.today["revenue"], 0, "รายรับวันนี้เริ่มที่ 0")
	var changed: bool = false
	for cat: String in Market.CATEGORIES:
		if not is_equal_approx(float(before[cat]), gs.market.get_multiplier(cat)):
			changed = true
	check(changed, "ขึ้นวันใหม่แล้วราคาตลาดเปลี่ยน")
	for i: int in 12:
		gs.start_new_day()
	var hist_ok: bool = true
	for cat: String in Market.CATEGORIES:
		if (gs.market.history[cat] as Array).size() > 7:
			hist_ok = false
	check(hist_ok, "ผ่านไป 13 วัน ประวัติไม่เกิน 7 วัน")
	check_eq(gs.profit_total, 15100, "ขึ้นวันใหม่ไม่เปลี่ยนกำไรรวม")
	gs.free()


# ---------- ไฟดับและคำถาม ----------
func test_blackout_and_quiz() -> void:
	print("ไฟดับและคำถาม")
	var gs: Node = new_game_state()
	gs.tick_day(100.0)
	check(gs.power.energy < 100.0, "พลังงานลดตามเวลาของวัน")
	var ev: Dictionary = gs.tick_day(70.0)
	check(not bool(ev["warning"]), "ยังไม่ต่ำกว่า 20 ไม่เตือน")
	ev = gs.tick_day(25.0)
	check(bool(ev["warning"]), "ลดต่ำกว่า 20 แล้วเตือน")
	ev = gs.tick_day(60.0)
	check(bool(ev["blackout"]), "พลังงานหมด = ไฟดับ (เหตุการณ์ blackout)")
	check(gs.is_blackout(), "สถานะไฟดับ")

	# ไฟดับ: สั่งชิ้นส่วน ประกอบ วางเครื่อง ไม่ได้
	var money_before: int = gs.money
	check(not gs.can_buy("case_std"), "ไฟดับ ซื้อไม่ได้")
	check(not gs.buy_part("case_std"), "ไฟดับ กดซื้อไม่สำเร็จ")
	check_eq(gs.money, money_before, "ไฟดับ เงินไม่ลด")
	for cat: String in BASIC:
		gs.inventory[BASIC[cat]] = 1
		gs.desk_build[cat] = BASIC[cat]
	var r: Dictionary = gs.assemble_desk()
	check(not bool(r["ok"]), "ไฟดับ ประกอบไม่ได้")
	check_eq(r["errors"], ["ไฟดับ ใช้งานไม่ได้"], "ข้อความไฟดับ")
	check_eq(gs.build_stats["builds_ok"] + gs.build_stats["builds_fail"], 0, "ไฟดับ ไม่นับสถิติการประกอบ")
	check_eq(gs.pending_pcs.size(), 0, "ไฟดับ ไม่ได้เครื่อง")
	gs.pending_pcs.append(BASIC.duplicate())
	check(not gs.place_pc(0, 0), "ไฟดับ วางเครื่องไม่ได้")

	# ตอบถูกผ่าน GameState: พลังงาน +20 และ quiz_correct +1 ไฟกลับมา
	var q: Dictionary = gs.quiz.current()
	check(gs.answer_quiz(int(q["answer"])), "ตอบถูก")
	check_eq(gs.power.energy, 20.0, "ตอบถูก พลังงาน +20")
	check_eq(gs.quiz.quiz_correct, 1, "quiz_correct +1")
	check(not gs.is_blackout(), "พลังงานมากกว่า 0 ไฟกลับมา")
	check(gs.buy_part("case_std"), "ไฟกลับมา ซื้อได้อีก")
	check(gs.next_question(), "ไปข้อต่อไปได้")
	var q2: Dictionary = gs.quiz.current()
	check(not gs.answer_quiz((int(q2["answer"]) + 1) % 4), "ตอบผิด")
	check_eq(gs.power.energy, 20.0, "ตอบผิด พลังงานไม่เพิ่ม")
	check_eq(gs.quiz.quiz_wrong, 1, "quiz_wrong +1")
	check(not gs.next_question(), "ตอบผิดแล้วยังไปข้อต่อไปไม่ได้")
	gs.tick_day(5.0)
	check(gs.next_question(), "ผ่านไป 5 วินาทีของวัน ไปข้อต่อไปได้")

	# พลังงานเต็มแล้วไปข้อต่อไปไม่ได้
	gs.power.energy = 95.0
	var q3: Dictionary = gs.quiz.current()
	gs.answer_quiz(int(q3["answer"]))
	check_eq(gs.power.energy, 100.0, "ตอบถูกตอน 95 ได้ 100 ไม่เกิน")
	check(not gs.next_question(), "พลังงานเต็ม ไปข้อต่อไปไม่ได้")
	gs.free()


# ---------- ตัวช่วยของมือถือและพลังงาน ----------
func test_phone_helpers() -> void:
	print("มือถือและแถบพลังงาน")
	var m: Market = Market.new()
	m.history["ram"] = [1.0, 1.1]
	m.multipliers["ram"] = 1.1
	check(absf(m.change_percent("ram") - 10.0) < 0.001, "ราคาขึ้น 10% เทียบเมื่อวาน")
	m.history["cpu"] = [1.0, 0.9]
	m.multipliers["cpu"] = 0.9
	check(absf(m.change_percent("cpu") + 10.0) < 0.001, "ราคาลง 10% เทียบเมื่อวาน")
	check_eq(m.change_percent("gpu"), 0.0, "วันแรกไม่เปลี่ยน")
	check_eq(Market.cheapest_tier1(parts, "cpu"), "cpu_a3", "CPU ระดับ 1 ถูกสุด = CPU A3")
	check_eq(Market.cheapest_tier1(parts, "ram"), "ram_d4_16", "RAM ระดับ 1 ถูกสุด")
	check_eq(Market.cheapest_tier1(parts, "gpu"), "gpu_g1", "การ์ดจอระดับ 1 ถูกสุด")
	var phone: Script = load("res://scripts/phone.gd")
	check_eq(phone.change_text(3.24), "▲ 3.2%", "ลูกศรขึ้น")
	check_eq(phone.change_text(-1.5), "▼ 1.5%", "ลูกศรลง")
	check_eq(phone.change_text(0.0), "– 0.0%", "ไม่เปลี่ยน")
	check_eq(Power.new(51.0).color_level(), "green", "พลังงาน 51 สีเขียว")
	check_eq(Power.new(50.0).color_level(), "yellow", "พลังงาน 50 สีเหลือง")
	check_eq(Power.new(21.0).color_level(), "yellow", "พลังงาน 21 สีเหลือง")
	check_eq(Power.new(20.0).color_level(), "red", "พลังงาน 20 สีแดง")


# ---------- อัปเกรดร้าน (GDD 9) ----------
func test_upgrades() -> void:
	print("อัปเกรดร้าน")
	var gs: Node = new_game_state()
	gs.money = 60000
	gs.end_day()
	check_eq(gs.shelf_count(), 2, "เริ่มมีชั้นวาง 2 ช่อง")
	check_eq(Upgrades.price(gs.upgrades, "shelf"), 8000, "ชั้นวางเพิ่มครั้งที่ 1 ราคา 8,000")
	check_eq(Upgrades.title(gs.upgrades, "shelf"), "ชั้นวางเพิ่ม (ครั้งที่ 1)", "ชื่อปุ่มครั้งที่ 1")
	check(gs.buy_upgrade("shelf"), "ซื้อชั้นวางครั้งที่ 1")
	check_eq(gs.shelf_count(), 3, "ชั้นวาง 2 → 3 ช่อง")
	check_eq(gs.money, 52000, "หักเงิน 8,000")
	check_eq(Upgrades.price(gs.upgrades, "shelf"), 15000, "ชั้นวางเพิ่มครั้งที่ 2 ราคา 15,000")
	check(gs.buy_upgrade("shelf"), "ซื้อชั้นวางครั้งที่ 2")
	check_eq(gs.shelf_count(), 4, "ชั้นวาง 3 → 4 ช่อง")
	check(Upgrades.is_owned(gs.upgrades, "shelf"), "ชั้นวางซื้อครบแล้ว")
	check(not gs.buy_upgrade("shelf"), "ซื้อชั้นวางครั้งที่ 3 ไม่ได้")
	check_eq(gs.money, 37000, "ซื้อไม่สำเร็จ เงินไม่ลด")

	check(not gs.is_part_unlocked("cpu_a7"), "ยังไม่มีใบตัวแทน ซื้อระดับ 2 ไม่ได้")
	check(gs.buy_upgrade("dealer_license"), "ซื้อใบตัวแทนรุ่นสูง 12,000")
	check(gs.is_part_unlocked("cpu_a7"), "มีใบตัวแทนแล้ว ซื้อระดับ 2 ได้")
	check_eq(gs.money, 25000, "หักเงิน 12,000")

	check_eq(CustomerFlow.spawn_interval(bool(gs.upgrades["shop_sign"])), 6.0, "ไม่มีป้าย ลูกค้ามาทุก 6 วินาที")
	check(gs.buy_upgrade("shop_sign"), "ซื้อป้ายร้าน 10,000")
	check_eq(CustomerFlow.spawn_interval(bool(gs.upgrades["shop_sign"])), 3.0, "มีป้าย ลูกค้ามาทุก 3 วินาที")
	check_eq(gs.money, 15000, "หักเงิน 10,000")
	check(Upgrades.is_owned(gs.upgrades, "shop_sign"), "ป้ายร้านซื้อแล้ว")

	# อัปเกรดหักจากกำไรของวันนั้น และกำไรรวม หน้าสรุปอัปเดตทันที
	check_eq(gs.today["upgrade_spent"], 45000, "เงินที่ใช้ซื้ออัปเกรดวันนี้ 45,000")
	check_eq(gs.last_summary["upgrade_spent"], 45000, "หน้าสรุปอัปเดตเงินอัปเกรด")
	check_eq(gs.last_summary["profit"], -45000, "กำไรวันนี้ลดตามอัปเกรด")
	check_eq(gs.last_summary["money"], 15000, "หน้าสรุปอัปเดตเงินคงเหลือ")
	check_eq(gs.profit_total, -45000, "กำไรรวมลดตามอัปเกรด")

	var poor: Node = new_game_state()
	poor.money = 7000
	check(not poor.can_buy_upgrade("shelf"), "เงินไม่พอ ซื้อชั้นวางไม่ได้")
	check(not poor.buy_upgrade("shelf"), "เงินไม่พอ กดซื้อไม่สำเร็จ")
	check_eq(poor.money, 7000, "เงินไม่พอ เงินไม่ลด")
	gs.free()
	poor.free()


# ---------- เซฟ (GDD 12) ----------
func test_save_load() -> void:
	print("เซฟและโหลด")
	var path: String = "user://test_save.json"
	var gs: Node = new_game_state()
	gs.start_new_day()
	gs.start_new_day()
	gs.money = 41230
	gs.inventory = {"cpu_a3": 2, "ram_d4_16": 1}
	gs.shelves[1] = BASIC.duplicate()
	gs.pending_pcs.append(BASIC.duplicate())
	gs.upgrades["shelf_extra"] = 1
	gs.upgrades["dealer_license"] = true
	gs.pcs_sold = 7
	gs.profit_total = 11230
	gs.max_money = 45000
	gs.build_stats["builds_ok"] = 5
	gs.build_stats["fail_r2"] = 3
	gs.power.energy = 37.5
	gs.power.warning_armed = true
	gs.quiz.answer(int(gs.quiz.current()["answer"]))
	gs.quiz.tick(10.0)
	gs.quiz.next(gs.rng)
	gs.quiz.answer((int(gs.quiz.current()["answer"]) + 1) % 4)
	check(gs.save_game(path), "เซฟลงไฟล์ได้")
	check(gs.has_save(path), "มีไฟล์เซฟ")

	var loaded: Node = load("res://scripts/game_state.gd").new()
	loaded.parts = gs.parts
	check(loaded.load_game(path), "โหลดเซฟได้")
	var a: String = JSON.stringify(gs.to_save_dict())
	var b: String = JSON.stringify(loaded.to_save_dict())
	check_eq(b, a, "โหลดแล้วได้ค่าเดิมทุกค่า")
	check_eq(loaded.day, 3, "วันเดิม")
	check_eq(loaded.money, 41230, "เงินเดิม")
	check_eq(loaded.inventory, {"cpu_a3": 2, "ram_d4_16": 1}, "คลังเดิม")
	check_eq(loaded.shelves[1], BASIC, "เครื่องบนชั้นช่องเดิม")
	check_eq(loaded.shelves[0], null, "ช่องว่างยังว่าง")
	check_eq(loaded.pending_pcs.size(), 1, "เครื่องรอวางเดิม")
	check_eq(loaded.market.history["cpu"].size(), 3, "ประวัติตลาดเดิม")
	check(is_equal_approx(loaded.market.get_multiplier("gpu"), gs.market.get_multiplier("gpu")), "ตัวคูณตลาดเดิม")
	check_eq(loaded.shelf_count(), 3, "อัปเกรดเดิม")
	check_eq(loaded.build_stats["fail_r2"], 3, "สถิติการประกอบเดิม")
	check_eq(loaded.power.energy, 37.5, "พลังงานเดิม")
	check_eq(loaded.quiz.order, gs.quiz.order, "ลำดับคำถามเดิม")
	check_eq(loaded.quiz.index, 1, "ข้อถัดไปเดิม")
	check_eq(loaded.quiz.quiz_correct, 1, "ตอบถูกเดิม")
	check_eq(loaded.quiz.quiz_wrong, 1, "ตอบผิดเดิม")
	check_eq(loaded.time_left, 240.0, "เริ่มวันใหม่ตั้งแต่ต้น")
	check_eq(loaded.today["revenue"], 0, "ตัวเลขวันนี้เริ่มใหม่")

	loaded.delete_save(path)
	check(not loaded.has_save(path), "ลบเซฟแล้วไม่มีไฟล์")
	check(not loaded.load_game(path), "ไม่มีเซฟ โหลดไม่ได้")
	check(SaveData.from_json("ไม่ใช่ JSON").is_empty(), "ไฟล์เสีย = ไม่มีข้อมูล")
	check(not loaded.apply_save_dict({}), "ข้อมูลว่าง โหลดไม่ได้")
	gs.free()
	loaded.free()


# ---------- เป้าหมายและจบเกม (GDD 10) ----------
func test_goal() -> void:
	print("เป้าหมายและจบเกม")
	check_eq(DaySummary.game_result(99990, 9), "", "ยังไม่ถึงเป้า ยังไม่ครบ 10 วัน = เล่นต่อ")
	check_eq(DaySummary.game_result(100000, 4), "win", "เงินถึง 100,000 = ชนะ")
	check_eq(DaySummary.game_result(120000, 10), "win", "วันที่ 10 ถึงเป้า = ชนะ")
	check_eq(DaySummary.game_result(80000, 10), "time_up", "ครบ 10 วันไม่ถึงเป้า = สรุปผล")

	var gs: Node = new_game_state()
	gs.money = 100000
	gs.shelves[0] = BASIC.duplicate()
	check(gs.sell_pc(0, 5000), "ขายได้ระหว่างวัน")
	check_eq(gs.money, 105000, "เงินเกินเป้าระหว่างวัน (ยังไม่จบเกม ตรวจตอนจบวัน)")
	var s: Dictionary = gs.end_day()
	check_eq(s["result"], "win", "จบวันที่มีเงิน 105,000 = จบเกมแบบชนะ")
	check_eq(gs.max_money, 105000, "บันทึกเงินสูงสุด")

	var g2: Node = new_game_state()
	for i: int in 9:
		check_eq(g2.end_day()["result"], "", "วันที่ %d ยังเล่นต่อ" % g2.day)
		g2.start_new_day()
	check_eq(g2.day, 10, "ถึงวันที่ 10")
	check_eq(g2.end_day()["result"], "time_up", "จบวันที่ 10 ไม่ถึงเป้า = จบเกม")
	gs.free()
	g2.free()


# ---------- หยุดเกม (GDD 11.4) ----------
func test_pause() -> void:
	print("หยุดเกม")
	var gs: Node = new_game_state()
	gs.tick_day(10.0)
	var t: float = gs.time_left
	var e: float = gs.power.energy
	gs.quiz.answer((int(gs.quiz.current()["answer"]) + 1) % 4)
	var cd: float = gs.quiz.cooldown
	gs.paused = true
	var ev: Dictionary = gs.tick_day(100.0)
	check_eq(gs.time_left, t, "หยุดเกม เวลาของวันไม่ลด")
	check_eq(gs.power.energy, e, "หยุดเกม พลังงานไม่ลด")
	check_eq(gs.quiz.cooldown, cd, "หยุดเกม นับถอยหลังคำถามหยุด")
	check(not bool(ev["day_over"]), "หยุดเกม ไม่หมดวัน")
	gs.paused = false
	gs.tick_day(1.0)
	check(gs.time_left < t, "เล่นต่อ เวลาเดินอีกครั้ง")
	gs.free()


# ---------- หน้าลงชื่อผู้เล่น (GDD 15.2) ----------
func test_player_info() -> void:
	print("หน้าลงชื่อผู้เล่น")
	check(PlayerInfo.valid_room("ปวช.3/1"), "ห้อง ปวช.3/1 ใช้ได้")
	check(PlayerInfo.valid_room("ก"), "ห้อง 1 ตัวใช้ได้")
	check(PlayerInfo.valid_room("12345678901234567890"), "ห้อง 20 ตัวใช้ได้")
	check(not PlayerInfo.valid_room("123456789012345678901"), "ห้อง 21 ตัวใช้ไม่ได้")
	check(not PlayerInfo.valid_room(""), "ห้องว่างใช้ไม่ได้")
	check(not PlayerInfo.valid_room("   "), "ห้องมีแต่ช่องว่างใช้ไม่ได้")
	check(PlayerInfo.valid_student_no("1"), "เลขที่ 1 ใช้ได้")
	check(PlayerInfo.valid_student_no("12"), "เลขที่ 12 ใช้ได้")
	check(PlayerInfo.valid_student_no("99"), "เลขที่ 99 ใช้ได้")
	check(not PlayerInfo.valid_student_no("0"), "เลขที่ 0 ใช้ไม่ได้")
	check(not PlayerInfo.valid_student_no("100"), "เลขที่ 100 ใช้ไม่ได้")
	check(not PlayerInfo.valid_student_no("-5"), "เลขที่ติดลบใช้ไม่ได้")
	check(not PlayerInfo.valid_student_no("1a"), "เลขที่มีตัวอักษรใช้ไม่ได้")
	check(not PlayerInfo.valid_student_no(""), "เลขที่ว่างใช้ไม่ได้")
	check(PlayerInfo.valid_nickname("ต้น"), "ชื่อเล่น ต้น ใช้ได้")
	check(PlayerInfo.valid_nickname("ก".repeat(30)), "ชื่อเล่น 30 ตัวใช้ได้")
	check(not PlayerInfo.valid_nickname("ก".repeat(31)), "ชื่อเล่น 31 ตัวใช้ไม่ได้")
	check(not PlayerInfo.valid_nickname(""), "ชื่อเล่นว่างใช้ไม่ได้")
	check(PlayerInfo.is_valid("ปวช.3/1", "12", "ต้น"), "กรอกครบถูกรูปแบบ = กดเริ่มเล่นได้")
	check(not PlayerInfo.is_valid("ปวช.3/1", "", "ต้น"), "ขาดเลขที่ = กดเริ่มเล่นไม่ได้")
	check_eq(PlayerInfo.make(" ปวช.3/1 ", "07", " ต้น "), {"room": "ปวช.3/1", "student_no": 7, "nickname": "ต้น"}, "ตัดช่องว่างและแปลงเลขที่")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42
	var a: String = PlayerInfo.new_uuid(rng)
	var b: String = PlayerInfo.new_uuid(rng)
	check(PlayerInfo.is_uuid(a), "รหัสรอบเล่นเป็นรูปแบบ UUID")
	check_eq(a.substr(14, 1), "4", "UUID เวอร์ชัน 4")
	check(a != b, "รหัสรอบเล่นแต่ละครั้งไม่ซ้ำ")
	check(not PlayerInfo.is_uuid("abc"), "ข้อความอื่นไม่ใช่ UUID")

	var gs: Node = new_game_state()
	gs.start_session({"room": "ปวช.3/1", "student_no": 12, "nickname": "ต้น"})
	check(PlayerInfo.is_uuid(gs.session_id), "เริ่มเล่นแล้วได้รหัสรอบเล่น")
	check_eq(gs.player["nickname"], "ต้น", "เก็บข้อมูลผู้เล่น")
	gs.add_play_time(5.0)
	gs.paused = true
	gs.add_play_time(100.0)
	check_eq(gs.play_seconds, 5.0, "หยุดเกมไม่นับเวลาเล่น")
	gs.free()


# ---------- ข้อมูลคะแนน 1 แถว (GDD 15.3) ----------
func test_score_row() -> void:
	print("ข้อมูลคะแนน 1 แถว")
	var gs: Node = new_game_state()
	gs.start_session({"room": "ปวช.3/1", "student_no": 12, "nickname": "ต้น"})
	gs.start_new_day()
	gs.money = 45670
	gs.pcs_sold = 6
	gs.profit_total = 15670
	gs.build_stats = {"builds_ok": 8, "builds_fail": 4, "fail_r1": 1, "fail_r2": 2, "fail_r3": 3, "fail_r4": 4}
	gs.quiz.quiz_correct = 9
	gs.quiz.quiz_wrong = 2
	gs.play_seconds = 321.7
	var row: Dictionary = ScoreRow.make(gs.score_state())
	check_eq(row.keys().size(), 20, "มี 20 คอลัมน์")
	var cols_ok: bool = true
	for col: String in ScoreRow.COLUMNS:
		if not row.has(col):
			cols_ok = false
	check(cols_ok, "คอลัมน์ครบตามตาราง scores")
	check(not row.has("id") and not row.has("created_at"), "ไม่ส่ง id และ created_at")
	check_eq(row["session_id"], gs.session_id, "session_id")
	check_eq(row["room"], "ปวช.3/1", "room")
	check_eq(row["student_no"], 12, "student_no")
	check_eq(row["nickname"], "ต้น", "nickname")
	check_eq(row["day"], 2, "day")
	check_eq(row["money"], 45670, "money")
	check_eq(row["pcs_sold"], 6, "pcs_sold")
	check_eq(row["profit_total"], 15670, "profit_total")
	check_eq(row["builds_ok"], 8, "builds_ok")
	check_eq(row["builds_fail"], 4, "builds_fail")
	check_eq(row["fail_r1"], 1, "fail_r1")
	check_eq(row["fail_r2"], 2, "fail_r2")
	check_eq(row["fail_r3"], 3, "fail_r3")
	check_eq(row["fail_r4"], 4, "fail_r4")
	check_eq(row["quiz_correct"], 9, "quiz_correct")
	check_eq(row["quiz_wrong"], 2, "quiz_wrong")
	check_eq(row["finished"], false, "finished = false")
	check_eq(row["won"], false, "won = false")
	check_eq(row["play_seconds"], 321, "play_seconds เป็นจำนวนเต็ม")
	check_eq(row["game_version"], "1.0", "game_version")
	gs.play_seconds = 90000.0
	check_eq(ScoreRow.make(gs.score_state())["play_seconds"], 86400, "เวลาเล่นเกิน 86,400 ส่ง 86,400")

	# จบวันปกติ = 1 แถว / วันที่จบเกม = 2 แถว day เดียวกัน
	var rows: Array = gs.score_rows_for(gs.end_day())
	check_eq(rows.size(), 1, "จบวันปกติส่ง 1 แถว")
	gs.start_new_day()
	gs.money = 100000
	rows = gs.score_rows_for(gs.end_day())
	check_eq(rows.size(), 2, "วันที่จบเกมส่ง 2 แถว")
	check_eq([rows[0]["finished"], rows[0]["won"]], [false, false], "แถวแรก = แถวจบวัน")
	check_eq([rows[1]["finished"], rows[1]["won"]], [true, true], "แถวที่สอง = แถวจบเกม ชนะ")
	check_eq(rows[0]["day"], rows[1]["day"], "ทั้ง 2 แถวใช้ day เดียวกัน")
	var g2: Node = new_game_state()
	g2.day = 10
	rows = g2.score_rows_for(g2.end_day())
	check_eq([rows[1]["finished"], rows[1]["won"]], [true, false], "ครบ 10 วันไม่ถึงเป้า: finished true won false")
	check(OnlineConfig.scores_url().ends_with("/rest/v1/scores"), "ที่อยู่ส่งคะแนน /rest/v1/scores")
	gs.free()
	g2.free()


# ---------- แถวที่ส่งไม่สำเร็จเก็บในเซฟ (GDD 15.4) ----------
func test_pending_scores() -> void:
	print("แถวค้างส่งในเซฟ")
	var path: String = "user://test_pending.json"
	var gs: Node = new_game_state()
	gs.pending_scores = []
	gs.start_session({"room": "ปวช.3/1", "student_no": 12, "nickname": "ต้น"})
	gs.play_seconds = 77.0
	var rows: Array = gs.score_rows_for(gs.end_day())
	gs.pending_scores.append_array(rows)
	check(gs.save_game(path), "เซฟพร้อมแถวค้างส่ง")
	var loaded: Node = load("res://scripts/game_state.gd").new()
	loaded.parts = gs.parts
	check(loaded.load_game(path), "โหลดเซฟได้")
	check_eq(loaded.pending_scores.size(), 1, "แถวค้างส่งกลับมาครบ")
	check_eq(loaded.pending_scores[0], rows[0], "แถวค้างส่งได้ค่าเดิมทุกคอลัมน์ (ชนิดตรง)")
	check_eq(typeof(loaded.pending_scores[0]["money"]), TYPE_INT, "ตัวเลขกลับมาเป็นจำนวนเต็ม")
	check_eq(loaded.player, gs.player, "ข้อมูลผู้เล่นอยู่ในเซฟ (เล่นต่อไม่ต้องลงชื่อใหม่)")
	check_eq(loaded.session_id, gs.session_id, "รหัสรอบเล่นอยู่ในเซฟ")
	check_eq(loaded.play_seconds, 77.0, "เวลาเล่นอยู่ในเซฟ")

	# เริ่มเกมใหม่ไม่ล้างแถวค้างส่ง / เขียนเฉพาะแถวค้างส่งลงเซฟเดิม
	loaded.start_session({"room": "ม.6/2", "student_no": 3, "nickname": "บี"})
	check_eq(loaded.pending_scores.size(), 1, "เริ่มเกมใหม่ แถวค้างส่งยังอยู่")
	loaded.pending_scores.clear()
	loaded.write_pending_to_save(path)
	var again: Node = load("res://scripts/game_state.gd").new()
	again.parts = gs.parts
	again.load_game(path)
	check_eq(again.pending_scores.size(), 0, "ส่งสำเร็จแล้ว เซฟไม่มีแถวค้าง")
	check_eq(again.session_id, gs.session_id, "เขียนแถวค้างส่งไม่เปลี่ยนส่วนอื่นของเซฟ")
	again.pending_scores = []
	again.load_pending_from_save(path)
	check_eq(again.pending_scores.size(), 0, "อ่านแถวค้างจากเซฟตอนเปิดเกม")
	gs.delete_save(path)
	gs.free()
	loaded.free()
	again.free()


# ---------- เสียง (GDD 17) ----------
func test_sound() -> void:
	print("เสียง")
	var snd: Script = load("res://scripts/sound.gd")
	# ทุกไฟล์ในตาราง 17.1 โหลดได้ (25 ไฟล์)
	var paths: Array[String] = [snd.MUSIC_PATH, snd.AMBIENCE_PATH]
	for n: String in snd.SFX_NAMES:
		paths.append(snd.sfx_path(n))
	for i: int in snd.FOOTSTEP_COUNT:
		paths.append(snd.footstep_path(i))
	check_eq(paths.size(), 25, "รายการเสียงครบ 25 ไฟล์")
	var all_ok: bool = true
	for p: String in paths:
		if not ResourceLoader.exists(p) or not (load(p) is AudioStream):
			all_ok = false
			print("    โหลดไม่ได้: ", p)
	check(all_ok, "ทุกไฟล์เสียงโหลดได้")
	check(load(snd.MUSIC_PATH) is AudioStreamOggVorbis, "เพลงเป็น .ogg (ตั้งให้วนได้)")

	var s: Node = snd.new()
	root.add_child(s)
	check(AudioServer.get_bus_index("Music") >= 0, "มี bus Music")
	check(AudioServer.get_bus_index("Ambience") >= 0, "มี bus Ambience")
	check(AudioServer.get_bus_index("SFX") >= 0, "มี bus SFX")
	check(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")) > AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Ambience")) - 0.01 \
		and AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX")) > AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")),
		"เพลงและเสียงลมเบากว่าเอฟเฟกต์")
	s.play_sfx("ไม่มีเสียงนี้")
	s.play_sfx("")
	check(true, "play_sfx ชื่อที่ไม่มีอยู่ไม่ error")
	check(s._load("res://Game-Asset/Sound/sfx/no_such_file.ogg") == null, "ไฟล์เสียงหาย = เงียบ (null)")
	s.play_footstep()
	s.play_music()
	s.play_ambience()
	s.set_blackout(true)
	s.set_blackout(false)
	var master: int = AudioServer.get_bus_index("Master")
	s.set_sound_on(false)
	check(AudioServer.is_bus_mute(master), "ปิดเสียงแล้ว bus Master ถูก mute")
	s.set_sound_on(true)
	check(not AudioServer.is_bus_mute(master), "เปิดเสียงแล้ว bus Master ไม่ mute")
	check_eq(snd.button_text(true), "เสียง: เปิด", "ข้อความปุ่มตอนเปิด")
	check_eq(snd.button_text(false), "เสียง: ปิด", "ข้อความปุ่มตอนปิด")
	s.queue_free()

	# ค่าเปิด/ปิดเสียงอยู่ในเซฟ
	var path: String = "user://test_sound.json"
	var gs: Node = new_game_state()
	gs.sound_on = false
	gs.save_game(path)
	var loaded: Node = load("res://scripts/game_state.gd").new()
	loaded.parts = gs.parts
	loaded.load_game(path)
	check_eq(loaded.sound_on, false, "ปิดเสียงแล้วค่านี้อยู่ในเซฟ")
	loaded.sound_on = true
	loaded.write_settings_to_save(path)
	var again: Node = load("res://scripts/game_state.gd").new()
	again.load_settings_from_save(path)
	check_eq(again.sound_on, true, "กดปุ่มเสียงแล้วเขียนค่าลงเซฟเดิม")
	gs.new_game()
	gs.sound_on = false
	gs.new_game()
	check_eq(gs.sound_on, false, "เริ่มเกมใหม่ไม่ล้างการตั้งค่าเสียง")
	gs.delete_save(path)
	gs.free()
	loaded.free()
	again.free()


# ---------- ดาวน์โหลดคะแนน CSV (GDD 15.5.1) ----------
func test_score_csv() -> void:
	print("ไฟล์ CSV คะแนนนักเรียน")
	var path: String = "user://test_csv_save.json"
	var gs: Node = new_game_state()
	gs.start_session({"room": "ปวช.3/1", "student_no": 12, "nickname": "ต้น"})
	check_eq(gs.score_history.size(), 0, "เริ่มรอบเล่นใหม่ ยังไม่มีแถว")
	gs.record_score_rows(gs.score_rows_for(gs.end_day()))
	check_eq(gs.score_history.size(), 1, "จบวัน 1 เก็บ 1 แถว")
	gs.start_new_day()
	gs.money = 120000
	var end_rows: Array = gs.score_rows_for(gs.end_day())
	gs.record_score_rows(end_rows)
	check_eq(gs.score_history.size(), 3, "วันที่จบเกมเก็บเพิ่ม 2 แถว (จบวัน + จบเกม)")
	check(bool(gs.score_history[2]["finished"]) and bool(gs.score_history[2]["won"]), "แถวสุดท้ายคือแถวจบเกมแบบชนะ")

	var csv: String = ScoreCsv.make(gs.score_history)
	check_eq(csv.to_utf8_buffer().slice(0, 3).hex_encode(), "efbbbf", "ไฟล์ขึ้นต้นด้วยไบต์ BOM EF BB BF (Excel อ่านไทยได้)")
	var lines: PackedStringArray = csv.trim_prefix(ScoreCsv.BOM).strip_edges().split("\r\n")
	check_eq(lines.size(), 4, "หัวตาราง 1 บรรทัด + 3 แถว")
	check_eq(lines[0], ",".join(PackedStringArray(ScoreRow.COLUMNS)), "หัวตารางตรงกับคอลัมน์ GDD 15.3 ตามลำดับ")
	var first: PackedStringArray = lines[1].split(",")
	check_eq(first.size(), ScoreRow.COLUMNS.size(), "แถวมีครบ 20 ช่อง")
	check_eq(first[1], "ปวช.3/1", "ช่องห้อง")
	check_eq(first[2], "12", "ช่องเลขที่")
	check_eq(first[3], "ต้น", "ช่องชื่อเล่น")
	check_eq(first[4], "1", "ช่องวัน")
	check_eq(first[16], "false", "finished เป็น false")
	check_eq(lines[3].split(",")[17], "true", "แถวจบเกม won เป็น true")
	check_eq(ScoreCsv.make([]).trim_prefix(ScoreCsv.BOM).strip_edges(), lines[0], "ไม่มีแถว ได้แค่หัวตาราง")

	# ข้อความพิเศษ
	check_eq(ScoreCsv.cell("ต้น, เอ"), "\"ต้น, เอ\"", "มีจุลภาค ใส่ในเครื่องหมายคำพูด")
	check_eq(ScoreCsv.cell("a\"b"), "\"a\"\"b\"", "มีเครื่องหมายคำพูด ใส่ซ้ำ 2 ตัว")
	check_eq(ScoreCsv.cell("=1+1"), "'=1+1", "ขึ้นต้นด้วย = เติม ' กันเป็นสูตร")
	check_eq(ScoreCsv.cell("-5"), "'-5", "ข้อความขึ้นต้นด้วย - เติม '")
	check_eq(ScoreCsv.cell(-5), "-5", "ตัวเลขติดลบไม่เติม '")
	check_eq(ScoreCsv.cell(true), "true", "true/false")

	# ชื่อไฟล์
	check_eq(ScoreCsv.file_name({"room": "ปวช.3/1", "student_no": 12, "nickname": "ต้น"}),
		"คะแนน_ปวช.3-1_12_ต้น.csv", "ชื่อไฟล์เปลี่ยน / เป็น -")
	check_eq(ScoreCsv.file_name({"room": "a:b", "student_no": 3, "nickname": "x?y*"}),
		"คะแนน_a-b_3_x-y-.csv", "ตัวอักษรต้องห้ามในชื่อไฟล์เปลี่ยนเป็น -")

	# เก็บในเซฟ / เริ่มเกมใหม่ล้าง
	check(gs.save_game(path), "เซฟพร้อมประวัติคะแนน")
	var loaded: Node = load("res://scripts/game_state.gd").new()
	loaded.parts = gs.parts
	check(loaded.load_game(path), "โหลดเซฟได้")
	check_eq(loaded.score_history, gs.score_history, "ประวัติคะแนนกลับมาครบ ค่าตรงทุกช่อง")
	loaded.start_session({"room": "ม.6/2", "student_no": 3, "nickname": "บี"})
	check_eq(loaded.score_history.size(), 0, "เริ่มเกมใหม่ ล้างประวัติคะแนน")
	gs.delete_save(path)
	gs.free()
	loaded.free()


# ---------- เมืองหิมะวันคริสต์มาส (GDD 11.1.2) ----------
func test_snow_town() -> void:
	print("เมืองหิมะวันคริสต์มาส")
	# รถไฟ: วิ่ง 6 ม./วินาที รอ 4 วินาที วนรอบ
	var a: Vector3 = Vector3(-40, 0, 17.5)
	var b: Vector3 = Vector3(40, 0, 17.5)
	check(is_equal_approx(TrainPath.cycle_seconds(80.0), 80.0 / 6.0 + 4.0), "1 รอบ = วิ่ง 80/6 วินาที + รอ 4 วินาที")
	check_eq(TrainPath.position_at(0.0, a, b), a, "เริ่มที่ต้นทาง")
	check((TrainPath.position_at(80.0 / 12.0, a, b) as Vector3).is_equal_approx(Vector3(0, 0, 17.5)), "ครึ่งทางอยู่ตรงกลาง")
	check(TrainPath.position_at(80.0 / 6.0 + 1.0, a, b) == null, "ถึงปลายทางแล้วหายไป (ช่วงรอ)")
	check_eq(TrainPath.position_at(TrainPath.cycle_seconds(80.0), a, b), a, "ครบรอบแล้วเริ่มใหม่ที่ต้นทาง")
	check(TrainPath.position_at(1.0, a, a) == null, "รางยาว 0 ไม่แสดงรถไฟ")

	# มาร์กเกอร์ตาม GDD
	var town: Node3D = (load("res://scenes/world/snow_town.tscn") as PackedScene).instantiate()
	var groups: Dictionary = {"Houses": 8, "Pines": 12, "Snowmen": 3, "Lamps": 5, "Garlands": 3}
	for g: String in groups:
		var n: Node = town.get_node_or_null(g)
		check(n != null and n.get_child_count() == int(groups[g]), "กลุ่ม %s มี %d มาร์กเกอร์" % [g, groups[g]])
	var singles: Dictionary = {
		"XmasTree": Vector3(0, 0, 12), "StreetStart": Vector3(-35, 0, 8), "StreetEnd": Vector3(35, 0, 8),
		"PathStart": Vector3(4.25, 0, 4), "PathEnd": Vector3(4.25, 0, 8),
		"TownMin": Vector3(-36, 0, -14), "TownMax": Vector3(36, 0, 15),
		"TrainStart": a, "TrainEnd": b, "ShopXmasTree": Vector3(-4.85, 0, 2.9),
	}
	for k: String in singles:
		var m: Node = town.get_node_or_null(k)
		check(m is Marker3D and (m as Node3D).position.is_equal_approx(singles[k]), "มาร์กเกอร์ %s อยู่ที่ %s" % [k, str(singles[k])])
	for g: Node in town.get_node("Garlands").get_children():
		check(g.get_node_or_null("End") is Marker3D, "%s มีมาร์กเกอร์ปลาย End" % g.name)

	# สร้างเมือง: กล่องชนเป็น BoxShape3D ทั้งหมด หลอดไฟวาดรวมชุดเดียว
	town.call("build")
	var shapes: Array[Node] = town.find_children("*", "CollisionShape3D", true, false)
	var all_box: bool = not shapes.is_empty()
	for s: Node in shapes:
		if not ((s as CollisionShape3D).shape is BoxShape3D):
			all_box = false
	check(all_box, "กล่องชนในเมืองเป็น BoxShape3D ทั้งหมด")
	var bulbs: MultiMeshInstance3D = town.get("bulbs_node")
	check(bulbs != null and bulbs.multimesh.instance_count == (town.get("bulb_positions") as Array).size(), "หลอดไฟทุกดวงอยู่ใน MultiMesh ชุดเดียว")
	check(bulbs != null and bulbs.multimesh.instance_count > 200, "มีไฟประดับมากกว่า 200 ดวง")
	check(town.find_children("*", "OmniLight3D", true, false).is_empty() and town.find_children("*", "SpotLight3D", true, false).is_empty(), "ไม่มีไฟจริงเพิ่ม (เว็บลื่น)")
	var tr: Node3D = town.get("train")
	check(tr != null and tr.visible and tr.position.is_equal_approx(a), "รถไฟเริ่มที่ TrainStart")
	check(tr != null and tr.find_children("*", "CollisionShape3D", true, false).is_empty(), "รถไฟไม่มีกล่องชน")
	var before: int = bulbs.multimesh.instance_count if bulbs != null else 0
	town.call("build")
	check_eq(bulbs.multimesh.instance_count if bulbs != null else -1, before, "เรียกสร้างซ้ำไม่สร้างของซ้ำ")
	town.free()

	# ช่องประตูร้าน: กล่องชนผนังหน้าไม่ปิดช่อง x 3.5–5.0 ที่ความสูงคน
	var w: Node3D = (load("res://scenes/world/shop_world.tscn") as PackedScene).instantiate()
	var blocked: bool = false
	for s: Node in w.get_node("RoomCollision").get_children():
		var cs: CollisionShape3D = s
		var half: Vector3 = (cs.shape as BoxShape3D).size * 0.5
		for x: float in [3.6, 4.25, 4.9]:
			for y: float in [0.3, 1.0, 1.8]:
				var p: Vector3 = Vector3(x, y, 3.9) - cs.position
				if absf(p.x) < half.x and absf(p.y) < half.y and absf(p.z) < half.z:
					blocked = true
	check(not blocked, "ช่องประตูร้านเดินผ่านได้")
	check(w.get_node_or_null("SnowTown") != null, "ฉากโลกมีเมืองหิมะ SnowTown")
	w.free()


# ---------- เลือกตัวละครผู้เล่น (GDD 15.2) ----------
func test_player_skins() -> void:
	print("เลือกตัวละครผู้เล่น")
	check_eq(PlayerSkins.IDS.size(), 5, "มีตัวละคร 5 ตัว")
	check_eq(PlayerSkins.DEFAULT, "default", "ค่าเริ่มต้นเป็นช่างคอม")
	var names: Dictionary = {"default": "ช่างคอม", "dino": "ไดโนเสาร์", "miner": "นักขุดแร่", "hero": "ฮีโร่แดง", "santa": "ซานต้า"}
	var paths: Dictionary = {
		"default": "res://Game-Asset/Model/characters/player.glb",
		"dino": "res://Game-Asset/newModel/GreenDinosaur.glb",
		"miner": "res://Game-Asset/newModel/MinerMan.glb",
		"hero": "res://Game-Asset/newModel/SpiderBoy.glb",
		"santa": "res://Game-Asset/Model/characters/player.glb",
	}
	for id: String in names:
		check_eq(PlayerSkins.display_name(id), names[id], "ชื่อบนปุ่ม %s" % id)
		check_eq(PlayerSkins.model_path(id), paths[id], "โมเดลของ %s" % id)
		check(ResourceLoader.exists(paths[id]), "ไฟล์โมเดล %s มีอยู่" % paths[id])
		var m: Node = (load(paths[id]) as PackedScene).instantiate()
		var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		check(ap != null and ap.has_animation("idle") and ap.has_animation("walk"), "%s มีท่า idle และ walk" % id)
		m.free()
	check_eq(PlayerSkins.or_default("alien"), "default", "รหัสไม่รู้จัก → ช่างคอม")
	check_eq(PlayerSkins.or_default(5), "default", "ไม่ใช่ข้อความ → ช่างคอม")
	check_eq(PlayerSkins.model_path("alien"), paths["default"], "รหัสไม่รู้จักใช้โมเดลช่างคอม")

	# GameState: เก็บตัวละคร ไม่ส่งให้ครู เซฟ/โหลดได้
	var gs: Node = root.get_node("GameState")
	gs.start_session(PlayerInfo.make("ปวช.3/1", "12", "ต้น").merged({"skin": "hero"}))
	check_eq(gs.player_skin, "hero", "เริ่มเล่นด้วยตัวละครที่เลือก")
	check(not gs.player.has("skin"), "ข้อมูลผู้เล่นที่ส่งครูไม่มีตัวละคร")
	var leaked: bool = false
	for r: Variant in gs.score_rows_for({"result": "win"}):
		if r is Dictionary and ((r as Dictionary).has("skin") or (r as Dictionary).has("player_skin")):
			leaked = true
	check(not leaked, "แถวคะแนนไม่มีคอลัมน์ตัวละคร")
	var d: Dictionary = gs.to_save_dict()
	check_eq(d.get("player_skin"), "hero", "เซฟเก็บตัวละคร")
	gs.new_game()
	check_eq(gs.player_skin, "default", "เริ่มเกมใหม่กลับเป็นช่างคอม")
	gs.apply_save_dict(d)
	check_eq(gs.player_skin, "hero", "เล่นต่อได้ตัวละครเดิม")
	d["player_skin"] = "alien"
	gs.apply_save_dict(d)
	check_eq(gs.player_skin, "default", "เซฟมีรหัสแปลก → ช่างคอม")
	d.erase("player_skin")
	gs.apply_save_dict(d)
	check_eq(gs.player_skin, "default", "เซฟเก่าไม่มีตัวละคร → ช่างคอม")
	gs.start_session(PlayerInfo.make("ปวช.3/1", "12", "ต้น"))
	check_eq(gs.player_skin, "default", "ไม่ได้เลือก → ช่างคอม")
	gs.new_game()

	# ผู้เล่นเปลี่ยนโมเดลได้ ท่าเดินยังทำงาน
	var p: CharacterBody3D = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	root.add_child(p)
	p.call("set_skin", "dino")
	var model: Node3D = p.get_node("Visual/Model")
	check(model != null and model.scene_file_path == paths["dino"], "ผู้เล่นเปลี่ยนเป็นโมเดลไดโนเสาร์")
	check_eq(p.get_node("Visual").get_child_count(), 1, "โมเดลเก่าถูกเอาออก")
	var ap2: AnimationPlayer = p.get("_anim")
	check(ap2 != null and ap2.current_animation == "idle", "โมเดลใหม่เล่นท่า idle")
	# ซานต้า: โมเดลช่างคอม + ชุดซานต้าติดกับส่วนของโมเดล
	p.call("set_skin", "santa")
	var sm: Node3D = p.get_node("Visual/Model")
	check(sm.scene_file_path == paths["default"] and p.get("skin") == "santa", "ซานต้าใช้โมเดลช่างคอม")
	check(sm.find_child("SantaOutfit", true, false) != null, "ซานต้าใส่ชุด (หมวก เครา เสื้อคลุม)")
	var arm: Node = sm.find_child("arm_L", true, false)
	check(arm != null and arm.get_child_count() >= 2, "แขนเสื้อติดกับแขนจึงขยับตามท่าเดิน")
	check(sm.find_children("*", "CollisionShape3D", true, false).is_empty(), "ชุดซานต้าไม่มีกล่องชน")
	check_eq(PlayerSkins.outfit("santa"), "santa", "ซานต้ามีชุดสวมทับ")
	check_eq(PlayerSkins.outfit("default"), "", "ช่างคอมไม่มีชุดสวมทับ")
	p.call("set_skin", "default")
	check((p.get_node("Visual/Model") as Node).find_child("SantaOutfit", true, false) == null, "กลับเป็นช่างคอมแล้วถอดชุด")
	p.call("set_skin", "alien")
	check_eq((p.get_node("Visual/Model") as Node).scene_file_path, paths["default"], "รหัสแปลก → กลับเป็นช่างคอม")
	p.free()

	# หน้าลงชื่อ: ปุ่มเลือก 4 ตัว ค่าเริ่มต้นช่างคอม ส่งตัวที่เลือกไปด้วย
	var sw: CanvasLayer = (load("res://scenes/ui/signin_window.tscn") as PackedScene).instantiate()
	root.add_child(sw)
	if (sw.get("skin_buttons") as Dictionary).is_empty():
		sw.call("_ready")
	check_eq((sw.get("skin_buttons") as Dictionary).size(), 5, "หน้าลงชื่อมีปุ่มตัวละคร 5 ปุ่ม")
	check_eq(sw.get("skin"), "default", "หน้าลงชื่อเริ่มที่ช่างคอม")
	var got: Array = []
	sw.confirmed.connect(func(info: Dictionary) -> void: got.append(info))
	sw.fill("ปวช.3/1", "12", "ต้น")
	sw.select_skin("miner")
	check(((sw.get("skin_buttons") as Dictionary)["miner"] as Button).button_pressed, "ปุ่มนักขุดแร่ถูกกดอยู่")
	check(not ((sw.get("skin_buttons") as Dictionary)["default"] as Button).button_pressed, "เลือกได้ทีละตัว")
	sw.confirm()
	check(got.size() == 1 and (got[0] as Dictionary).get("skin") == "miner", "กดเริ่มเล่นส่งตัวละครที่เลือก")
	sw.free()


# ---------- ตลาดนัดคริสต์มาสกลางคืน หมู่บ้านซานต้า ผู้คน (GDD 11.1.3) ----------
func test_night_market() -> void:
	print("ตลาดนัดคริสต์มาสกลางคืน")
	# ฟ้ามืดตามเวลา: 0 ช่วงแรก เริ่มมืดที่ 35% ของวัน มืดสุดตอนหมดเวลา
	check_eq(Dusk.amount(240.0, 240.0), 0.0, "ต้นวันยังสว่าง")
	check_eq(Dusk.amount(240.0 * 0.66, 240.0), 0.0, "ผ่านไป 34% ยังไม่มืด")
	check(Dusk.amount(120.0, 240.0) > 0.0 and Dusk.amount(120.0, 240.0) < 1.0, "กลางวันเริ่มมืดบางส่วน")
	check(Dusk.amount(60.0, 240.0) > Dusk.amount(120.0, 240.0), "ยิ่งใกล้หมดเวลายิ่งมืด")
	check_eq(Dusk.amount(0.0, 240.0), 1.0, "หมดเวลามืดสุด")
	check_eq(Dusk.amount(-5.0, 240.0), 1.0, "เวลาติดลบไม่เกิน 1")
	check_eq(Dusk.amount(10.0, 0.0), 0.0, "ความยาววัน 0 ไม่มืด")
	check(is_equal_approx(Dusk.sun_factor(1.0), 0.55) and is_equal_approx(Dusk.ambient_factor(1.0), 0.7), "มืดสุด: แดด 55% แสงรอบตัว 70%")
	check(Dusk.sky_top(1.0).is_equal_approx(Color("2A2C5C")) and Dusk.sky_horizon(1.0).is_equal_approx(Color("8C73A0")), "สีฟ้ากลางคืนตาม GDD")
	check(Dusk.sky_top(0.0).is_equal_approx(Dusk.SKY_TOP_DAY), "กลางวันใช้สีฟ้าเดิม")

	# แสงของฉากโลก: มืดตามเวลา + ไฟดับคูณเพิ่ม
	var w: Node3D = (load("res://scenes/world/shop_world.tscn") as PackedScene).instantiate()
	var sun: DirectionalLight3D = w.get_node("Sun")
	var env: Environment = (w.get_node("WorldEnvironment") as WorldEnvironment).environment
	var sun0: float = sun.light_energy
	var amb0: float = env.ambient_light_energy
	w.set_dusk(1.0)
	check(is_equal_approx(sun.light_energy, sun0 * 0.55), "ฉากโลก: มืดสุดแดดเหลือ 55%")
	check(is_equal_approx(env.ambient_light_energy, amb0 * 0.7), "ฉากโลก: มืดสุดแสงรอบตัวเหลือ 70%")
	check((env.sky.sky_material as ProceduralSkyMaterial).sky_top_color.is_equal_approx(Color("2A2C5C")), "ฉากโลก: ฟ้ากลางคืน")
	w.set_blackout(true)
	check(is_equal_approx(sun.light_energy, sun0 * 0.55 * 0.3), "ไฟดับตอนมืด: คูณกันเพิ่ม")
	w.set_blackout(false)
	w.set_dusk(0.0)
	check(is_equal_approx(sun.light_energy, sun0) and is_equal_approx(env.ambient_light_energy, amb0), "วันใหม่กลับสว่างเหมือนเดิม")

	# เส้นทางคนเดิน
	var sq: Array = [Vector3(0, 0, 0), Vector3(4, 0, 0), Vector3(4, 0, 2), Vector3(0, 0, 2)]
	check(is_equal_approx(WalkRoute.length(sq), 12.0), "ความยาวรอบเส้นทาง (รวมช่วงกลับจุดแรก)")
	check(WalkRoute.position_at(sq, 2.0).is_equal_approx(Vector3(2, 0, 0)), "เดิน 2 เมตรอยู่กลางช่วงแรก")
	check(WalkRoute.position_at(sq, 5.0).is_equal_approx(Vector3(4, 0, 1)), "เลี้ยวเข้าช่วงที่ 2")
	check(WalkRoute.position_at(sq, 13.0).is_equal_approx(Vector3(1, 0, 0)), "ครบรอบแล้ววนต่อ")
	check(WalkRoute.position_at(sq, -1.0).is_equal_approx(Vector3(0, 0, 1)), "ระยะติดลบวนย้อน")
	check(is_equal_approx(WalkRoute.heading_at(sq, 1.0), atan2(1.0, 0.0)), "หันไปทาง +x ในช่วงแรก")
	check(is_equal_approx(WalkRoute.heading_at(sq, 5.0), 0.0), "หันไปทาง +z ในช่วงที่ 2")
	check(is_equal_approx(WalkRoute.start_offset(sq, 1, 3), 4.0), "3 คนเริ่มห่างกันเท่า ๆ กัน")
	check_eq(WalkRoute.length([Vector3.ZERO]), 0.0, "จุดเดียวไม่มีเส้นทาง")
	check(is_equal_approx(WalkRoute.SPEED, 1.2), "เดิน 1.2 เมตร/วินาที")

	# มาร์กเกอร์ตาม GDD
	var town: Node3D = w.get_node("SnowTown")
	var stall_x: Array[float] = [-7.4, -3.4, 3.4, 6.4, 22.0, 25.2]
	var stalls: Node = town.get_node_or_null("Stalls")
	check(stalls != null and stalls.get_child_count() == 6, "ซุ้มขายของ 6 ซุ้ม")
	if stalls != null:
		for i: int in mini(stalls.get_child_count(), 6):
			var s: Node3D = stalls.get_child(i)
			check(s.position.is_equal_approx(Vector3(stall_x[i], 0, 10.8)) and is_equal_approx(absf(s.rotation_degrees.y), 180.0), "%s อยู่ที่ x %s หันเข้าถนน" % [s.name, stall_x[i]])
	var singles: Dictionary = {
		"IceRink": Vector3(28, 0, 0), "Carousel": Vector3(28, 0, -9.5), "ToyFactory": Vector3(-28, 0, -8.5),
		"SantaSleigh": Vector3(-30, 0, 1.5), "GiftPile": Vector3(-21.5, 0, -6), "SantaMailbox": Vector3(-22, 0, 6),
		"ElfHouses/ElfHouse1": Vector3(-31, 0, 12), "ElfHouses/ElfHouse2": Vector3(-25, 0, 12),
	}
	for k: String in singles:
		var m: Node = town.get_node_or_null(k)
		check(m is Marker3D and (m as Node3D).position.is_equal_approx(singles[k]), "มาร์กเกอร์ %s อยู่ที่ %s" % [k, str(singles[k])])
	for r: String in ["Route1", "Route2", "Route3"]:
		check((town.call("route_points", r) as Array).size() >= 4, "เส้นทาง %s มีจุดอย่างน้อย 4 จุด" % r)

	# สร้างเมือง
	town.call("build")
	check_eq((town.get("people") as Array).size(), 6, "คนเดินถนน 6 คน")
	var people_ok: bool = true
	for p: Dictionary in town.get("people"):
		var n: Node3D = p["node"]
		if not n.find_children("*", "CollisionShape3D", true, false).is_empty():
			people_ok = false
		var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap == null or ap.current_animation != "walk":
			people_ok = false
	check(people_ok, "คนเดินถนนเล่นท่า walk และไม่มีกล่องชน")
	check_eq((town.get("sliders") as Array).size(), 3, "ตุ๊กตาหิมะไถลในลาน 3 ตัว")
	var slide_ok: bool = true
	for s: Node3D in town.get("sliders"):
		if not s.find_children("*", "CollisionShape3D", true, false).is_empty():
			slide_ok = false
		if absf(s.position.x) > 5.5 or absf(s.position.z) > 3.5:
			slide_ok = false
	check(slide_ok, "ตุ๊กตาหิมะไถลอยู่ในลาน และไม่มีกล่องชน")
	var spinner: Node3D = town.get("carousel_spinner")
	check(spinner != null and (town.get("carousel_horses") as Array).size() == 6, "ม้าหมุนมีม้า 6 ตัว")
	var p0: Vector3 = (town.get("people")[0]["node"] as Node3D).position
	var r0: float = spinner.rotation.y if spinner != null else 0.0
	town.call("_process", 1.0)
	check(not (town.get("people")[0]["node"] as Node3D).position.is_equal_approx(p0), "คนเดินถนนขยับตามเวลา")
	check(spinner != null and is_equal_approx(spinner.rotation.y - r0, 0.3), "ม้าหมุนหมุน 0.3 เรเดียน/วินาที")
	var shapes: Array[Node] = town.find_children("*", "CollisionShape3D", true, false)
	var all_box: bool = true
	for s: Node in shapes:
		if not ((s as CollisionShape3D).shape is BoxShape3D):
			all_box = false
	check(all_box, "กล่องชนทั้งเมือง (รวมส่วนใหม่) เป็น BoxShape3D")
	var labels: Array[Node] = town.find_children("*", "Label3D", true, false)
	var font_ok: bool = labels.size() >= 8
	for l: Node in labels:
		if (l as Label3D).font == null or not (l as Label3D).font.resource_path.begins_with("res://Game-Asset/Font/"):
			font_ok = false
	check(font_ok, "ป้าย Label3D ทุกป้ายใช้ฟอนต์ไทยของโปรเจกต์")
	check(town.find_children("*", "OmniLight3D", true, false).is_empty(), "ไม่มีไฟจริงเพิ่ม")
	# หิมะทั้งหมดไม่เกิน 1,350 เกล็ด
	var flakes: int = 0
	for n: String in ["Snowfall", "SnowfallInside", "SnowTown/SnowfallWest", "SnowTown/SnowfallEast"]:
		var cp: CPUParticles3D = w.get_node_or_null(n) as CPUParticles3D
		check(cp != null, "มีหิมะ %s" % n)
		if cp != null:
			flakes += cp.amount
	check(flakes <= 1350, "เกล็ดหิมะรวม %d ไม่เกิน 1,350" % flakes)
	w.free()


# ---------- ซานต้าบินผ่านฟ้า และดาว (GDD 11.1.3) ----------
func test_santa_and_stars() -> void:
	print("ซานต้าบินและดาว")
	# ตำแหน่งตามเวลา: ใช้ TrainPath แต่ความเร็ว 8 รอ 12 วินาที
	var a: Vector3 = Vector3(-60, 11, -6)
	var b: Vector3 = Vector3(60, 11, -6)
	check(is_equal_approx(TrainPath.cycle_seconds(120.0, 8.0, 12.0), 27.0), "ซานต้า 1 รอบ = บิน 15 วินาที + รอ 12 วินาที")
	check((TrainPath.position_at(7.5, a, b, 8.0, 12.0) as Vector3).is_equal_approx(Vector3(0, 11, -6)), "ครึ่งทางอยู่เหนือกลางเมือง")
	check(TrainPath.position_at(20.0, a, b, 8.0, 12.0) == null, "ช่วงรอซานต้าหายไป")
	check(is_equal_approx(TrainPath.cycle_seconds(80.0), 80.0 / 6.0 + 4.0), "รถไฟยังใช้ค่าเดิม")
	check(TrainPath.position_at(1.0, a, b, 0.0, 1.0) == null, "ความเร็ว 0 ไม่แสดง")
	# ความชัดของดาว
	check_eq(Dusk.star_alpha(0.0), 0.0, "กลางวันไม่เห็นดาว")
	check_eq(Dusk.star_alpha(0.4), 0.0, "dusk 0.4 ยังไม่เห็นดาว")
	check(Dusk.star_alpha(0.7) > 0.0 and Dusk.star_alpha(0.7) < 1.0, "ดาวค่อย ๆ ชัดขึ้น")
	check_eq(Dusk.star_alpha(1.0), 1.0, "มืดสุดดาวชัดเต็มที่")

	var w: Node3D = (load("res://scenes/world/shop_world.tscn") as PackedScene).instantiate()
	var town: Node3D = w.get_node("SnowTown")
	for k: String in ["SkyStart", "SkyEnd"]:
		var m: Node = town.get_node_or_null(k)
		var want: Vector3 = a if k == "SkyStart" else b
		check(m is Marker3D and (m as Node3D).position.is_equal_approx(want), "มาร์กเกอร์ %s อยู่ที่ %s" % [k, str(want)])
	town.call("build")
	var santa: Node3D = town.get("flying_santa")
	check(santa != null and santa.get_node_or_null("Santa") != null, "มีซานต้านั่งบนเลื่อนบิน")
	check(santa != null and santa.find_children("*", "CollisionShape3D", true, false).is_empty(), "เลื่อนบินไม่มีกล่องชน")
	check(santa != null and santa.get_node_or_null("Sparkles") is CPUParticles3D, "มีประกายตามหลัง")
	town.set("santa_time", 7.5)
	town.call("_update_sky", 0.0)
	check(santa != null and santa.visible and absf(santa.position.x) < 0.01 and absf(santa.position.y - 11.0) <= 0.61, "กลางทางลอยอยู่สูงประมาณ 11 เมตร")
	town.set("santa_time", 20.0)
	town.call("_update_sky", 0.0)
	check(santa != null and not santa.visible, "ช่วงรอซ่อนเลื่อน")
	# ดาว
	var pts: Array[Vector3] = town.call("star_points")
	check_eq(pts.size(), 160, "ดาว 160 ดวง")
	var dome_ok: bool = true
	for p: Vector3 in pts:
		var elev: float = rad_to_deg(asin(p.y / p.length()))
		if absf(p.length() - 45.0) > 0.01 or elev < 14.9 or elev > 85.1:
			dome_ok = false
	check(dome_ok, "ดาวอยู่บนโดมรัศมี 45 เมตร มุมเงย 15–85°")
	check(pts == (town.call("star_points") as Array[Vector3]), "ตำแหน่งดาวเหมือนเดิมทุกครั้ง")
	var stars: MultiMeshInstance3D = town.get("stars_node")
	check(stars != null and stars.multimesh.instance_count == 160, "ดาวทั้งหมดอยู่ใน MultiMesh ชุดเดียว")
	w.set_dusk(0.0)
	town.call("_update_sky", 0.0)
	check(stars != null and not stars.visible, "กลางวันซ่อนดาว")
	w.set_dusk(1.0)
	town.call("_update_sky", 0.0)
	check(stars != null and stars.visible and is_equal_approx((stars.material_override as StandardMaterial3D).albedo_color.a, 1.0), "มืดสุดดาวชัดเต็มที่ในฉาก")
	w.free()
