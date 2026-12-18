# Medication dose history schema — test project only

The application uses `public.health_medication_dose_events` for dose history and calls `public.aibar_record_medication_dose(...)` to write dose states. The project already contains an earlier migration with the table definition (`20261218000003_medicine_push.sql`), but the reported PostgREST 404 proves that the connected Supabase project's REST schema does not currently expose that table. This is a migration/application or schema-cache issue, not a reason to create a differently named table.

## Apply safely in a non-production Supabase project

1. Select a dedicated test Supabase project and verify `public.health_medications` exists with `id` and `user_id`. Do not point these steps at Production.
2. If the earlier migrations are managed through Supabase CLI, check the test project's migration history first. Apply pending migrations in order, including `20261218000003_medicine_push.sql` and `20261219000001_health_medication_dose_events.sql`. The latter uses `CREATE TABLE IF NOT EXISTS`, checks the existing shape and uniqueness, adds owner-scoped policies/RPC, and sends `NOTIFY pgrst, 'reload schema'`. It will not create a second table or delete/transfer records.
3. Alternatively, run `20261219000001_health_medication_dose_events.sql` in the **test project's** SQL editor. It deliberately stops if the base medication table is missing/incompatible or if duplicate medication/time events already exist; inspect those conditions rather than deleting history.
4. Verify in the test project that `public.health_medication_dose_events`, `public.aibar_record_medication_dose(uuid,timestamptz,text,timestamptz)`, RLS and the unique `(medication_id, scheduled_at)` constraint are present. If the table was just created and PostgREST still reports a schema-cache miss, wait for the schema reload and retry the API request.
5. Test with two disposable accounts: record and read an event as A, confirm B's direct REST select returns no A rows, then record the same medication/time again as A and confirm exactly one row is updated. Also test that B cannot call the RPC for A's medication.

The migration is only prepared locally. It has not been applied to any Supabase project from this workspace.
