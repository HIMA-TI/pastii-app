-- Add notes column to attendance table for reasons (Late/Permit)
ALTER TABLE attendance 
ADD COLUMN IF NOT EXISTS notes TEXT;

-- Optional: You might want to ensure status column can hold 'PERMIT' or 'IZIN'
-- If it's an ENUM, you might need to ALTER TYPE. Assuming TEXT for now as per code.
