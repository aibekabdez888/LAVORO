import test from 'node:test';
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';

const schema=await readFile(new URL('../supabase/migrations/20261218000001_core_schema.sql',import.meta.url),'utf8');
const app=await readFile(new URL('../app.js',import.meta.url),'utf8');

test('new-project schema covers the app tables and aggregate views',()=>{
 for(const name of ['finance_accounts','finance_categories','finance_transactions','finance_debts','finance_debt_payments','finance_recurring','wellness_daily','wellness_water','wellness_sleep','wellness_activity','wellness_cold_shower','wellness_cold_plan','nutrition_meals','health_medications','health_medication_logs','life_plans','life_habits','life_habit_logs','planner_routine_days','smart_reminders','smart_daily_reports','dev_library','dev_sessions','dev_notes','dev_goals','dev_ai_requests','finance_monthly_summary','finance_alerts','wellness_water_daily','wellness_sleep_daily','intelligence_daily_metrics']) assert.match(schema,new RegExp(`public\\.${name}\\b`));
 assert.match(app,/finance_monthly_summary/);assert.match(app,/record_debt_payment/);assert.match(app,/confirm_recurring/);
});

test('user-owned tables enable RLS and child writes verify parent ownership',()=>{
 assert.match(schema,/enable row level security/i);
 assert.match(schema,/user_id=\(select auth\.uid\(\)\)/i);
 assert.match(schema,/c\.user_id=\(select auth\.uid\(\)\)/i);
 assert.match(schema,/m\.user_id=\(select auth\.uid\(\)\)/i);
 assert.match(schema,/h\.user_id=\(select auth\.uid\(\)\)/i);
 assert.match(schema,/security_invoker=true/g);
});

test('financial writes are atomic and recurring/debt retries are deduplicated',()=>{
 assert.match(schema,/unique\(recurring_id,recurring_due\)/i);
 assert.match(schema,/debt_payment_id uuid unique/i);
 assert.match(schema,/create or replace function public\.record_debt_payment/i);
 assert.match(schema,/create or replace function public\.confirm_recurring/i);
 assert.match(schema,/for update/i);
});

test('water aggregation follows the user timezone and migration does not erase data',()=>{
 assert.match(schema,/created_at at time zone zone/i);
 assert.match(schema,/p\.time_zone/i);
 assert.match(schema,/wellness_water_daily with\(security_invoker=true\)/i);
 assert.doesNotMatch(schema,/\b(drop table|truncate|delete from)\b/i);
});
