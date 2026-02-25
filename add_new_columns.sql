-- Add new columns for Event Management features
-- Run this in Supabase SQL Editor

-- 1. Add location_id (foreign key)
ALTER TABLE events 
ADD COLUMN IF NOT EXISTS location_id BIGINT REFERENCES locations(id);

-- 2. Add late_tolerance_minutes
ALTER TABLE events 
ADD COLUMN IF NOT EXISTS late_tolerance_minutes INTEGER DEFAULT 15;

-- 3. Add requires_checkout
ALTER TABLE events 
ADD COLUMN IF NOT EXISTS requires_checkout BOOLEAN DEFAULT TRUE;

-- 4. Update existing records with defaults if needed
UPDATE events SET requires_checkout = TRUE WHERE requires_checkout IS NULL;
UPDATE events SET late_tolerance_minutes = 15 WHERE late_tolerance_minutes IS NULL;
-- For location_id, you might want to manually assign them later or set a default if you have a default location.
