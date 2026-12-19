extends Node3D

## ฉากหลัก: ร้าน 3 มิติ + ผู้เล่น + HUD
## ระบบ "กด E" กลาง: หาจุดใช้งาน (Interactable) ที่ใกล้ที่สุดในระยะ แล้วแสดงข้อความกลางจอล่าง

## ส่งต่อเมื่อผู้เล่นกด E ที่จุดใช้งาน (ขั้นต่อไปต่อสัญญาณนี้เพื่อเปิดหน้าต่าง)
signal interacted(action_id: String, source: Interactable)

const DAY_SECONDS: float = 240.0

## มีหน้าต่าง 2 มิติเปิดอยู่ไหม (ระหว่างเปิด ผู้เล่นหยุดเดินและกล้องหยุดหมุน)
var ui_open: bool = false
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


func _process(_delta: float) -> void:
	hud.set_money(GameState.money)
	_update_interaction()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not ui_open and _current != null:
		get_viewport().set_input_as_handled()
		_current.trigger()
		interacted.emit(_current.action_id, _current)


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
