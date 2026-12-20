extends CharacterBody3D

## ผู้เล่น (GDD หัวข้อ 11.2)
## WASD เดินตามทิศกล้อง 3.5 ม./วินาที หันตามทิศที่เดิน
## คลิกขวาค้างแล้วลากเมาส์ = หมุนกล้อง (ซ้าย-ขวา) และเงย/ก้ม (ขึ้น-ลง), ลูกกลิ้ง = ซูม 2.5–6 ม. (ไม่จับเมาส์)

const WALK_SPEED: float = 3.5
const TURN_SPEED: float = 12.0
const ZOOM_MIN: float = 2.5
const ZOOM_MAX: float = 6.0
const ZOOM_START: float = 4.0
const ZOOM_STEP: float = 0.4
const MOUSE_SENSITIVITY: float = 0.006
## มุมกล้องเทียบแนวนอน (องศา บวก = เงย) แขนกล้องก้มอยู่แล้ว 20° จึงเงย/ก้มที่ตัวกล้องเพิ่ม (GDD 11.2)
const ARM_PITCH_DEG: float = -20.0
const VIEW_PITCH_MAX_DEG: float = 35.0
const VIEW_PITCH_MIN_DEG: float = -40.0
const BOB_HEIGHT: float = 0.04
const BOB_SPEED: float = 12.0

## ปิดเมื่อมีหน้าต่างเปิดอยู่: ผู้เล่นหยุดเดิน และกล้องหยุดหมุน
var input_enabled: bool = true

var _gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
var _anim: AnimationPlayer = null
var _bob_time: float = 0.0
var _walking: bool = false
## ตัวละครที่ใส่อยู่ (รหัสจาก PlayerSkins)
var skin: String = PlayerSkins.DEFAULT

@onready var visual: Node3D = $Visual
@onready var model: Node3D = $Visual/Model
@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D


func _ready() -> void:
	spring_arm.spring_length = ZOOM_START
	spring_arm.add_excluded_object(get_rid())
	_setup_anim()


func _setup_anim() -> void:
	_anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _anim != null:
		for anim_name: String in ["idle", "walk"]:
			if _anim.has_animation(anim_name):
				_anim.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
	_play_anim("idle")


## เปลี่ยนโมเดลตามตัวละครที่เลือก (GDD 15.2) รหัสไม่รู้จักหรือไฟล์หาย → ช่างคอม
func set_skin(skin_id: String) -> void:
	var path: String = PlayerSkins.model_path(skin_id)
	if not ResourceLoader.exists(path):
		push_warning("ไม่พบโมเดลตัวละคร %s ใช้ช่างคอมแทน" % path)
		path = PlayerSkins.model_path(PlayerSkins.DEFAULT)
	var vis: Node3D = get_node("Visual") as Node3D
	var old: Node3D = vis.get_node_or_null("Model") as Node3D
	if old != null and old.scene_file_path == path and skin == PlayerSkins.or_default(skin_id):
		return
	var scene: PackedScene = load(path) as PackedScene
	if scene == null:
		return
	var new_model: Node3D = scene.instantiate() as Node3D
	new_model.name = "Model"
	if old != null:
		old.name = "OldModel"
		vis.remove_child(old)
		old.queue_free()
	vis.add_child(new_model)
	model = new_model
	skin = PlayerSkins.or_default(skin_id) if ResourceLoader.exists(PlayerSkins.model_path(skin_id)) else PlayerSkins.DEFAULT
	if PlayerSkins.outfit(skin) == "santa":
		TownProps.santa_outfit(new_model)
	_setup_anim()


## วางผู้เล่นที่ Marker3D: หันตามทิศหน้าของมาร์กเกอร์ (-z) และกล้องอยู่ด้านหลัง
func place_at(marker: Node3D) -> void:
	global_position = marker.global_position
	velocity = Vector3.ZERO
	var forward: Vector3 = -marker.global_basis.z
	face_direction(forward)
	camera_pivot.rotation.y = atan2(-forward.x, -forward.z)
	spring_arm.spring_length = ZOOM_START
	camera.rotation.x = 0.0


