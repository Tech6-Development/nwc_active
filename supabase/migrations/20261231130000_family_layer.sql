-- NWC Active: migration 2, the family layer, users and alerts.
-- Families, members, invites, pre-approved emails, children and their teams, RSVPs,
-- profiles, follows, alert settings, push tokens and the notification outbox.
-- Replaces can_view_team and can_edit_team so private family teams open to their family.

-- ---------------------------------------------------------------------------
-- Types
-- ---------------------------------------------------------------------------
create type public.family_role as enum ('owner', 'member');
create type public.rsvp_status as enum ('going', 'maybe', 'not_going');

-- ---------------------------------------------------------------------------
-- Family layer tables
-- ---------------------------------------------------------------------------
create table public.families (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations (id) on delete cascade,
  name text not null,
  owner_id uuid not null references auth.users (id) on delete restrict,
  created_at timestamptz not null default now()
);

-- Private teams and venues now point at their family.
alter table public.teams
  add constraint teams_family_fk foreign key (family_id) references public.families (id) on delete cascade;
alter table public.venues
  add constraint venues_family_fk foreign key (family_id) references public.families (id) on delete cascade;

create table public.family_members (
  family_id uuid not null references public.families (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  role public.family_role not null default 'member',
  joined_at timestamptz not null default now(),
  primary key (family_id, user_id)
);

create table public.invites (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families (id) on delete cascade,
  code text not null unique default upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8)),
  created_by uuid references auth.users (id) on delete set null,
  expires_at timestamptz not null default now() + interval '7 days',
  revoked_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.family_preapproved_emails (
  family_id uuid not null references public.families (id) on delete cascade,
  email text not null check (email = lower(email)),
  added_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default now(),
  primary key (family_id, email)
);

create table public.children (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families (id) on delete cascade,
  display_name text not null,
  color text,
  grad_year integer check (grad_year between 2000 and 2100),
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table public.child_teams (
  child_id uuid not null references public.children (id) on delete cascade,
  team_id uuid not null references public.teams (id) on delete cascade,
  primary key (child_id, team_id)
);

create table public.rsvps (
  event_id uuid not null references public.events (id) on delete cascade,
  family_id uuid not null references public.families (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  status public.rsvp_status not null,
  updated_at timestamptz not null default now(),
  primary key (event_id, family_id, user_id)
);

-- ---------------------------------------------------------------------------
-- Users and alerts tables
-- ---------------------------------------------------------------------------
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text,
  created_at timestamptz not null default now()
);

create table public.follows (
  user_id uuid not null references auth.users (id) on delete cascade,
  team_id uuid not null references public.teams (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, team_id)
);

create table public.alert_prefs (
  user_id uuid primary key references auth.users (id) on delete cascade,
  new_and_changed boolean not null default true,
  cancellations boolean not null default true,
  results boolean not null default true,
  event_day_reminder boolean not null default true,
  reminder_time time not null default '07:00'
);

create table public.child_alerts (
  user_id uuid not null references auth.users (id) on delete cascade,
  child_id uuid not null references public.children (id) on delete cascade,
  enabled boolean not null default true,
  primary key (user_id, child_id)
);

create table public.push_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  token text not null unique,
  platform text not null check (platform in ('ios', 'android')),
  last_seen_at timestamptz not null default now()
);

create table public.notification_outbox (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  event_id uuid references public.events (id) on delete cascade,
  kind text not null,
  payload jsonb not null default '{}'::jsonb,
  status text not null default 'pending' check (status in ('pending', 'sent', 'failed', 'skipped')),
  created_at timestamptz not null default now(),
  sent_at timestamptz
);

create index family_members_user_idx on public.family_members (user_id);
create index children_family_idx on public.children (family_id);
create index child_teams_team_idx on public.child_teams (team_id);
create index rsvps_event_idx on public.rsvps (event_id);
create index follows_team_idx on public.follows (team_id);
create index push_tokens_user_idx on public.push_tokens (user_id);
create index outbox_pending_idx on public.notification_outbox (status, created_at) where status = 'pending';

-- ---------------------------------------------------------------------------
-- Permission helpers
-- ---------------------------------------------------------------------------
create function public.is_family_member(target_family uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.family_members m
    where m.family_id = target_family and m.user_id = auth.uid()
  );
