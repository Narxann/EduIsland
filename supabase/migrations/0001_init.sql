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
