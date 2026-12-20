class_name TownProps
extends RefCounted

## ตัวสร้างของตกแต่งเมืองหิมะวันคริสต์มาสจากรูปทรงพื้นฐาน (GDD หัวข้อ 11.1.2 ข้อยกเว้นเรื่องโมเดล)
## ทุกฟังก์ชันสร้างรูปทรงเป็นลูกของ root (ปกติคือ Marker3D) พิกัดในนี้เป็นพิกัดของตัวของเอง (หน้าหัน +z)
## ไฟประดับ: ใส่ตำแหน่งหลอดไฟ (พิกัดของ root) ลงใน bulbs ให้ฉากเมืองวาดรวมเป็น MultiMesh ชุดเดียว

const INK: Color = Color("3D3550")
const CREAM: Color = Color("FFF6E8")
const WOOD: Color = Color("D9A877")
const WOOD_DARK: Color = Color("A8754A")
const PASTEL_BLUE: Color = Color("BFDDF5")
const BLUE: Color = Color("6FA8E8")
const PINK: Color = Color("F59AB5")
const ORANGE: Color = Color("F7A03C")
const YELLOW: Color = Color("FFD45C")
const MINT: Color = Color("8ED8C0")
const SNOW: Color = Color("F4F8FC")
const RED: Color = Color("E0566E")
const PINE_GREEN: Color = Color("4E9F7A")
const WINDOW_LIGHT: Color = Color("FFE08A")
const STREET: Color = Color("DCE3EC")
const HOUSE_COLORS: Array[Color] = [CREAM, PASTEL_BLUE, PINK, MINT, Color("FFE7A8")]
const BULB_COLORS: Array[Color] = [RED, Color("5CC98A"), YELLOW, BLUE, PINK]

static var _materials: Dictionary = {}
static var _meshes: Dictionary = {}


# ---------- วัสดุและรูปทรง (ใช้ร่วมกัน เว็บจึงลื่น) ----------

static func material(color: Color, glow: bool = false) -> StandardMaterial3D:
	var key: String = color.to_html() + ("g" if glow else "")
	if not _materials.has(key):
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.9
		if glow:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_materials[key] = m
	return _materials[key]


static func box_mesh(size: Vector3) -> BoxMesh:
	var key: String = "box%s" % str(size)
	if not _meshes.has(key):
		var m: BoxMesh = BoxMesh.new()
		m.size = size
		_meshes[key] = m
	return _meshes[key]


## ทรงกระบอก (top = 0 คือกรวย)
static func cylinder_mesh(top: float, bottom: float, height: float, sides: int = 10) -> CylinderMesh:
	var key: String = "cyl%s_%s_%s_%d" % [top, bottom, height, sides]
	if not _meshes.has(key):
		var m: CylinderMesh = CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = bottom
		m.height = height
		m.radial_segments = sides
		m.rings = 1
		_meshes[key] = m
	return _meshes[key]


static func sphere_mesh(radius: float, sides: int = 10, rings: int = 6) -> SphereMesh:
	var key: String = "sph%s_%d_%d" % [radius, sides, rings]
	if not _meshes.has(key):
		var m: SphereMesh = SphereMesh.new()
		m.radius = radius
		m.height = radius * 2.0
		m.radial_segments = sides
		m.rings = rings
		_meshes[key] = m
	return _meshes[key]


static func prism_mesh(size: Vector3) -> PrismMesh:
	var key: String = "prism%s" % str(size)
	if not _meshes.has(key):
		var m: PrismMesh = PrismMesh.new()
		m.size = size
		_meshes[key] = m
	return _meshes[key]


static func torus_mesh(inner: float, outer: float) -> TorusMesh:
	var key: String = "torus%s_%s" % [inner, outer]
	if not _meshes.has(key):
		var m: TorusMesh = TorusMesh.new()
		m.inner_radius = inner
		m.outer_radius = outer
		m.rings = 12
		m.ring_segments = 6
		_meshes[key] = m
	return _meshes[key]


## ใส่รูปทรง 1 ชิ้นเป็นลูกของ parent
static func part(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3,
		rot_deg: Vector3 = Vector3.ZERO, glow: bool = false) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material(color, glow)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## กล่องชนรูปกล่องธรรมดา (กติกา: collision เป็น BoxShape3D)
static func box_collision(parent: Node3D, size: Vector3, center: Vector3) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Body"
	body.position = center
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	parent.add_child(body)
	return body