$$;

create function public.is_family_owner(target_family uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.family_members m
    where m.family_id = target_family and m.user_id = auth.uid() and m.role = 'owner'
  );
$$;

create function public.shares_family_with(other_user uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.family_members mine
    join public.family_members theirs on theirs.family_id = mine.family_id
    where mine.user_id = auth.uid() and theirs.user_id = other_user
  );
$$;

-- Now that families exist: family teams are visible to members and edited by the owner.
create or replace function public.can_view_team(target_team uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.teams t
    where t.id = target_team
      and (t.family_id is null or public.is_family_member(t.family_id))
  );
$$;

create or replace function public.can_edit_team(target_team uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.teams t
    where t.id = target_team
      and (
        (t.family_id is null and public.is_org_admin(t.org_id))
        or (t.family_id is not null and public.is_family_owner(t.family_id))
      )
  );
$$;

-- ---------------------------------------------------------------------------
-- Row-level security
-- ---------------------------------------------------------------------------
alter table public.families enable row level security;
alter table public.family_members enable row level security;
alter table public.invites enable row level security;
alter table public.family_preapproved_emails enable row level security;
alter table public.children enable row level security;
alter table public.child_teams enable row level security;
alter table public.rsvps enable row level security;
alter table public.profiles enable row level security;
alter table public.follows enable row level security;
alter table public.alert_prefs enable row level security;
alter table public.child_alerts enable row level security;
alter table public.push_tokens enable row level security;
alter table public.notification_outbox enable row level security;

-- Families: members read; a signed-in user may create a family they own; the owner edits.
create policy "members read their family" on public.families
  for select to authenticated using (public.is_family_member(id));
create policy "users create families they own" on public.families
  for insert to authenticated with check (owner_id = auth.uid());
create policy "owners edit their family" on public.families
  for update to authenticated using (public.is_family_owner(id)) with check (public.is_family_owner(id));
create policy "owners delete their family" on public.families
  for delete to authenticated using (public.is_family_owner(id));

-- Members: members see each other; the owner removes people; anyone may leave.
-- Joining happens only through join_preapproved_families and accept_invite, never a direct insert.
create policy "members see their family's members" on public.family_members
  for select to authenticated using (public.is_family_member(family_id));
create policy "owners remove members, members leave" on public.family_members
  for delete to authenticated
  using (public.is_family_owner(family_id) or user_id = auth.uid());

-- Invites and pre-approved emails: owner only.
create policy "owners manage invites" on public.invites
  for all to authenticated using (public.is_family_owner(family_id)) with check (public.is_family_owner(family_id));
create policy "owners manage pre-approved emails" on public.family_preapproved_emails
  for all to authenticated using (public.is_family_owner(family_id)) with check (public.is_family_owner(family_id));

-- Children and their team links: members read; the owner edits.
create policy "members read children" on public.children
  for select to authenticated using (public.is_family_member(family_id));
create policy "owners manage children" on public.children
  for all to authenticated using (public.is_family_owner(family_id)) with check (public.is_family_owner(family_id));

create policy "members read child teams" on public.child_teams
  for select to authenticated
  using (exists (select 1 from public.children c where c.id = child_id and public.is_family_member(c.family_id)));
create policy "owners manage child teams" on public.child_teams
  for all to authenticated
  using (exists (select 1 from public.children c where c.id = child_id and public.is_family_owner(c.family_id)))
  with check (
    exists (select 1 from public.children c where c.id = child_id and public.is_family_owner(c.family_id))
    and public.can_view_team(team_id)
  );

-- Private teams and venues: the owner manages them (reading already works through can_view_team).
create policy "owners manage family teams" on public.teams
  for all to authenticated
  using (family_id is not null and public.is_family_owner(family_id))
  with check (family_id is not null and public.is_family_owner(family_id));

create policy "members read family venues" on public.venues
  for select to authenticated using (family_id is not null and public.is_family_member(family_id));
create policy "owners manage family venues" on public.venues
  for all to authenticated
  using (family_id is not null and public.is_family_owner(family_id))
  with check (family_id is not null and public.is_family_owner(family_id));

