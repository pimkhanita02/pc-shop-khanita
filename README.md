# ร้านคอมมือใหม่ (โปรเจกต์ตั้งต้น)

โปรเจกต์ Godot ตั้งต้นสำหรับเวิร์กชอป **สร้างเกมด้วย AI บน Godot**
เกมจำลองร้านประกอบคอมพิวเตอร์ 3 มิติ รายละเอียดเกมทั้งหมดอยู่ใน [`docs/GDD.md`](docs/GDD.md)

## เริ่มใช้งาน

1. clone repo นี้ลงในโฟลเดอร์ที่ไม่อยู่ใน OneDrive เช่น `D:\Games`

   ```powershell
   cd D:\Games
   git clone https://github.com/s6802041510091-stack/GameAI.git pc-shop
   ```

2. สร้าง repo ว่างของตัวเองบน GitHub ชื่อ `pc-shop` แบบ **Private** (ห้ามติ๊ก Add a README file)
3. เปลี่ยนปลายทางเป็น repo ของตัวเอง แล้ว push ครั้งแรก (ลงชื่อเข้าใช้ GitHub เองในหน้าต่างที่เด้งขึ้นมา)

   ```powershell
   cd D:\Games\pc-shop
   git remote set-url origin https://github.com/ชื่อผู้เรียน/pc-shop.git
   git push -u origin main
   ```

4. เปิดโฟลเดอร์ใน Godot 1 ครั้ง รอให้นำเข้าไฟล์จนเสร็จ แล้วกด F5 ต้องเห็นข้อความภาษาไทยและกล่องสีฟ้า
5. ใน Claude แท็บ Code เลือกโฟลเดอร์นี้ แล้วเริ่มจาก prompt ขั้น 0

## มีอะไรมาให้แล้ว

| ไฟล์ / โฟลเดอร์ | คืออะไร |
|---|---|
| `CLAUDE.md` | กติกาที่ Claude อ่านเองทุกครั้งที่เริ่มแชต |
| `docs/GDD.md` | เอกสารออกแบบเกม ตัวเลขทุกตัวในนี้คือคำตอบ |
| `.claude/skills/check-game/` | skill ตรวจเกม สั่งว่า "ใช้ skill check-game" |
| `tools/` | เครื่องมือถ่ายภาพหน้าจอ ตรวจภาพ SVG และตรวจโมเดล 3 มิติ |
| `assets/models/` | โมเดล 3 มิติ .glb จากผู้สอน **ห้ามแก้** |
| `assets/ui/` และ `assets/STYLE.md` | ภาพ UI แบบ SVG 11 ไฟล์และชุดสี จากผู้สอน **ห้ามแก้** |
| `assets/audio/` | เสียงเอฟเฟกต์และเพลงพื้นหลัง .ogg จากผู้สอน **ห้ามแก้** |
| `assets/fonts/` | ฟอนต์ไทย Sarabun ตั้งเป็นฟอนต์ของทั้งเกมแล้ว |
| `scenes/hello.tscn` | ฉากทดสอบ ใช้ดูว่าฟอนต์ไทยและการถ่ายภาพหน้าจอทำงาน |
| `export_presets.cfg` | ตั้งค่า export ไว้แล้ว 2 แบบ: **Web** (ไปที่ `web/`) และ **Windows Desktop** (ไปที่ `build/windows/`) |
| `web/` | เกมเวอร์ชันเว็บหลัง export Vercel เผยแพร่จากโฟลเดอร์นี้ |

## กติกาความปลอดภัย

- **ห้ามใส่รหัสผ่านหรือ token ลงในไฟล์ใด ๆ** ยกเว้น publishable key ของ Supabase ใน `scripts/online_config.gd`
- รหัสผ่านและรหัสยืนยันทุกอย่าง พิมพ์เองเท่านั้น ห้ามบอก AI

## เครดิต

ฟอนต์ Sarabun โดย The Sarabun Project Authors (Cadson Demak) ใช้ตามสัญญาอนุญาต SIL Open Font License 1.1 ดู [`assets/fonts/OFL.txt`](assets/fonts/OFL.txt)
