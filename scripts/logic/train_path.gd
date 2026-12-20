class_name TrainPath
extends RefCounted

## ตำแหน่งรถไฟคริสต์มาสตามเวลา (GDD หัวข้อ 11.1.2) ตรรกะล้วน ไม่เรียก node หรือ autoload
## วิ่งจากต้นทางถึงปลายทางด้วยความเร็วคงที่ แล้วหายไปรอ WAIT_SECONDS ก่อนวิ่งรอบใหม่

const SPEED: float = 6.0
const WAIT_SECONDS: float = 4.0


## เวลาของ 1 รอบ (วิ่ง + รอ) สำหรับรางยาว length เมตร
static func cycle_seconds(length: float) -> float:
	return maxf(length, 0.0) / SPEED + WAIT_SECONDS


## ระยะที่วิ่งไปแล้วบนราง (เมตร) ณ เวลา t วินาที คืน -1 ถ้าอยู่ช่วงรอ (ซ่อนรถไฟ)
static func distance_at(t: float, length: float) -> float:
	if length <= 0.0:
		return -1.0
	var run: float = length / SPEED
	var local: float = fposmod(t, cycle_seconds(length))
	if local >= run:
		return -1.0
	return local * SPEED


## ตำแหน่งบนรางจากต้นทางไปปลายทาง (null ถ้าอยู่ช่วงรอ)
static func position_at(t: float, start: Vector3, end: Vector3) -> Variant:
	var length: float = start.distance_to(end)
	var d: float = distance_at(t, length)
	if d < 0.0:
		return null
	return start.lerp(end, d / length)
