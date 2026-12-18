create table if not exists public.user_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '' check (char_length(display_name) <= 120),
  time_zone text not null default 'Asia/Almaty' check (char_length(time_zone) <= 100),
  notification_preferences jsonb not null default '{"push": false}'::jsonb,
  onboarding_completed boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.user_profiles enable row level security;
revoke all on public.user_profiles from anon, authenticated;
grant select, insert, update on public.user_profiles to authenticated;

create policy user_profiles_select_own
  on public.user_profiles for select to authenticated
  using ((select auth.uid()) = user_id);

create policy user_profiles_insert_own
  on public.user_profiles for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy user_profiles_update_own
  on public.user_profiles for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create or replace function public.aibar_create_user_profile()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.user_profiles (user_id, display_name, time_zone, onboarding_completed)
  values (
    new.id,
    coalesce(nullif(pg_catalog.btrim(new.raw_user_meta_data ->> 'display_name'), ''), ''),
    'Asia/Almaty',
    false
  )
  on conflict (user_id) do nothing;
  return new;
end;
$$;

revoke all on function public.aibar_create_user_profile() from public, anon, authenticated;

do $$
begin
  if not exists (
    select 1 from pg_catalog.pg_trigger
    where tgname = 'aibar_create_user_profile_after_signup'
      and tgrelid = 'auth.users'::regclass
      and not tgisinternal
  ) then
    execute 'create trigger aibar_create_user_profile_after_signup after insert on auth.users for each row execute function public.aibar_create_user_profile()';
  end if;
end;
$$;
