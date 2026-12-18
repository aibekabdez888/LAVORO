export function dateInTimeZone(date=new Date(),timeZone="Asia/Almaty"){
 const parts=new Intl.DateTimeFormat("en-CA",{timeZone,year:"numeric",month:"2-digit",day:"2-digit"}).formatToParts(date);
 const get=type=>parts.find(part=>part.type===type)?.value;
 return get("year")+"-"+get("month")+"-"+get("day");
}
export function localDayStartIso(value,timeZone="Asia/Almaty"){
 if(!/^\d{4}-\d{2}-\d{2}$/.test(String(value)))throw new Error("Expected a local calendar date.");
 return localDateTimeToIso(value+"T00:00",timeZone);
}
export function nextLocalDayStartIso(value,timeZone="Asia/Almaty"){
 if(!/^\d{4}-\d{2}-\d{2}$/.test(String(value)))throw new Error("Expected a local calendar date.");
 const date=new Date(value+"T12:00:00Z");
 if(Number.isNaN(date.getTime())||date.toISOString().slice(0,10)!==value)throw new Error("Invalid local calendar date.");
 date.setUTCDate(date.getUTCDate()+1);
 return localDayStartIso(date.toISOString().slice(0,10),timeZone);
}
export function localDateTimeToIso(value,timeZone="Asia/Almaty"){
 const match=/^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})(?::(\d{2})(?:\.(\d{1,3}))?)?$/.exec(String(value));
 if(!match)throw new Error("Expected a local date and time.");
 const [,y,mo,d,h,mi,se="00",fraction="0"]=match;
 const target=Date.UTC(Number(y),Number(mo)-1,Number(d),Number(h),Number(mi),Number(se),Number(fraction.padEnd(3,"0")));
 let guess=target;
 const formatter=new Intl.DateTimeFormat("en-GB",{timeZone,year:"numeric",month:"2-digit",day:"2-digit",hour:"2-digit",minute:"2-digit",second:"2-digit",hourCycle:"h23"});
 for(let i=0;i<4;i++){
  const parts=formatter.formatToParts(new Date(guess)),get=type=>Number(parts.find(part=>part.type===type)?.value);
  const actual=Date.UTC(get("year"),get("month")-1,get("day"),get("hour"),get("minute"),get("second"));
  const delta=target-actual;
  if(delta===0)break;
  guess+=delta;
 }
 const result=new Date(guess);
 const check=formatter.formatToParts(result),get=type=>check.find(part=>part.type===type)?.value;
 if(get("year")!==y||get("month")!==mo||get("day")!==d||get("hour")!==h||get("minute")!==mi||get("second")!==se)throw new Error("This local time does not exist in the selected timezone.");
 return result.toISOString();
}
