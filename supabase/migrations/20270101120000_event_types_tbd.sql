-- NWC Active: migration 3. Wrestling matches, tournaments, and events whose details are still TBD.
-- A TBD event keeps an expected date (starts_at) so it sorts and shows; the app hides its time.
alter type public.event_type add value if not exists 'match' after 'game';
alter type public.event_type add value if not exists 'tournament' after 'match';
alter type public.event_status add value if not exists 'tbd' after 'scheduled';
