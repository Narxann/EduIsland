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
