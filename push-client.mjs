export function decodeVapidKey(value){
 const s=String(value||'').trim();if(!s)throw new Error('VAPID public key is not configured.');
 const padded=s.replace(/-/g,'+').replace(/_/g,'/')+'='.repeat((4-s.length%4)%4);
 const bytes=atob(padded);return Uint8Array.from(bytes,c=>c.charCodeAt(0));
}
export function supportedPush(env=globalThis){return 'serviceWorker'in env.navigator&&'PushManager'in env&&'Notification'in env;}
export async function enablePush({navigator=globalThis.navigator,Notification=globalThis.Notification,publicKey,save,remove}){
 if(!supportedPush({navigator,PushManager:globalThis.PushManager,Notification}))throw new Error('Push API is not supported. Install this app on the iPhone Home Screen and open it there.');
 const permission=await Notification.requestPermission();if(permission!=='granted')throw new Error('Notification permission was not granted.');
 const registration=await navigator.serviceWorker.ready;
 const subscription=await registration.pushManager.getSubscription()||await registration.pushManager.subscribe({userVisibleOnly:true,applicationServerKey:decodeVapidKey(publicKey)});
 const json=subscription.toJSON();await save({endpoint:json.endpoint,p256dh:json.keys?.p256dh,auth_key:json.keys?.auth});return subscription;
}
export async function disablePush({navigator=globalThis.navigator,remove}){
 if(!('serviceWorker'in navigator))return;const registration=await navigator.serviceWorker.ready,subscription=await registration.pushManager.getSubscription();
 if(subscription){await remove(subscription.endpoint);await subscription.unsubscribe();}
}
export function bindServerPushTest({api,session,refresh,message,language=()=>"ru"}){
 const observer=new MutationObserver(()=>{const enable=document.getElementById('pushPermission'),status=document.getElementById('pushStatus');if(!enable||!status)return;if(status.textContent==='Подписка сохранена. Серверная доставка включена для поддерживаемых платформ.')status.textContent='Подписка сохранена. Доставка заработает после настройки VAPID, Edge Function и планировщика.';if(status.dataset.testPushBound)return;status.dataset.testPushBound='1';const button=document.createElement('button');button.type='button';button.textContent='Проверить доставку при закрытой PWA';status.after(button);button.onclick=async()=>{const owner=session();if(!owner)return;button.disabled=true;try{if(!owner.expires_at||owner.expires_at*1000<Date.now()+60000)await refresh();const response=await api('/functions/v1/send-test-push','POST',{}),at=new Date(response.scheduled_at).toLocaleTimeString();status.textContent=language()==='ru'?`Тестовое серверное Push поставлено в очередь: ${at}. Закройте PWA и подождите около минуты.`:`Серверлік Push тексерісі кезекке қойылды: ${at}. PWA-ны жауып, шамамен бір минут күтіңіз.`}catch(error){status.textContent=language()==='ru'?`Тест Push не поставлен в очередь: ${error.message}`:`Push тексерісін кезекке қою мүмкін болмады: ${error.message}`}finally{button.disabled=false}}});
 observer.observe(document.getElementById('content'),{childList:true,subtree:true});return()=>observer.disconnect();
}
