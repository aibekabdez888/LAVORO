import test from 'node:test';
import assert from 'node:assert/strict';
import {decodeVapidKey,supportedPush} from '../push-client.mjs';

test('decodes a VAPID url-safe public key to Uint8Array',()=>{
 const key=decodeVapidKey('AQID');assert.ok(key instanceof Uint8Array);assert.deepEqual([...key],[1,2,3]);
});
test('rejects missing VAPID configuration',()=>assert.throws(()=>decodeVapidKey(''),/not configured/));
test('detects when Push API and service workers are unavailable',()=>assert.equal(supportedPush({navigator:{},Notification:function(){}}),false));
test('requires service worker, push manager and Notification APIs',()=>assert.equal(supportedPush({navigator:{serviceWorker:{}},PushManager:function(){},Notification:function(){}}),true));
