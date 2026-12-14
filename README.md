# ForenShield

**Learn · Investigate · Defend** — A full-stack cybersecurity forensics training and investigation mobile application built with **Flutter**, **PHP 8.3**, and **PostgreSQL (Neon)**.

---

## Architecture Overview

- **Mobile Client (`mobile/lib/`)**: Flutter (Material 3, Riverpod, GoRouter, Dio REST client with JWT refresh interceptor & secure token storage).
- **Backend API (`mobile/api/`)**: Stateless PHP 8.x REST endpoints connected to PostgreSQL via PDO (`pdo_pgsql`) and Firebase JWT authentication.
- **Database (`mobile/api/migrations.sql`)**: Normalized PostgreSQL schema covering users, sessions/refresh tokens, OTP password resets, academy courses/lessons/quizzes, investigation cases/evidence/verdicts, simulation scenarios, XP/achievements, notifications, and incident reports.

---

## Prerequisites

- **PHP 8.2+** with `pdo_pgsql`, `curl`, `mbstring`, `openssl` extensions enabled
- **Composer 2.x**
- **Flutter SDK 3.x** (Dart 3.x)
- **PostgreSQL 15+** (or Neon serverless Postgres)
- Optional: **Docker** for containerized API deployment

---

## Backend Setup (`mobile/api`)

1. Install PHP dependencies:
   ```powershell
   cd mobile\api
   composer install --no-interaction
   ```
2. Configure environment variables:
   ```powershell
   copy .env.example .env
   ```
   Populate `mobile/api/.env` (never commit `.env` to Git):

   | Variable | Description | Required |
   | --- | --- | --- |
   | `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASS` | PostgreSQL connection parameters | Yes |
   | `DB_ENDPOINT`, `DB_SSL_MODE` | Neon SNI endpoint ID & SSL mode (`require`) | Neon / SSL |
   | `JWT_SECRET` | High-entropy HS256 signing secret | Yes |
   | `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET` | Media upload credentials | Yes |
   | `VT_API_KEY` | VirusTotal API key (server-side proxy only) | Yes |
   | `ALLOWED_ORIGINS` | Comma-separated CORS allowlist (e.g. `http://localhost:8000`) | Recommended |
   | `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASS`, `SMTP_FROM_EMAIL`, `SMTP_FROM_NAME`, `SMTP_ENCRYPTION` | PHPMailer SMTP settings for password-reset OTPs | For email OTP delivery |

3. Apply database schema (`mobile/api/migrations.sql`) to your PostgreSQL instance.
4. Start the local API server:
   ```powershell
   php -S 0.0.0.0:8000 -t mobile\api
   ```

### Running Backend in Docker

```bash
cd mobile/api
docker build -t forenshield-api .
docker run --rm -p 8000:80 --env-file .env forenshield-api
```

---

## Mobile App Setup (`mobile`)

1. Copy mobile environment configuration:
   ```powershell
   cd mobile
   copy .env.example .env
   ```
   Set `API_BASE_URL=http://10.0.2.2:8000` (Android emulator), `http://localhost:8000`, or your workstation LAN/hotspot IP for physical device debugging.
2. Fetch dependencies & run checks:
   ```powershell
   flutter pub get
   dart analyze
   flutter test
   ```
3. **Physical Device Demo Flow (USB or Wi-Fi Hotspot)**:
   Run `mobile\run_physical_device_demo.ps1`, which verifies LAN/ADB connectivity and launches Flutter connected to your local PHP API (`php -S 0.0.0.0:8000`).

---

## Demo Walkthrough

1. **Onboarding & Sign In**: Launch ForenShield, log in (or register / test Forgot Password -> 6-digit OTP -> Reset Password -> Login).
2. **Mission Control**: Inspect rank, level, XP progress, CISA KEV threat cards, Continue Learning card, and live Recent Activity feed (`/recent_activity.php`).
3. **Cyber Academy**: Open a course, read enriched lesson sections (*Key Points*, *Why It Matters*, *Practical Example*), complete checklist items, and submit quizzes.
4. **Simulation Lab**: Run interactive containment scenarios in the dark-themed terminal runner (`netstat`, `pkill`, `iptables`).
5. **Investigation Lab**: Open `FSC-101`, review synchronized evidence items and timeline, submit your verdict (graded server-side), and generate an incident report.

---

## API Smoke Test

Run the automated end-to-end API smoke test (registers an ephemeral test user, logs in via `POST /login.php`, verifies HTTP `200` on main authenticated endpoints, cleans up the test user, and records sanitized results in `mobile/api/smoke_test_output.txt`):

```powershell
php mobile\api\smoke_test.php --base-url=http://127.0.0.1:8000
```
