extends Node3D

## ฉากหลัก: ร้าน 3 มิติ + ผู้เล่น + HUD
## - ระบบ "กด E" กลาง: หาจุดใช้งาน (Interactable) ที่ใกล้ที่สุดในระยะ แล้วแสดงข้อความกลางจอล่าง
## - วัน 240 วินาที (GDD 7), มือถือ (GDD 8), ไฟฟ้าและเครื่องปั่นไฟ (GDD 16)
## - เวลาของวันและพลังงานเดินต่อทุกหน้าต่าง หยุดเฉพาะตอนหน้าสรุปวัน

## ส่งต่อเมื่อผู้เล่นกด E ที่จุดใช้งาน
signal interacted(action_id: String, source: Interactable)

const ORDER_WINDOW: PackedScene = preload("res://scenes/ui/order_window.tscn")
const ASSEMBLY_WINDOW: PackedScene = preload("res://scenes/ui/assembly_window.tscn")
const PLACE_WINDOW: PackedScene = preload("res://scenes/ui/place_window.tscn")
const OFFER_WINDOW: PackedScene = preload("res://scenes/ui/offer_window.tscn")
const QUIZ_WINDOW: PackedScene = preload("res://scenes/ui/quiz_window.tscn")
const SUMMARY_WINDOW: PackedScene = preload("res://scenes/ui/summary_window.tscn")
const PHONE: PackedScene = preload("res://scenes/ui/phone.tscn")
const PAUSE_WINDOW: PackedScene = preload("res://scenes/ui/pause_window.tscn")
const GAME_OVER_WINDOW: PackedScene = preload("res://scenes/ui/game_over_window.tscn")
const MAIN_MENU_SCENE: String = "res://scenes/main_menu.tscn"

## จุดใช้งานที่ใช้ไม่ได้ตอนไฟดับ (GDD 16.2)
const NEEDS_POWER: Array[String] = ["order", "assembly", "shelf"]
const WARNING_TEXT: String = "พลังงานใกล้หมด ไปเติมที่เครื่องปั่นไฟ"

## มีหน้าต่าง 2 มิติเปิดอยู่ไหม (ระหว่างเปิด ผู้เล่นหยุดเดินและกล้องหยุดหมุน)
var ui_open: bool = false
## หน้าต่างที่เปิดอยู่ (null = ไม่มี)
var current_window: CanvasLayer = null
## มือถือ (เปิดซ้อนหน้าต่างอื่นได้ เช่น ดูราคากลางระหว่างคุยกับลูกค้า)
var phone: CanvasLayer = null
## หน้าสรุปวัน (null = อยู่ในร้านระหว่างวัน)
var summary_window: CanvasLayer = null
## หน้าต่างหยุดเกม (null = ไม่ได้หยุด)
var pause_window: CanvasLayer = null
## เวลาของวันกำลังเดินไหม (false = อยู่หน้าสรุปวัน)
var day_running: bool = true
var _current: Interactable = null
var _blackout_shown: bool = false

@onready var world: Node3D = $ShopWorld
@onready var player: CharacterBody3D = $Player
@onready var hud: CanvasLayer = $HUD
@onready var customers: Node = $CustomerManager


func _ready() -> void:
	interacted.connect(_on_interacted)
	hud.phone_pressed.connect(toggle_phone)
	hud.close_shop_pressed.connect(end_day)
	hud.pause_pressed.connect(open_pause)
	customers.world = world
	Sound.set_sound_on(GameState.sound_on)
	Sound.play_music()
	Sound.play_ambience()
	_enter_shop()


