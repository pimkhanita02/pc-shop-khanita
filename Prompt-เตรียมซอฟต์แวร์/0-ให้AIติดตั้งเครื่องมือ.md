# ให้ AI ติดตั้งเครื่องมือให้ (prompt เดียวจบ)

> **ใช้เมื่อ:** มีแอป Claude ที่ลงชื่อเข้าใช้แล้ว และเครื่องยังไม่มี Git, Godot และ Export Templates
>
> **เวลา:** ประมาณ 10–30 นาที ขึ้นกับความเร็วเน็ต (ต้องโหลดไฟล์รวมประมาณ 1.5 GB)
>
> **ผลที่ควรเห็น:** Claude สรุปเป็นตารางว่า Git, Godot 4.7.2, Export Templates และโฟลเดอร์ `Games` พร้อมทุกข้อ

## ผู้เรียนทำแค่ 3 อย่าง

1. เปิดแอป Claude → แท็บ **Code** → เลือกโฟลเดอร์ **Downloads** (มีอยู่แล้วทุกเครื่อง)
2. คัดลอก prompt ด้านล่าง **แก้บรรทัดชื่อและอีเมล**เป็นของตัวเอง (อีเมลเดียวกับที่สมัคร GitHub) แล้วส่ง
3. ระหว่างรอ: อ่านคำสั่งที่ Claude ขอรันแล้วกด**อนุญาต** และถ้า Windows เด้งหน้าต่างถามว่าอนุญาตให้แอปเปลี่ยนแปลงเครื่องไหม (ตอนติดตั้ง Git) ให้กด **Yes**

เมื่อ Claude สรุปว่าพร้อมครบ ให้**ปิดแอป Claude แล้วเปิดใหม่** 1 ครั้ง แชตต่อ ๆ ไปจึงจะเรียกใช้ `git` และ `godot` ได้

