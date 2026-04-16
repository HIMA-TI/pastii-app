-- Add requires_checkout to events
ALTER TABLE events 
ADD COLUMN IF NOT EXISTS requires_checkout BOOLEAN DEFAULT FALSE;

-- Add check_out_time to attendance
ALTER TABLE attendance 
ADD COLUMN IF NOT EXISTS check_out_time TIMESTAMPTZ;

-- Update existing events to require checkout for demo purposes (optional)
UPDATE events SET requires_checkout = TRUE WHERE type = 'RAPAT'; -- Example logic
