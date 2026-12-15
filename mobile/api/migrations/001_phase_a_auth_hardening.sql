-- ForenShield Phase A Auth Hardening Migration
-- Adds users.password_changed_at for session invalidation on password reset
-- and ensures otp_codes.created_at exists with a UTC default for 60s resend cooldowns.

ALTER TABLE users
    ADD COLUMN IF NOT EXISTS password_changed_at TIMESTAMPTZ NULL;

ALTER TABLE otp_codes
    ADD COLUMN IF NOT EXISTS created_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

ALTER TABLE otp_codes
    ALTER COLUMN created_at SET DEFAULT NOW();