```text
ช่วยติดตั้งเครื่องมือสำหรับเวิร์กชอปสร้างเกม Godot ให้ครบทุกข้อ ทำเองทีละข้อจนเสร็จ ฉันจะไม่พิมพ์คำสั่งเอง
ข้อมูลของฉัน (ใช้ตั้งค่า Git):
ชื่อภาษาอังกฤษ = "Somchai Jaidee"
อีเมล GitHub = "somchai@example.com"

กติกา
- ใช้ PowerShell ทุกข้อ ก่อนทำแต่ละข้อให้ตรวจว่ามีอยู่แล้วหรือยัง ถ้ามีและถูกเวอร์ชันแล้วให้ข้าม
- ไฟล์ใหญ่ให้โหลดด้วย curl.exe -L -C - --retry 5 -o <ปลายทาง> <ลิงก์> ลงโฟลเดอร์ Downloads (หลุดแล้วโหลดต่อได้) คำสั่งที่นานให้ตั้ง timeout นานสุด หรือรันเบื้องหลังแล้วรอจนเสร็จ
- ก่อนโหลด ให้ดูก่อนว่ามีไฟล์ชื่อเดียวกันอยู่ใน Downloads หรือที่รากของแฟลชไดรฟ์/ไดรฟ์อื่นไหม ถ้ามีและขนาดถูกต้อง ใช้ไฟล์นั้นได้เลย
- ห้ามสร้างหรือแก้อะไรใน %APPDATA% และ %LOCALAPPDATA% เอง (แอป Claude ทำงานแบบแพ็กเกจ ไฟล์ที่สร้างตรงนั้นโปรแกรมอื่นจะมองไม่เห็น)
- ห้ามติดตั้ง Godot รุ่น .NET (mono) ใช้รุ่น Standard เท่านั้น
- ข้อไหนพลาด ให้หาสาเหตุและลองแก้เองไม่เกิน 2 ครั้ง ถ้ายังไม่ได้ให้หยุด แล้วบอกสาเหตุและสิ่งที่ฉันต้องทำเป็นภาษาไทย
- ห้ามถามรหัสผ่านฉัน
- หลังติดตั้งแต่ละข้อ ให้โหลด PATH ใหม่ในหน้าต่างคำสั่งที่ใช้อยู่ก่อนตรวจผล:
  $env:Path = [Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [Environment]::GetEnvironmentVariable("Path","User")

1) Git
- ถ้ายังไม่มีคำสั่ง git: winget install --id Git.Git -e --source winget --accept-package-agreements --accept-source-agreements --silent
- บอกฉันก่อนรันว่าจะมีหน้าต่าง Windows เด้งขอสิทธิ์ ให้ฉันกด Yes
- ถ้าไม่มี winget หรือขึ้นว่าไม่มีสิทธิ์ผู้ดูแลระบบ ให้หยุด แล้วบอกให้ฉันแจ้งผู้สอน
- ตั้งค่า: git config --global user.name, user.email (ตามข้อมูลด้านบน) และ init.defaultBranch main
- ตรวจ: git --version, git config --global --list และ git config --get credential.helper ต้องขึ้น manager

2) Godot 4.7.2 รุ่น Standard วางไว้ในโฟลเดอร์ Godot บน Desktop
- โฟลเดอร์ปลายทาง: $dir = Join-Path ([Environment]::GetFolderPath("Desktop")) "Godot"
- โหลด https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_win64.exe.zip (ประมาณ 86 MB)
- แตกไฟล์ลง $dir แล้วเปลี่ยนชื่อเป็น godot.exe และ godot_console.exe
- สร้างไฟล์ว่างชื่อ _sc_ ใน $dir (โหมด self-contained: Godot จะเก็บการตั้งค่าและ Export Templates ไว้ที่ $dir\editor_data แทน AppData ทั้งตอนฉันเปิดเองและตอน AI เรียกใช้จึงเห็นไฟล์ชุดเดียวกัน)
- เพิ่ม $dir ลงใน PATH ของผู้ใช้ (User) ถ้ายังไม่มี
- ตรวจ: godot --version ต้องขึ้นต้นด้วย 4.7.2.stable และ Get-Command godot ต้องชี้มาที่ $dir

3) Export Templates ของ 4.7.2 (ใช้แปลงเกมเป็นเว็บและ exe)
- โหลด https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz (ประมาณ 1.28 GB ไฟล์ต้องใหญ่กว่า 1,200,000,000 ไบต์)
- ไฟล์ .tpz คือ zip ข้างในมีโฟลเดอร์ templates ให้แตกด้วย tar.exe -xf (Expand-Archive ไม่รับนามสกุล .tpz) ลงโฟลเดอร์ชั่วคราว
- ย้ายไฟล์ทั้งหมดในโฟลเดอร์ templates ไปไว้ที่ $dir\editor_data\export_templates\4.7.2.stable\
- ตรวจ: ไฟล์ version.txt ในนั้นเขียนว่า 4.7.2.stable และมี web_nothreads_release.zip, web_nothreads_debug.zip, windows_release_x86_64.exe, windows_debug_x86_64.exe
- ตรวจผ่านแล้ว ลบไฟล์ .tpz ที่โหลดมาและโฟลเดอร์ชั่วคราว เพื่อคืนพื้นที่

4) โฟลเดอร์แม่สำหรับเก็บเกม
- สร้าง D:\Games ถ้าเครื่องไม่มีไดรฟ์ D ให้ใช้ C:\Games (ห้ามอยู่ใน OneDrive)

5) สรุปเป็นตารางภาษาไทย: รายการ | เวอร์ชันหรือตำแหน่ง | พร้อมหรือไม่
แล้วเตือนฉันว่าต้องปิดแอป Claude แล้วเปิดใหม่ 1 ครั้ง แชตต่อไปจึงจะเรียกใช้ git และ godot ได้
```

## ถ้าไม่ได้ผล

| อาการ | ทำอะไร |
|---|---|
| Claude บอกว่าไม่มี winget หรือไม่มีสิทธิ์ผู้ดูแลระบบ | แจ้งผู้สอน (เครื่องห้องแล็บที่ล็อกไว้ต้องให้ฝ่าย IT ติดตั้ง Git ให้) |
| โหลด Export Templates ไม่เสร็จเพราะเน็ตช้า | ขอไฟล์ `.tpz` จากแฟลชไดรฟ์ของผู้สอน วางไว้ใน Downloads แล้วส่ง prompt เดิมซ้ำ Claude จะใช้ไฟล์นั้นแทนการโหลด |
| แชตใหม่หา `git` หรือ `godot` ไม่เจอ | ยังไม่ได้ปิดแอป Claude แล้วเปิดใหม่ |
| ส่ง prompt ซ้ำ | ทำได้ ข้อที่เสร็จแล้ว Claude จะตรวจแล้วข้ามให้ |

> **ข้อควรระวัง**
> **ห้ามย้ายหรือเปลี่ยนชื่อโฟลเดอร์ `Godot` บน Desktop** และห้ามลบไฟล์ `_sc_` ในโฟลเดอร์นั้น ถ้าลบ Godot จะหา Export Templates ไม่เจอ

เสร็จแล้วไปต่อ: [4-สมัคร-Supabase](4-สมัคร-Supabase.md) (5 นาที) · ในห้องเริ่มที่ขั้นที่ 3–7 ของ [คู่มือเตรียมเครื่องมือ](1-คู่มือเตรียมเครื่องมือและAI.md) (โฟลเดอร์แม่ `Games` Claude สร้างไว้ให้แล้ว)
