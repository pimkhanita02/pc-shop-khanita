extends Node3D

## ฉากโลกร้าน 3 มิติ (GDD หัวข้อ 11.1)
## ตำแหน่งทุกจุดอยู่ใน Marker3D ตามชื่อใน GDD โค้ดอื่นเรียก get_marker("ชื่อ") เท่านั้น

const MARKER_NAMES: Array[String] = [
	"PlayerSpawn", "OrderCounter", "AssemblyDesk", "DeskTop",
	"Shelf1", "Shelf2", "Shelf3", "Shelf4",
	"ShelfSlot1", "ShelfSlot2", "ShelfSlot3", "ShelfSlot4",
	"CustomerStand1", "CustomerStand2", "CustomerStand3", "CustomerStand4",
	"CustomerSpawn", "ShopSign", "Generator",
]
const MAX_SHELVES: int = 4


## หา Marker3D ตามชื่อใน GDD
func get_marker(marker_name: String) -> Marker3D:
	var m: Node = find_child(marker_name, true, false)
	if m == null:
		push_error("ไม่พบ Marker3D: " + marker_name)
	return m as Marker3D


## แสดงชั้นวางเท่าจำนวนช่องที่มี (ช่อง 3–4 ซ่อนจนกว่าจะอัปเกรด)
func set_shelf_count(count: int) -> void:
	for i: int in range(1, MAX_SHELVES + 1):
		_set_furniture_active(get_marker("Shelf%d" % i), i <= count)


## ป้ายร้านเหนือประตู (ซ่อนจนกว่าจะซื้ออัปเกรด)
func set_sign_visible(on: bool) -> void:
	_set_furniture_active(get_marker("ShopSign"), on)


## ซ่อนหรือแสดงเฟอร์นิเจอร์ พร้อมปิด/เปิดกล่องชน
func _set_furniture_active(marker: Node3D, on: bool) -> void:
	if marker == null:
		return
	marker.visible = on
	for shape: Node in marker.find_children("*", "CollisionShape3D", true, false):
		(shape as CollisionShape3D).set_deferred("disabled", not on)
