-- NWC Active: database privacy tests (pgTAP). Run with `supabase test db`.
-- Everything runs inside one transaction and is rolled back, so tests never leave data behind.
begin;
create extension if not exists pgtap with schema extensions;
select plan(19);

-- ---------------------------------------------------------------------------
-- Setup (as the database owner, which bypasses row-level security)
-- ---------------------------------------------------------------------------
-- Users: owner (Shane), grandma (pre-approved, signs up with an email link), a stranger, an aunt (invite code).
insert into auth.users (id, email, email_confirmed_at, raw_user_meta_data) values
  ('a0000000-0000-0000-0000-000000000001', 'owner@test.local', now(), '{"full_name":"Owner"}'),
  ('c0000000-0000-0000-0000-000000000003', 'stranger@test.local', now(), '{}'),
  ('d0000000-0000-0000-0000-000000000004', 'aunt@test.local', now(), '{}');

insert into public.organizations (id, name, short_name, slug)
values ('70000000-0000-0000-0000-000000000001', 'Test School', 'TS', 'test-school');

insert into public.families (id, org_id, name, owner_id)
values ('f0000000-0000-0000-0000-000000000001', '70000000-0000-0000-0000-000000000001',
        'Test Family', 'a0000000-0000-0000-0000-000000000001');

insert into public.family_preapproved_emails (family_id, email)
values ('f0000000-0000-0000-0000-000000000001', 'grandma@test.local');

insert into public.invites (family_id, code)
values ('f0000000-0000-0000-0000-000000000001', 'TESTCODE');

insert into public.teams (id, org_id, family_id, name) values
  ('71000000-0000-0000-0000-000000000001', '70000000-0000-0000-0000-000000000001', null, 'Public Team'),
  ('71000000-0000-0000-0000-000000000002', '70000000-0000-0000-0000-000000000001',
   'f0000000-0000-0000-0000-000000000001', 'Private Activity');

insert into public.children (id, family_id, display_name)
values ('72000000-0000-0000-0000-000000000001', 'f0000000-0000-0000-0000-000000000001', 'Kid');

insert into public.events (id, team_id, starts_at) values
  ('73000000-0000-0000-0000-000000000001', '71000000-0000-0000-0000-000000000001', now() + interval '1 day'),
  ('73000000-0000-0000-0000-000000000002', '71000000-0000-0000-0000-000000000002', now() + interval '2 days');

-- ---------------------------------------------------------------------------
-- Joining families
-- ---------------------------------------------------------------------------
select is(
  (select role::text from public.family_members
   where user_id = 'a0000000-0000-0000-0000-000000000001'),
  'owner', 'Creating a family makes you its owner');

-- Grandma signs up with an email link: the account exists before the email is confirmed.
insert into auth.users (id, email, email_confirmed_at)
values ('b0000000-0000-0000-0000-000000000002', 'Grandma@test.local', null);

select is(
  (select count(*)::int from public.family_members where user_id = 'b0000000-0000-0000-0000-000000000002'),
  0, 'A pre-approved email does not join before it is confirmed');

update auth.users set email_confirmed_at = now() where id = 'b0000000-0000-0000-0000-000000000002';

select is(
  (select count(*)::int from public.family_members where user_id = 'b0000000-0000-0000-0000-000000000002'),
  1, 'A confirmed pre-approved email joins the family (case-insensitive)');

-- ---------------------------------------------------------------------------
-- Signed out (anon)
-- ---------------------------------------------------------------------------
set local role anon;

select is((select count(*)::int from public.events where id = '73000000-0000-0000-0000-000000000001'),
  1, 'Signed-out users see public events');
select is((select count(*)::int from public.events where id = '73000000-0000-0000-0000-000000000002'),
  0, 'Signed-out users do not see family-only events');

reset role;

-- ---------------------------------------------------------------------------
-- Stranger (signed in, not in the family)
-- ---------------------------------------------------------------------------
set local request.jwt.claim.sub = 'c0000000-0000-0000-0000-000000000003';
set local request.jwt.claims = '{"sub":"c0000000-0000-0000-0000-000000000003","role":"authenticated"}';
set local role authenticated;

