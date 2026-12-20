class_name WalkRoute
extends RefCounted

## เส้นทางวนของคนเดินถนน (GDD หัวข้อ 11.1.3) ตรรกะล้วน ไม่เรียก node หรือ autoload
## points คือจุดเรียงเป็นวง (จุดสุดท้ายต่อกลับไปจุดแรก)

const SPEED: float = 1.2


## ความยาวรอบเส้นทาง (รวมช่วงจากจุดสุดท้ายกลับจุดแรก)
static func length(points: Array) -> float:
	var total: float = 0.0
	var n: int = points.size()
	if n < 2:
		return 0.0
	for i: int in n:
		total += (points[(i + 1) % n] as Vector3).distance_to(points[i])
	return total


## ตำแหน่งเมื่อเดินไปได้ระยะ distance (วนรอบ)
static func position_at(points: Array, distance: float) -> Vector3:
	var seg: Array = _segment(points, distance)
	if seg.is_empty():
		return points[0] if points.size() > 0 else Vector3.ZERO
	return (seg[0] as Vector3).lerp(seg[1], float(seg[2]))


## ทิศที่หัน (มุมรอบแกน y แบบเดียวกับลูกค้า: atan2(dx, dz)) เมื่อเดินไปได้ระยะ distance
static func heading_at(points: Array, distance: float) -> float:
	var seg: Array = _segment(points, distance)
	if seg.is_empty():
		return 0.0
	var d: Vector3 = (seg[1] as Vector3) - (seg[0] as Vector3)
	return atan2(d.x, d.z)


## ระยะเริ่มของคนที่ index จาก count คน ให้ห่างกันเท่า ๆ กัน
static func start_offset(points: Array, index: int, count: int) -> float:
	if count <= 0:
		return 0.0
	return length(points) * float(index) / float(count)


## [จุดต้น, จุดปลาย, สัดส่วน 0–1] ของช่วงที่อยู่ ณ ระยะ distance
static func _segment(points: Array, distance: float) -> Array:
	var total: float = length(points)
	if total <= 0.0:
		return []
	var left: float = fposmod(distance, total)
	var n: int = points.size()
	for i: int in n:
		var a: Vector3 = points[i]
		var b: Vector3 = points[(i + 1) % n]
		var l: float = a.distance_to(b)
		if left <= l and l > 0.0:
			return [a, b, left / l]
		left -= l
	return [points[n - 1], points[0], 1.0]