## หลอดไฟเรียงเป็นเส้นจาก a ถึง b (ห้อยลงตรงกลางได้ด้วย sag)
static func bulb_line(bulbs: Array, a: Vector3, b: Vector3, count: int, sag: float = 0.0) -> void:
	for i: int in count:
		var t: float = float(i) / float(maxi(count - 1, 1))
		bulbs.append(a.lerp(b, t) + Vector3(0, -sag * sin(PI * t), 0))


# ---------- ของในเมือง ----------

## บ้านหลังคาหิมะ กว้าง 4.4 ลึก 3.6 สูงถึงสัน 4.5 เมตร
static func house(root: Node3D, wall: Color, bulbs: Array) -> void:
	part(root, box_mesh(Vector3(4.4, 2.8, 3.6)), wall, Vector3(0, 1.4, 0))
	part(root, box_mesh(Vector3(4.6, 0.2, 3.8)), WOOD_DARK, Vector3(0, 2.85, 0))
	part(root, prism_mesh(Vector3(5.0, 1.6, 4.2)), SNOW, Vector3(0, 3.75, 0))
	part(root, box_mesh(Vector3(0.5, 1.1, 0.5)), RED, Vector3(1.3, 4.0, -0.7))
	part(root, box_mesh(Vector3(0.62, 0.14, 0.62)), SNOW, Vector3(1.3, 4.6, -0.7))
	# ประตู พวงหรีด หน้าต่างเปิดไฟ
	part(root, box_mesh(Vector3(0.9, 1.7, 0.08)), WOOD_DARK, Vector3(0, 0.85, 1.82))
	part(root, sphere_mesh(0.05, 6, 3), YELLOW, Vector3(0.3, 0.85, 1.88))
	part(root, torus_mesh(0.12, 0.24), PINE_GREEN, Vector3(0, 1.95, 1.9), Vector3(90, 0, 0))
	part(root, sphere_mesh(0.07, 6, 3), RED, Vector3(0, 1.72, 1.95))
	for x: float in [-1.4, 1.4]:
		part(root, box_mesh(Vector3(0.9, 0.85, 0.06)), WINDOW_LIGHT, Vector3(x, 1.6, 1.82), Vector3.ZERO, true)
		part(root, box_mesh(Vector3(1.04, 0.1, 0.12)), SNOW, Vector3(x, 1.12, 1.86))
	for side: float in [-1.0, 1.0]:
		part(root, box_mesh(Vector3(0.06, 0.85, 0.9)), WINDOW_LIGHT, Vector3(2.22 * side, 1.6, 0), Vector3.ZERO, true)
	box_collision(root, Vector3(4.4, 2.8, 3.6), Vector3(0, 1.4, 0))
	# ไฟประดับใต้ชายคาและตามจั่วหน้า
	bulb_line(bulbs, Vector3(-2.3, 2.75, 1.98), Vector3(2.3, 2.75, 1.98), 10, 0.12)
	bulb_line(bulbs, Vector3(-2.45, 3.0, 2.12), Vector3(0, 4.5, 2.12), 6)
	bulb_line(bulbs, Vector3(0, 4.5, 2.12), Vector3(2.45, 3.0, 2.12), 6)


## ต้นสนมีหิมะบนยอด
static func pine(root: Node3D, size: float = 1.0) -> void:
	var holder: Node3D = Node3D.new()
	holder.scale = Vector3.ONE * size
	root.add_child(holder)
	part(holder, cylinder_mesh(0.16, 0.2, 0.8, 8), WOOD_DARK, Vector3(0, 0.4, 0))
	var layers: Array = [[1.3, 1.6, 1.4], [1.0, 1.4, 2.3], [0.7, 1.2, 3.1]]
	for l: Array in layers:
		part(holder, cylinder_mesh(0.0, l[0], l[1], 9), PINE_GREEN, Vector3(0, l[2], 0))
		part(holder, cylinder_mesh(0.0, float(l[0]) * 0.35, float(l[1]) * 0.35, 9), SNOW,
			Vector3(0, float(l[2]) + float(l[1]) * 0.33, 0))
	box_collision(root, Vector3(0.5, 2.0, 0.5) * size, Vector3(0, 1.0 * size, 0))


