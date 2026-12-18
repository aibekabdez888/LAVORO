const url=Deno.env.get('SUPABASE_URL');
const service=Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
const anon=Deno.env.get('SUPABASE_ANON_KEY');
const pwaOrigin=Deno.env.get('PWA_ORIGIN');
const cors={'Access-Control-Allow-Origin':pwaOrigin||'null','Access-Control-Allow-Headers':'authorization, apikey, content-type','Access-Control-Allow-Methods':'POST, OPTIONS','Vary':'Origin'};
const headers=()=>({apikey:service!,Authorization:`Bearer ${service}`,'Content-Type':'application/json'});
async function rest(path:string,init:RequestInit={}){const requestHeaders=new Headers(headers());new Headers(init.headers).forEach((value,key)=>requestHeaders.set(key,value));const response=await fetch(`${url}/rest/v1/${path}`,{...init,headers:requestHeaders});if(!response.ok)throw new Error(`Supabase REST ${response.status}: ${await response.text()}`);const text=await response.text();return text?JSON.parse(text):[]}
Deno.serve(async request=>{
 if(request.method==='OPTIONS')return new Response('ok',{headers:cors});
 const json=(body:unknown,status=200)=>new Response(JSON.stringify(body),{status,headers:{...cors,'Content-Type':'application/json'}});
 if(request.method!=='POST')return json({error:'Method not allowed'},405);
 if(request.headers.get('origin')&&request.headers.get('origin')!==pwaOrigin)return json({error:'Origin not allowed'},403);
 const authorization=request.headers.get('authorization');
 if(!url||!service||!anon)return json({error:'Push test endpoint is not configured.'},503);
 if(!authorization?.startsWith('Bearer '))return json({error:'Unauthorized'},401);
 try{
  const auth=await fetch(`${url}/auth/v1/user`,{headers:{apikey:anon,Authorization:authorization}});
  const user=auth.ok?await auth.json():null;
  if(!user?.id)return json({error:'Unauthorized'},401);
  const subscriptions=await rest(`push_subscriptions?select=id&user_id=eq.${encodeURIComponent(user.id)}`);
  if(!subscriptions.length)return json({error:'No Push subscription is registered for this account.'},409);
  const profiles=await rest(`user_profiles?select=language,notification_preferences&user_id=eq.${encodeURIComponent(user.id)}`);
  if(profiles[0]?.notification_preferences?.push!==true)return json({error:'Push is disabled in this account profile.'},409);
  const ru=profiles[0]?.language==='ru',scheduledAt=new Date(Date.now()+60000).toISOString();
  await rest('push_delivery_queue',{method:'POST',headers:{Prefer:'return=minimal'},body:JSON.stringify({user_id:user.id,dedupe_key:`test:${crypto.randomUUID()}`,title:ru?'Тестовое Push-уведомление AIBAR':'AIBAR Push хабарландыруын тексеру',body:ru?'Это серверный Web Push. Закройте PWA и дождитесь уведомления.':'Бұл серверлік Web Push. PWA-ны жауып, хабарландыруды күтіңіз.',url:'/',scheduled_at:scheduledAt})});
  return json({queued:true,scheduled_at:scheduledAt});
 }catch(error){return json({error:String(error)},500)}
});
