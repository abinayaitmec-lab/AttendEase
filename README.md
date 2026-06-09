# AttendEase

Attendance management app for college students and staff. Built with Flutter and Supabase.

## Supabase setup

1. Create a project at [supabase.com](https://supabase.com).
2. Open **Project Settings → API Keys** and copy:
   - **Project URL** → `SUPABASE_URL` (e.g. `https://jfopglqibsiabwqkpums.supabase.co` — check the ref in your dashboard URL; a single typo breaks signup)
   - **Publishable key** (or **Legacy anon key**) → `SUPABASE_ANON_KEY` — never use the secret key in the app
3. In this repo, edit `.env` (or copy from `.env.example`):

   ```
   SUPABASE_URL=https://xxxx.supabase.co
   SUPABASE_ANON_KEY=eyJhbG...
   ```

4. In the Supabase dashboard, open **SQL Editor** and run `supabase/schema.sql` to create tables and RLS policies.

5. Run the app and tap **Test connection** on the home screen.

### Alternative: dart-define (no `.env` file)

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJhbG...
```

## Staff auth (Phase 2)

- **Register** — creates Supabase Auth user, `classes` row, and `staff_profiles` row (one staff = one class).
- **Login** — email/password; session persists across app restarts.
- **Dashboard** — welcome + class name; bottom tabs: Home, Students, Attendance, Reports.

If registration fails with a permission error, run `supabase/migrations/002_staff_register_policies.sql` in the SQL Editor (or re-run the updated `schema.sql`).

Disable **Confirm email** in Supabase **Authentication → Providers → Email** during development so sign-up returns a session immediately.

## Project structure

```
lib/
  config/       # Supabase credentials
  models/       # StaffProfile, ClassModel
  services/     # Supabase + Auth
  screens/
    auth/       # AuthGate (session routing)
    staff/      # Login, register, dashboard
  theme/        # Dark Material theme
  widgets/      # Shared form fields
  app.dart
  main.dart
supabase/
  schema.sql
  migrations/
```

## Run

```bash
flutter pub get
flutter run
```

## Test

```bash
flutter test
```
