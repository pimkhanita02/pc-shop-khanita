extends Node3D

## เมืองหิมะวันคริสต์มาสรอบร้าน (GDD หัวข้อ 11.1.2)
## ตำแหน่งทุกอย่างมาจาก Marker3D ในฉากนี้ สคริปต์สร้างรูปทรงที่มาร์กเกอร์ด้วย TownProps
## รถไฟวิ่งตาม TrainPath (หยุดเองเมื่อหยุดเกม เพราะฉากหยุดทำงานตอน get_tree().paused)

const BLINK_SECONDS: float = 0.6
const BULB_RADIUS: float = 0.07
## ขนาดต้นคริสต์มาส (1 = สูง 5 เมตร)
const BIG_TREE_SIZE: float = 1.0
const SHOP_TREE_SIZE: float = 0.4
const GARLAND_STEP: float = 0.35

var built: bool = false
var train: Node3D = null
var train_time: float = 0.0
## ตำแหน่งหลอดไฟทุกดวง (พิกัดของฉากเมือง)
var bulb_positions: Array[Vector3] = []
var bulbs_node: MultiMeshInstance3D = null
var _blink_timer: float = 0.0
var _blink_phase: int = 0


func _ready() -> void:
	build()


## สร้างเมืองทั้งหมด (เรียกซ้ำไม่ได้)
func build() -> void:
	if built:
		return
	built = true
	var i: int = 0
	for m: Node3D in _markers("Houses"):
		var bulbs: Array = []
		TownProps.house(m, TownProps.HOUSE_COLORS[i % TownProps.HOUSE_COLORS.size()], bulbs)
		_add_bulbs(m, bulbs)
		i += 1
	var sizes: Array[float] = [1.0, 1.25, 0.9, 1.15]
	i = 0
	for m: Node3D in _markers("Pines"):
		TownProps.pine(m, sizes[i % sizes.size()])
		i += 1
	for m: Node3D in _markers("Snowmen"):
		TownProps.snowman(m)
	for m: Node3D in _markers("Lamps"):
		TownProps.lamp(m)
	var big: Node3D = get_node_or_null("XmasTree") as Node3D
	if big != null:
		var bulbs_big: Array = []
		TownProps.christmas_tree(big, BIG_TREE_SIZE, bulbs_big)
		_add_bulbs(big, bulbs_big)
	var small: Node3D = get_node_or_null("ShopXmasTree") as Node3D
	if small != null:
		var bulbs_small: Array = []
		TownProps.christmas_tree(small, SHOP_TREE_SIZE, bulbs_small)
		_add_bulbs(small, bulbs_small)
	for m: Node3D in _markers("Garlands"):
		var end: Node3D = m.get_node_or_null("End") as Node3D
		if end == null:
			continue
		var bulbs_g: Array = []
		var count: int = maxi(int(end.position.length() / GARLAND_STEP), 2)
		TownProps.bulb_line(bulbs_g, Vector3.ZERO, end.position, count, 0.12)
		_add_bulbs(m, bulbs_g)
	_build_ground()
	_build_train()
	_build_bulbs()


func _process(delta: float) -> void:
	if train != null:
		train_time += delta
		_place_train()
	_blink_timer += delta
	if _blink_timer >= BLINK_SECONDS:
		_blink_timer = 0.0
		_blink_phase += 1
		_color_bulbs()


## มาร์กเกอร์ลูกของกลุ่ม (เช่น "Houses") เรียงตามลำดับในฉาก
func _markers(group: String) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var g: Node = get_node_or_null(group)
	if g != null:
		for c: Node in g.get_children():
			if c is Marker3D:
				out.append(c as Node3D)
	return out


func _marker_pos(marker_name: String) -> Vector3:
	var m: Node3D = get_node_or_null(marker_name) as Node3D
	return m.position if m != null else Vector3.ZERO


## ตำแหน่งเทียบกับฉากเมือง (ไม่ต้องอยู่ใน tree ก็คำนวณได้)
func relative_transform(node: Node3D) -> Transform3D:
	var t: Transform3D = Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != self:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


func _add_bulbs(root: Node3D, local_points: Array) -> void:
	var xf: Transform3D = relative_transform(root)
	for p: Vector3 in local_points:
		bulb_positions.append(xf * p)


## ถนน ทางเดินจากประตู รั้ว พื้นกล่องชน รางรถไฟ
func _build_ground() -> void:
	TownProps.strip(self, _marker_pos("StreetStart"), _marker_pos("StreetEnd"), 3.0, TownProps.STREET, 0.0)
	TownProps.strip(self, _marker_pos("PathStart"), _marker_pos("PathEnd"), 1.5, Color("E8EDF3"), 0.005)
	var mn: Vector3 = _marker_pos("TownMin")
	var mx: Vector3 = _marker_pos("TownMax")
	TownProps.fence(self, Vector2(mn.x, mn.z), Vector2(mx.x, mx.z))
	TownProps.rails(self, _marker_pos("TrainStart"), _marker_pos("TrainEnd"))


func _build_train() -> void:
	train = TownProps.train()
	add_child(train)
	var d: Vector3 = _marker_pos("TrainEnd") - _marker_pos("TrainStart")
	# รถไฟหน้าหัน +x หมุนให้หันไปทางปลายทาง
	train.rotation.y = atan2(-d.z, d.x)
	_place_train()


func _place_train() -> void:
	var pos: Variant = TrainPath.position_at(train_time, _marker_pos("TrainStart"), _marker_pos("TrainEnd"))
	train.visible = pos != null
	if pos != null:
		train.position = pos


## หลอดไฟทุกดวงเป็น MultiMesh ชุดเดียว (สีต่อหลอด) เรืองแสงเอง ไม่ใช้ไฟจริง
func _build_bulbs() -> void:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = TownProps.sphere_mesh(BULB_RADIUS, 6, 3)
	mm.instance_count = bulb_positions.size()
	for i: int in bulb_positions.size():
		mm.set_instance_transform(i, Transform3D(Basis(), bulb_positions[i]))
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	bulbs_node = MultiMeshInstance3D.new()
	bulbs_node.name = "Bulbs"
	bulbs_node.multimesh = mm
	bulbs_node.material_override = mat
	bulbs_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bulbs_node)
	_color_bulbs()


## กะพริบ: เลื่อนสีของทุกหลอดไป 1 สี
func _color_bulbs() -> void:
	if bulbs_node == null:
		return
	var colors: Array[Color] = TownProps.BULB_COLORS
	for i: int in bulbs_node.multimesh.instance_count:
		bulbs_node.multimesh.set_instance_color(i, colors[(i + _blink_phase) % colors.size()])
