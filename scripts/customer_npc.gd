class_name CustomerNPC
extends Node3D

## ลูกค้า 1 คนในโลก 3 มิติ (GDD หัวข้อ 6)
## เดินเส้นตรง 1.5 ม./วินาที หันตามทิศที่เดิน ไม่มีการชน ไม่ใช้ navigation
## ถึงหน้าชั้นแล้วหันหาชั้น มี "!" สีเหลืองเหนือหัว

signal arrived
signal left_shop

const WALK_SPEED: float = 1.5
const ARRIVE_DISTANCE: float = 0.05
const TURN_SPEED: float = 10.0
const BOB_HEIGHT: float = 0.04
const BOB_SPEED: float = 10.0
const MODELS: Dictionary = {
	"student": "res://Game-Asset/Model/characters/npc_student.glb",
	"office": "res://Game-Asset/Model/characters/npc_office.glb",
	"gamer": "res://Game-Asset/Model/characters/npc_gamer.glb",
}
const FONT_PATH: String = "res://Game-Asset/Font/Sarabun-Bold.ttf"

enum State { WALKING_IN, WAITING, WALKING_OUT }

var customer_type: String = "student"
## ช่องชั้นวางที่ลูกค้ามาดู (0–3)
var shelf_slot: int = 0
## ราคาที่ลูกค้าเสนอ (คำนวณด้วย Customer จากขั้น 1)
var offer: int = 0
var state: State = State.WALKING_IN

var _target: Vector3 = Vector3.ZERO
var _look_at_point: Vector3 = Vector3.ZERO
var _exit_point: Vector3 = Vector3.ZERO
var _model: Node3D
var _visual: Node3D
var _anim: AnimationPlayer = null
var _bob_time: float = 0.0
var _mark: Label3D
var interact: Interactable


## ตั้งค่าก่อนใส่ในฉาก: ประเภท ช่อง ราคา จุดยืน จุดที่หันไปมอง และจุดออก
func setup(type_id: String, slot: int, offer_price: int, stand: Vector3, shelf_point: Vector3, exit_point: Vector3) -> void:
	customer_type = type_id
	shelf_slot = slot
	offer = offer_price
	_target = stand
	_look_at_point = shelf_point
	_exit_point = exit_point


func _ready() -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	_model = _load_model()
	_visual.add_child(_model)
	_anim = _model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _anim != null:
		for anim_name: String in ["idle", "walk"]:
			if _anim.has_animation(anim_name):
				_anim.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR

	_mark = Label3D.new()
	_mark.name = "Exclaim"
	_mark.text = "!"
	_mark.font = load(FONT_PATH) as Font
	_mark.font_size = 120
	_mark.outline_size = 18
	_mark.modulate = Color("FFD45C")
	_mark.outline_modulate = Color("3D3550")
	_mark.pixel_size = 0.004
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.position = Vector3(0, 2.15, 0)
	_mark.visible = false
	add_child(_mark)

	interact = Interactable.new()
	interact.name = "Interact"
	interact.action_id = "customer"
	interact.prompt_text = "กด E เพื่อคุยกับลูกค้า"
	interact.radius = 2.0
	interact.enabled = false
	add_child(interact)

	_face(_target - global_position)
	_play("walk")


func _process(delta: float) -> void:
	match state:
		State.WALKING_IN:
			if _walk_to(_target, delta):
				_arrive()
		State.WALKING_OUT:
			if _walk_to(_exit_point, delta):
				left_shop.emit()
				queue_free()
		State.WAITING:
			var to_shelf: Vector3 = _look_at_point - global_position
			_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(to_shelf.x, to_shelf.z), clampf(TURN_SPEED * delta, 0.0, 1.0))


## วางลูกค้าที่จุดยืนหน้าชั้นทันที แล้วเริ่มรอ (ใช้ตอนจัดภาพทดสอบ)
func warp_to_stand() -> void:
	global_position = _target
	_arrive()


## ขาย ไม่ขาย หรือหมดเวลา: เดินกลับไปที่ประตูแล้วหายไป
func walk_out() -> void:
	if state == State.WALKING_OUT:
		return
	state = State.WALKING_OUT
	_mark.visible = false
	interact.enabled = false
	_play("walk")


func _arrive() -> void:
	state = State.WAITING
	_mark.visible = true
	interact.enabled = true
	_model.position.y = 0.0
	_play("idle")
	arrived.emit()


## เดินเส้นตรงไปยังจุดหมาย คืน true เมื่อถึง
func _walk_to(point: Vector3, delta: float) -> bool:
	var to: Vector3 = point - global_position
	to.y = 0.0
	var dist: float = to.length()
	if dist <= ARRIVE_DISTANCE:
		global_position = Vector3(point.x, global_position.y, point.z)
		return true
	var step: float = minf(WALK_SPEED * delta, dist)
	global_position += to / dist * step
	_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(to.x, to.z), clampf(TURN_SPEED * delta, 0.0, 1.0))
	# ไม่มีท่าเดิน = โยกขึ้นลงเล็กน้อย
	if _anim == null or not _anim.has_animation("walk"):
		_bob_time += delta * BOB_SPEED
		_model.position.y = absf(sin(_bob_time)) * BOB_HEIGHT
	return false


func _face(dir: Vector3) -> void:
	if Vector2(dir.x, dir.z).length() > 0.001:
		_visual.rotation.y = atan2(dir.x, dir.z)


func _play(anim_name: String) -> void:
	if _anim != null and _anim.has_animation(anim_name) and _anim.current_animation != anim_name:
		_anim.play(anim_name, 0.15)


## โหลดโมเดลตามประเภท ไฟล์หาย = แคปซูลสีพร้อมชื่อแทน (เกมเล่นต่อได้)
func _load_model() -> Node3D:
	var path: String = String(MODELS.get(customer_type, MODELS["student"]))
	if ResourceLoader.exists(path):
		var packed: PackedScene = load(path) as PackedScene
		if packed != null:
			return packed.instantiate() as Node3D
	push_warning("ไม่พบโมเดลลูกค้า: " + path)
	var root: Node3D = Node3D.new()
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = 0.3
	capsule.height = 1.7
	mesh.mesh = capsule
	mesh.position.y = 0.85
	root.add_child(mesh)
	var l: Label3D = Label3D.new()
	l.text = String(Customer.TYPE_NAMES.get(customer_type, customer_type))
	l.font = load(FONT_PATH) as Font
	l.font_size = 40
	l.pixel_size = 0.004
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position.y = 1.9
	root.add_child(l)
	return root
