extends Node

## ส่งคะแนนให้ครู (autoload ชื่อ ScoreSender) ตาม GDD หัวข้อ 15.4
## - POST ไปที่ SUPABASE_URL/rest/v1/scores ทีละแถว ด้วย HTTPRequest (ไม่ทำให้เกมค้าง)
## - สำเร็จ = รหัส 201 / ไม่สำเร็จ = เก็บแถวไว้ใน GameState.pending_scores (อยู่ในเซฟ) แล้วลองใหม่ภายหลัง
## - ค่าเชื่อมต่อว่าง = โหมดออฟไลน์ ไม่ส่งและไม่เก็บแถว

## "offline" / "sending" / "sent" / "failed"
signal status_changed(status: String)

const TIMEOUT_SECONDS: float = 10.0

var status: String = ""
## รหัสตอบกลับล่าสุด (0 = ต่อไม่ได้)
var last_code: int = 0
var _http: HTTPRequest
var _busy: bool = false
var _retried_on_start: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_http = HTTPRequest.new()
	_http.timeout = TIMEOUT_SECONDS
	_http.request_completed.connect(_on_request_completed)
	add_child(_http)
	status = "offline" if not is_online() else ""


func is_online() -> bool:
	return OnlineConfig.is_online()


## ตอนเปิดเกม: ลองส่งแถวที่ค้างในเซฟ (ทำครั้งเดียวต่อการเปิดเกม)
func retry_on_start() -> void:
	if _retried_on_start:
		return
	_retried_on_start = true
	if not is_online():
		return
	GameState.load_pending_from_save()
	flush()


## ส่งแถวใหม่ (ต่อท้ายแถวที่ค้างอยู่ เพื่อให้ส่งตามลำดับ)
func submit(rows: Array) -> void:
	if not is_online():
		_set_status("offline")
		return
	for r: Variant in rows:
		# ยังไม่ได้ลงชื่อ (เช่น เปิดฉากร้านตรง ๆ ตอนทดสอบ) = ไม่มีข้อมูลผู้เล่น ไม่ส่ง
		if r is Dictionary and PlayerInfo.is_uuid(String(r.get("session_id", ""))):
			GameState.pending_scores.append(r)
	flush()


## ส่งแถวที่ค้างทั้งหมดทีละแถว
func flush() -> void:
	if not is_online():
		_set_status("offline")
		return
	if _busy:
		return
	if GameState.pending_scores.is_empty():
		return
	_busy = true
	_set_status("sending")
	_send_next()


func _send_next() -> void:
	var row: Dictionary = GameState.pending_scores[0]
	var headers: PackedStringArray = PackedStringArray([
		"apikey: " + OnlineConfig.SUPABASE_KEY,
		"Content-Type: application/json",
		"Prefer: return=minimal",
	])
	var err: Error = _http.request(OnlineConfig.scores_url(), headers, HTTPClient.METHOD_POST, JSON.stringify(row))
	if err != OK:
		_finish(false, 0)


func _on_request_completed(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and code == 201:
		if not GameState.pending_scores.is_empty():
			GameState.pending_scores.remove_at(0)
		last_code = code
		if GameState.pending_scores.is_empty():
			_finish(true, code)
		else:
			_send_next()
	else:
		_finish(false, code)


func _finish(ok: bool, code: int) -> void:
	_busy = false
	last_code = code
	GameState.write_pending_to_save()
	_set_status("sent" if ok else "failed")


func _set_status(s: String) -> void:
	status = s
	status_changed.emit(s)


## ข้อความสำหรับหน้าสรุปวัน (GDD 15.4)
static func status_text(s: String) -> String:
	match s:
		"sent":
			return "ส่งคะแนนแล้ว"
		"failed":
			return "ยังส่งคะแนนไม่ได้ จะลองใหม่อัตโนมัติ"
		"sending":
			return "กำลังส่งคะแนน..."
		"offline":
			return "โหมดออฟไลน์ (ไม่ส่งคะแนน)"
	return ""
