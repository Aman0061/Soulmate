CREATE TABLE IF NOT EXISTS achievements (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  couple_id UUID REFERENCES couples(id) ON DELETE CASCADE,
  achievement_key TEXT NOT NULL,
  unlocked_at TIMESTAMPTZ DEFAULT NOW(),
  seen BOOLEAN DEFAULT FALSE,
  UNIQUE(couple_id, achievement_key)
);

CREATE INDEX IF NOT EXISTS idx_achievements_couple_id ON achievements(couple_id);

ALTER TABLE achievements ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "couples see own achievements" ON achievements;

CREATE POLICY "couples see own achievements" ON achievements
FOR ALL USING (
  couple_id IN (
    SELECT id FROM couples
    WHERE user1_id = auth.uid() OR user2_id = auth.uid()
  )
);
