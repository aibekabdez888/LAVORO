-- Initial schema for a new AIBAR Supabase project.
-- Apply after 20261218000000_user_profiles.sql and before the later feature migrations.
-- Does not rewrite or delete existing rows.

create table if not exists public.finance_accounts (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 name text not null check(char_length(name) between 1 and 100), opening_date date not null default current_date,
 opening_balance numeric(14,2) not null default 0, created_at timestamptz not null default now(), unique(id,user_id)
);
create table if not exists public.finance_categories (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 name text not null check(char_length(name) between 1 and 100), kind text not null check(kind in ('income','expense')),
 monthly_limit numeric(14,2) check(monthly_limit is null or monthly_limit>=0), created_at timestamptz not null default now(),
 unique(id,user_id), unique(user_id,kind,name)
);
create table if not exists public.finance_debts (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 title text not null check(char_length(title) between 1 and 120), kind text not null check(kind in ('loan','mortgage','personal_debt','credit_card')),
 opening_principal numeric(14,2) not null check(opening_principal>0), annual_rate numeric(7,4) not null default 0 check(annual_rate>=0),
 scheduled_payment numeric(14,2) not null default 0 check(scheduled_payment>=0), next_due date, created_at timestamptz not null default now(), unique(id,user_id)
);
create table if not exists public.finance_recurring (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 title text not null check(char_length(title) between 1 and 200), kind text not null check(kind in ('income','expense')),
 amount numeric(14,2) not null check(amount>0), account_id uuid not null, category_id uuid not null,
 next_due date not null, day_of_month smallint not null check(day_of_month between 1 and 31), enabled boolean not null default true,
 created_at timestamptz not null default now(), foreign key(account_id,user_id) references public.finance_accounts(id,user_id) on delete cascade,
 foreign key(category_id,user_id) references public.finance_categories(id,user_id) on delete restrict, unique(id,user_id)
);
create table if not exists public.finance_debt_payments (
 id uuid primary key, user_id uuid not null references auth.users(id) on delete cascade, debt_id uuid not null,
 principal numeric(14,2) not null check(principal>=0), interest numeric(14,2) not null check(interest>=0),
 paid_on date not null, created_at timestamptz not null default now(),
 foreign key(debt_id,user_id) references public.finance_debts(id,user_id) on delete cascade,
 check(principal+interest>0), unique(id,user_id)
);
create table if not exists public.finance_transactions (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 account_id uuid not null, category_id uuid not null, kind text not null check(kind in ('income','expense')),
 amount numeric(14,2) not null check(amount>0), occurred_on date not null default current_date,
 note text not null default '' check(char_length(note)<=2000), source text not null default 'manual' check(source in ('manual','voice','recurring','debt_payment')),
 recurring_id uuid, recurring_due date, debt_payment_id uuid unique references public.finance_debt_payments(id) on delete cascade,
 created_at timestamptz not null default now(), foreign key(account_id,user_id) references public.finance_accounts(id,user_id) on delete cascade,
 foreign key(category_id,user_id) references public.finance_categories(id,user_id) on delete restrict,
 foreign key(recurring_id,user_id) references public.finance_recurring(id,user_id) on delete restrict,
 unique(id,user_id), unique(recurring_id,recurring_due)
);

