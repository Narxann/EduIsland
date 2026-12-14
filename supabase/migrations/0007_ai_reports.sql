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