## เข้าร้าน (เริ่มเกม หรือเปิดวันใหม่): ผู้เล่นอยู่ที่ PlayerSpawn ฉากตรงกับ GameState
func _enter_shop() -> void:
	world.set_shelf_count(GameState.shelf_count())
	world.set_sign_visible(bool(GameState.upgrades["shop_sign"]))
	player.call("set_skin", GameState.player_skin)
	player.place_at(world.get_marker("PlayerSpawn"))
	update_desk_models()
	update_shelf_models()
	hud.set_day(GameState.day, GameState.MAX_DAYS)
	hud.set_buttons_enabled(true, true)
	day_running = true
	_apply_blackout(GameState.is_blackout())
	_refresh_hud()
	_refresh_ui_lock()


func _process(delta: float) -> void:
	GameState.add_play_time(delta)
	if day_running:
		var events: Dictionary = GameState.tick_day(delta)
		if bool(events["warning"]):
			hud.show_toast(WARNING_TEXT, UIStyle.MONEY, 3.0)
			Sound.play_sfx("power_warning")
		if bool(events["day_over"]):
			end_day()
	if GameState.is_blackout() != _blackout_shown:
		# ไฟเพิ่งดับ / ไฟเพิ่งมา (เสียงเฉพาะตอนเปลี่ยนสถานะ)
		Sound.play_sfx("blackout" if GameState.is_blackout() else "power_on")
		_apply_blackout(GameState.is_blackout())
	# ฟ้าค่อย ๆ มืดตามเวลาที่เหลือ (GDD 11.1.3)
	world.set_dusk(Dusk.amount(GameState.time_left, GameState.DAY_SECONDS))
	_refresh_hud()
	_update_interaction()


func _refresh_hud() -> void:
	hud.set_money(GameState.money)
	hud.set_time_left(GameState.time_left)
	hud.set_energy(GameState.power.display_value(), GameState.power.color_level())


func _input(event: InputEvent) -> void:
	# Esc ปิดมือถือก่อน แล้วจึงปิดหน้าต่าง (หน้าสรุปวันปิดด้วย Esc ไม่ได้)
	if event.is_action_pressed("ui_cancel"):
		if phone != null:
			get_viewport().set_input_as_handled()
			close_phone()
		elif current_window != null:
			get_viewport().set_input_as_handled()
			close_window()
	elif event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		open_pause()
	elif event.is_action_pressed("phone"):
		get_viewport().set_input_as_handled()
		toggle_phone()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not ui_open and _current != null:
		get_viewport().set_input_as_handled()
		_current.trigger()
		interacted.emit(_current.action_id, _current)


func _on_interacted(action_id: String, source: Interactable) -> void:
	if NEEDS_POWER.has(action_id) and GameState.is_blackout():
		hud.show_toast(GameState.BLACKOUT_MESSAGE, UIStyle.ERROR_RED)
		return
	match action_id:
		"order":
			open_window(ORDER_WINDOW.instantiate())
		"assembly":
			var w: CanvasLayer = ASSEMBLY_WINDOW.instantiate()
			w.desk_changed.connect(update_desk_models)
			open_window(w)
		"shelf":
			open_place_window(source.slot)
		"customer":
			open_offer_window()
		"generator":
			open_quiz_window()


## หน้าต่างวางเครื่องของช่อง slot (0–3)
func open_place_window(slot: int) -> void:
	var w: CanvasLayer = PLACE_WINDOW.instantiate()
	w.slot = slot
	w.placed.connect(func(_s: int) -> void:
		update_shelf_models()
		update_desk_models()
		Sound.play_sfx("place"))
	open_window(w)


## หน้าต่างข้อเสนอของลูกค้าที่ยืนรออยู่ (เวลารอหยุดนับระหว่างเปิด)
func open_offer_window() -> void:
	var npc: CustomerNPC = customers.npc
	if npc == null or npc.state != CustomerNPC.State.WAITING:
		return
	var w: CanvasLayer = OFFER_WINDOW.instantiate()
	w.customer_type = npc.customer_type
	w.pc = GameState.shelves[npc.shelf_slot]
	w.offer = npc.offer
	w.shelf_slot = npc.shelf_slot
	w.sold.connect(_on_sold.bind(npc.shelf_slot))
	w.declined.connect(customers.decline)
	w.closed.connect(customers.set_talking.bind(false))
	customers.set_talking(true)
	open_window(w)


