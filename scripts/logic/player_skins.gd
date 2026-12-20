class_name PlayerSkins
extends RefCounted

## ตัวละครให้ผู้เล่นเลือกในหน้าลงชื่อ (GDD หัวข้อ 15.2) ตรรกะล้วน ไม่เรียก node หรือ autoload

const DEFAULT: String = "default"
const IDS: Array[String] = ["default", "dino", "miner", "hero"]
const NAMES: Dictionary = {
	"default": "ช่างคอม",
	"dino": "ไดโนเสาร์",
	"miner": "นักขุดแร่",
	"hero": "ฮีโร่แดง",
}
const PATHS: Dictionary = {
	"default": "res://Game-Asset/Model/characters/player.glb",
	"dino": "res://Game-Asset/newModel/GreenDinosaur.glb",
	"miner": "res://Game-Asset/newModel/MinerMan.glb",
	"hero": "res://Game-Asset/newModel/SpiderBoy.glb",
}


static func is_valid(id: String) -> bool:
	return IDS.has(id)


## รหัสที่ใช้ได้ (ไม่รู้จัก → ช่างคอม)
static func or_default(id: Variant) -> String:
	var s: String = String(id) if id is String else ""
	return s if is_valid(s) else DEFAULT


static func display_name(id: String) -> String:
	return String(NAMES.get(or_default(id), NAMES[DEFAULT]))


static func model_path(id: String) -> String:
	return String(PATHS[or_default(id)])
