# GameAI-Workshop: สร้างเกมด้วย AI บน Godot

ทุกอย่างของเวิร์กชอปอยู่ใน repo นี้ที่เดียว clone ครั้งเดียวได้ครบ ทั้ง prompt คู่มือ และโปรเจกต์เกม
เกมตัวอย่างคือ **ร้านคอมมือใหม่** เกมจำลองร้านประกอบคอมพิวเตอร์ 3 มิติ รายละเอียดเกมอยู่ใน [`docs/GDD.md`](docs/GDD.md)

## ในนี้มีอะไร

| โฟลเดอร์ | ใช้เมื่อไร |
|---|---|
| [`Prompt-เตรียมซอฟต์แวร์/`](Prompt-เตรียมซอฟต์แวร์) | **ก่อนวันเรียน** คู่มือติดตั้งโปรแกรมและสมัครบัญชี (รวม Supabase) ใบเนื้อหา และวิธี export |
| [`Prompt-สร้างเกม/`](Prompt-สร้างเกม) | **ในคลาส** prompt ทีละขั้น ไฟล์ละขั้น (00–10) คัดลอกไปวางใน Claude |
| [`Prompt-การบ้าน/`](Prompt-การบ้าน) | **หลังคลาส** สร้างร้านของตัวเอง |
| [`Game-Asset/`](Game-Asset) | โมเดล 3 มิติ (`Model`) ภาพ UI (`UX-UI`) เสียง (`Sound`) และฟอนต์ (`Font`) ที่ผู้สอนเตรียมไว้ **ห้ามแก้** |
| ไฟล์ที่เหลือ | โปรเจกต์ Godot (`project.godot` `docs/` `tools/` `scenes/` และที่ AI สร้างเพิ่ม) |

ทั้งโฟลเดอร์นี้คือโปรเจกต์ Godot เดียว เปิดใน Godot และเลือกใน Claude ที่โฟลเดอร์นี้เลย ไม่ต้องเข้าโฟลเดอร์ย่อย

## เริ่มใช้งาน

1. clone repo นี้ลงในโฟลเดอร์ที่ไม่อยู่ใน OneDrive เช่น `D:\Games`

   ```powershell
   cd D:\Games
   git clone https://github.com/s6802041510091-stack/GameAI-Workshop.git pc-shop
   ```

2. สร้าง repo ว่างของตัวเองบน GitHub ชื่อ `pc-shop` แบบ **Private** (ห้ามติ๊ก Add a README file)
3. เปลี่ยนปลายทางเป็น repo ของตัวเอง แล้ว push ครั้งแรก (ลงชื่อเข้าใช้ GitHub เองในหน้าต่างที่เด้งขึ้นมา)

   ```powershell
   cd D:\Games\pc-shop
   git remote set-url origin https://github.com/ชื่อผู้เรียน/pc-shop.git
   git push -u origin main
   ```

4. เปิดโฟลเดอร์ใน Godot 1 ครั้ง รอให้นำเข้าไฟล์จนเสร็จ แล้วกด F5 ต้องเห็นข้อความภาษาไทยและกล่องสีฟ้า
5. ใน Claude แท็บ Code เลือกโฟลเดอร์นี้ แล้วเริ่มจาก [`Prompt-สร้างเกม/00-รู้จักโปรเจกต์.md`](Prompt-สร้างเกม/00-รู้จักโปรเจกต์.md)

## ไฟล์ของโปรเจกต์เกม

| ไฟล์ / โฟลเดอร์ | คืออะไร |
|---|---|
| `CLAUDE.md` | กติกาที่ Claude อ่านเองทุกครั้งที่เริ่มแชต |
| `docs/GDD.md` | เอกสารออกแบบเกม ตัวเลขทุกตัวในนี้คือคำตอบ |
| `.claude/skills/check-game/` | skill ตรวจเกม สั่งว่า "ใช้ skill check-game" |
| `tools/` | เครื่องมือถ่ายภาพหน้าจอ ตรวจภาพ SVG และตรวจโมเดล 3 มิติ |
| `Game-Asset/Model/` | โมเดล 3 มิติ .glb จากผู้สอน **ห้ามแก้** |
| `Game-Asset/UX-UI/` และ `Game-Asset/STYLE.md` | ภาพ UI แบบ SVG 11 ไฟล์และชุดสี จากผู้สอน **ห้ามแก้** |
| `Game-Asset/Sound/` | เสียงเอฟเฟกต์และเพลงพื้นหลัง .ogg จากผู้สอน **ห้ามแก้** |
| `Game-Asset/Font/` | ฟอนต์ไทย Sarabun ตั้งเป็นฟอนต์ของทั้งเกมแล้ว |
| `scenes/hello.tscn` | ฉากทดสอบ ใช้ดูว่าฟอนต์ไทยและการถ่ายภาพหน้าจอทำงาน |
| `export_presets.cfg` | ตั้งค่า export ไว้แล้ว 2 แบบ: **Web** (ไปที่ `web/`) และ **Windows Desktop** (ไปที่ `build/windows/`) |
| `web/` | เกมเวอร์ชันเว็บหลัง export Vercel เผยแพร่จากโฟลเดอร์นี้ |

## กติกาความปลอดภัย

- **ห้ามใส่รหัสผ่านหรือ token ลงในไฟล์ใด ๆ** ยกเว้น publishable key ของ Supabase ใน `scripts/online_config.gd`
- รหัสผ่านและรหัสยืนยันทุกอย่าง พิมพ์เองเท่านั้น ห้ามบอก AI

## เครดิต

ฟอนต์ Sarabun โดย The Sarabun Project Authors (Cadson Demak) ใช้ตามสัญญาอนุญาต SIL Open Font License 1.1 ดู [`Game-Asset/Font/OFL.txt`](Game-Asset/Font/OFL.txt)
