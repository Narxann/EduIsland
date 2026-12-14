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
