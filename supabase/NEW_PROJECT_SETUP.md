# Установка схемы AIBAR в новый Supabase-проект

Используйте эти шаги только для нового пустого проекта `gcyxswrtatwfzhwluzyv`. Не запускайте миграции в старом/Production проекте.

## Порядок миграций

Откройте проект в Supabase Dashboard → **SQL Editor** → **New query**. По очереди скопируйте содержимое каждого файла ниже, запустите его кнопкой **Run** и убедитесь, что запрос завершился без ошибки, прежде чем переходить к следующему:

1. `migrations/20261218000000_user_profiles.sql`
2. `migrations/20261218000001_core_schema.sql`
3. `migrations/20261218000002_profile_language.sql`
4. `migrations/20261218000003_medicine_push.sql`
5. `migrations/20261219000001_health_medication_dose_events.sql`

Порядок нужен: миграция профиля создаёт базовую таблицу и триггер регистрации; базовая схема создаёт таблицы, RLS и представления; последующие миграции добавляют язык, push и историю приёма лекарств.

Эти файлы создают структуру для нового проекта. Они не переносят пользователей, пароли или данные из старого Supabase.

## Проверка после применения

Выполните в SQL Editor:

```sql
select to_regclass('public.health_medication_dose_events') as dose_history,
       to_regclass('public.finance_transactions') as finance,
       to_regclass('public.health_medications') as medication;
```

Все три результата должны быть не `NULL`. После успешного применения сообщите об этом — сайт будет переключён на URL и Publishable key нового проекта.

Не отправляйте пароль базы, Secret key или `service_role` key. Браузер использует только Publishable key; доступ к строкам ограничен политиками RLS.
