# CRM Call Log App (Free Stack: Flutter + Node.js + Vercel + Neon/Supabase)

## Folder Structure
- `backend/` — Vercel-ready Node.js Express API (`POST /api/auth/register`, `POST /api/auth/login`, `POST /api/call-logs/sync`, `GET /api/call-logs`)
- `mobile_app/` — Flutter Android app with Foreground & Background Call Log Sync (`CallStateReceiver` + `CallSyncForegroundService`)

## 1. Deploy Backend on Vercel (100% Free)
1. Create a free PostgreSQL database on **Neon.tech** or **Supabase.com** and copy the `DATABASE_URL`.
2. Push `backend/` to GitHub (or install Node.js & Vercel CLI: `npm i -g vercel` then `vercel --prod` inside `backend/`).
3. In Vercel Project Settings -> **Environment Variables**, add:
   - `DATABASE_URL` = your Neon/Supabase PostgreSQL connection string
   - `JWT_SECRET` = any long random string
4. Redeploy / verify `https://your-project.vercel.app/api/health` returns `{"ok":true,"db":"connected"}`.

## 2. Run Flutter App on Android
1. Install **Flutter SDK** and **Node.js** (Android Studio & Android SDK are already present).
2. Inside `mobile_app/`, run:
   ```bash
   flutter create . --org com.crm --project-name crm_call_log_app
   flutter pub get
   flutter run
   ```
   *(Or `flutter build apk --release` to generate an installable APK).*
3. On the Login screen, tap **Configure Vercel API URL** and paste your Vercel URL (`https://your-project.vercel.app`), then Register/Login with Mobile Number & Password.
"# beauty-parlour-booking" 
