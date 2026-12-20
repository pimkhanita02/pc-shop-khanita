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
## ตลาดนัด หมู่บ้านซานต้า คนเดินถนน (GDD 11.1.3)
const STALL_ROOFS: Array[Color] = [TownProps.RED, TownProps.BLUE, TownProps.MINT, TownProps.PINK, TownProps.ORANGE, TownProps.RED]
const STALL_TITLES: Array[String] = ["ช็อกโกแลตร้อน", "ขนมปังขิง", "ของขวัญ", "ไฟประดับ", "ถุงเท้าซานต้า", "มันเผา"]
const RINK_SIZE: Vector2 = Vector2(11.0, 7.0)
## วงรีที่ตุ๊กตาหิมะไถล (รัศมี x, z) และความเร็วเชิงมุม
const SLIDE_RADIUS: Vector2 = Vector2(4.0, 2.2)
const SLIDE_SPEEDS: Array[float] = [0.45, 0.35, 0.55]
const CAROUSEL_SPEED: float = 0.3
const HORSE_BOB: float = 0.15
const PEOPLE_PER_ROUTE: Dictionary = {"Route1": 3, "Route2": 2, "Route3": 1}
const PEOPLE_MODELS: Array[String] = [
	"res://Game-Asset/Model/characters/npc_student.glb",
	"res://Game-Asset/Model/characters/npc_office.glb",
	"res://Game-Asset/Model/characters/npc_gamer.glb",
]
const EXTRA_SNOW_AMOUNT: int = 250

var anim_time: float = 0.0
var carousel_spinner: Node3D = null
var carousel_horses: Array = []
var sliders: Array[Node3D] = []
## คนเดินถนน: แต่ละคนเป็น {"node", "points", "distance"}
var people: Array[Dictionary] = []
## ซานต้าบินผ่านฟ้า และดาว (GDD 11.1.3)
const SANTA_SPEED: float = 8.0
const SANTA_WAIT: float = 12.0
const SANTA_BOB: float = 0.6
const STAR_COUNT: int = 160
const STAR_RADIUS: float = 45.0
const STAR_SEED: int = 2512
var flying_santa: Node3D = null
var santa_time: float = 0.0
var stars_node: MultiMeshInstance3D = null
var _star_material: StandardMaterial3D = null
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
	_build_market()
	_build_santa_village()
	_build_ground()
	_build_train()
	_build_people()
	_build_flying_santa()
	_build_stars()
	_build_extra_snow()
	_build_bulbs()


func _process(delta: float) -> void:
	if train != null:
		train_time += delta
		_place_train()
	anim_time += delta
	_animate(delta)
	_update_sky(delta)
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


# ---------- ตลาดนัดคริสต์มาส ลานสเก็ต ม้าหมุน (GDD 11.1.3) ----------

func _build_market() -> void:
	var i: int = 0
	for m: Node3D in _markers("Stalls"):
		var bulbs: Array = []
		var goods: Array = TownProps.BULB_COLORS.duplicate()
		goods.shuffle()
		TownProps.stall(m, STALL_ROOFS[i % STALL_ROOFS.size()], STALL_TITLES[i % STALL_TITLES.size()], goods, bulbs)
		_add_bulbs(m, bulbs)
		i += 1
	var rink: Node3D = get_node_or_null("IceRink") as Node3D
	if rink != null:
		var bulbs_r: Array = []
		TownProps.ice_rink(rink, RINK_SIZE.x, RINK_SIZE.y, bulbs_r)
		_add_bulbs(rink, bulbs_r)
		for k: int in SLIDE_SPEEDS.size():
			var s: Node3D = Node3D.new()
			s.name = "Slider%d" % (k + 1)
			rink.add_child(s)
			TownProps.snowman(s, false)
			s.scale = Vector3.ONE * 0.8
			sliders.append(s)
	var car: Node3D = get_node_or_null("Carousel") as Node3D
	if car != null:
		var bulbs_c: Array = []
		var parts: Array = TownProps.carousel(car, bulbs_c)
		carousel_spinner = parts[0]
		carousel_horses = parts[1]
		_add_bulbs(car, bulbs_c)
	_animate(0.0)


# ---------- หมู่บ้านซานต้า ----------