create table if not exists public.wellness_daily (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 day date not null, energy smallint check(energy between 1 and 10), mood smallint check(mood between 1 and 10),
 fatigue smallint check(fatigue between 1 and 10), weight_kg numeric(6,2) check(weight_kg is null or weight_kg>0),
 notes text not null default '' check(char_length(notes)<=4000), created_at timestamptz not null default now(), unique(user_id,day), unique(id,user_id)
);
create table if not exists public.wellness_water (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 amount_ml integer not null check(amount_ml between 1 and 10000), day date not null default current_date,
 created_at timestamptz not null default now(), unique(id,user_id)
);
create table if not exists public.wellness_sleep (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 started_at timestamptz not null, ended_at timestamptz not null,
 quality smallint check(quality is null or quality between 1 and 10), created_at timestamptz not null default now(),
 check(ended_at>started_at and ended_at<=started_at+interval '24 hours'), unique(id,user_id)
);
create table if not exists public.wellness_activity (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 kind text not null check(char_length(kind) between 1 and 80), duration_minutes integer not null check(duration_minutes between 0 and 1440),
 steps integer check(steps is null or steps>=0), notes text not null default '' check(char_length(notes)<=2000),
 logged_at timestamptz not null default now(), created_at timestamptz not null default now(), unique(id,user_id)
);
create table if not exists public.wellness_cold_shower (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 day date not null, seconds integer not null check(seconds between 0 and 7200), comfort smallint check(comfort is null or comfort between 1 and 10),
 notes text not null default '' check(char_length(notes)<=2000), created_at timestamptz not null default now(), unique(user_id,day), unique(id,user_id)
);
create table if not exists public.wellness_cold_plan (
 id uuid primary key default gen_random_uuid(), user_id uuid not null unique references auth.users(id) on delete cascade,
 target_seconds integer not null default 30 check(target_seconds between 1 and 7200), reminder_time time,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(), unique(id,user_id)
);
create table if not exists public.nutrition_meals (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 kind text not null check(kind in ('breakfast','lunch','dinner','snack')),
 notes text not null check(char_length(notes) between 1 and 4000), eaten_at timestamptz not null default now(),
 created_at timestamptz not null default now(), unique(id,user_id)
);
create table if not exists public.health_medications (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 name text not null check(char_length(name) between 1 and 200), prescribed_dose text not null check(char_length(prescribed_dose) between 1 and 200),
 dose_unit text not null default '', starts_on date not null default current_date, ends_on date,
 scheduled_times time[] not null default '{}', schedule_type text not null default 'daily' check(schedule_type in ('daily','weekly','interval')),
 weekdays smallint[] not null default '{0,1,2,3,4,5,6}', interval_days smallint not null default 1 check(interval_days between 1 and 365),
 active boolean not null default true, paused_at timestamptz, created_at timestamptz not null default now(),
 check(ends_on is null or ends_on>=starts_on), unique(id,user_id)
);
create table if not exists public.health_medication_logs (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 medication_id uuid not null, scheduled_at timestamptz not null, taken_at timestamptz,
 status text not null default 'taken' check(status in ('taken','missed','skipped','snoozed')), created_at timestamptz not null default now(),
 foreign key(medication_id,user_id) references public.health_medications(id,user_id) on delete cascade,
 unique(id,user_id), unique(medication_id,scheduled_at)
);

create table if not exists public.life_plans (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 title text not null check(char_length(title) between 1 and 300), period text not null default 'day' check(period in ('day','week','month','year','life')),
 priority smallint not null default 1 check(priority between 1 and 3), status text not null default 'pending' check(status in ('pending','done')),
 starts_on date not null default current_date, deadline timestamptz, completed_at timestamptz,
 xp_reward integer not null default 10 check(xp_reward>=0), created_at timestamptz not null default now(), unique(id,user_id)
);
create table if not exists public.life_habits (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 title text not null check(char_length(title) between 1 and 200), active boolean not null default true,
 created_at timestamptz not null default now(), unique(id,user_id)
);
create table if not exists public.life_habit_logs (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 habit_id uuid not null, day date not null, done boolean not null default false, created_at timestamptz not null default now(),
 foreign key(habit_id,user_id) references public.life_habits(id,user_id) on delete cascade,
 unique(habit_id,day), unique(id,user_id)
);
create table if not exists public.planner_routine_days (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 day date not null, mode text not null default 'balanced', tasks jsonb not null default '[]'::jsonb check(jsonb_typeof(tasks)='array'),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(), unique(user_id,day), unique(id,user_id)
);
create table if not exists public.smart_reminders (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 title text not null check(char_length(title) between 1 and 120), category text not null default 'general',
 next_at timestamptz not null, enabled boolean not null default true, created_at timestamptz not null default now(), unique(id,user_id)
);
create table if not exists public.smart_daily_reports (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 day date not null, metrics jsonb not null default '{}'::jsonb, summary text not null default '', recommendations text not null default '',
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(), unique(user_id,day), unique(id,user_id)
);
create table if not exists public.dev_library (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 title text not null check(char_length(title) between 1 and 300), author text not null default '', category text not null default '',
 kind text not null default 'book', unit text not null default 'pages', total numeric(12,2) not null default 0 check(total>=0),
 daily_target numeric(12,2) check(daily_target is null or daily_target>0), status text not null default 'active', deadline date,
 created_at timestamptz not null default now(), unique(id,user_id)
);
create table if not exists public.dev_sessions (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 item_id uuid, day date not null default current_date, kind text not null default 'study',
 units numeric(12,2) not null default 0 check(units>=0), minutes integer not null default 0 check(minutes>=0),
 notes text not null default '', created_at timestamptz not null default now(),
 foreign key(item_id,user_id) references public.dev_library(id,user_id) on delete cascade, unique(id,user_id)
);
create table if not exists public.dev_notes (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 item_id uuid, body text not null check(char_length(body) between 1 and 8000), kind text not null default 'idea', review_on date,
 created_at timestamptz not null default now(), foreign key(item_id,user_id) references public.dev_library(id,user_id) on delete cascade, unique(id,user_id)
);
create table if not exists public.dev_goals (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 title text not null check(char_length(title) between 1 and 300), target numeric(12,2) not null default 0 check(target>=0),
 unit text not null default '', deadline date, status text not null default 'active', created_at timestamptz not null default now(), unique(id,user_id)
);
create table if not exists public.dev_ai_requests (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 item_id uuid, prompt text not null default '', response text not null default '', status text not null default 'local_only',
 created_at timestamptz not null default now(), foreign key(item_id,user_id) references public.dev_library(id,user_id) on delete cascade, unique(id,user_id)
);

