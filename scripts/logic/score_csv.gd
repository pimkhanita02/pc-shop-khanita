class_name ScoreCsv
extends RefCounted

## สร้างไฟล์ CSV คะแนนของนักเรียน (GDD หัวข้อ 15.5.1) ตรรกะล้วน ไม่เรียก node หรือ autoload

## BOM นำหน้าไฟล์ ให้ Excel รู้ว่าเป็น UTF-8 (อ่านภาษาไทยได้)
## สร้างตอนรันด้วย String.chr เพราะตอน export สคริปต์ถูกบีบอัด แล้วตัวอักษร BOM ในข้อความหายไป
static var BOM: String = String.chr(0xFEFF)
const BAD_NAME_CHARS: Array[String] = ["\\", "/", ":", "*", "?", "\"", "<", ">", "|"]
const FORMULA_STARTS: Array[String] = ["=", "+", "-", "@"]


## แถวคะแนน (จาก ScoreRow) → ข้อความ CSV ทั้งไฟล์ (มี BOM บรรทัดแรกเป็นชื่อคอลัมน์)
static func make(rows: Array) -> String:
	var lines: PackedStringArray = [",".join(PackedStringArray(ScoreRow.COLUMNS))]
	for r: Variant in rows:
		var row: Dictionary = ScoreRow.normalize(r)
		var cells: PackedStringArray = []
		for col: String in ScoreRow.COLUMNS:
			cells.append(cell(row[col]))
		lines.append(",".join(cells))
	return BOM + "\r\n".join(lines) + "\r\n"


## ค่า 1 ช่อง: ตัวเลขและ true/false ใส่ตรง ๆ ข้อความกันสูตร Excel และใส่ " เมื่อจำเป็น
static func cell(value: Variant) -> String:
	if value is bool:
		return "true" if value else "false"
	if value is int or value is float:
		return str(value)
	var text: String = String(value)
	for s: String in FORMULA_STARTS:
		if text.begins_with(s):
			text = "'" + text
			break
	if text.contains(",") or text.contains("\"") or text.contains("\n") or text.contains("\r"):
		text = "\"" + text.replace("\"", "\"\"") + "\""
	return text


## ชื่อไฟล์: คะแนน_<ห้อง>_<เลขที่>_<ชื่อเล่น>.csv (ตัวอักษรที่ใช้ในชื่อไฟล์ไม่ได้เปลี่ยนเป็น -)
static func file_name(player: Dictionary) -> String:
	var name: String = "คะแนน_%s_%s_%s" % [String(player.get("room", "")),
		str(int(player.get("student_no", 0))), String(player.get("nickname", ""))]
	for c: String in BAD_NAME_CHARS:
		name = name.replace(c, "-")
	return name.replace("\n", " ").replace("\r", " ").strip_edges() + ".csv"
