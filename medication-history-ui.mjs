import { MEDICATION_DOSE_HISTORY_PATH, fetchMedicationDoseHistory } from './medication-dose-api.mjs';
export { MEDICATION_DOSE_HISTORY_PATH };

export function isMissingDoseHistoryTable(error) {
  const text = String(error?.message || error || '');
  return text.includes('health_medication_dose_events') && /HTTP 404|schema cache|Could not find the table/i.test(text);
}

export function watchMedicationHistory({ api, clearReads, render, session, language = () => 'ru' }) {
  const seen = new WeakSet();
  const observer = new MutationObserver(() => {
    const stats = document.getElementById('medAdherence');
    const owner = session();
    if (!stats || !owner || seen.has(stats)) return;
    seen.add(stats);

    const status = document.createElement('p');
    status.setAttribute('role', 'status');
    status.setAttribute('aria-live', 'polite');
    const retry = document.createElement('button');
    retry.type = 'button';
    retry.hidden = true;
    retry.textContent = language() === 'kk' ? 'Қайталап көру' : 'Повторить загрузку';
    stats.after(status, retry);

    const load = async ({ refresh = false } = {}) => {
      retry.disabled = true;
      retry.hidden = true;
      if (refresh) clearReads();
      try {
        await fetchMedicationDoseHistory(api);
        if (session() !== owner || !stats.isConnected) return;
        status.textContent = '';
        if (refresh) await render();
      } catch (error) {
        if (session() !== owner || !stats.isConnected) return;
        if (isMissingDoseHistoryTable(error)) {
          status.textContent = language() === 'kk'
            ? 'Қабылдау тарихы Supabase схемасында жоқ. Тест жобасына 20261219000001_health_medication_dose_events.sql миграциясын қолданып, қайта көріңіз.'
            : 'История приёма не найдена в схеме Supabase. Примените миграцию 20261219000001_health_medication_dose_events.sql в тестовом проекте и повторите загрузку.';
        } else {
          status.textContent = (language() === 'kk' ? 'Тарихты жүктеу қатесі: ' : 'Не удалось загрузить историю приёма: ') + (error?.message || String(error));
        }
        retry.hidden = false;
      } finally {
        retry.disabled = false;
      }
    };

    retry.onclick = () => load({ refresh: true });
    void load();
  });
  const content = document.getElementById('content');
  if (content) observer.observe(content, { childList: true, subtree: true });
  return () => observer.disconnect();
}
