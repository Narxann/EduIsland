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
