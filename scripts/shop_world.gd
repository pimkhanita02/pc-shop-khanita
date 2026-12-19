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


# ---------- โมเดลบนโต๊ะประกอบ (GDD หัวข้อ 13.1.1 นับจาก DeskTop) ----------

const MODEL_DIR: String = "res://Game-Asset/Model/"
## ตำแหน่งชิ้นส่วนบนโต๊ะ นับจาก Marker3D DeskTop (ค่าตามตาราง GDD 13.1.1)
const DESK_OFFSETS: Dictionary = {
	"case": Vector3(-0.65, 0, -0.1),
	"mainboard": Vector3(-0.2, 0, -0.1),
	"psu": Vector3(0.25, 0, -0.15),
	"gpu": Vector3(0.6, 0, -0.12),
	"cpu": Vector3(-0.2, 0, 0.22),
	"ram": Vector3(0.1, 0, 0.22),
	"storage": Vector3(0.4, 0, 0.22),
}
const PART_MODELS: Dictionary = {
	"case": "parts/case_open.glb",
	"mainboard": "parts/mainboard.glb",
	"cpu": "parts/cpu.glb",
	"ram": "parts/ram.glb",
	"gpu": "parts/gpu.glb",
	"storage": "parts/storage.glb",
	"psu": "parts/psu.glb",
}
const PC_OFFICE_MODEL: String = "pc/pc_office.glb"
const PC_GAMING_MODEL: String = "pc/pc_gaming.glb"
## ชิ้นส่วนเล็กเห็นยากจากกล้อง ขยายได้ไม่เกิน 2 เท่า (GDD 13.1)
const SMALL_PART_SCALE: Dictionary = {"cpu": 2.0, "ram": 1.6, "storage": 1.6}


## วาดโมเดลบนโต๊ะใหม่ตามชิ้นส่วนในช่อง และเครื่องรอวางล่าสุด
## build = หมวด -> id, latest_pc = เครื่องรอวางล่าสุด ({} = ไม่มี)
func update_desk(build: Dictionary, latest_pc: Dictionary) -> void:
	var desk_top: Marker3D = get_marker("DeskTop")
	if desk_top == null:
		return
	var holder: Node3D = desk_top.get_node_or_null("DeskItems") as Node3D
	if holder != null:
		desk_top.remove_child(holder)
		holder.queue_free()
	holder = Node3D.new()
	holder.name = "DeskItems"
	desk_top.add_child(holder)

	for cat: String in PART_MODELS:
		if String(build.get(cat, "")) == "":
			continue
		var node: Node3D = spawn_model(String(PART_MODELS[cat]), String(PCBuild.CATEGORY_NAMES[cat]))
		node.name = cat
		node.position = DESK_OFFSETS[cat]
		node.scale = Vector3.ONE * float(SMALL_PART_SCALE.get(cat, 1.0))
		holder.add_child(node)

	# มีเคสในช่อง = แสดง case_open แทนเครื่องรอวาง / ไม่มี = แสดงเครื่องรอวางล่าสุด 1 เครื่อง
	if String(build.get("case", "")) == "" and not latest_pc.is_empty():
		var path: String = PC_GAMING_MODEL if PCBuild.is_gaming(latest_pc) else PC_OFFICE_MODEL
		var pc: Node3D = spawn_model(path, PCBuild.machine_type(latest_pc))
		pc.name = "PendingPC"
		pc.position = DESK_OFFSETS["case"]
		holder.add_child(pc)


## โหลดโมเดลจาก Game-Asset/Model/ ถ้าไฟล์หาย แสดงกล่องสีพร้อมชื่อแทน (เกมเล่นต่อได้)
func spawn_model(relative_path: String, label_text: String) -> Node3D:
	var path: String = MODEL_DIR + relative_path
	if ResourceLoader.exists(path):
		var packed: PackedScene = load(path) as PackedScene
		if packed != null:
			return packed.instantiate() as Node3D
	push_warning("ไม่พบโมเดล: " + path)
	var root: Node3D = Node3D.new()
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.15, 0.15, 0.15)
	mesh.mesh = box
	mesh.position.y = 0.075
	root.add_child(mesh)
	var l: Label3D = Label3D.new()
	l.text = label_text
	l.font = load("res://Game-Asset/Font/Sarabun-Bold.ttf") as Font
	l.font_size = 32
	l.pixel_size = 0.004
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position.y = 0.25
	root.add_child(l)
	return root
