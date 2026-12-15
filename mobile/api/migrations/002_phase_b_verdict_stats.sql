-- ForenShield Phase B: Evidence Views Table, XP Reconciliation, Verdict Progress Cleanup

CREATE TABLE IF NOT EXISTS user_evidence_views (
    id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    evidence_id VARCHAR(100) NOT NULL REFERENCES evidence(id) ON DELETE CASCADE,
    viewed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_user_evidence_view UNIQUE (user_id, evidence_id)
);

-- Ensure every user has a leaderboard_stats row
INSERT INTO leaderboard_stats (user_id, total_xp, current_streak, investigations_completed, courses_completed, reports_completed, threats_resolved, missions_completed, last_updated)
SELECT u.id, 0, 0, 0, 0, 0, 0, 0, NOW()
FROM users u
WHERE NOT EXISTS (SELECT 1 FROM leaderboard_stats ls WHERE ls.user_id = u.id);

-- Reconcile leaderboard_stats.total_xp and leaderboard.xp from authoritative xp_transactions sum
UPDATE leaderboard_stats ls
SET total_xp = COALESCE((
    SELECT SUM(xp_earned) FROM xp_transactions t WHERE t.user_id = ls.user_id
), 0),
last_updated = NOW();

UPDATE leaderboard l
SET xp = COALESCE((
    SELECT SUM(xp_earned) FROM xp_transactions t WHERE t.user_id = l.user_id
), 0);

-- Fix historical failed attempts that incorrectly set progress=0.80 and completed_at
UPDATE user_case_progress
SET progress = 0.50,
    completed_at = NULL
WHERE is_solved = false
  AND status = 'Failed';

-- Remove legacy USB Forensics mis-seeded notification and outdated level_up notifications
DELETE FROM notifications WHERE message LIKE '%USB Forensics Investigation case #101%';
DELETE FROM notifications WHERE type = 'level_up';
