-- Togloomiin idevhtei session ba heartbeat (bagshiin virtual angiin online tuluv).
-- Online = suuliin heartbeat 90 sekundees shine, session duusaagui.
-- Suuliin uildel (events.ts)-ees online gej taamaglahgui.
-- Supabase -> SQL Editor deer ajilluulna. Huuchin ugugdluud uurchlugduhgui.

create table if not exists presence (
  session_id     text primary key,             -- togloom neg neelt burt shine id uusgene
  student_code   text not null references students(student_code) on delete cascade,
  class_code     text not null references classes(class_code) on delete cascade,
  started_at     double precision not null,    -- unix sekund
  last_heartbeat double precision not null,
  ended_at       double precision              -- togloom haagdahad, ugui bol null
);
create index if not exists presence_class_idx on presence(class_code, last_heartbeat);

alter table presence enable row level security;
-- policy baihgui: zuvhun backend (service_role) handana.

-- Neg session-ii heartbeat-iig upsert hiine. Uur suragchiin session-iig dawj bichihgui.
create or replace function presence_heartbeat(
  p_session_id text, p_student_code text, p_class_code text,
  p_ts double precision, p_ended_at double precision
) returns void language sql as $$
  insert into presence (session_id, student_code, class_code, started_at, last_heartbeat, ended_at)
  values (p_session_id, p_student_code, p_class_code, p_ts, p_ts, p_ended_at)
  on conflict (session_id) do update
    set last_heartbeat = excluded.last_heartbeat, ended_at = excluded.ended_at
    where presence.student_code = excluded.student_code;
$$;
revoke all on function presence_heartbeat from public, anon, authenticated;
