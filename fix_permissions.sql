-- Fix Permission Denied Error (RLS)
-- Run this in Supabase SQL Editor

-- 1. Enable Row Level Security (if not already enabled)
ALTER TABLE events ENABLE ROW LEVEL SECURITY;

-- 2. Create a policy to allow ALL actions (Select, Insert, Update, Delete) for authenticated users
-- Drop existing policy if it exists to avoid conflicts
DROP POLICY IF EXISTS "Allow all for authenticated users" ON events;

CREATE POLICY "Allow all for authenticated users" 
ON events
FOR ALL 
TO authenticated
USING (true)
WITH CHECK (true);

-- 3. Also verify 'locations' table just in case
ALTER TABLE locations ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Allow all for authenticated users" ON locations;

CREATE POLICY "Allow all for authenticated users" 
ON locations
FOR ALL 
TO authenticated
USING (true)
WITH CHECK (true);
