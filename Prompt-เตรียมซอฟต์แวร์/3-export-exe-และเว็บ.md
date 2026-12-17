# Export เกม 2 แบบ: exe และเว็บ

> ในโปรเจกต์ตั้งต้น ผู้สอนตั้ง preset ไว้ให้แล้ว ผู้เรียนแค่กด export หรือสั่ง AI
> เอกสารนี้ใช้สอนว่า preset แต่ละตัวตั้งค่าอะไร และทำไม

## 1. เตรียมก่อน export ทั้งสองแบบ

| ข้อ | ทำอะไร | ถ้าไม่ทำจะเกิดอะไร |
|---|---|---|
| Export Templates | Editor → Manage Export Templates → Download and Install (เวอร์ชันต้องตรงกับ Godot ทุกตัวเลข) | export ไม่ได้ ขึ้น "No export template found" |
| Main Scene | Project Settings → Application → Run → Main Scene | เปิดเกมแล้วจอดำ |
| Renderer | Compatibility | export เว็บไม่ได้ |
| ฟอนต์ไทย | ตั้งเป็น Custom Font ของ Theme | บนเว็บตัวหนังสือไทยเป็นสี่เหลี่ยม |
| ที่เซฟ | ใช้ `user://` ไม่ใช่ `res://` | หลัง export เซฟไม่ได้ |
| เทสต์ | รันเทสต์ทั้งหมดให้ผ่านก่อน | ส่งเกมที่พังออกไป |

## 2. แบบ exe (Windows)

### ตั้ง preset (ผู้สอนทำไว้ในโปรเจกต์ตั้งต้นแล้ว)
1. Project → Export → Add… → **Windows Desktop**
2. ตั้งค่า:
   - **Embed PCK = เปิด:** ได้ไฟล์ .exe ไฟล์เดียว ถ้าปิดจะได้ `.exe` คู่กับ `.pck` และต้องส่งไปด้วยกันทั้งสองไฟล์
   - **Architecture:** x86_64
   - **Application → Icon:** ไฟล์ .ico (ถ้าไอคอนของ exe ไม่เปลี่ยน ให้ตั้งค่า rcedit ใน Editor Settings → Export → Windows)
   - **Product Name / Company Name:** ชื่อที่จะแสดงใน Properties ของไฟล์
3. Export Path: `build/windows/ร้านคอมมือใหม่.exe`

### Export
- **ในโปรแกรม:** Project → Export → เลือก Windows Desktop → Export Project → **ปิด Export With Debug** → Save
- **ด้วยคำสั่ง (AI ใช้วิธีนี้):**
  ```powershell
  godot --headless --path . --export-release "Windows Desktop" "build/windows/ร้านคอมมือใหม่.exe"
  ```

### ปัญหาที่ผู้เรียนจะเจอ
- **"Windows protected your PC" (SmartScreen):** เกิดเพราะไฟล์ไม่ได้เซ็นดิจิทัล ให้กด More info → Run anyway ถือว่าปกติสำหรับเกมที่ทำเอง
- **แอนติไวรัสบล็อก หรือส่งทางแชตไม่ได้:** zip ไฟล์ก่อนส่ง
- **เซฟของเกมอยู่ที่:** `%APPDATA%\Godot\app_userdata\<ชื่อโปรเจกต์>`

## 3. แบบเว็บ

### ตั้ง preset (ผู้สอนทำไว้ในโปรเจกต์ตั้งต้นแล้ว)
1. Project → Export → Add… → **Web**
2. ตั้งค่า:
   - **Thread Support = ปิด:** ไม่ต้องตั้งค่าพิเศษบนเซิร์ฟเวอร์ (header COOP/COEP) จึงขึ้นเว็บไหนก็ได้ รวมถึง Vercel
   - **VRAM Texture Compression → For Desktop = เปิด**
   - **HTML → Canvas Resize Policy = Adaptive:** เกมยืดเต็มหน้าเว็บ
3. Export Path: `web/index.html` (ต้องชื่อ `index.html` จึงจะเปิดบนเว็บได้ทันที) โฟลเดอร์ `web/` ต้องมีไฟล์ว่าง `.gdignore` เพื่อไม่ให้ Godot นำไฟล์ที่ export แล้วไป import ซ้ำ

### Export
- **ในโปรแกรม:** เลือก Web → Export Project → ปิด Export With Debug
- **ด้วยคำสั่ง:**
  ```powershell
  godot --headless --path . --export-release "Web" "web/index.html"
  ```
