-- Founder OS MVP v1 — çekirdek şema (PostgreSQL 15+, Supabase)
-- Supabase'de auth.users ve auth.uid() hazır gelir.

create table workflow_templates (
  id         uuid primary key default gen_random_uuid(),
  key        text not null,                          -- 'web_saas'
  version    int  not null check (version > 0),
  definition jsonb not null,                         -- fazlar, adımlar, bağımlılıklar, kriterler
  created_at timestamptz not null default now(),
  unique (key, version)                              -- satırlar değişmez; yeni sürüm = yeni satır
);

create table projects (
  id            uuid primary key default gen_random_uuid(),
  owner_id      uuid not null references auth.users (id) on delete cascade,
  name          text not null check (length(name) between 1 and 120),
  brief         jsonb not null default '{}',         -- hedef kullanıcı, problem, kısıtlar
  template_id   uuid references workflow_templates (id),
  focus_step_id uuid,                                -- kullanıcının sabitlediği adım (override)
  status        text not null default 'active'
                check (status in ('active', 'paused', 'archived')),
  last_seen_at  timestamptz not null default now(),  -- dönüş özeti bu tarihten sonrasını gösterir
  created_at    timestamptz not null default now()
);
create index projects_owner_idx on projects (owner_id);

create table project_steps (
  id                uuid primary key default gen_random_uuid(),
  project_id        uuid not null references projects (id) on delete cascade,
  template_step_key text,                            -- köken; kullanıcı ya da AI adımında null
  phase             text not null
                    check (phase in ('validate', 'scope', 'architect', 'build', 'launch', 'measure')),
  title             text not null check (length(title) between 1 and 160),
  goal              text not null default '',
  deliverable       text not null default '',
  done_criteria     jsonb not null default '[]',     -- [{id, text, required}]
  position          int  not null,
  status            text not null default 'todo'
                    check (status in ('todo', 'in_progress', 'blocked', 'done', 'skipped')),
  status_reason     text,                            -- blok, atlama ya da override gerekçesi
  needs_review      boolean not null default false,  -- üstteki bir karar ya da adım değişti
  origin            text not null default 'template'
                    check (origin in ('template', 'user', 'ai')),
  started_at        timestamptz,
  completed_at      timestamptz,
  updated_at        timestamptz not null default now(),
  unique (project_id, id),                           -- bileşik FK'lerin hedefi
  check (status not in ('blocked', 'skipped') or status_reason is not null),
  check ((status = 'done') = (completed_at is not null))
);
create index project_steps_status_idx on project_steps (project_id, status);
create unique index project_steps_template_key_uq
  on project_steps (project_id, template_step_key) where template_step_key is not null;

alter table projects
  add constraint projects_focus_step_fk
  foreign key (id, focus_step_id) references project_steps (project_id, id);

create table step_dependencies (
  project_id         uuid not null,
  step_id            uuid not null,
  depends_on_step_id uuid not null,
  primary key (step_id, depends_on_step_id),
  check (step_id <> depends_on_step_id),
  -- iki adım da aynı projede olmak zorunda
  foreign key (project_id, step_id)
    references project_steps (project_id, id) on delete cascade,
  foreign key (project_id, depends_on_step_id)
    references project_steps (project_id, id) on delete cascade
);
create index step_dependencies_reverse_idx on step_dependencies (depends_on_step_id);

create table evidence (
  id           uuid primary key default gen_random_uuid(),
  project_id   uuid not null,
  step_id      uuid not null,
  criterion_id text,                                 -- done_criteria[].id; null = genel kanıt
  kind         text not null check (kind in ('link', 'commit', 'metric', 'note')),
  url          text check (url is null or url ~ '^https?://'),
  body         text,
  created_at   timestamptz not null default now(),
  check (url is not null or body is not null),
  foreign key (project_id, step_id)
    references project_steps (project_id, id) on delete cascade
);
create index evidence_step_idx on evidence (step_id);

-- AI çıktısı yalnızca burada yaşar; kabul edilene kadar plana ve kararlara dokunmaz.
create table ai_suggestions (
  id             uuid primary key default gen_random_uuid(),
  project_id     uuid not null references projects (id) on delete cascade,
  step_id        uuid,
  kind           text not null
                 check (kind in ('plan_patch', 'decision_draft', 'task_breakdown', 'resume_brief')),
  payload        jsonb not null,                     -- şema doğrulamasından geçmiş çıktı
  status         text not null default 'pending'
                 check (status in ('pending', 'accepted', 'rejected', 'expired')),
  model          text not null,
  prompt_version text not null,
  input_hash     text not null,                      -- aynı durum + aynı istek = önbellek
  tokens_in      int,
  tokens_out     int,
  created_at     timestamptz not null default now(),
  resolved_at    timestamptz,
  check ((status = 'pending') = (resolved_at is null)),
  foreign key (project_id, step_id) references project_steps (project_id, id)
);
create index ai_suggestions_pending_idx on ai_suggestions (project_id) where status = 'pending';
create index ai_suggestions_cache_idx on ai_suggestions (project_id, kind, input_hash);

