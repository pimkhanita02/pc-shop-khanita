class_name TrainPath
extends RefCounted

## ตำแหน่งรถไฟคริสต์มาสตามเวลา (GDD หัวข้อ 11.1.2) ตรรกะล้วน ไม่เรียก node หรือ autoload
## วิ่งจากต้นทางถึงปลายทางด้วยความเร็วคงที่ แล้วหายไปรอก่อนวิ่งรอบใหม่
## ซานต้าบิน (GDD 11.1.3) ใช้ฟังก์ชันเดียวกัน แต่ส่งความเร็วและเวลารอของตัวเอง

const SPEED: float = 6.0
const WAIT_SECONDS: float = 4.0


## เวลาของ 1 รอบ (วิ่ง + รอ) สำหรับรางยาว length เมตร
static func cycle_seconds(length: float, speed: float = SPEED, wait: float = WAIT_SECONDS) -> float:
	return maxf(length, 0.0) / speed + wait


## ระยะที่วิ่งไปแล้วบนราง (เมตร) ณ เวลา t วินาที คืน -1 ถ้าอยู่ช่วงรอ (ซ่อน)
static func distance_at(t: float, length: float, speed: float = SPEED, wait: float = WAIT_SECONDS) -> float:
	if length <= 0.0 or speed <= 0.0:
		return -1.0
	var run: float = length / speed
	var local: float = fposmod(t, cycle_seconds(length, speed, wait))
	if local >= run:
		return -1.0
	return local * speed


## ตำแหน่งจากต้นทางไปปลายทาง (null ถ้าอยู่ช่วงรอ)
static func position_at(t: float, start: Vector3, end: Vector3, speed: float = SPEED, wait: float = WAIT_SECONDS) -> Variant:
	var length: float = start.distance_to(end)
	var d: float = distance_at(t, length, speed, wait)
	if d < 0.0:
		return null
	return start.lerp(end, d / length)
