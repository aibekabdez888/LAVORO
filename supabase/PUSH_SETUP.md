# Server Push setup

The browser code only creates and stores a Push API subscription. Delivery is server-side and requires the migration and Edge Function below; local `showNotification()` calls are not used as a delivery substitute.

1. Apply `migrations/20261218000003_medicine_push.sql` to the intended non-production Supabase project after verifying that `health_medications.user_id` references the signed-in owner and that the current medication table columns match the app. This repository has no local Supabase database configuration or test credentials, so the migration is intentionally not applied here.
2. For a non-production physical-device test, point the PWA at the test Supabase project (the app supports these public config overrides) and generate VAPID keys with `npx web-push generate-vapid-keys`. Put the public values in an inline script immediately before the module script in `index.html`:
   ```html
   <script>
     window.AIBAR_SUPABASE_URL = "https://<test-project-ref>.supabase.co";
     window.AIBAR_SUPABASE_ANON_KEY = "<test-project-publishable-or-anon-key>";
     window.AIBAR_VAPID_PUBLIC_KEY = "<VAPID_PUBLIC_KEY>";
   </script>
   ```
   Keep service-role and VAPID private keys server-only. The publishable/anon and VAPID public keys are intended for the browser. Do not set these overrides to Production for this test.
3. Set Edge Function secrets `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, `VAPID_PUBLIC_KEY`, `VAPID_PRIVATE_KEY`, `VAPID_SUBJECT` (a real `mailto:` contact), `PWA_ORIGIN` (the exact HTTPS origin of the PWA, without a path), and a long random `CRON_SECRET`. Do not put secrets in browser code or this repository.
4. Deploy both `functions/deliver-push` and `functions/send-test-push` to the non-production project. `config.toml` disables gateway JWT verification because the handlers perform their own checks: cron secret for delivery, Supabase user access token for the test sender. Invoke `deliver-push` with `Authorization: Bearer <CRON_SECRET>` once per minute using Supabase Cron/pg_cron plus `pg_net`, or another existing scheduler. The dispatcher claims jobs atomically, deduplicates occurrences, expires endpoints returning 404/410, and retries transient failures up to five attempts.
5. Build/serve the PWA on HTTPS, open it on the target device, sign in, and tap **Enable server Push**. Then tap **Check delivery with PWA closed**. That button calls the authenticated `send-test-push` Edge Function, which puts a real server Web Push into the queue for about one minute later. Close the PWA/site completely and wait. Check that it arrives from the OS while the site is closed. Repeat for each physical device/platform. Confirm `notification_preferences.push` is true and that the device subscription row belongs to the signed-in test account.

For iPhone, install the website using **Add to Home Screen**, launch it from the Home Screen icon, then grant permission from the in-app button. iOS/iPadOS 16.4 or later is required for Web Push to Home Screen web apps. For Android and Windows, use a browser that supports the Push API and an installed PWA (or supported browser installation flow). HTTPS, an active service worker, a granted OS permission and a reachable push service are required on every platform.

The queue is intentionally private to the service role; browser users can only manage their own `push_subscriptions` rows. Push subscriptions are device-specific. The profile preference is user-wide and can be disabled from the app; disabling also removes the current device subscription. A successful queue response only means the server accepted the test; the feature is not verified until the operating system displays it after the PWA has been closed.

## Platform requirements and limits

- **iPhone/iPad:** Web Push is for a web app installed on the Home Screen, on iOS/iPadOS 16.4 or later. Permission must be requested after an explicit user action inside the installed PWA. Safari tabs do not provide the same installed-web-app push flow. Focus and notification settings can delay or hide presentation.
- **Android:** Use a browser with Push API/Service Worker support and install or add the PWA. Android battery/network policies and notification permission can affect delivery time.
- **Windows:** Use a Push API capable browser (for example, current Edge or Chrome), grant browser and Windows notification permissions, and install the PWA if desired. Windows Focus/Do not disturb and browser background policies affect presentation.
- **All platforms:** Requires HTTPS, a registered active service worker, valid non-expired subscription, server connectivity and the browser vendor's push service. A service worker can be started for a push without an open page, but the OS/browser controls delivery and display timing; this is not a real-time or guaranteed alarm channel.