## หน้าต่างคำถามที่เครื่องปั่นไฟ (พลังงานเต็ม = ขึ้นข้อความแทน)
func open_quiz_window() -> void:
	if GameState.power.is_full():
		hud.show_toast("พลังงานเต็มแล้ว", UIStyle.OK_GREEN)
		return
	open_window(QUIZ_WINDOW.instantiate())


## ขายได้: เงินเพิ่ม เครื่องหายจากชั้นทั้งชุด ตัวเลข "+เงิน" ลอยขึ้นแล้วจางหาย
func _on_sold(slot: int) -> void:
	var price: int = customers.sell()
	if price <= 0:
		return
	update_shelf_models()
	_refresh_phone()
	var at: Vector3 = world.get_marker("ShelfSlot%d" % (slot + 1)).global_position + Vector3(0, 0.6, 0)
	world.show_floating_text(at, "+" + TextFormat.money(price))
	Sound.play_sfx("sell")


## วาดเครื่องบนชั้นตาม GameState
func update_shelf_models() -> void:
	world.update_shelves(GameState.shelves, GameState.shelf_count())


## วาดโมเดลบนโต๊ะประกอบตามช่องและเครื่องรอวางล่าสุด
func update_desk_models() -> void:
	var latest: Dictionary = GameState.pending_pcs.back() if not GameState.pending_pcs.is_empty() else {}
	world.update_desk(GameState.desk_build, latest)


# ---------- หน้าต่าง ----------

## เปิดหน้าต่าง 2 มิติ (ทีละบาน)
func open_window(window: CanvasLayer) -> void:
	if current_window != null:
		close_window()
	current_window = window
	window.closed.connect(_on_window_closed.bind(window))
	add_child(window)
	Sound.play_sfx("ui_open")
	_refresh_ui_lock()


func close_window() -> void:
	if current_window != null:
		current_window.close()


func _on_window_closed(window: CanvasLayer) -> void:
	if window == current_window:
		current_window = null
		Sound.play_sfx("ui_close")
		_refresh_ui_lock()


## เปิด/ปิดมือถือ (เฉพาะตอนอยู่ในร้านระหว่างวัน)
func toggle_phone() -> void:
	if phone != null:
		close_phone()
	elif day_running:
		phone = PHONE.instantiate()
		phone.closed.connect(_on_phone_closed.bind(phone))
		add_child(phone)
		Sound.play_sfx("ui_open")
		_refresh_ui_lock()


func close_phone() -> void:
	if phone != null:
		phone.close()


func _on_phone_closed(p: CanvasLayer) -> void:
	if p == phone:
		phone = null
		Sound.play_sfx("ui_close")
		_refresh_ui_lock()


func _refresh_phone() -> void:
	if phone != null:
		phone.refresh()


## มีหน้าต่าง มือถือ หรือหน้าสรุปวันเปิดอยู่ = ผู้เล่นหยุดเดิน กล้องหยุดหมุน
func _refresh_ui_lock() -> void:
	set_ui_open(current_window != null or phone != null or summary_window != null)


## เปิด/ปิดสถานะ "มีหน้าต่างเปิดอยู่"
func set_ui_open(open: bool) -> void:
	ui_open = open
	player.input_enabled = not open
	if open:
		hud.hide_prompt()
		_current = null


# ---------- ไฟดับ (GDD 16.2) ----------

func _apply_blackout(on: bool) -> void:
	_blackout_shown = on
	world.set_blackout(on)
	Sound.set_blackout(on)
	hud.set_blackout(on)
	if on:
		# สั่งชิ้นส่วน ประกอบ วางเครื่อง และข้อเสนอ ใช้ไม่ได้: ปิดหน้าต่างเหล่านี้ / ลูกค้าเดินออกทันที
		if current_window != null and not current_window.has_signal("answered"):
			close_window()
		customers.on_blackout()


