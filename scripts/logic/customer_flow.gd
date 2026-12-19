class_name CustomerFlow
extends RefCounted

## จังหวะการมาของลูกค้า (GDD หัวข้อ 6)
## - ลูกค้าใหม่มาทุก 6 วินาที (มีป้ายร้าน 3 วินาที) นับหลังคนก่อนออกจากร้าน
##   นับเฉพาะตอนมีเครื่องบนชั้นอย่างน้อย 1 เครื่อง
## - มีลูกค้าในร้านได้ทีละคน
## - ถึงหน้าชั้นแล้วรอ 20 วินาที ระหว่างเปิดหน้าต่างข้อเสนอ เวลารอหยุดนับ
## ตรรกะล้วน ไม่เรียก node หรือ autoload

const SPAWN_INTERVAL: float = 6.0
const SPAWN_INTERVAL_WITH_SIGN: float = 3.0
const WAIT_SECONDS: float = 20.0

## เวลาที่นับไว้ก่อนลูกค้าคนต่อไปมา
var spawn_timer: float = 0.0
## มีลูกค้าอยู่ในร้าน (ตั้งแต่ปรากฏจนหายไป)
var present: bool = false
## ลูกค้ากำลังยืนรอหน้าชั้น
var waiting: bool = false
## หน้าต่างข้อเสนอเปิดอยู่ (เวลารอหยุด)
var talking: bool = false
var wait_left: float = 0.0


static func spawn_interval(has_sign: bool) -> float:
	return SPAWN_INTERVAL_WITH_SIGN if has_sign else SPAWN_INTERVAL


## นับเวลาลูกค้าคนต่อไป คืน true เมื่อถึงเวลาให้ลูกค้าใหม่ปรากฏ
func tick_spawn(delta: float, pcs_on_shelf: int, has_sign: bool) -> bool:
	if present or pcs_on_shelf <= 0:
		return false
	spawn_timer += delta
	if spawn_timer >= spawn_interval(has_sign):
		spawn_timer = 0.0
		present = true
		return true
	return false


## ลูกค้าถึงหน้าชั้นแล้ว เริ่มรอ 20 วินาที
func start_waiting() -> void:
	waiting = true
	talking = false
	wait_left = WAIT_SECONDS


## เปิด/ปิดหน้าต่างข้อเสนอ (เปิด = เวลารอหยุดนับ)
func set_talking(on: bool) -> void:
	talking = on and waiting


## นับเวลารอ คืน true เมื่อรอครบ 20 วินาที (ลูกค้าจะเดินกลับ)
func tick_wait(delta: float) -> bool:
	if not waiting or talking:
		return false
	wait_left -= delta
	if wait_left <= 0.0:
		wait_left = 0.0
		waiting = false
		return true
	return false


## ขายหรือไม่ขายแล้ว: เลิกรอ ลูกค้าเดินกลับ
func stop_waiting() -> void:
	waiting = false
	talking = false


## ลูกค้าเดินถึงประตูแล้วหายไป: เริ่มนับเวลาคนต่อไปใหม่
func customer_left() -> void:
	present = false
	waiting = false
	talking = false
	spawn_timer = 0.0


## สุ่มช่องชั้นวางที่มีเครื่อง (-1 = ไม่มี)
static func pick_shelf(occupied: Array[int], rng: RandomNumberGenerator) -> int:
	if occupied.is_empty():
		return -1
	return occupied[rng.randi_range(0, occupied.size() - 1)]
