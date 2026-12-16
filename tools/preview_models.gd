extends SceneTree

## ตรวจโมเดล 3 มิติ (.glb) ใน Game-Asset/Model/ เทียบกับตาราง GDD หัวข้อ 13.1
## แล้วถ่ายภาพโมเดลทั้งหมดเรียงกันบนพื้น ให้ AI เปิดดูงานได้
## ต้องเปิดหน้าต่าง (ห้ามใส่ --headless เพราะ headless ไม่วาดภาพ)
##
##   godot --path . -s res://tools/preview_models.gd -- [โฟลเดอร์] [ไฟล์ภาพ]
##
## ตัวอย่าง:
##   godot --path . -s res://tools/preview_models.gd
##   godot --path . -s res://tools/preview_models.gd -- Game-Asset/Model/characters screenshots/models_char.png
##
## ผลที่พิมพ์ออกมา (ต่อไฟล์): ขนาดจริง กว้าง x สูง x ลึก (เมตร), ฐานอยู่ที่ y เท่าไร, จำนวนสามเหลี่ยม,
## ขนาดไฟล์, ท่าทางที่มี และปัญหา: MISSING SIZE BASE TRIS FILESIZE BROKEN
## โมเดลที่กว้างเกิน 5 เมตร (เช่น ห้อง) ตรวจตัวเลขแต่ไม่วางในภาพ

const SIZE_TOLERANCE := 0.10
const GAP := 0.4
const MAX_FILE_MB := 3.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var folder: String = args[0] if args.size() > 0 else "Game-Asset/Model"
	var out_path: String = args[1] if args.size() > 1 else "screenshots/models.png"
	_run(folder.trim_prefix("res://"), out_path)


func _run(folder: String, out_path: String) -> void:
	var problems := 0
	var expected := _read_gdd_list()
	for rel: String in expected.keys():
		if rel.begins_with(folder) and not FileAccess.file_exists("res://" + rel):
			print("MISSING ", rel)
			problems += 1

	var files: Array[String] = []
	_collect("res://" + folder, files)
	files.sort()

	var world := Node3D.new()
	root.add_child(world)
	# รอให้หน้าต่างพร้อมก่อน node จึงจะอยู่ใน tree และอ่านตำแหน่งได้
	await process_frame
	_add_stage(world)

	var x := 0.0
	var tallest := 1.0
	for i in files.size():
		var path := files[i]
		var rel := path.trim_prefix("res://")
		var packed := load(path) as PackedScene
		if packed == null:
			print("BROKEN ", rel, " โหลดไม่ได้ (ลองรัน godot --headless --path . --import ก่อน)")
			problems += 1
			continue
		var inst := packed.instantiate() as Node3D
		if inst == null:
			print("BROKEN ", rel, " ไม่ใช่โมเดล 3 มิติ")
			problems += 1
			continue
		world.add_child(inst)
		var box := _aabb(inst)
		var tris := _triangles(inst)
		var anims := _animations(inst)
		var mb := _file_mb(path)
		print("%d) %s  ขนาด %.2f x %.2f x %.2f ม.  ฐาน y=%.2f  สามเหลี่ยม %d  ไฟล์ %.1f MB  ท่าทาง %s" % [
			i + 1, rel, box.size.x, box.size.y, box.size.z, box.position.y, tris, mb,
			", ".join(anims) if anims.size() > 0 else "-"])

		if absf(box.position.y) > 0.05:
			print("BASE ", rel, " ฐานไม่อยู่ที่ y = 0 (อยู่ที่ %.2f)" % box.position.y)
			problems += 1
		var budget := _tri_budget(rel)
		if tris > budget:
			print("TRIS ", rel, " มี %d สามเหลี่ยม เกินกำหนด %d" % [tris, budget])
			problems += 1
		if mb > MAX_FILE_MB:
			print("FILESIZE ", rel, " %.1f MB เกิน %.0f MB" % [mb, MAX_FILE_MB])
			problems += 1
		if expected.has(rel):
			var want: Vector3 = expected[rel]
			var msg := _compare_size(box.size, want)
			if msg != "":
				print("SIZE ", rel, " ", msg)
				problems += 1
		else:
			print("NOTE ", rel, " ไม่อยู่ในตาราง GDD หัวข้อ 13.1")

		if box.size.x > 5.0 or box.size.z > 5.0:
			inst.visible = false
			continue
		inst.position.x = x - box.position.x
		inst.position.z = -box.get_center().z
		x += box.size.x + GAP
		tallest = maxf(tallest, box.size.y)

	_add_camera(world, x, tallest)
	for i in 30:
		await process_frame
	var image := root.get_texture().get_image()
	var full_path := ProjectSettings.globalize_path("res://").path_join(out_path)
	DirAccess.make_dir_recursive_absolute(full_path.get_base_dir())
	if image.save_png(full_path) != OK:
		push_error("บันทึกภาพไม่ได้: " + full_path)
		quit(1)
		return
	print("PREVIEW ", full_path)
	print("MODELS_OK" if problems == 0 else "MODELS_PROBLEMS %d" % problems)
	quit()