create index if not exists finance_transactions_owner_date_idx on public.finance_transactions(user_id,occurred_on desc);
create index if not exists finance_debt_payments_owner_debt_idx on public.finance_debt_payments(user_id,debt_id,paid_on);
create index if not exists wellness_water_owner_day_idx on public.wellness_water(user_id,day desc);
create index if not exists wellness_sleep_owner_start_idx on public.wellness_sleep(user_id,started_at desc);
create index if not exists wellness_activity_owner_time_idx on public.wellness_activity(user_id,logged_at desc);
create index if not exists nutrition_meals_owner_time_idx on public.nutrition_meals(user_id,eaten_at desc);
create index if not exists health_medications_owner_active_idx on public.health_medications(user_id,active);
create index if not exists smart_reminders_owner_time_idx on public.smart_reminders(user_id,next_at) where enabled;
create index if not exists dev_sessions_owner_day_idx on public.dev_sessions(user_id,day desc);

-- Water events are assigned to the calendar day in the user's saved IANA timezone.
create or replace function public.aibar_set_water_local_day()
returns trigger language plpgsql set search_path = '' as $$
declare zone text;
begin
  select p.time_zone into zone from public.user_profiles p where p.user_id=new.user_id;
  if zone is null then zone := 'Asia/Almaty'; end if;
  new.day := (new.created_at at time zone zone)::date;
  return new;
end;
$$;
drop trigger if exists aibar_water_local_day on public.wellness_water;
create trigger aibar_water_local_day before insert on public.wellness_water
for each row execute function public.aibar_set_water_local_day();
revoke all on function public.aibar_set_water_local_day() from public,anon,authenticated;

-- Standard owner-only policies for tables without cross-table references.
do $$
declare table_name text;
begin
  foreach table_name in array array[
    'finance_accounts','finance_categories','finance_debts','wellness_daily','wellness_water',
    'wellness_sleep','wellness_activity','wellness_cold_shower','wellness_cold_plan','nutrition_meals',
    'health_medications','life_plans','life_habits','planner_routine_days','smart_reminders',
    'smart_daily_reports','dev_library','dev_sessions','dev_notes','dev_goals','dev_ai_requests'
  ] loop
    execute format('alter table public.%I enable row level security',table_name);
    execute format('revoke all on public.%I from anon,authenticated',table_name);
    execute format('grant select,insert,update,delete on public.%I to authenticated',table_name);
    execute format('create policy %I on public.%I for all to authenticated using (user_id=(select auth.uid())) with check (user_id=(select auth.uid()))',table_name||'_owner_all',table_name);
  end loop;
