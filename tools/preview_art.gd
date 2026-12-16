extends SceneTree

## รวมภาพ UI แบบ SVG ใน Game-Asset/UX-UI/ เป็นภาพเดียว เพื่อเปิดดูภาพทั้งชุดได้ในภาพเดียว
## และตรวจกับตาราง "ภาพ UI" ใน docs/GDD.md หัวข้อ 13.2 (ไฟล์ขาด ขนาดไม่ตรง แท็กที่ห้ามใช้)
## ใช้ --headless ได้ (ไม่ต้องเปิดหน้าต่าง)
##
##   godot --headless --path . -s res://tools/preview_art.gd -- [โฟลเดอร์] [ไฟล์ภาพ]
##
## ตัวอย่าง:
##   godot --headless --path . -s res://tools/preview_art.gd
##   godot --headless --path . -s res://tools/preview_art.gd -- Game-Asset/UX-UI/parts screenshots/art_parts.png
##
## ภาพในผลลัพธ์เรียงตามลำดับที่พิมพ์ออกมา (ซ้ายไปขวา บนลงล่าง) พื้นตารางหมากรุกคือส่วนโปร่งใส

const CELL := 300
const GAP := 24
const COLS := 4
const FORBIDDEN := ["<text", "<image", "<filter", "filter=", "<mask", "mask=", "<script", "href=\"http"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var folder: String = args[0] if args.size() > 0 else "Game-Asset/UX-UI"
	var out_path: String = args[1] if args.size() > 1 else "screenshots/art_preview.png"
	var problems := 0

	var files: Array[String] = []
	_collect("res://" + folder.trim_prefix("res://"), files)
	files.sort()

	# ตรวจกับรายการใน GDD
	var expected := _read_gdd_list()
	for path in expected:
		if not path.begins_with(folder.trim_prefix("res://")):
			continue
		if not FileAccess.file_exists("res://" + path):
			print("MISSING ", path)
			problems += 1

	if files.is_empty():
		print("ไม่พบไฟล์ SVG ใน ", folder)
		print("ART_PROBLEMS ", problems)
		quit()
		return

	var rows := int(ceil(files.size() / float(COLS)))
	var sheet := Image.create(COLS * (CELL + GAP) + GAP, rows * (CELL + GAP) + GAP, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.35, 0.37, 0.42))

	for i in files.size():
		var path := files[i]
		var rel := path.trim_prefix("res://")
		var text := FileAccess.get_file_as_string(path)
		for bad in FORBIDDEN:
			if text.contains(bad):
				print("FORBIDDEN ", rel, " มี ", bad)
				problems += 1
		var probe := Image.new()
		if probe.load_svg_from_string(text, 1.0) != OK:
			print("BROKEN ", rel, " เปิดไฟล์ SVG ไม่ได้")
			problems += 1
			continue
		var w := probe.get_width()
		var h := probe.get_height()
		var note := ""
		if expected.has(rel):
			var size: Vector2i = expected[rel]
			if size != Vector2i(w, h):
				note = "  (GDD กำหนด %dx%d)" % [size.x, size.y]
				print("SIZE ", rel, " ได้ %dx%d แต่ GDD กำหนด %dx%d" % [w, h, size.x, size.y])
				problems += 1
		else:
			note = "  (ไม่อยู่ในรายการ GDD)"
		print("%d) %s %dx%d%s" % [i + 1, rel, w, h, note])

		# วาดลงช่อง: พื้นหมากรุกแสดงส่วนโปร่งใส แล้วย่อหรือขยายภาพให้พอดีช่อง
		var x0 := GAP + (i % COLS) * (CELL + GAP)
		var y0 := GAP + (i / COLS) * (CELL + GAP)
		for cy in range(0, CELL, 20):
			for cx in range(0, CELL, 20):
				var light := ((cx + cy) / 20) % 2 == 0
				sheet.fill_rect(Rect2i(x0 + cx, y0 + cy, 20, 20), Color(0.92, 0.92, 0.92) if light else Color(0.78, 0.78, 0.78))
		var scale: float = min(CELL / float(w), CELL / float(h))
		var img := Image.new()
		img.load_svg_from_string(text, scale)
		img.convert(Image.FORMAT_RGBA8)
		var pos := Vector2i(x0 + (CELL - img.get_width()) / 2, y0 + (CELL - img.get_height()) / 2)
		sheet.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), pos)

	var full_path := ProjectSettings.globalize_path("res://").path_join(out_path)
	DirAccess.make_dir_recursive_absolute(full_path.get_base_dir())
	if sheet.save_png(full_path) != OK:
		push_error("บันทึกภาพไม่ได้: " + full_path)
		quit(1)
		return
	print("PREVIEW ", full_path)
	print("ART_OK" if problems == 0 else "ART_PROBLEMS %d" % problems)
	quit()


func _collect(dir_path: String, out: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for f in dir.get_files():
		if f.get_extension().to_lower() == "svg":
			out.append(dir_path.path_join(f))
	for d in dir.get_directories():
		_collect(dir_path.path_join(d), out)


## อ่านแถว "| Game-Asset/... | กว้าง x สูง |" จากตารางใน docs/GDD.md
func _read_gdd_list() -> Dictionary:
	var result := {}
	var text := FileAccess.get_file_as_string("res://docs/GDD.md")
	for line in text.split("\n"):
		if not line.begins_with("| Game-Asset/"):
			continue
		var cols := line.split("|")
		if cols.size() < 3:
			continue
		var size := cols[2].strip_edges().split("x")
		if size.size() != 2:
			continue
		result[cols[1].strip_edges()] = Vector2i(int(size[0].strip_edges()), int(size[1].strip_edges()))
	return result