func _build_santa_village() -> void:
	var factory: Node3D = get_node_or_null("ToyFactory") as Node3D
	if factory != null:
		var bulbs_f: Array = []
		TownProps.toy_factory(factory, bulbs_f)
		_add_bulbs(factory, bulbs_f)
	var sl: Node3D = get_node_or_null("SantaSleigh") as Node3D
	if sl != null:
		TownProps.sleigh(sl)
	var gifts: Node3D = get_node_or_null("GiftPile") as Node3D
	if gifts != null:
		TownProps.gift_pile(gifts)
	var mail: Node3D = get_node_or_null("SantaMailbox") as Node3D
	if mail != null:
		TownProps.mailbox(mail)
	var colors: Array[Color] = [TownProps.RED, TownProps.ELF_GREEN]
	var i: int = 0
	for m: Node3D in _markers("ElfHouses"):
		var bulbs: Array = []
		TownProps.house(m, colors[i % colors.size()], bulbs)
		_add_bulbs(m, bulbs)
		i += 1


# ---------- คนเดินถนน (ของตกแต่ง ไม่ใช่ลูกค้า) ----------

## จุดของเส้นทาง (พิกัดของฉากเมือง)
func route_points(route_name: String) -> Array:
	var pts: Array = []
	var r: Node3D = get_node_or_null("People/" + route_name) as Node3D
	if r == null:
		return pts
	var xf: Transform3D = relative_transform(r)
	for c: Node in r.get_children():
		if c is Marker3D:
			pts.append(xf * (c as Node3D).position)
	return pts


func _build_people() -> void:
	var model_i: int = 0
	for route_name: String in PEOPLE_PER_ROUTE:
		var pts: Array = route_points(route_name)
		if pts.size() < 2:
			continue
		var count: int = int(PEOPLE_PER_ROUTE[route_name])
		for k: int in count:
			var holder: Node3D = Node3D.new()
			holder.name = "Walker_%s_%d" % [route_name, k + 1]
			add_child(holder)
			var path: String = PEOPLE_MODELS[model_i % PEOPLE_MODELS.size()]
			model_i += 1
			if ResourceLoader.exists(path):
				var model: Node3D = (load(path) as PackedScene).instantiate() as Node3D
				holder.add_child(model)
				var ap: AnimationPlayer = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
				if ap != null and ap.has_animation("walk"):
					ap.get_animation("walk").loop_mode = Animation.LOOP_LINEAR
					ap.play("walk")
			people.append({"node": holder, "points": pts, "distance": WalkRoute.start_offset(pts, k, count)})
	_place_people()


func _place_people() -> void:
	for p: Dictionary in people:
		var n: Node3D = p["node"]
		n.position = WalkRoute.position_at(p["points"], float(p["distance"]))
		n.rotation.y = WalkRoute.heading_at(p["points"], float(p["distance"]))


# ---------- การเคลื่อนไหว (หยุดเองเมื่อหยุดเกม) ----------

func _animate(delta: float) -> void:
	if carousel_spinner != null:
		carousel_spinner.rotation.y += CAROUSEL_SPEED * delta
		for i: int in carousel_horses.size():
			var h: Node3D = carousel_horses[i]
			h.position.y = 1.0 + HORSE_BOB * sin(anim_time * 2.0 + i * 1.3)
	for i: int in sliders.size():
		var a: float = anim_time * SLIDE_SPEEDS[i] + TAU * float(i) / float(sliders.size())
		var s: Node3D = sliders[i]
		s.position = Vector3(cos(a) * SLIDE_RADIUS.x, 0.06, sin(a) * SLIDE_RADIUS.y)
		# หันตามทิศที่ไถล และเอียงเล็กน้อย
		var vel: Vector3 = Vector3(-sin(a) * SLIDE_RADIUS.x, 0, cos(a) * SLIDE_RADIUS.y)
		s.rotation = Vector3(0, atan2(vel.x, vel.z), 0.12 * sin(anim_time * 3.0 + i))
	if delta > 0.0:
		for p: Dictionary in people:
			p["distance"] = float(p["distance"]) + WalkRoute.SPEED * delta
		_place_people()


# ---------- หิมะเหนือเมืองส่วนขยาย ----------

