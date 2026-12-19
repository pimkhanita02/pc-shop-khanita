class_name Interactable
extends Node3D

## จุดใช้งานในโลก 3 มิติ (ระบบ "กด E" กลาง GDD หัวข้อ 11.2)
## วางเป็นลูกของ Marker3D (เช่น OrderCounter/Interact) ตำแหน่งจึงตามมาร์กเกอร์เอง
## ขั้นต่อไปเพิ่มจุดใช้งานได้ด้วยการวาง node นี้ แล้วต่อสัญญาณ interacted

signal interacted(source: Interactable)

const GROUP: String = "interactable"

## รหัสจุดใช้งาน เช่น "order" "assembly" "generator"
@export var action_id: String = ""
## ข้อความกลางจอล่าง เช่น "กด E เพื่อสั่งชิ้นส่วน"
@export var prompt_text: String = ""
## ระยะใช้งาน (เมตร) วัดบนพื้นราบ: 1.5 ทั่วไป, 2 สำหรับลูกค้า
@export var radius: float = 1.5
## เลขช่อง (ใช้กับชั้นวาง 0–3) -1 = ไม่ใช้
@export var slot: int = -1
## ปิดชั่วคราวได้ (เช่น ชั้นวางที่ยังไม่ปลดล็อก)
@export var enabled: bool = true


func _enter_tree() -> void:
	add_to_group(GROUP)


## ใช้งานได้ไหม (ต้องเปิดอยู่และมองเห็นในฉาก)
func is_usable() -> bool:
	return enabled and is_visible_in_tree()


## ระยะบนพื้นราบจากจุดที่กำหนด
func flat_distance_to(point: Vector3) -> float:
	var p: Vector3 = global_position
	return Vector2(p.x - point.x, p.z - point.z).length()


func trigger() -> void:
	interacted.emit(self)
