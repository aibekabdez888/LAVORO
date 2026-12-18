import test from 'node:test';
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {fetchMedicationDoseHistory,recordMedicationDose,RECORD_DOSE_RPC,MEDICATION_DOSE_HISTORY_PATH} from '../medication-dose-api.mjs';
import {isMissingDoseHistoryTable} from '../medication-history-ui.mjs';

const migration=await readFile(new URL('../supabase/migrations/20261219000001_health_medication_dose_events.sql',import.meta.url),'utf8');
const original=await readFile(new URL('../supabase/migrations/20261218000003_medicine_push.sql',import.meta.url),'utf8');
const medicineUi=await readFile(new URL('../medicine-ui.mjs',import.meta.url),'utf8');

test('dose table name and queried history columns match the migration',()=>{
 assert.match(original,/create table if not exists public\.health_medication_dose_events/i);
 assert.match(migration,/create table if not exists public\.health_medication_dose_events/i);
 for(const column of ['medication_id','scheduled_at','status','taken_at','snoozed_until'])assert.match(migration,new RegExp(`\\b${column}\\b`));
 for(const column of ['medication_id','scheduled_at','status','taken_at','snoozed_until'])assert.match(MEDICATION_DOSE_HISTORY_PATH,new RegExp(column));
 assert.match(medicineUi,/health_medication_dose_events/);
});
test('migration uses the single canonical relation and never erases dose history',()=>{
 assert.match(migration,/create table if not exists public\.health_medication_dose_events/i);
 assert.doesNotMatch(migration,/\b(drop table|truncate|delete from public\.health_medication_dose_events)\b/i);
 assert.match(migration,/notify pgrst, 'reload schema'/i);
});
test('dose identity is unique and repeated RPC writes are idempotent',async()=>{
 assert.match(migration,/unique\s*\(medication_id,\s*scheduled_at\)/i);
 assert.match(migration,/on conflict\s*\(medication_id,scheduled_at\)\s*do update/i);
 const calls=[],api=async(...args)=>{calls.push(args);return {id:'event'}};
 const dose={p_medication_id:'med-1',p_scheduled_at:'2026-12-19T08:00:00Z',p_status:'taken',p_snoozed_until:null};
 await recordMedicationDose(api,dose);await recordMedicationDose(api,dose);
 assert.equal(calls.length,2);assert.ok(calls.every(call=>call[0]===RECORD_DOSE_RPC&&call[1]==='POST'));
});
test('RLS restricts event reads/writes and RPC verifies medication ownership',()=>{
 assert.match(migration,/enable row level security/i);
 assert.match(migration,/user_id=\(select auth\.uid\(\)\)/i);
 assert.match(migration,/m\.user_id=\(select auth\.uid\(\)\)/i);
 assert.match(migration,/security invoker/i);
});
test('history loader surfaces missing table and network failures without fake rows',async()=>{
 const missing=new Error("Could not find the table 'public.health_medication_dose_events' in the schema cache [GET /rest/v1/health_medication_dose_events, HTTP 404]");
 assert.equal(isMissingDoseHistoryTable(missing),true);
 await assert.rejects(fetchMedicationDoseHistory(async()=>{throw missing}),/schema cache/);
 await assert.rejects(fetchMedicationDoseHistory(async()=>{throw new Error('Network offline')}),/Network offline/);
});