end $$;

alter table public.finance_transactions enable row level security;
revoke all on public.finance_transactions from anon,authenticated;
grant select,insert,update,delete on public.finance_transactions to authenticated;
create policy finance_transactions_owner_all on public.finance_transactions for all to authenticated
  using(user_id=(select auth.uid())) with check(user_id=(select auth.uid())
    and exists(select 1 from public.finance_accounts a where a.id=account_id and a.user_id=(select auth.uid()))
    and exists(select 1 from public.finance_categories c where c.id=category_id and c.user_id=(select auth.uid()) and c.kind=finance_transactions.kind));

alter table public.finance_recurring enable row level security;
revoke all on public.finance_recurring from anon,authenticated;
grant select,insert,update,delete on public.finance_recurring to authenticated;
create policy finance_recurring_owner_all on public.finance_recurring for all to authenticated
  using(user_id=(select auth.uid())) with check(user_id=(select auth.uid())
    and exists(select 1 from public.finance_accounts a where a.id=account_id and a.user_id=(select auth.uid()))
    and exists(select 1 from public.finance_categories c where c.id=category_id and c.user_id=(select auth.uid()) and c.kind=finance_recurring.kind));

alter table public.finance_debt_payments enable row level security;
revoke all on public.finance_debt_payments from anon,authenticated;
grant select,insert on public.finance_debt_payments to authenticated;
create policy finance_debt_payments_owner_all on public.finance_debt_payments for all to authenticated
  using(user_id=(select auth.uid())) with check(user_id=(select auth.uid())
    and exists(select 1 from public.finance_debts d where d.id=debt_id and d.user_id=(select auth.uid())));

alter table public.health_medication_logs enable row level security;
revoke all on public.health_medication_logs from anon,authenticated;
grant select,insert,update,delete on public.health_medication_logs to authenticated;
create policy health_medication_logs_owner_all on public.health_medication_logs for all to authenticated
  using(user_id=(select auth.uid())) with check(user_id=(select auth.uid())
    and exists(select 1 from public.health_medications m where m.id=medication_id and m.user_id=(select auth.uid())));

alter table public.life_habit_logs enable row level security;
revoke all on public.life_habit_logs from anon,authenticated;
grant select,insert,update,delete on public.life_habit_logs to authenticated;
create policy life_habit_logs_owner_all on public.life_habit_logs for all to authenticated
  using(user_id=(select auth.uid())) with check(user_id=(select auth.uid())
    and exists(select 1 from public.life_habits h where h.id=habit_id and h.user_id=(select auth.uid())));

-- Seed only built-in category labels for new accounts; do not seed fake transactions or balances.
create or replace function public.aibar_seed_user_categories()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.finance_categories(user_id,name,kind) values
    (new.id,'Зарплата','income'),(new.id,'Дополнительный доход','income'),
    (new.id,'Еда','expense'),(new.id,'Транспорт','expense'),(new.id,'Жильё','expense'),
    (new.id,'Здоровье','expense'),(new.id,'Покупки','expense'),(new.id,'Другое','expense')
  on conflict(user_id,kind,name) do nothing;
  return new;
end;
$$;
revoke all on function public.aibar_seed_user_categories() from public,anon,authenticated;
do $$ begin
  if not exists(select 1 from pg_catalog.pg_trigger where tgname='aibar_seed_user_categories_after_signup' and tgrelid='auth.users'::regclass and not tgisinternal) then
    create trigger aibar_seed_user_categories_after_signup after insert on auth.users for each row execute function public.aibar_seed_user_categories();
  end if;
end $$;

create or replace view public.finance_monthly_summary with(security_invoker=true) as
select t.user_id,date_trunc('month',t.occurred_on)::date as month,
 coalesce(sum(t.amount) filter(where t.kind='income'),0)::numeric(14,2) as income,
 coalesce(sum(t.amount) filter(where t.kind='expense'),0)::numeric(14,2) as expense,
 (coalesce(sum(t.amount) filter(where t.kind='income'),0)-coalesce(sum(t.amount) filter(where t.kind='expense'),0))::numeric(14,2) as net_income
