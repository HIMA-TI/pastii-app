-- Add missing columns to events table
-- Run this in Supabase SQL Editor

-- 1. Add is_active column
ALTER TABLE events 
ADD COLUMN IF NOT EXISTS is_active BOOLEAN DEFAULT TRUE;

-- 2. Add type column
ALTER TABLE events 
ADD COLUMN IF NOT EXISTS type TEXT DEFAULT 'EVENT';

-- 3. Update existing records to have defaults (optional, as DEFAULT handles new inserts, but good for clarity)
UPDATE events SET is_active = TRUE WHERE is_active IS NULL;
UPDATE events SET type = 'EVENT' WHERE type IS NULL;
