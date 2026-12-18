import test from 'node:test';
import assert from 'node:assert/strict';
import {fetchWithTimeout,settleHealthSources,isCurrentHealthLoad} from '../health-load.mjs';

test('health sources load independently when one Supabase table fails',async()=>{
 const result=await settleHealthSources({water:['Вода',async()=>[{water_ml:500}]],sleep:['Сон',async()=>{throw new Error('relation wellness_sleep_daily does not exist')}],mood:['Самочувствие',async()=>[]]});
 assert.deepEqual(result.data.water,[{water_ml:500}]);assert.deepEqual(result.data.mood,[]);assert.deepEqual(result.data.sleep,[]);
 assert.equal(result.errors.length,1);assert.match(result.errors[0].message,/wellness_sleep_daily/);assert.equal(result.errors[0].label,'Сон');
});
test('empty results are valid and do not become an error',async()=>{
 const result=await settleHealthSources({water:['Вода',async()=>[]]});assert.deepEqual(result.data.water,[]);assert.deepEqual(result.errors,[]);
});
test('stale renders, switched tabs and changed accounts cannot update health view',()=>{
 const owner={id:'a'},other={id:'b'},base={requestId:3,currentRequestId:3,owner,currentOwner:owner,tab:'health'};
 assert.equal(isCurrentHealthLoad(base),true);assert.equal(isCurrentHealthLoad({...base,currentRequestId:4}),false);assert.equal(isCurrentHealthLoad({...base,tab:'finance'}),false);assert.equal(isCurrentHealthLoad({...base,currentOwner:other}),false);
});
test('Supabase requests abort at timeout and include the failed endpoint',async()=>{
 const fetchImpl=(_url,{signal})=>new Promise((_,reject)=>signal.addEventListener('abort',()=>reject(new DOMException('aborted','AbortError')),{once:true}));
 await assert.rejects(fetchWithTimeout('https://supabase.test/rest/v1/wellness_daily?select=*',{},5,fetchImpl),/wellness_daily.*5 мс/);
});