# ---------- วันและการปิดร้าน (GDD 7) ----------

## หมดเวลาหรือกด "ปิดร้าน": ไปหน้าสรุปวัน (เวลาและพลังงานหยุด)
func end_day() -> void:
	if not day_running:
		return
	day_running = false
	close_window()
	close_phone()
	customers.clear()
	hud.set_buttons_enabled(false, false)
	var summary: Dictionary = GameState.end_day()
	Sound.play_sfx("day_end")
	# ส่งคะแนนก่อนแสดงหน้าสรุปวัน (GDD 15.3) ส่งเบื้องหลัง ไม่ทำให้เกมค้าง
	var score_rows: Array = GameState.score_rows_for(summary)
	GameState.record_score_rows(score_rows)  # เก็บไว้ทำไฟล์ CSV ตอนจบเกม (GDD 15.5.1)
	ScoreSender.submit(score_rows)
	var result: String = String(summary["result"])
	if result != "":
		# เกมจบแล้ว: ลบเซฟ ปุ่ม "เล่นต่อ" ที่เมนูหลักจะกดไม่ได้
		GameState.delete_save()
	summary_window = SUMMARY_WINDOW.instantiate()
	summary_window.summary = summary
	if result != "":
		summary_window.next_day_pressed.connect(show_game_over.bind(result))
	else:
		summary_window.next_day_pressed.connect(start_new_day)
	summary_window.upgraded.connect(_on_upgraded)
	summary_window.closed.connect(func() -> void:
		summary_window = null
		_refresh_ui_lock())
	add_child(summary_window)
	_refresh_ui_lock()


## ปุ่ม "เปิดร้านวันใหม่": วัน +1 ตลาดเปลี่ยนราคา ผู้เล่นกลับไปที่ PlayerSpawn แล้วเซฟ (GDD 7, 12)
func start_new_day() -> void:
	GameState.start_new_day()
	GameState.save_game()
	_enter_shop()


## ซื้ออัปเกรดแล้ว เห็นผลในร้าน 3 มิติทันที (ชั้นวาง 3–4 ป้ายร้าน)
func _on_upgraded(_id: String) -> void:
	world.set_shelf_count(GameState.shelf_count())
	world.set_sign_visible(bool(GameState.upgrades["shop_sign"]))
	update_shelf_models()


## หน้าจบเกม (GDD 10)
func show_game_over(result: String) -> void:
	var w: CanvasLayer = GAME_OVER_WINDOW.instantiate()
	w.result = result
	if result == "win":
		Sound.play_sfx("win")
	w.play_again_pressed.connect(play_again)
	w.main_menu_pressed.connect(go_to_main_menu)
	add_child(w)
	set_ui_open(true)


## เล่นใหม่ตั้งแต่วันที่ 1
func play_again() -> void:
	GameState.new_game()
	GameState.save_game()
	get_tree().reload_current_scene()


# ---------- หยุดเกม (GDD 11.4) ----------

## กดได้เฉพาะตอนอยู่ในร้านระหว่างวัน ระหว่างหยุด SceneTree หยุดทั้งหมด
func open_pause() -> void:
	if pause_window != null or not day_running:
		return
	GameState.paused = true
	get_tree().paused = true
	pause_window = PAUSE_WINDOW.instantiate()
	pause_window.closed.connect(_on_pause_closed)
	pause_window.main_menu_pressed.connect(go_to_main_menu)
	add_child(pause_window)
	hud.hide_prompt()


func _on_pause_closed() -> void:
	pause_window = null
	GameState.paused = false
	get_tree().paused = false
	_current = null


## กลับเมนูหลัก (ไม่เซฟกลางวัน)
func go_to_main_menu() -> void:
	GameState.paused = false
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


# ---------- ระบบ "กด E" ----------

