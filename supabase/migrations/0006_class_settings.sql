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
