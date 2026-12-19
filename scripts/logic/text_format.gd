class_name TextFormat
extends RefCounted

## จัดรูปแบบตัวเลขสำหรับแสดงบนจอ (ตรรกะล้วน)


## ใส่จุลภาคหลักพัน เช่น 30000 -> "30,000"
static func number(value: int) -> String:
	var s: String = str(absi(value))
	var out: String = ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if value < 0 else "") + s + out


## เงิน เช่น 30000 -> "30,000 บาท"
static func money(value: int) -> String:
	return number(value) + " บาท"


## เวลา (วินาที) เป็น นาที:วินาที เช่น 240 -> "4:00"
static func clock(seconds: float) -> String:
	var total: int = maxi(int(ceil(seconds)), 0)
	return "%d:%02d" % [total / 60, total % 60]
