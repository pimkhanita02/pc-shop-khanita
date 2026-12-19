class_name DaySummary
extends RefCounted

## สรุปวัน (GDD หัวข้อ 7) ตรรกะล้วน
## กำไรวันนี้ = รายรับ − เงินที่ใช้ซื้อชิ้นส่วน − เงินที่ใช้ซื้ออัปเกรด


static func profit(revenue: int, parts_spent: int, upgrade_spent: int) -> int:
	return revenue - parts_spent - upgrade_spent


## สร้างข้อมูลหน้าสรุปวัน
static func make(day: int, sold: int, revenue: int, parts_spent: int, upgrade_spent: int, money: int) -> Dictionary:
	return {
		"day": day,
		"sold": sold,
		"revenue": revenue,
		"parts_spent": parts_spent,
		"upgrade_spent": upgrade_spent,
		"profit": profit(revenue, parts_spent, upgrade_spent),
		"money": money,
	}


## ตรวจเป้าหมายตอนจบวัน (GDD หัวข้อ 10)
## "win" = เงินถึงเป้าภายใน 10 วัน / "time_up" = ครบ 10 วันแต่ยังไม่ถึง / "" = เล่นต่อ
static func game_result(money: int, day: int, goal: int = 100000, max_days: int = 10) -> String:
	if money >= goal:
		return "win"
	if day >= max_days:
		return "time_up"
	return ""
