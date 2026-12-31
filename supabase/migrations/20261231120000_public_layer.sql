-- NWC Active: migration 1, the public layer.
-- Organizations, seasons, teams, venues, events, event changes and results,
-- plus row-level security so anyone can read public data and only org admins can write it.
-- Family-only teams are handled in migration 2, which replaces can_view_team and can_edit_team.

-- ---------------------------------------------------------------------------
-- Types
-- ---------------------------------------------------------------------------
create type public.team_category as enum ('sport', 'arts', 'activity');
create type public.event_type as enum ('game', 'performance', 'production', 'other');
create type public.home_away as enum ('home', 'away', 'neutral');
create type public.event_status as enum ('scheduled', 'completed', 'cancelled', 'postponed');
create type public.result_outcome as enum ('win', 'loss', 'tie');
create type public.event_change_type as enum ('created', 'time', 'place', 'cancelled', 'postponed', 'details');

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------
create table public.organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  short_name text not null,
  slug text not null unique,
  time_zone text not null default 'America/Los_Angeles',
  primary_color text,
  secondary_color text,
  logo_url text,
  created_at timestamptz not null default now()
);

create table public.org_admins (
  org_id uuid not null references public.organizations (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (org_id, user_id)
);

create table public.seasons (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations (id) on delete cascade,
  name text not null,
  starts_on date not null,
  ends_on date not null,
  created_at timestamptz not null default now(),
  check (ends_on >= starts_on)
);

-- family_id is null for public NWC teams. The foreign key to families is added in migration 2.
create table public.teams (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations (id) on delete cascade,
  season_id uuid references public.seasons (id) on delete set null,
  family_id uuid,
  name text not null,
  category public.team_category not null default 'sport',
  level text,
  gender text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.venues (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations (id) on delete cascade,
  family_id uuid,
  name text not null,
  address text,
  latitude double precision,
  longitude double precision,
  created_at timestamptz not null default now()
);

create table public.events (
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams (id) on delete cascade,
  type public.event_type not null default 'game',
  title text,
  opponent text,
  home_away public.home_away,
  starts_at timestamptz not null,
  ends_at timestamptz,
  venue_id uuid references public.venues (id) on delete set null,
  location_text text,
  notes text,
  status public.event_status not null default 'scheduled',
  source text not null default 'manual',
  source_id text,
  created_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (ends_at is null or ends_at >= starts_at),
  unique (source, source_id)
);

create table public.event_changes (
  id bigint generated always as identity primary key,
  event_id uuid not null references public.events (id) on delete cascade,
  changed_at timestamptz not null default now(),
  change_type public.event_change_type not null,
  old_values jsonb
);

create table public.results (
  event_id uuid primary key references public.events (id) on delete cascade,
  outcome public.result_outcome,
  our_score integer check (our_score >= 0),
  their_score integer check (their_score >= 0),
  note text,
  posted_by uuid references auth.users (id) on delete set null,
  posted_at timestamptz not null default now()
);

create index teams_org_idx on public.teams (org_id);
create index teams_family_idx on public.teams (family_id);
create index events_team_starts_idx on public.events (team_id, starts_at);
create index events_starts_idx on public.events (starts_at);
create index event_changes_event_idx on public.event_changes (event_id, changed_at);

-- ---------------------------------------------------------------------------
-- Permission helpers (security definer so policies can call them without recursion)
-- ---------------------------------------------------------------------------
create function public.is_org_admin(target_org uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.org_admins a
    where a.org_id = target_org and a.user_id = auth.uid()
  );
$$;

-- Public-only versions. Migration 2 replaces both to add family teams.
create function public.can_view_team(target_team uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.teams t
    where t.id = target_team and t.family_id is null
  );
$$;

create function public.can_edit_team(target_team uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.teams t
    where t.id = target_team
      and t.family_id is null
      and public.is_org_admin(t.org_id)
  );
$$;

-- ---------------------------------------------------------------------------
-- Row-level security
-- ---------------------------------------------------------------------------
alter table public.organizations enable row level security;
alter table public.org_admins enable row level security;
alter table public.seasons enable row level security;
alter table public.teams enable row level security;
alter table public.venues enable row level security;
alter table public.events enable row level security;
alter table public.event_changes enable row level security;
alter table public.results enable row level security;

-- Organizations: anyone reads; admins update.
create policy "organizations are public" on public.organizations
  for select to anon, authenticated using (true);
create policy "admins update their organization" on public.organizations
  for update to authenticated using (public.is_org_admin(id)) with check (public.is_org_admin(id));

-- Org admins: a user can see their own admin rows. Rows are managed with SQL, not the app.
create policy "users see their own admin rows" on public.org_admins
  for select to authenticated using (user_id = auth.uid());

-- Seasons: anyone reads; admins write.
create policy "seasons are public" on public.seasons
  for select to anon, authenticated using (true);
create policy "admins manage seasons" on public.seasons
  for all to authenticated using (public.is_org_admin(org_id)) with check (public.is_org_admin(org_id));

-- Teams: visible if can_view_team; public teams written by admins.
create policy "teams visible to allowed users" on public.teams
  for select to anon, authenticated using (public.can_view_team(id));
create policy "admins manage public teams" on public.teams
  for all to authenticated
  using (family_id is null and public.is_org_admin(org_id))
  with check (family_id is null and public.is_org_admin(org_id));

-- Venues: public venues readable by anyone; admins write them.
create policy "public venues are public" on public.venues
  for select to anon, authenticated using (family_id is null);
create policy "admins manage public venues" on public.venues
  for all to authenticated
  using (family_id is null and public.is_org_admin(org_id))
  with check (family_id is null and public.is_org_admin(org_id));

-- Events and results follow their team.
create policy "events visible with their team" on public.events
  for select to anon, authenticated using (public.can_view_team(team_id));
create policy "editors manage events" on public.events
  for all to authenticated
  using (public.can_edit_team(team_id))
  with check (public.can_edit_team(team_id));

create policy "results visible with their event" on public.results
  for select to anon, authenticated
  using (exists (select 1 from public.events e where e.id = event_id and public.can_view_team(e.team_id)));
create policy "editors manage results" on public.results
  for all to authenticated
  using (exists (select 1 from public.events e where e.id = event_id and public.can_edit_team(e.team_id)))
  with check (exists (select 1 from public.events e where e.id = event_id and public.can_edit_team(e.team_id)));

-- event_changes: no policies, so only the server (triggers and server functions) can use it.

-- ---------------------------------------------------------------------------
-- Triggers
-- ---------------------------------------------------------------------------
-- Keep events.updated_at current.
create function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

create trigger events_set_updated_at
  before update on public.events
  for each row execute function public.set_updated_at();

-- Record what changed, for "Time changed (was 10:00 AM)" and for push alerts.
create function public.log_event_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    insert into public.event_changes (event_id, change_type) values (new.id, 'created');
    return new;
  end if;

  if new.status is distinct from old.status and new.status = 'cancelled' then
    insert into public.event_changes (event_id, change_type, old_values)
    values (new.id, 'cancelled', jsonb_build_object('status', old.status));
  elsif new.status is distinct from old.status and new.status = 'postponed' then
    insert into public.event_changes (event_id, change_type, old_values)
    values (new.id, 'postponed', jsonb_build_object('status', old.status));
  end if;

  if new.starts_at is distinct from old.starts_at then
    insert into public.event_changes (event_id, change_type, old_values)
    values (new.id, 'time', jsonb_build_object('starts_at', old.starts_at, 'ends_at', old.ends_at));
  end if;

  if new.venue_id is distinct from old.venue_id or new.location_text is distinct from old.location_text then
    insert into public.event_changes (event_id, change_type, old_values)
    values (new.id, 'place', jsonb_build_object('venue_id', old.venue_id, 'location_text', old.location_text));
  end if;

  return new;
end;
$$;

create trigger events_log_change
  after insert or update on public.events
  for each row execute function public.log_event_change();

-- Posting a result marks the event completed (unless it was cancelled).
create function public.complete_event_on_result()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.events
  set status = 'completed'
  where id = new.event_id and status <> 'cancelled';
  return new;
end;
$$;

create trigger results_complete_event
  after insert or update on public.results
  for each row execute function public.complete_event_on_result();
