-- Local development sample data. Runs on `supabase db reset`; never pushed to the cloud.
-- Team and opponent names are placeholders.

insert into public.organizations (id, name, short_name, slug, time_zone, primary_color, secondary_color)
values ('00000000-0000-0000-0000-000000000001', 'Northwest Christian', 'NWC', 'nwc',
        'America/Los_Angeles', '#00483D', '#EFB400');

insert into public.seasons (id, org_id, name, starts_on, ends_on)
values ('00000000-0000-0000-0000-000000000101', '00000000-0000-0000-0000-000000000001',
        'Winter 2026-27', '2026-11-15', '2027-03-01');

insert into public.teams (id, org_id, season_id, name, category, level, gender) values
  ('00000000-0000-0000-0000-000000000201', '00000000-0000-0000-0000-000000000001',
   '00000000-0000-0000-0000-000000000101', 'Varsity Boys Basketball', 'sport', 'varsity', 'boys'),
  ('00000000-0000-0000-0000-000000000202', '00000000-0000-0000-0000-000000000001',
   '00000000-0000-0000-0000-000000000101', 'Varsity Girls Volleyball', 'sport', 'varsity', 'girls'),
  ('00000000-0000-0000-0000-000000000203', '00000000-0000-0000-0000-000000000001',
   '00000000-0000-0000-0000-000000000101', 'High School Choir', 'arts', null, 'coed');

insert into public.venues (id, org_id, name, address) values
  ('00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-000000000001',
   '[Home gym]', '[Street address, city]');

insert into public.events (team_id, type, opponent, home_away, starts_at, venue_id, title) values
  ('00000000-0000-0000-0000-000000000201', 'game', '[Opponent A]', 'home',
   now() + interval '2 days', '00000000-0000-0000-0000-000000000301', null),
  ('00000000-0000-0000-0000-000000000202', 'game', '[Opponent B]', 'away',
   now() + interval '3 days', null, null),
  ('00000000-0000-0000-0000-000000000203', 'performance', null, null,
   now() + interval '5 days', '00000000-0000-0000-0000-000000000301', 'Winter Concert'),
  ('00000000-0000-0000-0000-000000000201', 'game', '[Opponent C]', 'away',
   now() - interval '4 days', null, null);
