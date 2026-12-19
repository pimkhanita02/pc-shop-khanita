extends Node3D

## ฉากหลัก: ร้าน 3 มิติ + ผู้เล่น + HUD
## ระบบ "กด E" กลาง: หาจุดใช้งาน (Interactable) ที่ใกล้ที่สุดในระยะ แล้วแสดงข้อความกลางจอล่าง

## ส่งต่อเมื่อผู้เล่นกด E ที่จุดใช้งาน (ขั้นต่อไปต่อสัญญาณนี้เพื่อเปิดหน้าต่าง)
signal interacted(action_id: String, source: Interactable)

const DAY_SECONDS: float = 240.0

const ORDER_WINDOW: PackedScene = preload("res://scenes/ui/order_window.tscn")
const ASSEMBLY_WINDOW: PackedScene = preload("res://scenes/ui/assembly_window.tscn")

## มีหน้าต่าง 2 มิติเปิดอยู่ไหม (ระหว่างเปิด ผู้เล่นหยุดเดินและกล้องหยุดหมุน)
var ui_open: bool = false
## หน้าต่างที่เปิดอยู่ (null = ไม่มี)
var current_window: CanvasLayer = null
var _current: Interactable = null

@onready var world: Node3D = $ShopWorld
@onready var player: CharacterBody3D = $Player
@onready var hud: CanvasLayer = $HUD


func _ready() -> void:
	world.set_shelf_count(GameState.shelf_count())
	world.set_sign_visible(bool(GameState.upgrades["shop_sign"]))
	player.place_at(world.get_marker("PlayerSpawn"))
	hud.set_day(GameState.day, GameState.MAX_DAYS)
	hud.set_time_left(DAY_SECONDS)
	hud.set_money(GameState.money)
	hud.set_buttons_enabled(false, false)
	interacted.connect(_on_interacted)
	update_desk_models()


func _process(_delta: float) -> void:
	hud.set_money(GameState.money)
	_update_interaction()


func _input(event: InputEvent) -> void:
	# Esc ปิดหน้าต่างที่เปิดอยู่
	if event.is_action_pressed("ui_cancel") and current_window != null:
		get_viewport().set_input_as_handled()
		close_window()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not ui_open and _current != null:
		get_viewport().set_input_as_handled()
		_current.trigger()
		interacted.emit(_current.action_id, _current)


func _on_interacted(action_id: String, _source: Interactable) -> void:
	match action_id:
		"order":
			open_window(ORDER_WINDOW.instantiate())
		"assembly":
			var w: CanvasLayer = ASSEMBLY_WINDOW.instantiate()
			w.desk_changed.connect(update_desk_models)
			open_window(w)


## เปิดหน้าต่าง 2 มิติ (ทีละบาน)
func open_window(window: CanvasLayer) -> void:
	if current_window != null:
		close_window()
	current_window = window
	window.closed.connect(_on_window_closed.bind(window))
	add_child(window)
	set_ui_open(true)


func close_window() -> void:
	if current_window != null:
		current_window.close()


func _on_window_closed(window: CanvasLayer) -> void:
	if window == current_window:
		current_window = null
		set_ui_open(false)


## วาดโมเดลบนโต๊ะประกอบตามช่องและเครื่องรอวางล่าสุด
func update_desk_models() -> void:
	var latest: Dictionary = GameState.pending_pcs.back() if not GameState.pending_pcs.is_empty() else {}
	world.update_desk(GameState.desk_build, latest)


## เปิด/ปิดสถานะ "มีหน้าต่างเปิดอยู่"
func set_ui_open(open: bool) -> void:
	ui_open = open
	player.input_enabled = not open
	if open:
		hud.hide_prompt()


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
	update_desk_models()
	player.spring_arm.spring_length = 2.5


func _debug_fill_desk(build: Dictionary) -> void:
	debug_stand_at_desk()
	for cat: String in build:
		GameState.buy_part(String(build[cat]))
	_on_interacted("assembly", null)
	for cat: String in build:
		current_window.put_part(cat, String(build[cat]))