## ต้นคริสต์มาส (size 1 = สูง 5 เมตร) ดาวบนยอด ไฟประดับ ของขวัญรอบโคน
static func christmas_tree(root: Node3D, size: float, bulbs: Array) -> void:
	var holder: Node3D = Node3D.new()
	holder.scale = Vector3.ONE * size
	root.add_child(holder)
	part(holder, cylinder_mesh(0.5, 0.6, 0.5, 10), RED, Vector3(0, 0.25, 0))
	part(holder, cylinder_mesh(0.22, 0.25, 0.6, 8), WOOD_DARK, Vector3(0, 0.75, 0))
	var layers: Array = [[2.2, 1.8, 1.7], [1.75, 1.6, 2.6], [1.3, 1.4, 3.4], [0.85, 1.2, 4.1]]
	for l: Array in layers:
		part(holder, cylinder_mesh(0.0, l[0], l[1], 12), PINE_GREEN, Vector3(0, l[2], 0))
	part(holder, sphere_mesh(0.34, 4, 2), YELLOW, Vector3(0, 4.95, 0), Vector3(0, 45, 0), true)
	# ไฟประดับวนเป็นเกลียวรอบต้น (พิกัดของ root จึงคูณ size)
	var turns: float = 3.5
	var count: int = 44
	for i: int in count:
		var t: float = float(i) / float(count - 1)
		var y: float = lerpf(1.0, 4.4, t)
		var r: float = lerpf(1.95, 0.35, t)
		var a: float = t * turns * TAU
		bulbs.append(Vector3(cos(a) * r, y, sin(a) * r) * size)
	# ของขวัญรอบโคน
	var gifts: Array = [[Vector3(1.3, 0, 0.9), RED, YELLOW], [Vector3(-1.2, 0, 1.0), BLUE, CREAM],
		[Vector3(0.2, 0, 1.6), MINT, RED], [Vector3(-0.9, 0, -1.3), PINK, CREAM], [Vector3(1.1, 0, -1.1), YELLOW, RED]]
	for g: Array in gifts:
		var s: float = 0.5 if g[1] != MINT else 0.65
		var p: Vector3 = g[0]
		part(holder, box_mesh(Vector3(s, s, s)), g[1], p + Vector3(0, s * 0.5, 0))
		part(holder, box_mesh(Vector3(s + 0.02, s + 0.02, 0.1)), g[2], p + Vector3(0, s * 0.5, 0))
		part(holder, box_mesh(Vector3(0.1, s + 0.02, s + 0.02)), g[2], p + Vector3(0, s * 0.5, 0))
	box_collision(root, Vector3(3.6, 5.0, 3.6) * size, Vector3(0, 2.5 * size, 0))


## ตุ๊กตาหิมะ ผ้าพันคอแดง หมวกสีม่วงเข้ม
static func snowman(root: Node3D) -> void:
	part(root, sphere_mesh(0.55, 12, 8), SNOW, Vector3(0, 0.5, 0))
	part(root, sphere_mesh(0.4, 12, 8), SNOW, Vector3(0, 1.25, 0))
	part(root, sphere_mesh(0.28, 12, 8), SNOW, Vector3(0, 1.82, 0))
	part(root, cylinder_mesh(0.0, 0.06, 0.3, 6), ORANGE, Vector3(0, 1.82, 0.38), Vector3(90, 0, 0))
	for x: float in [-0.1, 0.1]:
		part(root, sphere_mesh(0.035, 6, 3), INK, Vector3(x, 1.9, 0.25))
	for y: float in [1.15, 1.32]:
		part(root, sphere_mesh(0.04, 6, 3), INK, Vector3(0, y, 0.39))
	part(root, torus_mesh(0.24, 0.36), RED, Vector3(0, 1.56, 0))
	part(root, box_mesh(Vector3(0.14, 0.4, 0.06)), RED, Vector3(0.18, 1.38, 0.3), Vector3(0, 0, 10))
	part(root, cylinder_mesh(0.3, 0.3, 0.05, 12), INK, Vector3(0, 2.06, 0))
	part(root, cylinder_mesh(0.18, 0.18, 0.35, 12), INK, Vector3(0, 2.25, 0))
	part(root, cylinder_mesh(0.185, 0.185, 0.07, 12), RED, Vector3(0, 2.13, 0))
	box_collision(root, Vector3(1.1, 2.2, 1.1), Vector3(0, 1.1, 0))