-- Yalnızca kullanıcının kabul ettiği kararlar.
create table decisions (
  id                   uuid primary key default gen_random_uuid(),
  project_id           uuid not null references projects (id) on delete cascade,
  category             text not null default 'tech'
                       check (category in ('product', 'scope', 'tech', 'tool', 'pricing', 'other')),
  question             text not null,
  choice               text not null,
  rationale            text not null,
  alternatives         jsonb not null default '[]',  -- [{name, why_not}]
  status               text not null default 'accepted'
                       check (status in ('accepted', 'superseded')),
  superseded_by        uuid references decisions (id),
  source_suggestion_id uuid references ai_suggestions (id),  -- null = AI katkısı yok
  decided_at           timestamptz not null default now(),
  unique (project_id, id),
  check ((status = 'superseded') = (superseded_by is not null))
);
create index decisions_project_idx on decisions (project_id, status, decided_at desc);

create table decision_steps (                        -- karar değişince hangi adımlar etkilenir
  project_id  uuid not null,
  decision_id uuid not null,
  step_id     uuid not null,
  primary key (decision_id, step_id),
  foreign key (project_id, decision_id) references decisions (project_id, id) on delete cascade,
  foreign key (project_id, step_id) references project_steps (project_id, id) on delete cascade
);

create table tasks (                                 -- adımın altındaki basit kontrol listesi
  id         uuid primary key default gen_random_uuid(),
  project_id uuid not null,
  step_id    uuid not null,
  title      text not null check (length(title) between 1 and 200),
  done       boolean not null default false,
  position   int not null,
  origin     text not null default 'user' check (origin in ('template', 'user', 'ai')),
  foreign key (project_id, step_id)
    references project_steps (project_id, id) on delete cascade
);
create index tasks_step_idx on tasks (step_id, position);

-- Yalnızca eklenen olay kaydı: geçmiş ve dönüş özetinin kaynağı.
create table project_events (
  id         bigint generated always as identity primary key,
  project_id uuid not null references projects (id) on delete cascade,
  actor      text not null check (actor in ('user', 'system')),
  type       text not null,                          -- step.completed, decision.superseded, plan.patched ...
  step_id    uuid,
  payload    jsonb not null default '{}',            -- önceki/sonraki değer, gerekçe, suggestion_id
  created_at timestamptz not null default now()
);
create index project_events_time_idx on project_events (project_id, created_at desc);

-- Erişim kontrolü: tek sahip. Ekip gelirse yalnızca bu fonksiyon değişir.
create function is_project_owner(pid uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from projects where id = pid and owner_id = (select auth.uid())
  );
$$;

alter table workflow_templates enable row level security;
alter table projects           enable row level security;
alter table project_steps      enable row level security;
alter table step_dependencies  enable row level security;
alter table evidence           enable row level security;
alter table ai_suggestions     enable row level security;
alter table decisions          enable row level security;
alter table decision_steps     enable row level security;
alter table tasks              enable row level security;
alter table project_events     enable row level security;

create policy templates_read on workflow_templates
  for select to authenticated using (true);

create policy projects_owner on projects
  for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

-- project_id taşıyan her tabloda aynı kalıp
create policy steps_owner on project_steps for all to authenticated
  using (is_project_owner(project_id)) with check (is_project_owner(project_id));
create policy deps_owner on step_dependencies for all to authenticated
  using (is_project_owner(project_id)) with check (is_project_owner(project_id));
create policy evidence_owner on evidence for all to authenticated
  using (is_project_owner(project_id)) with check (is_project_owner(project_id));
create policy suggestions_owner on ai_suggestions for all to authenticated
  using (is_project_owner(project_id)) with check (is_project_owner(project_id));
create policy decisions_owner on decisions for all to authenticated
  using (is_project_owner(project_id)) with check (is_project_owner(project_id));
create policy decision_steps_owner on decision_steps for all to authenticated
  using (is_project_owner(project_id)) with check (is_project_owner(project_id));
create policy tasks_owner on tasks for all to authenticated
  using (is_project_owner(project_id)) with check (is_project_owner(project_id));

-- Olay kaydı: okunur ve eklenir; güncelleme ve silme politikası yok.
create policy events_read on project_events
  for select to authenticated using (is_project_owner(project_id));
create policy events_append on project_events
  for insert to authenticated with check (is_project_owner(project_id));