-- RSVPs: the family sees its own; each person sets only their own, on events they can see.
create policy "members read family rsvps" on public.rsvps
  for select to authenticated using (public.is_family_member(family_id));
create policy "users manage their own rsvps" on public.rsvps
  for all to authenticated
  using (user_id = auth.uid())
  with check (
    user_id = auth.uid()
    and public.is_family_member(family_id)
    and exists (select 1 from public.events e where e.id = event_id and public.can_view_team(e.team_id))
  );

-- Profiles: your own, plus people in your families (for RSVP names).
create policy "users read own and family profiles" on public.profiles
  for select to authenticated using (id = auth.uid() or public.shares_family_with(id));
create policy "users update their own profile" on public.profiles
  for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

-- Follows: your own, public teams only.
create policy "users read their follows" on public.follows
  for select to authenticated using (user_id = auth.uid());
create policy "users follow public teams" on public.follows
  for insert to authenticated
  with check (user_id = auth.uid() and exists (select 1 from public.teams t where t.id = team_id and t.family_id is null));
create policy "users unfollow" on public.follows
  for delete to authenticated using (user_id = auth.uid());

-- Alert settings and push tokens: your own.
create policy "users manage their alert settings" on public.alert_prefs
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "users manage their child alerts" on public.child_alerts
  for all to authenticated
  using (user_id = auth.uid())
  with check (
    user_id = auth.uid()
    and exists (select 1 from public.children c where c.id = child_id and public.is_family_member(c.family_id))
  );
create policy "users manage their push tokens" on public.push_tokens
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- notification_outbox: no policies, server only.

-- ---------------------------------------------------------------------------
-- Joining families
-- ---------------------------------------------------------------------------
-- Adds a user to every family that pre-approved their email. Called once the email is confirmed.
create function public.join_preapproved_families(target_user uuid, user_email text)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.family_members (family_id, user_id, role)
  select p.family_id, target_user, 'member'
  from public.family_preapproved_emails p
  where p.email = lower(user_email)
  on conflict (family_id, user_id) do nothing;
$$;

revoke execute on function public.join_preapproved_families(uuid, text) from public, anon, authenticated;

-- Joins the signed-in user to a family with a valid invite code. Returns the family id.
create function public.accept_invite(invite_code text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  found_family uuid;
begin
  if auth.uid() is null then
    raise exception 'Sign in to accept an invite';
  end if;

  select i.family_id into found_family
  from public.invites i
  where i.code = upper(trim(invite_code))
    and i.revoked_at is null
    and i.expires_at > now();

  if found_family is null then
    raise exception 'This invite is invalid or has expired';
  end if;

  insert into public.family_members (family_id, user_id, role)
  values (found_family, auth.uid(), 'member')
  on conflict (family_id, user_id) do nothing;

  return found_family;
end;
$$;

revoke execute on function public.accept_invite(text) from public, anon;
grant execute on function public.accept_invite(text) to authenticated;

-- The family's creator becomes its owner member.
create function public.add_family_owner()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.family_members (family_id, user_id, role)
  values (new.id, new.owner_id, 'owner')
  on conflict (family_id, user_id) do update set role = 'owner';
  return new;
end;
$$;

create trigger families_add_owner
  after insert on public.families
  for each row execute function public.add_family_owner();

-- New sign-ups get a profile and default alert settings; confirmed emails join pre-approved families.
create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name')
  )
  on conflict (id) do nothing;

  insert into public.alert_prefs (user_id) values (new.id) on conflict (user_id) do nothing;

  if new.email is not null and new.email_confirmed_at is not null then
    perform public.join_preapproved_families(new.id, new.email);
  end if;

  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Email-link sign-ups are confirmed after the account is created: join then.
create function public.handle_user_email_confirmed()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.email is not null and new.email_confirmed_at is not null
     and (old.email_confirmed_at is null or new.email is distinct from old.email) then
    perform public.join_preapproved_families(new.id, new.email);
  end if;
  return new;
end;
$$;

create trigger on_auth_user_email_confirmed
  after update of email_confirmed_at, email on auth.users
  for each row execute function public.handle_user_email_confirmed();

-- Keep rsvps.updated_at current.
create trigger rsvps_set_updated_at
  before update on public.rsvps
  for each row execute function public.set_updated_at();
