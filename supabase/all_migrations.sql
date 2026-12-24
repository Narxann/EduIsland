-- EduIsland: buh migration (0001-0008) neg dor. SHINE (hooson) Supabase tusul deer SQL Editor-t neg udaa ajilluulna.
-- Duudlaga dahin ajilluulsan ch aldaagui (if not exists). Ugsruulsan: supabase/migrations/*.sql

-- ===================== 0001_init.sql =====================
-- EduIsland: ehnii schema. Supabase -> SQL Editor deer ajilluulna.
-- Huuhdiin huviin medeelel: jinhene ner, utas, register HADGALAHGUI.
-- Suragch = togloomiin ner + angiin kod + server ugsun kod (S-XXXXXX).

create table if not exists classes (
  class_code    text primary key,             -- ж: 8А-4821
  school        text not null,
  grade         int  not null default 8,
  name          text not null,                -- ж: 8А
  student_count int  not null default 30,
  token_hash    text not null,                -- bagshiin token-ii sha256 (token-iig uuriig ni hadgalahgui)
  created_at    timestamptz not null default now()
);

create table if not exists students (
  student_code text primary key,              -- S-XXXXXX
  class_code   text not null references classes(class_code) on delete cascade,
  nickname     text not null default '',      -- togloomiin ner, jinhene ner bish
  created_at   timestamptz not null default now()
);
create index if not exists students_class_idx on students(class_code);

-- App-aas irsen buh uildel (oroldlogo, tuslamj husekh). event_id davhardahgui.
create table if not exists events (
  event_id     text primary key,
  student_code text not null references students(student_code) on delete cascade,
  class_code   text not null references classes(class_code) on delete cascade,
  type         text not null check (type in ('attempt', 'help')),
  ts           double precision not null,     -- unix sekund
  payload      jsonb not null default '{}'::jsonb
);
create index if not exists events_class_ts_idx on events(class_code, ts);
create index if not exists events_student_idx on events(student_code);

-- RLS: zuvhun backend (service_role key) handana. Brauzer/app shuud handahgui.
alter table classes  enable row level security;
alter table students enable row level security;
alter table events   enable row level security;
-- policy uusgehgui = anon/authenticated ymar ch erhgui. service_role RLS-iig algasna.

-- ===================== 0002_avatar.sql =====================
-- Togloomiin dur (avatar): arsni ungu, us, huvtsas. Bagshiin virtual angid ijil dureer haragdana.
alter table students add column if not exists avatar jsonb;

-- ===================== 0003_no_school.sql =====================
-- CP1 shuumj: surguuliin neriig hadgalahgui (suragchiig tanih bolomjtoi medeelel).
-- Supabase -> SQL Editor deer ajilluulna.
alter table classes drop column if exists school;

-- ===================== 0004_presence.sql =====================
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

-- ===================== 0005_assignments.sql =====================
-- Daalgavriin sistem (Teacher Web v2, Phase 3). Supabase -> SQL Editor deer ajilluulna.
-- Huuchin husnegtuud uurchlugduhgui. Buh husnegt RLS-tei, policy-gui: zuvhun backend (service_role).

-- Angiin dotorh buleg (daalgavar bulegt ugnu)
create table if not exists class_groups (
  group_id    text primary key,
  class_code  text not null references classes(class_code) on delete cascade,
  name        text not null,
  members     jsonb not null default '[]'::jsonb,      -- student_code-uudyn jagsaalt
  created_at  double precision not null
);
create index if not exists class_groups_class_idx on class_groups(class_code);

create table if not exists assignments (
  assignment_id text primary key,
  class_code    text not null references classes(class_code) on delete cascade,
  kind          text not null check (kind in ('game_level', 'custom')),
  title         text not null,
  instructions  text not null default '',
  subject       text,                                   -- game_level: aliin uruu
  chapter       int,
  room          int,
  questions     jsonb not null default '[]'::jsonb,      -- custom: [{text, answer, score, options}]
  total_score   double precision not null default 0,
  deadline      double precision,                       -- unix sekund, songoltoor
  target_kind   text not null check (target_kind in ('class', 'students', 'group')),
  target_ids    jsonb not null default '[]'::jsonb,
  source        text not null default 'teacher' check (source in ('teacher', 'ai')),
  status        text not null default 'draft' check (status in ('draft', 'published', 'archived')),
  created_at    double precision not null,
  published_at  double precision
);
create index if not exists assignments_class_idx on assignments(class_code, status);

create table if not exists assignment_submissions (
  submission_id text primary key,
  assignment_id text not null references assignments(assignment_id) on delete cascade,
  student_code  text not null references students(student_code) on delete cascade,
  class_code    text not null references classes(class_code) on delete cascade,
  answers       jsonb not null default '[]'::jsonb,      -- [{answer, auto_correct, score, needs_review, teacher_score}]
  total_score   double precision not null default 0,
  status        text not null check (status in ('submitted', 'graded')),
  submitted_at  double precision not null,
  reviewed_at   double precision,
  unique (assignment_id, student_code)
);
create index if not exists submissions_assignment_idx on assignment_submissions(assignment_id);

alter table class_groups enable row level security;
alter table assignments enable row level security;
alter table assignment_submissions enable row level security;

-- ===================== 0006_class_settings.sql =====================
-- Angiin tohirgoo (Phase 4): medlegiin onoog uliraliin dund oruulah.
-- Anhnaasaa untraalttai. Bagsh batalsan uyed approved_at bichigdene. Hamgiin ihdee 20%.
-- Game Points dund ogt oroltsohgui (ene husnegtend ch baihgui).
create table if not exists class_settings (
  class_code        text primary key references classes(class_code) on delete cascade,
  grading_enabled   boolean not null default false,
  knowledge_weight  double precision not null default 0 check (knowledge_weight >= 0 and knowledge_weight <= 20),
  knowledge_target  double precision not null default 300 check (knowledge_target > 0),
  approved_at       double precision,
  updated_at        double precision not null
);
alter table class_settings enable row level security;

-- ===================== 0007_ai_reports.sql =====================
-- AI tuslahiin tailan (Phase 5). stats = bagshid haragdah graf-iin too, content = AI-iin tekst.
-- LLM ruu zuvhun negtgesen too ilgeesen (suragchiin ner, kod baihgui).
create table if not exists ai_reports (
  report_id   text primary key,
  class_code  text not null references classes(class_code) on delete cascade,
  kind        text not null check (kind in ('weekly', 'manual')),
  period      text not null,
  created_at  double precision not null,
  stats       jsonb not null,
  content     jsonb not null
);
create index if not exists ai_reports_class_idx on ai_reports(class_code, created_at desc);
alter table ai_reports enable row level security;

-- ===================== 0008_accounts_enrollment.sql =====================
-- Phase 6: bagsh/admin burtgel, olon angi, elselt. Supabase -> SQL Editor deer ajilluulna.
-- Huuchin ugugdul uurchlugduhgui: umnuh suragchid 'active' bolno, huuchin angi "shuud elsene" heveer.
-- Anhnii admin: backend/tools/create_admin.py

create table if not exists teachers (
  teacher_id            text primary key,
  username              text not null unique,
  display_name          text not null,
  password_hash         text not null,               -- pbkdf2$iter$salt$hash (nuuts ugiig hadgalahgui)
  role                  text not null check (role in ('teacher', 'admin')),
  active                boolean not null default true,
  must_change_password  boolean not null default true,
  created_at            double precision not null
);

create table if not exists auth_sessions (
  token_hash  text primary key,                      -- sha256(token)
  teacher_id  text not null references teachers(teacher_id) on delete cascade,
  created_at  double precision not null,
  expires_at  double precision not null
);
create index if not exists auth_sessions_teacher_idx on auth_sessions(teacher_id);

-- Neg bagsh olon angi (architecture), angi olon bagshtai baij bolno
create table if not exists teacher_classes (
  teacher_id  text not null references teachers(teacher_id) on delete cascade,
  class_code  text not null references classes(class_code) on delete cascade,
  primary key (teacher_id, class_code)
);

-- Elseltiin tuluv. Suragch neg angid (students.class_code).
alter table students add column if not exists status text not null default 'active'
  check (status in ('pending', 'active', 'rejected', 'removed'));
alter table students add column if not exists manual boolean not null default false;   -- bagsh garaar nemsen, togloomtoi holbogdoogui
alter table students add column if not exists requested_at double precision;
alter table students add column if not exists decided_at double precision;
create index if not exists students_class_status_idx on students(class_code, status);

-- null = huuchin angi (shuud elsene). Admin-ii uusgesen angi true.
alter table class_settings add column if not exists join_approval boolean;

alter table teachers enable row level security;
alter table auth_sessions enable row level security;
alter table teacher_classes enable row level security;

-- ===================== 0009_service_role_grants.sql =====================
-- 0009: 2026 onoos shine Supabase tusul deer public husnegtuud Data API-d
-- avtomataar neegdehgui bolson (changelog #45329). Tiimees backend-iin
-- service_role-d l erh ogno. anon/authenticated-d ogohgui: suragchdiin
-- medeelel zovhon backend-eer damjina.
grant usage on schema public to service_role;
grant select, insert, update, delete on all tables in schema public to service_role;
grant usage, select on all sequences in schema public to service_role;
-- daraa nemegdeh husnegtuuded ch avtomataar
alter default privileges in schema public grant select, insert, update, delete on tables to service_role;
alter default privileges in schema public grant usage, select on sequences to service_role;

-- 0010: eeljit hicheeliin tuluvluguunii noorog (bagshiin web -> "Ээлжит хичээл").
-- owner = "t:<teacher_id>" (bagshiin burtgel) esvel "c:<class_code>" (huuchin angiin tulhuur).
-- Negen bagsh ijil hicheeliig olon angid zaadag tul angi bish bagshaar hadgalna.
-- Suragchiin medeelel ogt baihgui (zuvhun hutulburiin tekst).
create table if not exists lesson_plans (
  plan_id     text primary key,          -- owner || '|' || lesson_id
  owner       text not null,
  lesson_id   text not null,
  subject     text not null,
  code        text,
  topic       text,
  plan        jsonb not null,
  updated_at  double precision not null
);
create index if not exists lesson_plans_owner_idx on lesson_plans(owner, updated_at desc);
alter table lesson_plans enable row level security;
grant select, insert, update, delete on lesson_plans to service_role;