from public.finance_transactions t group by t.user_id,date_trunc('month',t.occurred_on)::date;

create or replace view public.finance_alerts with(security_invoker=true) as
with spent as (
 select category_id,user_id,date_trunc('month',occurred_on)::date as month,sum(amount)::numeric(14,2) as amount
 from public.finance_transactions where kind='expense' group by category_id,user_id,date_trunc('month',occurred_on)::date
)
select c.user_id,s.month,case when s.amount>c.monthly_limit then 'exceeded' when s.amount>=c.monthly_limit then 'reached' else 'near_limit' end as alert_code,
 s.amount as spent,c.monthly_limit as limit_amount
from spent s join public.finance_categories c on c.id=s.category_id and c.user_id=s.user_id
where c.monthly_limit is not null and c.monthly_limit>0 and s.amount>=c.monthly_limit*0.8;

create or replace view public.wellness_water_daily with(security_invoker=true) as
select user_id,day,sum(amount_ml)::integer as water_ml from public.wellness_water group by user_id,day;

create or replace view public.wellness_sleep_daily with(security_invoker=true) as
select s.user_id,(s.ended_at at time zone coalesce(p.time_zone,'Asia/Almaty'))::date as day,
 round(sum(extract(epoch from(s.ended_at-s.started_at))/60))::integer as sleep_minutes
from public.wellness_sleep s left join public.user_profiles p on p.user_id=s.user_id
group by s.user_id,(s.ended_at at time zone coalesce(p.time_zone,'Asia/Almaty'))::date;

create or replace view public.intelligence_daily_metrics with(security_invoker=true) as
with local_days as(select user_id,coalesce(time_zone,'Asia/Almaty') as zone,(now() at time zone coalesce(time_zone,'Asia/Almaty'))::date as today from public.user_profiles)
select u.user_id,
 coalesce((select sum(t.amount) from public.finance_transactions t where t.user_id=u.user_id and t.kind='income' and date_trunc('month',t.occurred_on)=date_trunc('month',u.today)),0)::numeric(14,2) as income,
 coalesce((select sum(t.amount) from public.finance_transactions t where t.user_id=u.user_id and t.kind='expense' and date_trunc('month',t.occurred_on)=date_trunc('month',u.today)),0)::numeric(14,2) as expense,
 (select sum(w.amount_ml)::integer from public.wellness_water w where w.user_id=u.user_id and w.day=u.today) as water_ml,
 (select d.energy from public.wellness_daily d where d.user_id=u.user_id and d.day=u.today) as energy,
 (select s.sleep_minutes from public.wellness_sleep_daily s where s.user_id=u.user_id and s.day=u.today) as sleep_minutes,
 (select count(*)::integer from public.nutrition_meals m where m.user_id=u.user_id and(m.eaten_at at time zone u.zone)::date=u.today) as meals,
 null::integer as calories,
 (select count(*)::integer from public.life_plans p where p.user_id=u.user_id and p.status='pending' and p.deadline is not null and p.deadline<now()) as due_plans,
 (select sum(s.minutes)::integer from public.dev_sessions s where s.user_id=u.user_id and s.day=u.today) as study_minutes
from local_days u;

revoke all on public.finance_monthly_summary,public.finance_alerts,public.wellness_water_daily,public.wellness_sleep_daily,public.intelligence_daily_metrics from anon,authenticated;
grant select on public.finance_monthly_summary,public.finance_alerts,public.wellness_water_daily,public.wellness_sleep_daily,public.intelligence_daily_metrics to authenticated;

