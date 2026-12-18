import test from 'node:test';
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';

const migration=await readFile(new URL('../supabase/migrations/20261218000003_medicine_push.sql',import.meta.url),'utf8');
const edge=await readFile(new URL('../supabase/functions/deliver-push/index.ts',import.meta.url),'utf8');
const testPush=await readFile(new URL('../supabase/functions/send-test-push/index.ts',import.meta.url),'utf8');
test('dose records are unique per medication and scheduled instant and protected by RLS',()=>{
 assert.match(migration,/unique\s*\(medication_id,\s*scheduled_at\)/i);
 assert.match(migration,/enable row level security/i);
 assert.match(migration,/user_id\s*=\s*\(select auth\.uid\(\)\)/i);
 assert.match(migration,/on conflict\s*\(medication_id,scheduled_at\)\s*do update/i);
});
test('push subscriptions are scoped to their account and delivery queue is server only',()=>{
 assert.match(migration,/create policy push_subscription_own[\s\S]+?user_id=\(select auth\.uid\(\)\)/i);
 assert.match(migration,/revoke all on public\.push_delivery_queue from anon,authenticated/i);
 assert.match(migration,/aibar_claim_push_queue[\s\S]+?for update skip locked/i);
});
test('push dispatcher rejects missing cron secret and removes expired endpoints',()=>{
 assert.match(edge,/!cronSecret/);
 assert.match(edge,/status===404\|\|status===410/);
 assert.match(edge,/attempts:item\.attempts\+1/);
});
test('device test push authenticates the account and queues a real delayed server push',()=>{
 assert.match(testPush,/auth\/v1\/user/);
 assert.match(testPush,/push_subscriptions\?select=id&user_id=eq\./);
 assert.match(testPush,/Date\.now\(\)\+60000/);
 assert.match(testPush,/push_delivery_queue/);
 assert.match(testPush,/Access-Control-Allow-Headers/);
});