## เสาไฟถนนลายลูกกวาดแดงขาว โคมเรืองแสง
static func lamp(root: Node3D) -> void:
	for i: int in 6:
		part(root, cylinder_mesh(0.08, 0.08, 0.5, 8), RED if i % 2 == 0 else SNOW, Vector3(0, 0.25 + i * 0.5, 0))
	part(root, cylinder_mesh(0.2, 0.14, 0.12, 8), INK, Vector3(0, 3.06, 0))
	part(root, sphere_mesh(0.24, 10, 6), WINDOW_LIGHT, Vector3(0, 3.3, 0), Vector3.ZERO, true)
	part(root, cylinder_mesh(0.0, 0.3, 0.22, 8), INK, Vector3(0, 3.62, 0))
	part(root, torus_mesh(0.14, 0.24), PINE_GREEN, Vector3(0, 2.6, 0))
	part(root, sphere_mesh(0.08, 6, 3), RED, Vector3(0, 2.6, 0.2))
	box_collision(root, Vector3(0.35, 3.4, 0.35), Vector3(0, 1.7, 0))


## แผ่นทางเดิน/ถนน จาก a ถึง b (พิกัดของ root) กว้าง width
static func strip(root: Node3D, a: Vector3, b: Vector3, width: float, color: Color, y: float) -> void:
	var d: Vector3 = b - a
	var mi: MeshInstance3D = part(root, box_mesh(Vector3(width, 0.02, d.length())), color,
		(a + b) * 0.5 + Vector3(0, y, 0))
	mi.rotation.y = atan2(d.x, d.z)


## รั้วไม้รอบเมือง + กล่องชนขอบเมือง + พื้นกล่องชนทั้งเมือง (min/max เป็นพิกัดของ root)
static func fence(root: Node3D, min_xz: Vector2, max_xz: Vector2) -> void:
	var corners: Array[Vector3] = [Vector3(min_xz.x, 0, min_xz.y), Vector3(max_xz.x, 0, min_xz.y),
		Vector3(max_xz.x, 0, max_xz.y), Vector3(min_xz.x, 0, max_xz.y)]
	var posts: Array[Transform3D] = []
	for i: int in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		var d: Vector3 = b - a
		var seg_len: float = d.length()
		var yaw: float = atan2(d.x, d.z)
		var mid: Vector3 = (a + b) * 0.5
		for h: float in [0.45, 0.85]:
			var rail: MeshInstance3D = part(root, box_mesh(Vector3(0.08, 0.12, seg_len)), WOOD, mid + Vector3(0, h, 0))
			rail.rotation.y = yaw
		var n: int = int(seg_len / 2.0)
		for k: int in n:
			posts.append(Transform3D(Basis(), a.lerp(b, float(k) / float(n)) + Vector3(0, 0.55, 0)))
		# กล่องชนขอบเมือง สูง 2 เมตร หนา 0.4 เมตร
		var wall: StaticBody3D = box_collision(root, Vector3(0.4, 2.0, seg_len + 0.4), mid + Vector3(0, 1.0, 0))
		wall.rotation.y = yaw
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = box_mesh(Vector3(0.16, 1.1, 0.16))
	mm.instance_count = posts.size()
	for i: int in posts.size():
		mm.set_instance_transform(i, posts[i])
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = "FencePosts"
	mmi.multimesh = mm
	mmi.material_override = material(WOOD)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)
	# พื้นกล่องชนทั้งเมือง ผิวบนอยู่ที่ y = 0
	var size: Vector2 = max_xz - min_xz + Vector2(2, 2)
	var center: Vector2 = (min_xz + max_xz) * 0.5
	box_collision(root, Vector3(size.x, 0.2, size.y), Vector3(center.x, -0.1, center.y))


## รางรถไฟจาก a ถึง b (พิกัดของ root): ราง 2 เส้น + หมอนรองราง
static func rails(root: Node3D, a: Vector3, b: Vector3) -> void:
	var d: Vector3 = b - a
	var yaw: float = atan2(d.x, d.z)
	var side: Vector3 = Vector3(d.z, 0, -d.x).normalized()
	for s: float in [-0.6, 0.6]:
		var r: MeshInstance3D = part(root, box_mesh(Vector3(0.1, 0.12, d.length())), INK,
			(a + b) * 0.5 + side * s + Vector3(0, 0.12, 0))
		r.rotation.y = yaw
	var n: int = int(d.length())
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = box_mesh(Vector3(1.7, 0.08, 0.3))
	mm.instance_count = n
	for k: int in n:
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, yaw + PI * 0.5), a.lerp(b, (k + 0.5) / n) + Vector3(0, 0.04, 0)))
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = "Sleepers"
	mmi.multimesh = mm
	mmi.material_override = material(WOOD_DARK)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)