## หาจุดใช้งานที่ใกล้ที่สุดในระยะของมัน
func find_nearest_interactable() -> Interactable:
	var best: Interactable = null
	var best_dist: float = INF
	for node: Node in get_tree().get_nodes_in_group(Interactable.GROUP):
		var it: Interactable = node as Interactable
		if it == null or not it.is_usable():
			continue
		var d: float = it.flat_distance_to(player.global_position)
		if d <= it.radius and d < best_dist:
			best = it
			best_dist = d
	return best


func _update_interaction() -> void:
	if ui_open:
		_current = null
		return
	var nearest: Interactable = find_nearest_interactable()
	if nearest != _current:
		_current = nearest
		if _current != null:
			hud.show_prompt(_current.prompt_text)
		else:
			hud.hide_prompt()


# ---------- ฟังก์ชันจัดสถานะสำหรับถ่ายภาพ (tools/capture.gd) ----------

## ย้ายผู้เล่นไปยืนหน้าโต๊ะประกอบ หันหน้าเข้าหาโต๊ะ
func debug_stand_at_desk() -> void:
	var desk: Marker3D = world.get_marker("AssemblyDesk")
	# หน้าโต๊ะ = ทิศ +z ของมาร์กเกอร์ (โมเดลหันหน้าไปทาง +z) ห่างออกมา 1 เมตร
	var front: Vector3 = desk.global_basis.z.normalized()
	player.global_position = desk.global_position + front * 1.0
	player.velocity = Vector3.ZERO
	player.face_direction(-front)
	# กล้องอยู่ด้านหลังผู้เล่น มองเข้าหาโต๊ะ เยื้องเล็กน้อยให้เห็นโต๊ะชัด
	player.camera_pivot.rotation.y = atan2(front.x, front.z) - 0.6


## เปิดหน้าต่างสั่งชิ้นส่วน (หมวด CPU ให้เห็นชิ้นส่วนระดับ 2 ที่ล็อกอยู่)
func debug_open_order() -> void:
	_on_interacted("order", null)
	current_window.show_category("cpu")


## ใส่ชิ้นส่วนเครื่องพื้นฐานลงโต๊ะ แล้วกดประกอบ (ผ่าน)
func debug_build_ok() -> void:
	_debug_fill_desk({"case": "case_std", "mainboard": "mb_a4", "cpu": "cpu_a3",
		"ram": "ram_d4_16", "storage": "ssd_512", "psu": "psu_450"})
	current_window.assemble()


## ใส่ CPU B3 กับเมนบอร์ด MB-A4 แล้วกดประกอบ (ไม่ผ่าน Socket)
func debug_build_error() -> void:
	_debug_fill_desk({"case": "case_std", "mainboard": "mb_a4", "cpu": "cpu_b3",
		"ram": "ram_d4_16", "storage": "ssd_512", "psu": "psu_450"})
	current_window.assemble()
	current_window.select_slot("cpu")


## ใส่ชิ้นส่วนลงโต๊ะโดยไม่เปิดหน้าต่าง (ดูโมเดลบนโต๊ะ)
func debug_desk_parts() -> void:
	debug_stand_at_desk()
	for id: String in ["case_std", "mb_a4", "cpu_a3", "ram_d4_16", "gpu_g1", "ssd_512", "psu_450"]:
		GameState.buy_part(id)
		GameState.set_desk_slot(String(GameState.parts[id]["category"]), id)
	customers.world = world
	update_desk_models()
	update_shelf_models()
	player.spring_arm.spring_length = 2.5


func _debug_fill_desk(build: Dictionary) -> void:
	debug_stand_at_desk()
	for cat: String in build:
		GameState.buy_part(String(build[cat]))
	_on_interacted("assembly", null)
	for cat: String in build:
		current_window.put_part(cat, String(build[cat]))