select is((select count(*)::int from public.events where id = '73000000-0000-0000-0000-000000000002'),
  0, 'Strangers do not see family-only events');
select is((select count(*)::int from public.children), 0, 'Strangers do not see children');
select is((select count(*)::int from public.profiles), 1, 'Strangers see only their own profile');

select throws_ok(
  $$insert into public.rsvps (event_id, family_id, user_id, status)
    values ('73000000-0000-0000-0000-000000000001', 'f0000000-0000-0000-0000-000000000001',
            'c0000000-0000-0000-0000-000000000003', 'going')$$,
  '42501', null, 'Strangers cannot RSVP as part of a family');

select throws_ok(
  $$insert into public.family_members (family_id, user_id, role)
    values ('f0000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-000000000003', 'member')$$,
  '42501', null, 'Nobody can add themselves to a family directly');

select throws_ok(
  $$insert into public.follows (user_id, team_id)
    values ('c0000000-0000-0000-0000-000000000003', '71000000-0000-0000-0000-000000000002')$$,
  '42501', null, 'Private activities cannot be followed');

select throws_ok(
  $$select public.accept_invite('NOPE0000')$$,
  'P0001', 'This invite is invalid or has expired', 'A bad invite code is rejected');

reset role;

-- ---------------------------------------------------------------------------
-- Grandma (family member)
-- ---------------------------------------------------------------------------
set local request.jwt.claim.sub = 'b0000000-0000-0000-0000-000000000002';
set local request.jwt.claims = '{"sub":"b0000000-0000-0000-0000-000000000002","role":"authenticated"}';
set local role authenticated;

select is((select count(*)::int from public.events where id = '73000000-0000-0000-0000-000000000002'),
  1, 'Family members see family-only events');
select is((select count(*)::int from public.children), 1, 'Family members see the family''s children');

select lives_ok(
  $$insert into public.rsvps (event_id, family_id, user_id, status)
    values ('73000000-0000-0000-0000-000000000002', 'f0000000-0000-0000-0000-000000000001',
            'b0000000-0000-0000-0000-000000000002', 'going')$$,
  'Family members can RSVP');

select results_eq(
  $$with changed as (
      update public.events set notes = 'changed' where id = '73000000-0000-0000-0000-000000000002' returning 1)
    select count(*)::int from changed$$,
  $$values (0)$$,
  'Family members cannot edit events');

reset role;

-- ---------------------------------------------------------------------------
-- Owner
-- ---------------------------------------------------------------------------
set local request.jwt.claim.sub = 'a0000000-0000-0000-0000-000000000001';
set local request.jwt.claims = '{"sub":"a0000000-0000-0000-0000-000000000001","role":"authenticated"}';
set local role authenticated;

select results_eq(
  $$with changed as (
      update public.events set notes = 'Bring a coat' where id = '73000000-0000-0000-0000-000000000002' returning 1)
    select count(*)::int from changed$$,
  $$values (1)$$,
  'The family owner can edit family-only events');

select results_eq(
  $$with changed as (
      update public.events set notes = 'changed' where id = '73000000-0000-0000-0000-000000000001' returning 1)
    select count(*)::int from changed$$,
  $$values (0)$$,
  'A family owner who is not an org admin cannot edit public events');

reset role;

-- ---------------------------------------------------------------------------
-- Invite codes
-- ---------------------------------------------------------------------------
set local request.jwt.claim.sub = 'd0000000-0000-0000-0000-000000000004';
set local request.jwt.claims = '{"sub":"d0000000-0000-0000-0000-000000000004","role":"authenticated"}';
set local role authenticated;

select is(public.accept_invite('testcode'), 'f0000000-0000-0000-0000-000000000001'::uuid,
  'A valid invite code (any letter case) joins the family');

reset role;

select * from finish();
rollback;
