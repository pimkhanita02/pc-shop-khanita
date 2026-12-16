extends SceneTree

## ถ่ายภาพหน้าจอของฉาก เพื่อให้ AI เปิดดูผลงานตัวเองได้
## ต้องเปิดหน้าต่าง (ห้ามใส่ --headless เพราะ headless ไม่วาดภาพ)
##
##   godot --path . -s res://tools/capture.gd -- <ฉาก> <ไฟล์ภาพ> [ชื่อฟังก์ชัน]
##
## ตัวอย่าง:
##   godot --path . -s res://tools/capture.gd -- res://scenes/main.tscn screenshots/main.png
##   godot --path . -s res://tools/capture.gd -- res://scenes/main.tscn screenshots/order.png debug_open_order
##
## [ชื่อฟังก์ชัน] (ไม่ใส่ก็ได้) คือฟังก์ชันบน node บนสุดของฉากที่จะถูกเรียกก่อนถ่าย
## ใช้จัดสถานะให้พร้อม เช่น เปิดหน้าต่าง ใส่เงิน วางผู้เล่นหน้าโต๊ะ


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path: String = args[0] if args.size() > 0 else "res://scenes/main.tscn"
	var out_path: String = args[1] if args.size() > 1 else "screenshots/capture.png"
	var setup: String = args[2] if args.size() > 2 else ""
	_capture(scene_path, out_path, setup)


func _capture(scene_path: String, out_path: String, setup: String) -> void:
	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_error("โหลดฉากไม่ได้: " + scene_path)
		quit(1)
		return
	var scene := packed.instantiate()
	root.add_child(scene)
	for i in 10:
		await process_frame
	if setup != "":
		if scene.has_method(setup):
			scene.call(setup)
		else:
			push_error("ฉากไม่มีฟังก์ชัน: " + setup)
	# รอให้ Tween และ layout ทำงานเสร็จก่อนถ่าย
	for i in 60:
		await process_frame
	var image := root.get_texture().get_image()
	var full_path := ProjectSettings.globalize_path("res://").path_join(out_path)
	DirAccess.make_dir_recursive_absolute(full_path.get_base_dir())
	var err := image.save_png(full_path)
	if err != OK:
		push_error("บันทึกภาพไม่ได้: " + full_path)
		quit(1)
		return
	print("CAPTURED ", full_path)
	quit()