## วางเครื่องพื้นฐานบนชั้นที่ 1 แล้วให้ลูกค้ายืนรอหน้าชั้นพร้อม "!" ผู้เล่นยืนใกล้ ๆ
func debug_customer_waiting() -> void:
	GameState.shelves[0] = {"case": "case_std", "mainboard": "mb_a4", "cpu": "cpu_a3",
		"ram": "ram_d4_16", "storage": "ssd_512", "psu": "psu_450"}
	GameState.shelves[1] = {"case": "case_std", "mainboard": "mb_b4", "cpu": "cpu_b3",
		"ram": "ram_d4_16", "gpu": "gpu_g1", "storage": "ssd_1t", "psu": "psu_450"}
	update_shelf_models()
	var npc: CustomerNPC = customers.spawn_customer()
	if npc == null:
		return
	npc.warp_to_stand()
	var stand: Marker3D = world.get_marker("CustomerStand%d" % (npc.shelf_slot + 1))
	# ผู้เล่นยืนข้างลูกค้า (ห่างไม่เกิน 2 เมตร) กล้องมองไปทางชั้นวาง เห็นลูกค้าชัด
	player.global_position = stand.global_position + Vector3(1.2, 0, 0.8)
	player.face_direction(Vector3(-1.2, 0, -0.8))
	player.camera_pivot.rotation.y = 0.0


## เหมือน debug_customer_waiting แล้วเปิดหน้าต่างข้อเสนอ
func debug_offer() -> void:
	debug_customer_waiting()
	open_offer_window()


## ผ่านไป 3 วัน (ตลาดเปลี่ยน 3 ครั้ง) แล้วเปิดมือถือแอปราคาตลาด
func debug_phone_after_3_days() -> void:
	for i: int in 3:
		end_day()
		summary_window.close()
		GameState.start_new_day()  # ไม่เรียก start_new_day() เพื่อไม่ให้ทับเซฟจริงของผู้เล่น
		_enter_shop()
	toggle_phone()


## มีรายรับและรายจ่ายนิดหน่อย แล้วปิดร้าน (หน้าสรุปวัน)
func debug_summary() -> void:
	for id: String in ["case_std", "mb_a4", "cpu_a3", "ram_d4_16", "ssd_512", "psu_450"]:
		GameState.buy_part(id)
	GameState.shelves[0] = {"case": "case_std", "mainboard": "mb_a4", "cpu": "cpu_a3",
		"ram": "ram_d4_16", "storage": "ssd_512", "psu": "psu_450"}
	GameState.sell_pc(0, 14320)
	end_day()


## พลังงาน 40 แล้วเปิดหน้าต่างคำถามและตอบผิด 1 ข้อ (เห็นเฉลย คำอธิบาย และนับถอยหลัง)
func debug_quiz_answered() -> void:
	GameState.power.energy = 40.0
	_debug_stand_near("Generator")
	open_quiz_window()
	var q: Dictionary = GameState.quiz.current()
	current_window.answer((int(q["answer"]) + 1) % 4)


## พลังงานหมด ไฟดับ ผู้เล่นยืนหน้าเคาน์เตอร์แล้วกด E
func debug_blackout() -> void:
	GameState.shelves[0] = {"case": "case_std", "mainboard": "mb_a4", "cpu": "cpu_a3",
		"ram": "ram_d4_16", "storage": "ssd_512", "psu": "psu_450"}
	update_shelf_models()
	GameState.power.energy = 0.0
	GameState.power.warning_armed = false  # เตือนไปแล้วก่อนไฟดับ (เล่นจริงเตือนที่ 20)
	_debug_stand_near("OrderCounter")
	_on_interacted("order", null)


## ย้ายผู้เล่นไปยืนหน้าจุดใช้งาน (ทาง +z ของมาร์กเกอร์ 1.2 เมตร) หันเข้าหา
func _debug_stand_near(marker_name: String) -> void:
	var m: Marker3D = world.get_marker(marker_name)
	var front: Vector3 = m.global_basis.z.normalized()
	player.global_position = m.global_position + front * 1.2
	player.velocity = Vector3.ZERO
	player.face_direction(-front)
	player.camera_pivot.rotation.y = atan2(front.x, front.z) + 0.4


