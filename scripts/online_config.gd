class_name OnlineConfig
extends RefCounted

## ค่าเชื่อมต่อฐานข้อมูลของครู (GDD หัวข้อ 15.1)
## SUPABASE_KEY ใส่ได้เฉพาะ publishable key (ขึ้นต้น sb_publishable_) หรือ anon key เท่านั้น
## ห้ามใส่ secret key หรือ service_role key เด็ดขาด
## ค่าใดค่าหนึ่งว่าง = โหมดออฟไลน์ (เล่นได้ปกติ แต่ไม่ส่งคะแนน)

const SUPABASE_URL: String = "https://htlnnvsrenjkmdsmidbb.supabase.co"
const SUPABASE_KEY: String = "sb_publishable_L0opuqhzEuVM8cYgUGLqEA_IabA8pdw"


## มีค่าเชื่อมต่อครบ และคีย์ไม่ใช่ชนิดลับ
static func is_online() -> bool:
	if SUPABASE_URL.strip_edges() == "" or SUPABASE_KEY.strip_edges() == "":
		return false
	return not SUPABASE_KEY.begins_with("sb_secret_") and not SUPABASE_KEY.contains("service_role")


static func scores_url() -> String:
	return SUPABASE_URL.strip_edges().trim_suffix("/") + "/rest/v1/scores"