## หันตัวละครไปทางทิศที่กำหนด (โมเดลหันหน้าไปทาง +z)
func face_direction(dir: Vector3) -> void:
	if Vector2(dir.x, dir.z).length() > 0.001:
		visual.rotation.y = atan2(dir.x, dir.z)


## เงย (บวก) หรือก้ม (ลบ) มุมกล้อง หน่วยเรเดียน จำกัดตาม GDD 11.2
func tilt_camera(amount: float) -> void:
	camera.rotation.x = tilted(camera.rotation.x, amount)


## มุมเอียงตัวกล้องใหม่ (เรเดียน) หลังเงย/ก้มเพิ่ม amount จำกัดให้มุมมองอยู่ใน -40° ถึง 35°
static func tilted(current: float, amount: float) -> float:
	return clampf(current + amount,
		deg_to_rad(VIEW_PITCH_MIN_DEG - ARM_PITCH_DEG), deg_to_rad(VIEW_PITCH_MAX_DEG - ARM_PITCH_DEG))


## มุมกล้องเทียบแนวนอน (องศา บวก = เงย) จากมุมเอียงตัวกล้อง
static func view_pitch_deg(camera_tilt: float) -> float:
	return ARM_PITCH_DEG + rad_to_deg(camera_tilt)


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_RIGHT:
		var motion: InputEventMouseMotion = event
		camera_pivot.rotation.y -= motion.relative.x * MOUSE_SENSITIVITY
		tilt_camera(-motion.relative.y * MOUSE_SENSITIVITY)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			spring_arm.spring_length = clampf(spring_arm.spring_length - ZOOM_STEP, ZOOM_MIN, ZOOM_MAX)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			spring_arm.spring_length = clampf(spring_arm.spring_length + ZOOM_STEP, ZOOM_MIN, ZOOM_MAX)


func _physics_process(delta: float) -> void:
	var input_dir: Vector2 = Vector2.ZERO
	if input_enabled:
		input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")

	# ทิศเดินตามกล้อง (เฉพาะแนวนอน)
	var yaw: float = camera_pivot.global_rotation.y
	var forward: Vector3 = Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right: Vector3 = Vector3(cos(yaw), 0.0, -sin(yaw))
	var dir: Vector3 = (right * input_dir.x - forward * input_dir.y)
	if dir.length() > 1.0:
		dir = dir.normalized()

	velocity.x = dir.x * WALK_SPEED
	velocity.z = dir.z * WALK_SPEED
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= _gravity * delta
	move_and_slide()

	_walking = dir.length() > 0.05
	_update_footsteps(delta)
	if _walking:
		var target: float = atan2(dir.x, dir.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, target, clampf(TURN_SPEED * delta, 0.0, 1.0))
	_update_animation(delta)


func _update_animation(delta: float) -> void:
	_play_anim("walk" if _walking else "idle")
	# ถ้าโมเดลไม่มีท่าเดิน ให้ขยับขึ้นลงเล็กน้อยแทน (GDD 13.1)
	if _anim == null or not _anim.has_animation("walk"):
		if _walking:
			_bob_time += delta * BOB_SPEED
			model.position.y = absf(sin(_bob_time)) * BOB_HEIGHT
		else:
			_bob_time = 0.0
			model.position.y = 0.0


func _play_anim(anim_name: String) -> void:
	if _anim != null and _anim.has_animation(anim_name) and _anim.current_animation != anim_name:
		_anim.play(anim_name, 0.15)


## เสียงเดิน: ก้าวแรกทันที แล้วทุก 0.35 วินาทีระหว่างเดิน หยุดเมื่อหยุดเดิน (GDD 17.1)
var _step_timer: float = 0.0


func _update_footsteps(delta: float) -> void:
	if not _walking or not is_on_floor():
		_step_timer = 0.0
		return
	_step_timer -= delta
	if _step_timer <= 0.0:
		Sound.play_footstep()
		_step_timer = Sound.FOOTSTEP_INTERVAL