- ได้ไฟล์ `index.html`, `index.js`, `index.wasm`, `index.pck` และไฟล์ประกอบอีกเล็กน้อย **ต้องส่งไปทั้งโฟลเดอร์**

### ทดสอบในเครื่อง
- **ดับเบิลคลิก index.html แล้วเกมจะไม่ทำงาน** ต้องเปิดผ่านเว็บเซิร์ฟเวอร์
- **วิธีง่ายสุด:** ในโปรแกรม Godot กดปุ่ม Remote Debug (มุมขวาบน) → Run in Browser
- หรือ push ขึ้น GitHub แล้วเปิดลิงก์ Vercel (หัวข้อถัดไป)

### นำขึ้นเว็บให้คนอื่นเล่น (ฟรี)
**ใช้ Vercel (แผน Hobby ฟรี)** ดึงไฟล์จาก repo GitHub `pc-shop` โดยตรง repo ยังเป็น Private ได้
1. commit และ push โฟลเดอร์ `web/` ขึ้น GitHub (โฟลเดอร์ `build/` ยังห้าม commit)
2. เปิด vercel.com → **Sign Up** → **Continue with GitHub** (ผู้เรียนลงชื่อเข้าใช้เอง)
3. **Add New… → Project** → ถ้าไม่เห็น `pc-shop` กด **Configure GitHub App** แล้วอนุญาตเฉพาะ repo นี้
4. **Import** `pc-shop` → **Root Directory** = `web` → **Framework Preset** = **Other** (ไม่มีคำสั่ง build) → **Deploy**
5. ได้ลิงก์ `pc-shop-xxxx.vercel.app` ส่งให้เพื่อนเล่นได้เลย
6. ครั้งต่อไป: export ใหม่ แล้ว push → Vercel เผยแพร่เวอร์ชันใหม่เองภายในประมาณ 1 นาที

ข้อควรรู้
- **push = เผยแพร่ทันที** export จากงานที่ผ่านเทสต์แล้วเท่านั้น
- ไฟล์ `index.wasm` ใหญ่ราว 35–40 MB ทุกครั้งที่ export ใหม่แล้ว push, repo จะโตขึ้น ไม่ควร push เวอร์ชันเว็บถี่เกินไป
- คะแนนยังส่งเข้า Supabase ได้ตามปกติ ไม่ต้องตั้งค่าเพิ่มที่ Vercel
- ไม่ต้องใส่ไฟล์ `vercel.json` เพราะปิด Thread Support ไว้แล้ว

### ข้อจำกัดของเว็บที่ควรบอกผู้เรียน
- โหลดครั้งแรกช้ากว่า exe ไฟล์ `index.wasm` ประมาณ 35–40 MB และ `index.pck` ใหญ่ตามจำนวนภาพในเกม
- เซฟเก็บในเบราว์เซอร์ ล้างข้อมูลเบราว์เซอร์แล้วเซฟหาย
- ปุ่ม "ออกจากเกม" ใช้ไม่ได้บนเว็บ (เกมเราจึงซ่อนปุ่มนี้เมื่อเล่นบนเว็บ)

## 4. ตารางเปรียบเทียบ (สไลด์สรุป)

| | exe | เว็บ |
|---|---|---|
| ผู้เล่นต้องทำ | ดาวน์โหลดแล้วเปิด | เปิดลิงก์ |
| ความลื่น | ดีกว่า | ขึ้นกับเบราว์เซอร์ |
| ออฟไลน์ | เล่นได้ | ต้องมีเน็ตตอนโหลด |
| เซฟ | ในเครื่อง | ในเบราว์เซอร์ |
| ส่งคะแนนให้ครู (Supabase) | ได้ | ได้ |
| ปัญหาที่เจอบ่อย | SmartScreen, แอนติไวรัส | เปิดแบบ file:// ไม่ได้, ภาษาไทยเป็นสี่เหลี่ยม |
| Renderer | ทุกแบบ | Compatibility เท่านั้น |

## 5. ของที่ผู้เรียนเอากลับบ้าน
- `ร้านคอมมือใหม่.exe`
- ลิงก์เกมบน Vercel (`ชื่อ.vercel.app`) ที่อัปเดตเองทุกครั้งที่ push
- โฟลเดอร์โปรเจกต์ทั้งหมด (รวม `.git`) เพื่อนำไปพัฒนาต่อเอง
