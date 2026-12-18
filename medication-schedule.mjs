import { dateInTimeZone, localDateTimeToIso } from './timezone.mjs';

export function parseMedicationTimes(input){
 const parts=String(input??'').split(/[\s,;]+/u).filter(Boolean);
 if(parts.length<1||parts.length>8)throw new Error('Enter between one and eight dose times.');
 const normalized=parts.map(value=>{const m=/^(\d{1,2}):(\d{2})(?::(\d{2}))?$/.exec(value);if(!m)throw new Error('Use 24-hour times such as 08:30, separated by commas.');const h=Number(m[1]),minute=Number(m[2]),second=Number(m[3]||0);if(h>23||minute>59||second!==0)throw new Error('Dose time is outside the valid 24-hour range.');return String(h).padStart(2,'0')+':'+String(minute).padStart(2,'0')+':00';});
 if(new Set(normalized).size!==normalized.length)throw new Error('Each dose time must be unique.');return normalized.sort();
}

export function doseOccurrence({medicationId,date,time,timeZone='Asia/Almaty',startsOn=date,endsOn=null,active=true,pausedAt=null,scheduleType='daily',weekdays=null,intervalDays=1}){
 if(!active||date<startsOn||(endsOn&&date>endsOn))return null;
 const weekday=new Date(date+'T12:00:00Z').getUTCDay();
 if(scheduleType==='weekly'&&Array.isArray(weekdays)&&!weekdays.includes(weekday))return null;
 if(scheduleType==='interval'){const delta=(Date.parse(date+'T12:00:00Z')-Date.parse(startsOn+'T12:00:00Z'))/86400000;if(delta<0||delta%Math.max(1,Number(intervalDays)||1)!==0)return null;}
 const scheduledAt=localDateTimeToIso(date+'T'+String(time).slice(0,5),timeZone);if(pausedAt&&Date.parse(scheduledAt)>=Date.parse(pausedAt))return null;
 return {key:`${medicationId}:${scheduledAt}`,medicationId,scheduledAt,date,timeZone};
}
export function todayOccurrences(medication,now=new Date(),timeZone='Asia/Almaty'){
 const date=dateInTimeZone(now,timeZone);return (medication.scheduled_times||[]).map(time=>doseOccurrence({medicationId:medication.id,date,time,timeZone,startsOn:medication.starts_on,endsOn:medication.ends_on,active:medication.active,pausedAt:medication.paused_at,scheduleType:medication.schedule_type||'daily',weekdays:medication.weekdays,intervalDays:medication.interval_days})).filter(Boolean);
}
export function medicationDoseStatus(occurrence,logs){return logs.find(log=>log.medication_id===occurrence.medicationId&&Date.parse(log.scheduled_at)===Date.parse(occurrence.scheduledAt))?.status||'pending'}
