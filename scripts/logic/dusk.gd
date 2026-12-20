class_name Dusk
extends RefCounted

## ท้องฟ้าค่อย ๆ มืดตามเวลาในเกม (GDD หัวข้อ 11.1.3) ตรรกะล้วน ไม่เรียก node หรือ autoload

## เริ่มมืดเมื่อเวลาผ่านไป 35% ของวัน
const START: float = 0.35
const SKY_TOP_DAY: Color = Color(0.68, 0.76, 0.86)
const SKY_TOP_NIGHT: Color = Color("2A2C5C")
const SKY_HORIZON_DAY: Color = Color(0.93, 0.95, 0.98)
const SKY_HORIZON_NIGHT: Color = Color("8C73A0")
const SUN_COLOR_NIGHT: Color = Color(1.0, 0.8, 0.66)
## ตอนมืดสุด แสงอาทิตย์เหลือ 55% แสงรอบตัวเหลือ 70%
const SUN_MIN: float = 0.55
const AMBIENT_MIN: float = 0.7


## ความมืด 0 (กลางวัน) ถึง 1 (หมดเวลา)
static func amount(time_left: float, day_seconds: float) -> float:
	if day_seconds <= 0.0:
		return 0.0
	var progress: float = clampf(1.0 - time_left / day_seconds, 0.0, 1.0)
	return smoothstep(START, 1.0, progress)


static func sky_top(d: float) -> Color:
	return SKY_TOP_DAY.lerp(SKY_TOP_NIGHT, clampf(d, 0.0, 1.0))


static func sky_horizon(d: float) -> Color:
	return SKY_HORIZON_DAY.lerp(SKY_HORIZON_NIGHT, clampf(d, 0.0, 1.0))


## ตัวคูณแสงอาทิตย์
static func sun_factor(d: float) -> float:
	return lerpf(1.0, SUN_MIN, clampf(d, 0.0, 1.0))


## ตัวคูณแสงรอบตัว
static func ambient_factor(d: float) -> float:
	return lerpf(1.0, AMBIENT_MIN, clampf(d, 0.0, 1.0))


static func sun_color(day_color: Color, d: float) -> Color:
	return day_color.lerp(SUN_COLOR_NIGHT, clampf(d, 0.0, 1.0))


## ความชัดของดาว 0–1: ไม่เห็นเมื่อ d ≤ 0.4 แล้วค่อย ๆ ชัดจนเต็มที่ตอน d = 1 (GDD 11.1.3)
const STAR_START: float = 0.4


static func star_alpha(d: float) -> float:
	return smoothstep(STAR_START, 1.0, clampf(d, 0.0, 1.0))
