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
