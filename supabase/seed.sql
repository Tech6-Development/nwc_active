-- Local development data. Runs on `supabase db reset`; never pushed to the cloud.
-- Only the organization lives here. Teams, venues and events come from the
-- schedule import script (scripts/import_schedule.py).
 
insert into public.organizations (id, name, short_name, slug, time_zone, primary_color, secondary_color)
values ('00000000-0000-0000-0000-000000000001', 'Northwest Christian', 'NWC', 'nwc',
        'America/Los_Angeles', '#00483D', '#EFB400');
