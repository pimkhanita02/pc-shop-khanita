-- ตารางคะแนน 1 แถว = 1 วันในเกมของนักเรียน 1 รอบเล่น
create table public.scores (
  id            bigint generated always as identity primary key,
  created_at    timestamptz not null default now(),
  session_id    uuid    not null,
  room          text    not null check (char_length(room) between 1 and 20),
  student_no    int     not null check (student_no between 1 and 99),
  nickname      text    not null check (char_length(nickname) between 1 and 30),
  day           int     not null check (day between 1 and 10),
  money         int     not null check (money between 0 and 2000000),
  pcs_sold      int     not null check (pcs_sold between 0 and 1000),
  profit_total  int     not null check (profit_total between -2000000 and 2000000),
  builds_ok     int     not null check (builds_ok between 0 and 5000),
  builds_fail   int     not null check (builds_fail between 0 and 5000),
  fail_r1       int     not null check (fail_r1 between 0 and 5000),
  fail_r2       int     not null check (fail_r2 between 0 and 5000),
  fail_r3       int     not null check (fail_r3 between 0 and 5000),
  fail_r4       int     not null check (fail_r4 between 0 and 5000),
  quiz_correct  int     not null default 0 check (quiz_correct between 0 and 5000),
  quiz_wrong    int     not null default 0 check (quiz_wrong between 0 and 5000),
  finished      boolean not null default false,
  won           boolean not null default false,
  play_seconds  int     not null check (play_seconds between 0 and 86400),
  game_version  text    not null default '1.0' check (char_length(game_version) <= 10)
);

-- เปิดกฎความปลอดภัยระดับแถว (RLS): ไม่มีกฎ = ห้ามทุกอย่าง
alter table public.scores enable row level security;

-- กฎข้อเดียว: เกม (ผู้ใช้ที่ไม่ได้ลงชื่อเข้าใช้) เพิ่มแถวได้อย่างเดียว
create policy "game can insert scores"
  on public.scores for insert
  to anon
  with check (true);

-- สิทธิ์ระดับตาราง: anon เพิ่มได้อย่างเดียว ไม่มีสิทธิ์อ่าน แก้ ลบ
revoke all on public.scores from anon, authenticated;
grant insert on public.scores to anon;

-- มุมมองสรุปสำหรับครู: แถวล่าสุดของแต่ละรอบเล่น
create view public.score_summary
  with (security_invoker = true) as
select distinct on (session_id)
  room, student_no, nickname, day, money, pcs_sold, profit_total,
  builds_ok, builds_fail, fail_r1, fail_r2, fail_r3, fail_r4,
  quiz_correct, quiz_wrong,
  finished, won, round(play_seconds / 60.0, 1) as play_minutes,
  created_at, session_id
from public.scores
order by session_id, day desc, created_at desc;

revoke all on public.score_summary from anon, authenticated;
