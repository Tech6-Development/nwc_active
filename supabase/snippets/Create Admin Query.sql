-- Make me an NWC admin
insert into public.org_admins (org_id, user_id)
select '00000000-0000-0000-0000-000000000001', id
from auth.users where email = 'shane@tech-6.com';

-- Create our family (the creator automatically becomes its owner)
insert into public.families (org_id, name, owner_id)
select '00000000-0000-0000-0000-000000000001', 'Snediker Kids', id
from auth.users where email = 'shane@tech-6.com';

-- Check: should show one admin row and one owner row
select 'admin' as kind, u.email from public.org_admins a join auth.users u on u.id = a.user_id
union all
select 'family ' || m.role, u.email from public.family_members m join auth.users u on u.id = m.user_id;