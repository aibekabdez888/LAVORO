-- Existing profile rows keep the app's previous Kazakh default; new rows default to Russian.
alter table public.user_profiles
  add column if not exists language text not null default 'kk'
  check (language in ('ru', 'kk'));

alter table public.user_profiles alter column language set default 'ru';

create or replace function public.aibar_create_user_profile()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.user_profiles (user_id, display_name, time_zone, language, onboarding_completed)
  values (
    new.id,
    coalesce(nullif(pg_catalog.btrim(new.raw_user_meta_data ->> 'display_name'), ''), ''),
    'Asia/Almaty',
    case when new.raw_user_meta_data ->> 'language' in ('ru', 'kk')
      then new.raw_user_meta_data ->> 'language' else 'ru' end,
    false
  )
  on conflict (user_id) do nothing;
  return new;
end;
$$;

revoke all on function public.aibar_create_user_profile() from public, anon, authenticated;
