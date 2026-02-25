-- Fix Permission Denied Error for Divisions (RLS)
-- Run this in Supabase SQL Editor

-- 1. Enable Row Level Security (if not already enabled)
ALTER TABLE divisions ENABLE ROW LEVEL SECURITY;

-- 2. Create a policy to allow ALL actions (Select, Insert, Update, Delete) for authenticated users
DROP POLICY IF EXISTS "Allow all for authenticated users" ON divisions;

CREATE POLICY "Allow all for authenticated users" 
ON divisions
FOR ALL 
TO authenticated
USING (true)
WITH CHECK (true);
