export async function fetchWithTimeout(url,options={},timeoutMs=15000,fetchImpl=globalThis.fetch){
 const controller=new AbortController();
 const timer=setTimeout(()=>controller.abort(),timeoutMs);
 try{return await fetchImpl(url,{...options,signal:controller.signal});}
 catch(error){
  const endpoint=String(url).split('?')[0];
  if(error?.name==='AbortError')throw new Error(`Превышено время ожидания запроса ${endpoint} (${timeoutMs} мс).`);
  if(globalThis.navigator&&navigator.onLine===false)throw new Error(`Нет соединения при запросе ${endpoint}. Проверьте интернет и повторите.`);
  throw new Error(`Сетевая ошибка при запросе ${endpoint}: ${error?.message||'соединение не установлено'}`);
 }finally{clearTimeout(timer)}
}

export async function settleHealthSources(sources){
 const pairs=await Promise.all(Object.entries(sources).map(async([key,source])=>{
  const [label,load]=source;
  try{return [key,{label,data:await load(),error:null}]}catch(error){return [key,{label,data:[],error:error instanceof Error?error.message:String(error)}]}
 }));
 const results=Object.fromEntries(pairs),data={},errors=[];
 for(const[key,result]of Object.entries(results)){data[key]=Array.isArray(result.data)?result.data:[];if(result.error)errors.push({key,label:result.label,message:result.error})}
 return {data,errors};
}

export function isCurrentHealthLoad({requestId,currentRequestId,owner,currentOwner,tab}){
 return requestId===currentRequestId&&owner===currentOwner&&tab==='health';
}
