-- Extends the existing medication models; does not rewrite or remove user data.
alter table public.health_medications
  add column if not exists schedule_type text not null default 'daily' check (schedule_type in ('daily','weekly','interval')),
  add column if not exists weekdays smallint[] not null default '{0,1,2,3,4,5,6}',
  add column if not exists interval_days smallint not null default 1 check (interval_days between 1 and 365),
  add column if not exists dose_unit text not null default '',
  add column if not exists paused_at timestamptz;

create table if not exists public.health_medication_dose_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  medication_id uuid not null references public.health_medications(id) on delete cascade,
  scheduled_at timestamptz not null,
  status text not null check (status in ('taken','snoozed','missed','skipped')),
  taken_at timestamptz,
  snoozed_until timestamptz,
  created_at timestamptz not null default now(),
  unique (medication_id, scheduled_at),
  check ((status <> 'taken') or taken_at is not null)
);
alter table public.health_medication_dose_events enable row level security;
alter table public.health_medication_dose_events force row level security;
revoke all on public.health_medication_dose_events from anon, authenticated;
grant select, insert, update on public.health_medication_dose_events to authenticated;
create policy medication_doses_select_own on public.health_medication_dose_events for select to authenticated using (user_id = (select auth.uid()));
create policy medication_doses_insert_own on public.health_medication_dose_events for insert to authenticated with check (user_id = (select auth.uid()) and exists(select 1 from public.health_medications m where m.id=medication_id and m.user_id=(select auth.uid())));
create policy medication_doses_update_own on public.health_medication_dose_events for update to authenticated using (user_id=(select auth.uid())) with check (user_id=(select auth.uid()));

create or replace function public.aibar_record_medication_dose(p_medication_id uuid,p_scheduled_at timestamptz,p_status text,p_snoozed_until timestamptz default null)
returns jsonb language plpgsql security invoker set search_path = '' as $$
declare result public.health_medication_dose_events;
begin
 if p_status not in ('taken','snoozed','missed','skipped') then raise exception 'Invalid dose status'; end if;
 if not exists(select 1 from public.health_medications m where m.id=p_medication_id and m.user_id=(select auth.uid())) then raise exception 'Medication not found'; end if;
 insert into public.health_medication_dose_events(user_id,medication_id,scheduled_at,status,taken_at,snoozed_until)
 values((select auth.uid()),p_medication_id,p_scheduled_at,p_status,case when p_status='taken' then now() end,p_snoozed_until)
 on conflict(medication_id,scheduled_at) do update set status=excluded.status,taken_at=excluded.taken_at,snoozed_until=excluded.snoozed_until
 where public.health_medication_dose_events.user_id=(select auth.uid())
 returning * into result;
 if result.id is null then raise exception 'Dose is owned by another user'; end if;
 return to_jsonb(result);
end $$;
revoke all on function public.aibar_record_medication_dose(uuid,timestamptz,text,timestamptz) from public,anon;
grant execute on function public.aibar_record_medication_dose(uuid,timestamptz,text,timestamptz) to authenticated;

create table if not exists public.push_subscriptions (
  id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
  endpoint text not null, p256dh text not null, auth_key text not null, user_agent text,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  unique(user_id,endpoint)
);
alter table public.push_subscriptions enable row level security;
alter table public.push_subscriptions force row level security;
revoke all on public.push_subscriptions from anon,authenticated;
grant select,insert,update,delete on public.push_subscriptions to authenticated;
create policy push_subscription_own on public.push_subscriptions for all to authenticated using(user_id=(select auth.uid())) with check(user_id=(select auth.uid()));

create table if not exists public.push_delivery_queue (
  id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
  dedupe_key text not null, title text not null, body text not null, url text not null default '/', scheduled_at timestamptz not null,
  attempts smallint not null default 0, last_error text, sent_at timestamptz, claimed_at timestamptz, claim_token uuid, created_at timestamptz not null default now(),
  unique(user_id,dedupe_key)
);
create index if not exists push_delivery_due_idx on public.push_delivery_queue(scheduled_at) where sent_at is null and attempts < 5;
alter table public.push_delivery_queue enable row level security;
alter table public.push_delivery_queue force row level security;
revoke all on public.push_delivery_queue from anon,authenticated;

create or replace function public.aibar_claim_push_queue(p_claim uuid,p_limit integer default 100)
returns setof public.push_delivery_queue language sql security definer set search_path = '' as $$
  with candidates as (
    select q.id from public.push_delivery_queue q
    where q.sent_at is null and q.scheduled_at<=now() and q.attempts<5
      and (q.claimed_at is null or q.claimed_at<now()-interval '5 minutes')
    order by q.scheduled_at,q.created_at
    limit least(greatest(p_limit,1),500) for update skip locked
  )
  update public.push_delivery_queue q set claimed_at=now(),claim_token=p_claim
  from candidates c where q.id=c.id returning q.*;
$$;
revoke all on function public.aibar_claim_push_queue(uuid,integer) from public,anon,authenticated;
grant execute on function public.aibar_claim_push_queue(uuid,integer) to service_role;

