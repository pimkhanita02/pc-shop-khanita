class_name SaveData
extends RefCounted

## แปลงข้อมูลเซฟ <-> ข้อความ JSON (GDD หัวข้อ 12) ตรรกะล้วน ไม่เรียก node หรือ autoload
## JSON เก็บตัวเลขเป็นทศนิยมเสมอ ตัวช่วยด้านล่างแปลงกลับเป็นชนิดเดิม

const VERSION: int = 1


static func to_json(data: Dictionary) -> String:
	var d: Dictionary = data.duplicate(true)
	d["version"] = VERSION
	return JSON.stringify(d, "\t")


## คืน {} ถ้าข้อความเสียหรือไม่ใช่เซฟของเกมนี้
static func from_json(text: String) -> Dictionary:
	var json: JSON = JSON.new()
	if json.parse(text) != OK:
		return {}
	var parsed: Variant = json.data
	if not (parsed is Dictionary) or not (parsed as Dictionary).has("day"):
		return {}
	return parsed as Dictionary


## Dictionary ที่ค่าเป็นจำนวนเต็ม เช่น คลัง id -> จำนวน
static func int_dict(value: Variant) -> Dictionary:
	var out: Dictionary = {}
	if value is Dictionary:
		for k: Variant in value:
			out[String(k)] = int(value[k])
	return out


## Dictionary ที่ค่าเป็นทศนิยม เช่น ตัวคูณตลาด
static func float_dict(value: Variant) -> Dictionary:
	var out: Dictionary = {}
	if value is Dictionary:
		for k: Variant in value:
			out[String(k)] = float(value[k])
	return out


## Array ของทศนิยม เช่น ประวัติตลาด
static func float_array(value: Variant) -> Array:
	var out: Array = []
	if value is Array:
		for v: Variant in value:
			out.append(float(v))
	return out


static func int_array(value: Variant) -> Array[int]:
	var out: Array[int] = []
	if value is Array:
		for v: Variant in value:
			out.append(int(v))
	return out


## เครื่อง 1 เครื่อง: หมวด -> id ชิ้นส่วน (null = ไม่มีเครื่อง)
static func pc_or_null(value: Variant) -> Variant:
	if value is Dictionary:
		var pc: Dictionary = {}
		for k: Variant in value:
			pc[String(k)] = String(value[k])
		return pc
	return null
