-- SQL script to run in your Supabase SQL Editor
-- This creates the tables required for Tilio Auth and Progress

CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY,
    name TEXT NOT NULL,
    age INTEGER NOT NULL,
    email TEXT UNIQUE NOT NULL,
    password_hash TEXT NOT NULL,
    is_verified BOOLEAN DEFAULT FALSE,
    verification_code TEXT,
    avatar_url TEXT DEFAULT 'assets/mascot_waving.png',
    xp INTEGER DEFAULT 0,
    streak INTEGER DEFAULT 0,
    last_active_date TEXT,
    completed_sections INTEGER DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

CREATE TABLE IF NOT EXISTS user_progress (
    id TEXT PRIMARY KEY,
    user_email TEXT NOT NULL,
    lesson_id TEXT NOT NULL,
    completed BOOLEAN DEFAULT FALSE,
    completed_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

CREATE TABLE IF NOT EXISTS user_activity (
    id BIGSERIAL PRIMARY KEY,
    user_email TEXT NOT NULL,
    activity_date TEXT NOT NULL,
    UNIQUE(user_email, activity_date)
);

CREATE TABLE IF NOT EXISTS user_achievements (
    id BIGSERIAL PRIMARY KEY,
    user_email TEXT NOT NULL,
    achievement_key TEXT NOT NULL,
    progress REAL DEFAULT 0.0,
    UNIQUE(user_email, achievement_key)
);

-- Optional: Enable row level security (RLS) and create policies if desired
-- ALTER TABLE users ENABLE ROW LEVEL SECURITY;
-- CREATE POLICY "Allow public read and write" ON users FOR ALL USING (true);
-- ALTER TABLE user_progress ENABLE ROW LEVEL SECURITY;
-- CREATE POLICY "Allow public read and write" ON user_progress FOR ALL USING (true);
-- ALTER TABLE user_activity ENABLE ROW LEVEL SECURITY;
-- CREATE POLICY "Allow public read and write" ON user_activity FOR ALL USING (true);
-- ALTER TABLE user_achievements ENABLE ROW LEVEL SECURITY;
-- CREATE POLICY "Allow public read and write" ON user_achievements FOR ALL USING (true);