## เงิน 40,000 จบวัน แล้วซื้อชั้นวางเพิ่ม 1 ครั้ง (เห็นปุ่ม "ซื้อแล้ว" และปุ่มที่เงินไม่พอ)
func debug_summary_upgrades() -> void:
	GameState.money = 40000
	end_day()
	summary_window.buy("shelf")
	summary_window.buy("shop_sign")


## ซื้ออัปเกรดครบ แล้วดูร้าน: ชั้นวาง 4 ช่อง และป้ายร้าน
func debug_after_upgrades() -> void:
	for id: String in ["shelf", "shelf", "shop_sign"]:
		Upgrades.apply(GameState.upgrades, id)
	_on_upgraded("")
	player.global_position = world.get_marker("PlayerSpawn").global_position
	player.face_direction(Vector3(0, 0, -1))
	player.camera_pivot.rotation.y = 0.35
	player.spring_arm.spring_length = 6.0


## หยุดเกม แล้วกดกลับเมนูหลัก 1 ครั้ง (เห็นคำเตือน)
func debug_pause() -> void:
	open_pause()
	pause_window.press_main_menu()


## เหมือน debug_after_upgrades แต่หันกล้องไปทางประตู (เห็นป้ายร้านที่ ShopSign)
func debug_view_sign() -> void:
	debug_after_upgrades()
	var sign_pos: Vector3 = world.get_marker("ShopSign").global_position
	player.global_position = sign_pos + Vector3(-2.5, -sign_pos.y, -4.0)
	player.face_direction(Vector3(1, 0, 1.6))
	player.camera_pivot.rotation.y = atan2(-1.0, -1.6)


## มีเครื่องรอวาง 2 เครื่อง แล้วเปิดหน้าต่างวางเครื่องของชั้นที่ 1
func debug_place() -> void:
	GameState.pending_pcs.append({"case": "case_std", "mainboard": "mb_a4", "cpu": "cpu_a3",
		"ram": "ram_d4_16", "storage": "ssd_512", "psu": "psu_450"})
	GameState.pending_pcs.append({"case": "case_std", "mainboard": "mb_b4", "cpu": "cpu_b3",
		"ram": "ram_d4_16", "gpu": "gpu_g1", "storage": "ssd_1t", "psu": "psu_450"})
	open_place_window(0)


## หน้าจบเกมแบบชนะ (ไม่ลบเซฟจริง: เรียกหน้าจบเกมตรง ๆ)
func debug_game_over() -> void:
	GameState.money = 104500
	GameState.max_money = 104500
	GameState.pcs_sold = 9
	GameState.day = 7
	GameState.player = {"room": "ปวช.3/1", "student_no": 12, "nickname": "ต้น"}
	GameState.score_history = []
	for d: int in range(1, 8):
		var row: Dictionary = ScoreRow.make(GameState.score_state(), false, false)
		row["day"] = d
		GameState.score_history.append(row)
	GameState.score_history.append(ScoreRow.make(GameState.score_state(), true, true))
	show_game_over("win")


## หน้าจบเกมหลังกดปุ่มดาวน์โหลดคะแนน (เขียนไฟล์ลงโฟลเดอร์ทดสอบใน user:// ไม่เขียนลง Desktop จริง)
func debug_game_over_csv() -> void:
	debug_game_over()
	await get_tree().process_frame
	for c: Node in get_children():
		if c.has_method("save_csv_to"):
			c.call("save_csv_to", ProjectSettings.globalize_path("user://csv_test"))


## เงยกล้องขึ้นสุด (35°) เพื่อดูหิมะบนฟ้า (GDD 11.1.1, 11.2)
func debug_look_up() -> void:
	player.call("tilt_camera", deg_to_rad(90.0))