-- Atomic, retry-safe debt payment: payment history and the matching expense are one transaction.
create or replace function public.record_debt_payment(
 p_id uuid,p_debt uuid,p_account uuid,p_category uuid,p_principal numeric,p_interest numeric,p_day date
) returns jsonb language plpgsql security invoker set search_path = '' as $$
declare debt public.finance_debts; prior public.finance_debt_payments; paid numeric(14,2);
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 if p_id is null or p_day is null or p_principal is null or p_interest is null or p_principal<0 or p_interest<0 or p_principal+p_interest<=0
   or p_day>(now() at time zone coalesce((select time_zone from public.user_profiles where user_id=auth.uid()),'Asia/Almaty'))::date then
   raise exception 'Invalid debt payment';
 end if;
 select * into prior from public.finance_debt_payments where id=p_id and user_id=auth.uid();
 if found then
   if prior.debt_id<>p_debt or prior.principal<>p_principal or prior.interest<>p_interest or prior.paid_on<>p_day then
     raise exception 'Idempotency key reused with different payment data';
   end if;
   return to_jsonb(prior);
 end if;
 select * into debt from public.finance_debts where id=p_debt and user_id=auth.uid() for update;
 if not found then raise exception 'Debt not found'; end if;
 select coalesce(sum(principal),0) into paid from public.finance_debt_payments where debt_id=p_debt and user_id=auth.uid();
 if p_principal>debt.opening_principal-paid then raise exception 'Payment exceeds the outstanding principal'; end if;
 if not exists(select 1 from public.finance_accounts where id=p_account and user_id=auth.uid()) then raise exception 'Account not found'; end if;
 if not exists(select 1 from public.finance_categories where id=p_category and user_id=auth.uid() and kind='expense') then raise exception 'Expense category not found'; end if;
 insert into public.finance_debt_payments(id,user_id,debt_id,principal,interest,paid_on)
 values(p_id,auth.uid(),p_debt,p_principal,p_interest,p_day);
 insert into public.finance_transactions(user_id,account_id,category_id,kind,amount,occurred_on,note,source,debt_payment_id)
 values(auth.uid(),p_account,p_category,'expense',p_principal+p_interest,p_day,'Платёж по долгу: '||debt.title,'debt_payment',p_id);
 return (select to_jsonb(x) from public.finance_debt_payments x where x.id=p_id and x.user_id=auth.uid());
end;
$$;
revoke all on function public.record_debt_payment(uuid,uuid,uuid,uuid,numeric,numeric,date) from public,anon;
grant execute on function public.record_debt_payment(uuid,uuid,uuid,uuid,numeric,numeric,date) to authenticated;

-- Idempotent monthly recurring transaction and schedule advancement are committed atomically.
create or replace function public.confirm_recurring(p_id uuid,p_due date,p_paid_on date)
returns jsonb language plpgsql security invoker set search_path = '' as $$
declare recurring public.finance_recurring; event public.finance_transactions; month_end date; next_month date;
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 select * into event from public.finance_transactions where user_id=auth.uid() and recurring_id=p_id and recurring_due=p_due;
 if found then return to_jsonb(event); end if;
 if p_paid_on is null or p_due is null or p_paid_on>(now() at time zone coalesce((select time_zone from public.user_profiles where user_id=auth.uid()),'Asia/Almaty'))::date then
   raise exception 'Invalid payment date';
 end if;
 select * into recurring from public.finance_recurring
 where id=p_id and user_id=auth.uid() and enabled and next_due=p_due for update;
 if not found then raise exception 'Recurring payment not found or already processed'; end if;
 insert into public.finance_transactions(user_id,account_id,category_id,kind,amount,occurred_on,note,source,recurring_id,recurring_due)
 values(auth.uid(),recurring.account_id,recurring.category_id,recurring.kind,recurring.amount,p_paid_on,recurring.title,'recurring',recurring.id,recurring.next_due)
 on conflict(recurring_id,recurring_due) do nothing returning * into event;
 if event.id is null then
   select * into event from public.finance_transactions where user_id=auth.uid() and recurring_id=p_id and recurring_due=p_due;
   return to_jsonb(event);
 end if;
 month_end:=(date_trunc('month',recurring.next_due::timestamp)+interval '2 months'-interval '1 day')::date;
 next_month:=(date_trunc('month',recurring.next_due::timestamp)+interval '1 month')::date
   + least(recurring.day_of_month,extract(day from month_end)::integer)-1;
 update public.finance_recurring set next_due=next_month where id=recurring.id and user_id=auth.uid();
 return to_jsonb(event);
end;
$$;
revoke all on function public.confirm_recurring(uuid,date,date) from public,anon;
grant execute on function public.confirm_recurring(uuid,date,date) to authenticated;

notify pgrst, 'reload schema';
