-- Apply in a non-production Supabase project's SQL editor after enabling
-- pg_cron, pg_net and Vault. Store these two values in Vault first:
--   aibar_supabase_url       = https://<project-ref>.supabase.co
--   aibar_push_cron_secret  = the same random CRON_SECRET used by the Edge Function
-- Never paste the secret into this file or commit a rendered copy.

select cron.unschedule(jobid)
from cron.job
where jobname = 'aibar-web-push-dispatch';

select cron.schedule(
  'aibar-web-push-dispatch',
  '* * * * *',
  $job$
    select net.http_post(
      url := (select decrypted_secret from vault.decrypted_secrets where name = 'aibar_supabase_url') || '/functions/v1/deliver-push',
      headers := jsonb_build_object(
        'Authorization', 'Bearer ' || (select decrypted_secret from vault.decrypted_secrets where name = 'aibar_push_cron_secret'),
        'Content-Type', 'application/json'
      ),
      body := '{}'::jsonb
    );
  $job$
);