## ใช้เกล็ดแบบเดียวกับ Snowfall ของฉากโลก (ถ้ายังไม่อยู่ในฉากโลก ข้ามไป)
func _build_extra_snow() -> void:
	var src: CPUParticles3D = get_parent().get_node_or_null("Snowfall") as CPUParticles3D if get_parent() != null else null
	if src == null:
		return
	var mn: Vector3 = _marker_pos("TownMin")
	var mx: Vector3 = _marker_pos("TownMax")
	var half_x: float = (mx.x - 20.0) * 0.5
	for side: float in [-1.0, 1.0]:
		var s: CPUParticles3D = src.duplicate() as CPUParticles3D
		s.name = "SnowfallWest" if side < 0.0 else "SnowfallEast"
		s.amount = EXTRA_SNOW_AMOUNT
		s.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		s.emission_box_extents = Vector3(half_x, 0.2, (mx.z - mn.z) * 0.5)
		s.position = Vector3(side * (20.0 + half_x), src.position.y, (mn.z + mx.z) * 0.5)
		add_child(s)


# ---------- ซานต้าขี่เลื่อนบินผ่านฟ้า ----------

func _build_flying_santa() -> void:
	if get_node_or_null("SkyStart") == null or get_node_or_null("SkyEnd") == null:
		return
	flying_santa = Node3D.new()
	flying_santa.name = "FlyingSanta"
	add_child(flying_santa)
	TownProps.sleigh(flying_santa, false)
	TownProps.santa(flying_santa, Vector3(-1.9, 1.1, 0))
	TownProps.sparkle_trail(flying_santa, Vector3(-3.4, 0.6, 0))
	var d: Vector3 = _marker_pos("SkyEnd") - _marker_pos("SkyStart")
	# เลื่อนหันหน้า +x หมุนให้หันไปทางปลายทาง
	flying_santa.rotation.y = atan2(-d.z, d.x)
	_place_santa()


func _place_santa() -> void:
	if flying_santa == null:
		return
	var pos: Variant = TrainPath.position_at(santa_time, _marker_pos("SkyStart"), _marker_pos("SkyEnd"), SANTA_SPEED, SANTA_WAIT)
	flying_santa.visible = pos != null
	if pos != null:
		flying_santa.position = (pos as Vector3) + Vector3(0, SANTA_BOB * sin(santa_time * 1.5), 0)


# ---------- ดาวบนฟ้า ----------

## ตำแหน่งดาวบนโดม (สุ่มแบบคงที่ด้วย seed เดิม) มุมเงย 15–85°
static func star_points() -> Array[Vector3]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = STAR_SEED
	var out: Array[Vector3] = []
	for i: int in STAR_COUNT:
		var yaw: float = rng.randf() * TAU
		var elev: float = deg_to_rad(rng.randf_range(15.0, 85.0))
		out.append(Vector3(cos(yaw) * cos(elev), sin(elev), sin(yaw) * cos(elev)) * STAR_RADIUS)
	return out


func _build_stars() -> void:
	var pts: Array[Vector3] = star_points()
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = TownProps.sphere_mesh(0.16, 4, 2)
	mm.instance_count = pts.size()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = STAR_SEED + 1
	for i: int in pts.size():
		var s: float = rng.randf_range(0.6, 1.5)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * s), pts[i]))
	_star_material = StandardMaterial3D.new()
	_star_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_star_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_star_material.albedo_color = Color(1.0, 0.97, 0.85, 0.0)
	stars_node = MultiMeshInstance3D.new()
	stars_node.name = "Stars"
	stars_node.multimesh = mm
	stars_node.material_override = _star_material
	stars_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stars_node.top_level = true
	stars_node.visible = false
	add_child(stars_node)


## ความมืดปัจจุบัน (จากฉากโลก ShopWorld.dusk ถ้าไม่มี = กลางวัน)
func current_dusk() -> float:
	var p: Node = get_parent()
	if p != null and "dusk" in p:
		return float(p.get("dusk"))
	return 0.0


func _update_sky(delta: float) -> void:
	santa_time += delta
	_place_santa()
	if stars_node != null:
		var a: float = Dusk.star_alpha(current_dusk())
		stars_node.visible = a > 0.0
		_star_material.albedo_color.a = a
		# โดมดาวเลื่อนตามกล้องเสมอ ดาวจึงอยู่ไกลเท่าเดิมทุกที่ในเมือง
		var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
		if cam != null:
			stars_node.global_position = cam.global_position
