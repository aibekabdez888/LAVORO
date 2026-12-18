# LAVORO — AIBAR SYSTEM

AIBAR SYSTEM is a static PWA hosted with GitHub Pages. The Pages workflow runs the Node.js test suite, assembles only the browser application files, and publishes them over HTTPS.

After the first successful workflow run, the site is available at:

<https://aibekabdez888.github.io/LAVORO/>

The browser app connects to its configured Supabase backend for authentication and user data. GitHub Pages hosts the frontend; it does not host or configure the database. The health medication dose-history migration is in `supabase/migrations`; applying it requires access to the corresponding non-production Supabase project. See `supabase/MEDICATION_DOSE_HISTORY_SETUP.md`.

## Local checks

Run all project tests with:

```sh
node --test tests/*.test.mjs
```
