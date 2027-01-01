-- NWC Active: migration 4, support for the schedule import script.
-- import_key holds the sheet's Team key / Venue key, so re-running the import
-- updates the same rows instead of creating duplicates (even if a name changes).
-- time_tbd marks events whose date is known but whose start time is not yet set.

alter table public.teams add column import_key text;
alter table public.venues add column import_key text;

create unique index teams_org_import_key_idx on public.teams (org_id, import_key);
create unique index venues_org_import_key_idx on public.venues (org_id, import_key);
create unique index seasons_org_name_idx on public.seasons (org_id, name);

alter table public.events add column time_tbd boolean not null default false;
