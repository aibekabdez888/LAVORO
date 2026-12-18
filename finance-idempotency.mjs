export async function insertWithRetryProtection({storage,key,payload,lookup,write,createId=()=>crypto.randomUUID(),fingerprint=value=>sha256(value)}) {
 const signature=await fingerprint(JSON.stringify(payload)); let pending;
 try { pending=JSON.parse(storage.getItem(key)||"null"); } catch { throw Error("Could not read pending transaction record."); }
 if(pending?.id&&pending.signature!==signature){const previous=await lookup(pending.id);if(previous)throw Error("A previous transaction may already be saved. Check the transaction list before entering different details.");pending=null;}
 const id=pending?.id||createId();
 if(!pending){try{storage.setItem(key,JSON.stringify({id,signature}));}catch{throw Error("Could not safely prepare this transaction for retry. Check browser storage and try again.");}}
 try{const old=await lookup(id);if(old){clearPending(storage,key);return old;}const result=await write(id);clearPending(storage,key);return result;}
 catch(error){try{const confirmed=await lookup(id);if(confirmed){clearPending(storage,key);return confirmed;}}catch{/* Keep the ID to check again after connectivity returns. */}throw error;}
}
async function sha256(value){const d=await crypto.subtle.digest("SHA-256",new TextEncoder().encode(value));return Array.from(new Uint8Array(d),b=>b.toString(16).padStart(2,"0")).join("");}
function clearPending(storage,key){try{storage.removeItem(key);}catch{/* The ID can still be checked on retry. */}}