## รถไฟคริสต์มาส: หัวรถจักรแดง + ตู้ 3 ตู้ หน้าหัน +x (ทิศที่วิ่ง) มีควันจากปล่อง
static func train() -> Node3D:
	var t: Node3D = Node3D.new()
	t.name = "Train"
	# หัวรถจักร
	part(t, box_mesh(Vector3(3.4, 0.35, 1.4)), INK, Vector3(0, 0.55, 0))
	part(t, cylinder_mesh(0.55, 0.55, 2.0, 14), RED, Vector3(0.55, 1.25, 0), Vector3(0, 0, 90))
	part(t, cylinder_mesh(0.56, 0.56, 0.12, 14), YELLOW, Vector3(1.2, 1.25, 0), Vector3(0, 0, 90))
	part(t, cylinder_mesh(0.56, 0.56, 0.12, 14), YELLOW, Vector3(0.1, 1.25, 0), Vector3(0, 0, 90))
	part(t, sphere_mesh(0.2, 8, 4), WINDOW_LIGHT, Vector3(1.58, 1.3, 0), Vector3.ZERO, true)
	part(t, cylinder_mesh(0.25, 0.17, 0.7, 10), INK, Vector3(1.15, 2.05, 0))
	part(t, box_mesh(Vector3(1.3, 1.7, 1.5)), RED, Vector3(-0.95, 1.45, 0))
	part(t, box_mesh(Vector3(0.7, 0.6, 1.52)), WINDOW_LIGHT, Vector3(-0.95, 1.75, 0), Vector3.ZERO, true)
	part(t, box_mesh(Vector3(1.6, 0.16, 1.75)), SNOW, Vector3(-0.95, 2.38, 0))
	part(t, prism_mesh(Vector3(0.9, 0.5, 1.3)), YELLOW, Vector3(1.85, 0.45, 0), Vector3(0, 0, -90))
	for x: float in [-1.1, 0.0, 1.0]:
		for z: float in [-0.72, 0.72]:
			part(t, cylinder_mesh(0.36, 0.36, 0.12, 12), INK, Vector3(x, 0.4, z), Vector3(90, 0, 0))
	# ควัน
	var smoke: CPUParticles3D = CPUParticles3D.new()
	smoke.name = "Smoke"
	smoke.position = Vector3(1.15, 2.45, 0)
	smoke.amount = 24
	smoke.lifetime = 1.6
	smoke.local_coords = false
	smoke.mesh = sphere_mesh(0.16, 6, 3)
	smoke.material_override = material(Color("EEF1F5"))
	smoke.direction = Vector3(0, 1, 0)
	smoke.spread = 15.0
	smoke.gravity = Vector3(0, 0.4, 0)
	smoke.initial_velocity_min = 0.8
	smoke.initial_velocity_max = 1.2
	smoke.scale_amount_min = 0.8
	smoke.scale_amount_max = 2.0
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(smoke)
	# ตู้ 3 ตู้
	var colors: Array[Color] = [Color("5CC98A"), BLUE, PINK]
	for i: int in 3:
		var x: float = -3.6 - i * 3.1
		part(t, box_mesh(Vector3(0.6, 0.12, 0.2)), INK, Vector3(x + 1.55, 0.6, 0))
		part(t, box_mesh(Vector3(2.7, 0.3, 1.4)), INK, Vector3(x, 0.55, 0))
		part(t, box_mesh(Vector3(2.6, 1.25, 1.4)), colors[i], Vector3(x, 1.32, 0))
		part(t, box_mesh(Vector3(2.62, 0.14, 1.42)), YELLOW, Vector3(x, 1.05, 0))
		part(t, box_mesh(Vector3(2.8, 0.16, 1.6)), SNOW, Vector3(x, 2.02, 0))
		for wx: float in [-0.7, 0.0, 0.7]:
			part(t, box_mesh(Vector3(0.45, 0.4, 1.42)), WINDOW_LIGHT, Vector3(x + wx, 1.5, 0), Vector3.ZERO, true)
		for wx: float in [-0.85, 0.85]:
			for z: float in [-0.72, 0.72]:
				part(t, cylinder_mesh(0.3, 0.3, 0.12, 12), INK, Vector3(x + wx, 0.4, z), Vector3(90, 0, 0))
	# ของขวัญบนหลังคาตู้สุดท้าย
	part(t, box_mesh(Vector3(0.6, 0.6, 0.6)), RED, Vector3(-9.8 + 0.4, 2.4, 0))
	part(t, box_mesh(Vector3(0.62, 0.62, 0.12)), YELLOW, Vector3(-9.8 + 0.4, 2.4, 0))
	part(t, box_mesh(Vector3(0.45, 0.45, 0.45)), MINT, Vector3(-9.8 - 0.5, 2.32, 0.2))
	return t
