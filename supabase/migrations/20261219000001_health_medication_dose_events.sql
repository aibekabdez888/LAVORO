-- Reconcile the medication event API with Supabase in environments where the
-- original 20261218000003 migration was not applied. Safe to run more than once.
-- Does not delete rows, change existing owners, or create a second table.

do $$
begin
  if to_regclass('public.health_medications') is null then
    raise exception 'Required table public.health_medications does not exist; verify the base health schema before applying this migration.';
  end if;
  if not exists(select 1 from information_schema.columns where table_schema='public' and table_name='health_medications' and column_name='id')
     or not exists(select 1 from information_schema.columns where table_schema='public' and table_name='health_medications' and column_name='user_id') then
    raise exception 'public.health_medications must contain id and user_id for owner-safe medication event access.';
  end if;
end $$;

create table if not exists public.health_medication_dose_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  medication_id uuid not null references public.health_medications(id) on delete cascade,
  scheduled_at timestamptz not null,
  status text not null check (status in ('taken','snoozed','missed','skipped')),
  taken_at timestamptz,
  snoozed_until timestamptz,
  created_at timestamptz not null default now(),
  constraint health_medication_dose_events_medication_scheduled_key unique (medication_id,scheduled_at),
  constraint health_medication_dose_events_taken_time_check check (status <> 'taken' or taken_at is not null)
);

do $$
declare missing text[];
begin
  select array_agg(required.column_name) into missing
  from (values ('id'),('user_id'),('medication_id'),('scheduled_at'),('status'),('taken_at'),('snoozed_until'),('created_at')) as required(column_name)
  where not exists(select 1 from information_schema.columns c where c.table_schema='public' and c.table_name='health_medication_dose_events' and c.column_name=required.column_name);
  if missing is not null then
    raise exception 'public.health_medication_dose_events exists with an incompatible schema; missing columns: %', array_to_string(missing, ', ');
  end if;
  if exists(select 1 from public.health_medication_dose_events group by medication_id,scheduled_at having count(*)>1) then
    raise exception 'Duplicate medication dose events exist; resolve duplicates without deleting history before adding the uniqueness constraint.';
  end if;
  if not exists(select 1 from pg_constraint where conrelid='public.health_medication_dose_events'::regclass and contype='u' and pg_get_constraintdef(oid) ilike '%medication_id%scheduled_at%') then
    alter table public.health_medication_dose_events add constraint health_medication_dose_events_medication_scheduled_key unique(medication_id,scheduled_at);
  end if;
end $$;

create index if not exists health_medication_dose_events_user_scheduled_idx
  on public.health_medication_dose_events(user_id,scheduled_at desc);

alter table public.health_medication_dose_events enable row level security;
alter table public.health_medication_dose_events force row level security;
revoke all on public.health_medication_dose_events from anon,authenticated;
grant select,insert,update on public.health_medication_dose_events to authenticated;

do $$
begin
  if not exists(select 1 from pg_policies where schemaname='public' and tablename='health_medication_dose_events' and policyname='medication_doses_select_own') then
    create policy medication_doses_select_own on public.health_medication_dose_events for select to authenticated using(user_id=(select auth.uid()));
  end if;
  if not exists(select 1 from pg_policies where schemaname='public' and tablename='health_medication_dose_events' and policyname='medication_doses_insert_own') then
    create policy medication_doses_insert_own on public.health_medication_dose_events for insert to authenticated
      with check(user_id=(select auth.uid()) and exists(select 1 from public.health_medications m where m.id=medication_id and m.user_id=(select auth.uid())));
  end if;
  drop policy if exists medication_doses_update_own on public.health_medication_dose_events;
  create policy medication_doses_update_own on public.health_medication_dose_events for update to authenticated
    using(user_id=(select auth.uid())) with check(user_id=(select auth.uid()) and exists(select 1 from public.health_medications m where m.id=medication_id and m.user_id=(select auth.uid())));
end $$;

create or replace function public.aibar_record_medication_dose(
  p_medication_id uuid,p_scheduled_at timestamptz,p_status text,p_snoozed_until timestamptz default null
) returns jsonb
language plpgsql security invoker set search_path = '' as $$
declare result public.health_medication_dose_events;
begin
  if p_status not in ('taken','snoozed','missed','skipped') then raise exception 'Invalid dose status'; end if;
  if p_status='snoozed' and (p_snoozed_until is null or p_snoozed_until<=now()) then raise exception 'Snooze time must be in the future'; end if;
  if not exists(select 1 from public.health_medications m where m.id=p_medication_id and m.user_id=(select auth.uid())) then raise exception 'Medication not found'; end if;
  insert into public.health_medication_dose_events(user_id,medication_id,scheduled_at,status,taken_at,snoozed_until)
  values((select auth.uid()),p_medication_id,p_scheduled_at,p_status,case when p_status='taken' then now() end,p_snoozed_until)
  on conflict(medication_id,scheduled_at) do update
    set status=excluded.status,taken_at=excluded.taken_at,snoozed_until=excluded.snoozed_until
    where public.health_medication_dose_events.user_id=(select auth.uid())
  returning * into result;
  if result.id is null then raise exception 'Dose event is not owned by the signed-in user'; end if;
  return to_jsonb(result);
end $$;
revoke all on function public.aibar_record_medication_dose(uuid,timestamptz,text,timestamptz) from public,anon;
grant execute on function public.aibar_record_medication_dose(uuid,timestamptz,text,timestamptz) to authenticated;

notify pgrst, 'reload schema';
