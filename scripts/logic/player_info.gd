class_name PlayerInfo
extends RefCounted

## ข้อมูลผู้เล่นในหน้าลงชื่อ (GDD หัวข้อ 15.2) ตรรกะล้วน
## เก็บแค่ ห้อง เลขที่ ชื่อเล่น (ห้ามถามชื่อจริง เลขประจำตัวประชาชน หรือรหัสนักเรียน)

const ROOM_MAX: int = 20
const NICKNAME_MAX: int = 30
const NO_MIN: int = 1
const NO_MAX: int = 99


## ห้อง: ตัวอักษร 1–20 ตัว (ไม่นับช่องว่างหัวท้าย)
static func valid_room(text: String) -> bool:
	var t: String = text.strip_edges()
	return t.length() >= 1 and t.length() <= ROOM_MAX


## เลขที่: ตัวเลข 1–99
static func valid_student_no(text: String) -> bool:
	var t: String = text.strip_edges()
	if t == "" or not t.is_valid_int():
		return false
	for c: String in t:
		if not "0123456789".contains(c):
			return false
	var n: int = t.to_int()
	return n >= NO_MIN and n <= NO_MAX


## ชื่อเล่น: ตัวอักษร 1–30 ตัว
static func valid_nickname(text: String) -> bool:
	var t: String = text.strip_edges()
	return t.length() >= 1 and t.length() <= NICKNAME_MAX


static func is_valid(room: String, student_no: String, nickname: String) -> bool:
	return valid_room(room) and valid_student_no(student_no) and valid_nickname(nickname)


## ข้อมูลผู้เล่นที่จะเก็บในเซฟ
static func make(room: String, student_no: String, nickname: String) -> Dictionary:
	return {"room": room.strip_edges(), "student_no": student_no.strip_edges().to_int(), "nickname": nickname.strip_edges()}


## รหัสรอบเล่นแบบสุ่ม รูปแบบ UUID เวอร์ชัน 4 เช่น "1b4e28ba-2fa1-41d2-883f-0016d3cca427"
static func new_uuid(rng: RandomNumberGenerator) -> String:
	var b: PackedByteArray = PackedByteArray()
	for i: int in 16:
		b.append(rng.randi_range(0, 255))
	b[6] = (b[6] & 0x0f) | 0x40
	b[8] = (b[8] & 0x3f) | 0x80
	var h: String = b.hex_encode()
	return "%s-%s-%s-%s-%s" % [h.substr(0, 8), h.substr(8, 4), h.substr(12, 4), h.substr(16, 4), h.substr(20, 12)]


static func is_uuid(text: String) -> bool:
	var re: RegEx = RegEx.create_from_string("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")
	return re.search(text) != null
