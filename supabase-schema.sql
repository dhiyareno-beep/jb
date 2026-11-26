-- JB Manager Supabase schema and admin-only user analytics
-- Run in Supabase Dashboard > SQL Editor.
-- Enable Authentication > Providers > Anonymous Sign-Ins.

create table if not exists public.jb_transactions (
  id text not null,
  user_id uuid not null references auth.users(id) on delete cascade,
  payload jsonb not null,
  updated_at timestamptz not null default now(),
  primary key (id, user_id)
);
alter table public.jb_transactions enable row level security;
drop policy if exists "Users can read own JB transactions" on public.jb_transactions;
create policy "Users can read own JB transactions" on public.jb_transactions for select to authenticated using (auth.uid() = user_id);
drop policy if exists "Users can insert own JB transactions" on public.jb_transactions;
create policy "Users can insert own JB transactions" on public.jb_transactions for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "Users can update own JB transactions" on public.jb_transactions;
create policy "Users can update own JB transactions" on public.jb_transactions for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
drop policy if exists "Users can delete own JB transactions" on public.jb_transactions;
create policy "Users can delete own JB transactions" on public.jb_transactions for delete to authenticated using (auth.uid() = user_id);

create table if not exists public.jb_activity (
  id text not null,
  user_id uuid not null references auth.users(id) on delete cascade,
  payload jsonb not null,
  created_at timestamptz not null default now(),
  primary key (id, user_id)
);
alter table public.jb_activity enable row level security;
drop policy if exists "Users can read own JB activity" on public.jb_activity;
create policy "Users can read own JB activity" on public.jb_activity for select to authenticated using (auth.uid() = user_id);
drop policy if exists "Users can insert own JB activity" on public.jb_activity;
create policy "Users can insert own JB activity" on public.jb_activity for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "Users can update own JB activity" on public.jb_activity;
create policy "Users can update own JB activity" on public.jb_activity for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Minimal user directory. Users can only read/write their own profile.
create table if not exists public.jb_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  last_seen timestamptz not null default now(),
  display_name text,
  avatar_url text
);
alter table public.jb_profiles add column if not exists display_name text;
alter table public.jb_profiles add column if not exists avatar_url text;
alter table public.jb_profiles enable row level security;
drop policy if exists "Users can read own profile" on public.jb_profiles;
create policy "Users can read own profile" on public.jb_profiles for select to authenticated using (auth.uid() = id);
drop policy if exists "Users can create own profile" on public.jb_profiles;
create policy "Users can create own profile" on public.jb_profiles for insert to authenticated with check (auth.uid() = id);
drop policy if exists "Users can update own profile" on public.jb_profiles;
create policy "Users can update own profile" on public.jb_profiles for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);


-- Public profile photos. Each signed-in user may upload/update/delete only their own folder.
insert into storage.buckets (id, name, public)
values ('jb-avatars', 'jb-avatars', true)
on conflict (id) do update set public = true;

drop policy if exists "Public can view JB profile photos" on storage.objects;
create policy "Public can view JB profile photos" on storage.objects
for select using (bucket_id = 'jb-avatars');
drop policy if exists "Users upload own JB profile photo" on storage.objects;
create policy "Users upload own JB profile photo" on storage.objects
for insert to authenticated
with check (bucket_id = 'jb-avatars' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "Users update own JB profile photo" on storage.objects;
create policy "Users update own JB profile photo" on storage.objects
for update to authenticated
using (bucket_id = 'jb-avatars' and (storage.foldername(name))[1] = auth.uid()::text)
with check (bucket_id = 'jb-avatars' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "Users delete own JB profile photo" on storage.objects;
create policy "Users delete own JB profile photo" on storage.objects
for delete to authenticated
using (bucket_id = 'jb-avatars' and (storage.foldername(name))[1] = auth.uid()::text);

-- Admin allowlist: no client-side read/write policies. Manage this table only in SQL Editor.
create table if not exists public.jb_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table public.jb_admins enable row level security;

-- The function is the only client-accessible way to read aggregate/user directory data.
-- It returns data only when the signed-in account is explicitly allowlisted as admin.
create or replace function public.jb_admin_stats()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare result jsonb;
begin
  if not exists (select 1 from public.jb_admins where user_id = auth.uid()) then
    raise exception 'Not authorized';
  end if;
  select jsonb_build_object(
    'total_users', (select count(*) from public.jb_profiles),
    'active_users_7d', (select count(*) from public.jb_profiles where last_seen >= now() - interval '7 days'),
    'total_transactions', (select count(*) from public.jb_transactions),
    'users', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'created_at', created_at, 'last_seen', last_seen) order by created_at desc) from public.jb_profiles), '[]'::jsonb)
  ) into result;
  return result;
end;
$$;
revoke all on function public.jb_admin_stats() from public;
grant execute on function public.jb_admin_stats() to authenticated;

-- CREATE ADMIN:
-- 1) Create an email/password user in Supabase Authentication > Users > Add user.
-- 2) Copy that user's UUID, then run this SQL (replace the UUID):
-- insert into public.jb_admins (user_id) values ('PASTE-ADMIN-USER-UUID-HERE');
-- Only this allowlisted account can call jb_admin_stats().