## ผู้เล่นยืนนอกร้านบนถนน หันไปทางต้นคริสต์มาสใหญ่และรถไฟ (GDD 11.1.2)
func debug_outside() -> void:
	_debug_place_player(Vector3(3.0, 0, 5.5), Vector3(0, 0, 1))
	var town: Node = world.get_node("SnowTown")
	town.set("train_time", 6.6)
	player.call("tilt_camera", deg_to_rad(12.0))


## ผู้เล่นยืนบนถนน หันกลับมามองร้าน
func debug_outside_shop() -> void:
	_debug_place_player(Vector3(-4.5, 0, 9.0), Vector3(0.25, 0, -1))


func _debug_place_player(pos: Vector3, facing: Vector3) -> void:
	var m: Marker3D = Marker3D.new()
	add_child(m)
	m.global_position = pos
	m.look_at(pos + facing, Vector3.UP)
	player.place_at(m)
	m.queue_free()


## ตัวผู้เล่นเป็นตัวละครที่เลือกได้ (GDD 15.2) ใช้ถ่ายภาพตรวจ
func debug_skin_dino() -> void:
	_debug_skin("dino")


func debug_skin_miner() -> void:
	_debug_skin("miner")


func debug_skin_hero() -> void:
	_debug_skin("hero")


func _debug_skin(id: String) -> void:
	GameState.player_skin = id
	player.call("set_skin", id)
	player.call("tilt_camera", deg_to_rad(-8.0))


## ตลาดนัดคริสต์มาสตอนใกล้หมดเวลา (ฟ้ามืด) GDD 11.1.3
func debug_night_market() -> void:
	GameState.time_left = 15.0
	_debug_place_player(Vector3(0.5, 0, 6.6), Vector3(0, 0, 1))
	player.call("tilt_camera", deg_to_rad(10.0))


## หมู่บ้านซานต้า (ฟ้าเริ่มมืด)
func debug_santa_village() -> void:
	GameState.time_left = 90.0
	_debug_place_player(Vector3(-20.5, 0, 5.5), Vector3(-1, 0, -0.75))
	player.call("tilt_camera", deg_to_rad(8.0))


## ลานสเก็ตและม้าหมุน (ฟ้ามืดกลาง ๆ)
func debug_ice_rink() -> void:
	GameState.time_left = 60.0
	_debug_place_player(Vector3(21.0, 0, 7.0), Vector3(0.8, 0, -1))
	player.call("tilt_camera", deg_to_rad(10.0))


## ในร้านตอนมืดสุด (ตรวจว่ายังมองเห็นชัด)
func debug_dusk_inside() -> void:
	GameState.time_left = 8.0


## ซานต้าบินผ่านเหนือร้าน มองจากถนนแล้วเงยกล้อง (GDD 11.1.3)
func debug_santa_fly() -> void:
	GameState.time_left = 100.0
	_debug_place_player(Vector3(2.0, 0, 8.5), Vector3(0, 0, -1))
	world.get_node("SnowTown").set("santa_time", 7.2)
	player.call("tilt_camera", deg_to_rad(28.0))


## ดาวเต็มฟ้าตอนใกล้หมดเวลา
func debug_stars_night() -> void:
	GameState.time_left = 6.0
	_debug_place_player(Vector3(0.5, 0, 6.6), Vector3(0, 0, 1))
	world.get_node("SnowTown").set("santa_time", 7.5)
	player.call("tilt_camera", deg_to_rad(35.0))


## ซานต้าบินผ่าน มองจากในร้าน (ร้านไม่มีหลังคา)
func debug_santa_inside() -> void:
	GameState.time_left = 100.0
	world.get_node("SnowTown").set("santa_time", 7.0)
	player.call("tilt_camera", deg_to_rad(35.0))


func debug_skin_santa() -> void:
	_debug_skin("santa")
