import webpush from 'npm:web-push@3.6.7';

const url=Deno.env.get('SUPABASE_URL')!, service=Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const publicKey=Deno.env.get('VAPID_PUBLIC_KEY')!,privateKey=Deno.env.get('VAPID_PRIVATE_KEY')!,subject=Deno.env.get('VAPID_SUBJECT')||'mailto:admin@example.invalid';
const cronSecret=Deno.env.get('CRON_SECRET');
webpush.setVapidDetails(subject,publicKey,privateKey);
const headers={apikey:service,Authorization:`Bearer ${service}`,'Content-Type':'application/json'};
async function rest(path:string,init:RequestInit={}){const requestHeaders=new Headers(headers);new Headers(init.headers).forEach((value,key)=>requestHeaders.set(key,value));const r=await fetch(`${url}/rest/v1/${path}`,{...init,headers:requestHeaders});if(!r.ok)throw new Error(`Supabase REST ${r.status}: ${await r.text()}`);if(r.status===204)return [];const body=await r.text();return body?JSON.parse(body):[]}
function localParts(d:Date,zone:string){const f=new Intl.DateTimeFormat('en-CA',{timeZone:zone,year:'numeric',month:'2-digit',day:'2-digit',hour:'2-digit',minute:'2-digit',hourCycle:'h23'});const a=Object.fromEntries(f.formatToParts(d).map(p=>[p.type,p.value]));return {date:`${a.year}-${a.month}-${a.day}`,time:`${a.hour}:${a.minute}:00`}}
function localInstant(value:string,zone:string){const match=/^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})$/.exec(value);if(!match)return null;const [,y,mo,d,h,mi]=match,target=Date.UTC(+y,+mo-1,+d,+h,+mi),fmt=new Intl.DateTimeFormat('en-GB',{timeZone:zone,year:'numeric',month:'2-digit',day:'2-digit',hour:'2-digit',minute:'2-digit',hourCycle:'h23'});let guess=target;for(let i=0;i<4;i++){const parts=Object.fromEntries(fmt.formatToParts(new Date(guess)).map(p=>[p.type,p.value])),actual=Date.UTC(+parts.year,+parts.month-1,+parts.day,+parts.hour,+parts.minute),delta=target-actual;if(!delta)break;guess+=delta}const result=new Date(guess),check=Object.fromEntries(fmt.formatToParts(result).map(p=>[p.type,p.value]));if(check.year!==y||check.month!==mo||check.day!==d||check.hour!==h||check.minute!==mi)return null;return result.toISOString()}
Deno.serve(async req=>{
 if(req.method!=='POST')return new Response('Method not allowed',{status:405});
 if(!cronSecret||req.headers.get('authorization')!==`Bearer ${cronSecret}`)return new Response('Unauthorized',{status:401});
 try{
  const now=new Date(),[meds,profiles]=await Promise.all([rest('health_medications?select=id,user_id,name,prescribed_dose,scheduled_times,starts_on,ends_on,active,paused_at,schedule_type,weekdays,interval_days&active=eq.true&paused_at=is.null'),rest('user_profiles?select=user_id,time_zone,language,notification_preferences')]);
  const profileByUser=new Map<string,any>(profiles.map((p:any)=>[p.user_id,p] as [string,any]));
  const queue=[];
  for(const m of meds){const profile=profileByUser.get(m.user_id);if(!profile||profile.notification_preferences?.push!==true||profile.notification_preferences?.medicine===false)continue;const zone=profile.time_zone||'Asia/Almaty',p=localParts(now,zone);if(p.date<m.starts_on||(m.ends_on&&p.date>m.ends_on))continue;const weekday=new Date(p.date+'T12:00:00Z').getUTCDay();if(m.schedule_type==='weekly'&&!m.weekdays?.includes(weekday))continue;if(m.schedule_type==='interval'){const dayDiff=(Date.parse(p.date+'T12:00:00Z')-Date.parse(m.starts_on+'T12:00:00Z'))/86400000;if(dayDiff<0||dayDiff%Math.max(1,m.interval_days||1)!==0)continue}
   for(const t of m.scheduled_times||[]){const scheduledAt=localInstant(`${p.date}T${t.slice(0,5)}`,zone),scheduledMs=Date.parse(scheduledAt||'');if(!scheduledAt||scheduledMs>now.getTime()||scheduledMs<=now.getTime()-5*60000)continue;const key=`medicine:${m.id}:${scheduledAt}`,ru=profile.language==='ru';queue.push({user_id:m.user_id,dedupe_key:key,title:ru?'Время принять лекарство':'Дәріні қабылдау уақыты',body:`${m.name} · ${m.prescribed_dose}`,url:'/?tab=health',scheduled_at:scheduledAt})}
  }
  const snoozed=await rest(`health_medication_dose_events?select=id,user_id,medication_id,snoozed_until&status=eq.snoozed&snoozed_until=lte.${encodeURIComponent(now.toISOString())}&created_at=gte.${encodeURIComponent(new Date(now.getTime()-86400000).toISOString())}`);
  for(const dose of snoozed){const profile=profileByUser.get(dose.user_id);if(profile?.notification_preferences?.push!==true||profile.notification_preferences?.medicine===false)continue;const ru=profile?.language==='ru';queue.push({user_id:dose.user_id,dedupe_key:`snooze:${dose.id}`,title:ru?'Отложенное напоминание о лекарстве':'Кейінге қалдырылған дәріні қабылдау уақыты',body:ru?'Пора принять отложенную дозу.':'Кейінге қалдырылған дәріні қабылдайтын уақыт келді.',url:'/?tab=health',scheduled_at:dose.snoozed_until})}
  const reminders=await rest(`smart_reminders?select=id,user_id,title,category,next_at&enabled=eq.true&next_at=lte.${encodeURIComponent(now.toISOString())}&order=next_at.asc&limit=100`);
  for(const reminder of reminders){const profile=profileByUser.get(reminder.user_id);if(profile?.notification_preferences?.push!==true)continue;const ru=profile.language==='ru';queue.push({user_id:reminder.user_id,dedupe_key:`reminder:${reminder.id}:${reminder.next_at}`,title:ru?'Напоминание AIBAR':'AIBAR еске салуы',body:reminder.title,url:'/?tab=memory',scheduled_at:reminder.next_at})}
  if(queue.length)await rest('push_delivery_queue?on_conflict=user_id,dedupe_key',{method:'POST',headers:{Prefer:'resolution=ignore-duplicates,return=minimal'},body:JSON.stringify(queue)});
  const claimToken=crypto.randomUUID(),due=await rest('rpc/aibar_claim_push_queue',{method:'POST',body:JSON.stringify({p_claim:claimToken,p_limit:100})});
  let sent=0;
  for(const item of due){const pref=await rest(`user_profiles?select=notification_preferences&user_id=eq.${item.user_id}`);if(pref[0]?.notification_preferences?.push!==true){await rest(`push_delivery_queue?id=eq.${item.id}&claim_token=eq.${claimToken}`,{method:'PATCH',headers:{Prefer:'return=minimal'},body:JSON.stringify({sent_at:now.toISOString(),claimed_at:null,claim_token:null,last_error:'disabled by user'})});continue}
   const subs=await rest(`push_subscriptions?select=id,endpoint,p256dh,auth_key&user_id=eq.${item.user_id}`);
   let delivered=false,transientFailure=false,lastError='No active Push subscription';
   for(const sub of subs){try{await webpush.sendNotification({endpoint:sub.endpoint,keys:{p256dh:sub.p256dh,auth:sub.auth_key}},JSON.stringify({title:item.title,body:item.body,url:item.url,tag:item.id}));sent++;delivered=true}catch(e){lastError=String(e).slice(0,500);const status=(e as {statusCode?:number}).statusCode;if(status===404||status===410)await rest(`push_subscriptions?id=eq.${sub.id}`,{method:'DELETE'});else transientFailure=true}}
   const complete=delivered&&!transientFailure;
   await rest(`push_delivery_queue?id=eq.${item.id}&claim_token=eq.${claimToken}`,{method:'PATCH',headers:{Prefer:'return=minimal'},body:JSON.stringify({sent_at:complete?now.toISOString():null,claimed_at:null,claim_token:null,attempts:item.attempts+1,last_error:complete?null:lastError})});
  }
  return Response.json({queued:queue.length,sent});
 }catch(e){return Response.json({error:String(e)},{status:500})}
});