func _add_stage(world: Node3D) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.80, 0.84, 0.90)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.3
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_energy = 0.8
	world.add_child(sun)

	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(60, 60)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.64, 0.68)
	floor_mesh.material = mat
	var floor_node := MeshInstance3D.new()
	floor_node.mesh = floor_mesh
	world.add_child(floor_node)


func _add_camera(world: Node3D, width: float, tallest: float) -> void:
	var cam := Camera3D.new()
	world.add_child(cam)
	var span := maxf(width, 2.0)
	var center := Vector3(span / 2.0, tallest * 0.45, 0)
	cam.position = center + Vector3(0, tallest * 0.6 + span * 0.15, span * 0.55 + tallest * 0.8)
	cam.look_at(center)
	cam.current = true


## กรอบรวมของ mesh ทุกชิ้นในโมเดล (พิกัดโลก)
func _aabb(node: Node3D) -> AABB:
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	var total := AABB()
	var first := true
	for m: Node in meshes:
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var b: AABB = mi.global_transform * mi.get_aabb()
		total = b if first else total.merge(b)
		first = false
	return total


func _triangles(node: Node3D) -> int:
	var count := 0
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for m: Node in meshes:
		var mi := m as MeshInstance3D
		if mi.mesh != null:
			count += mi.mesh.get_faces().size() / 3
	return count


func _animations(node: Node3D) -> PackedStringArray:
	var names := PackedStringArray()
	for p: Node in node.find_children("*", "AnimationPlayer", true, false):
		for n: StringName in (p as AnimationPlayer).get_animation_list():
			if n != &"RESET":
				names.append(String(n))
	return names


func _file_mb(path: String) -> float:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return 0.0
	return f.get_length() / 1048576.0


func _tri_budget(rel: String) -> int:
	if rel.contains("/characters/"):
		return 8000
	if rel.contains("/room/"):
		return 5000
	return 3000


## เทียบขนาดจริงกับ GDD (ค่า 0 = ไม่ได้กำหนดแกนนั้น)
func _compare_size(got: Vector3, want: Vector3) -> String:
	var parts := PackedStringArray()
	var axes := ["กว้าง", "สูง", "ลึก"]
	for a in 3:
		if want[a] <= 0.0:
			continue
		if absf(got[a] - want[a]) / want[a] > SIZE_TOLERANCE:
			parts.append("%s %.2f ม. แต่ GDD กำหนด %.2f ม." % [axes[a], got[a], want[a]])
	return ", ".join(parts)


func _collect(dir_path: String, out: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for f in dir.get_files():
		if f.get_extension().to_lower() == "glb":
			out.append(dir_path.path_join(f))
	for d in dir.get_directories():
		_collect(dir_path.path_join(d), out)


## อ่านแถว "| Game-Asset/Model/... | 1.6 × 1.0 × 0.7 |" หรือ "| ... | สูง 1.75 |" จาก docs/GDD.md
func _read_gdd_list() -> Dictionary:
	var result := {}
	var text := FileAccess.get_file_as_string("res://docs/GDD.md")
	for line in text.split("\n"):
		if not line.begins_with("| Game-Asset/Model/"):
			continue
		var cols := line.split("|")
		if cols.size() < 3:
			continue
		var rel := cols[1].strip_edges()
		var size_text := cols[2].strip_edges()
		if size_text.begins_with("สูง"):
			result[rel] = Vector3(0, size_text.trim_prefix("สูง").strip_edges().to_float(), 0)
			continue
		var nums := size_text.split("×")
		if nums.size() == 3:
			result[rel] = Vector3(nums[0].strip_edges().to_float(), nums[1].strip_edges().to_float(), nums[2].strip_edges().to_float())
	return result
