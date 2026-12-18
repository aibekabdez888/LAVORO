export const RECORD_DOSE_RPC='/rest/v1/rpc/aibar_record_medication_dose';
export const MEDICATION_DOSE_HISTORY_PATH='/rest/v1/health_medication_dose_events?select=medication_id,scheduled_at,status,taken_at,snoozed_until&order=scheduled_at.desc&limit=500';
const STATUSES=new Set(['taken','snoozed','missed','skipped']);

export async function fetchMedicationDoseHistory(api){
 const rows=await api(MEDICATION_DOSE_HISTORY_PATH);
 if(!Array.isArray(rows))throw new Error('Supabase returned an invalid medication history response.');
 return rows;
}

export async function recordMedicationDose(api,{p_medication_id,p_scheduled_at,p_status,p_snoozed_until=null}){
 if(!p_medication_id||!p_scheduled_at||!STATUSES.has(p_status))throw new Error('Medication dose details are invalid.');
 if(p_status==='snoozed'&&(!p_snoozed_until||Date.parse(p_snoozed_until)<=Date.now()))throw new Error('Snooze time must be in the future.');
 return api(RECORD_DOSE_RPC,'POST',{p_medication_id,p_scheduled_at,p_status,p_snoozed_until});
}

export function createMedicationApi(api){
 return (path,method='GET',body)=>path===RECORD_DOSE_RPC&&method==='POST'
  ?recordMedicationDose(api,body||{})
  :api(path,method,body);
}
