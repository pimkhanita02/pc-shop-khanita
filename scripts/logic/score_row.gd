class_name ScoreRow
extends RefCounted

## สร้างข้อมูลคะแนน 1 แถว (GDD หัวข้อ 15.3) ตรรกะล้วน ไม่เรียก node หรือ autoload
## รับสถานะเกมเป็น Dictionary คืน Dictionary ที่คอลัมน์ตรงกับตาราง scores ทุกตัว (id และ created_at ฐานข้อมูลสร้างเอง)

const COLUMNS: Array[String] = [
	"session_id", "room", "student_no", "nickname", "day", "money", "pcs_sold", "profit_total",
	"builds_ok", "builds_fail", "fail_r1", "fail_r2", "fail_r3", "fail_r4",
	"quiz_correct", "quiz_wrong", "finished", "won", "play_seconds", "game_version",
]
## ฐานข้อมูลรับเวลาเล่นได้ไม่เกิน 1 วัน
const MAX_PLAY_SECONDS: int = 86400


## state ต้องมี: session_id, player {room, student_no, nickname}, day, money, pcs_sold, profit_total,
## build_stats {builds_ok, builds_fail, fail_r1–fail_r4}, quiz_correct, quiz_wrong, play_seconds, game_version
## finished = เกมจบแล้ว, won = ถึงเป้า (แถวจบวันส่ง false ทั้งคู่)
static func make(state: Dictionary, finished: bool = false, won: bool = false) -> Dictionary:
	var player: Dictionary = state.get("player", {})
	var stats: Dictionary = state.get("build_stats", {})
	return {
		"session_id": String(state.get("session_id", "")),
		"room": String(player.get("room", "")),
		"student_no": int(player.get("student_no", 0)),
		"nickname": String(player.get("nickname", "")),
		"day": int(state.get("day", 1)),
		"money": int(state.get("money", 0)),
		"pcs_sold": int(state.get("pcs_sold", 0)),
		"profit_total": int(state.get("profit_total", 0)),
		"builds_ok": int(stats.get("builds_ok", 0)),
		"builds_fail": int(stats.get("builds_fail", 0)),
		"fail_r1": int(stats.get("fail_r1", 0)),
		"fail_r2": int(stats.get("fail_r2", 0)),
		"fail_r3": int(stats.get("fail_r3", 0)),
		"fail_r4": int(stats.get("fail_r4", 0)),
		"quiz_correct": int(state.get("quiz_correct", 0)),
		"quiz_wrong": int(state.get("quiz_wrong", 0)),
		"finished": finished,
		"won": won,
		"play_seconds": clampi(int(state.get("play_seconds", 0)), 0, MAX_PLAY_SECONDS),
		"game_version": String(state.get("game_version", "1.0")),
	}


## แถวที่อ่านกลับมาจากเซฟ (JSON เก็บตัวเลขเป็นทศนิยม) แปลงชนิดกลับให้ตรงตาราง
static func normalize(row: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for col: String in COLUMNS:
		var v: Variant = row.get(col)
		match col:
			"session_id", "room", "nickname", "game_version":
				out[col] = String(v) if v != null else ""
			"finished", "won":
				out[col] = bool(v) if v != null else false
			_:
				out[col] = int(v) if v != null else 0
	return out
