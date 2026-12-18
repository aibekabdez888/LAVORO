import test from "node:test";import assert from "node:assert/strict";import {restoreSession,persistSession,clearSession} from "../session-store.mjs";
function storage(seed){const m=new Map(seed);return{getItem:k=>m.get(k)??null,setItem:(k,v)=>m.set(k,v),removeItem:k=>m.delete(k)}}
const value={access_token:"access",refresh_token:"refresh",user:{id:"user-1"}};
test("restores a structurally valid tab session",()=>{const s=storage([["aibar-session-v1",JSON.stringify(value)]]);assert.deepEqual(restoreSession(s),value)});
test("rejects malformed and incomplete stored sessions",()=>{assert.equal(restoreSession(storage([["aibar-session-v1","{"]])),null);assert.equal(restoreSession(storage([["aibar-session-v1",JSON.stringify({access_token:"x"})]])),null)});
test("persists and clears a session",()=>{const s=storage();assert.equal(persistSession(s,value),true);assert.deepEqual(restoreSession(s),value);clearSession(s);assert.equal(restoreSession(s),null)});
test("does not persist incomplete credentials",()=>{const s=storage();assert.equal(persistSession(s,{access_token:"x"}),false);assert.equal(restoreSession(s),null)});
