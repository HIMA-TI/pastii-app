-- ==========================================
-- FILE 1 dari 2: Tambah nilai ke ENUM
-- JALANKAN INI DULU, lalu jalankan file _part2
-- ==========================================

-- Tambah nilai 4-status ke enum account_status yang sudah ada
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_enum WHERE enumlabel = 'pending'
    AND enumtypid = (SELECT oid FROM pg_type WHERE typname = 'account_status')) THEN
    ALTER TYPE account_status ADD VALUE 'pending';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_enum WHERE enumlabel = 'active'
    AND enumtypid = (SELECT oid FROM pg_type WHERE typname = 'account_status')) THEN
    ALTER TYPE account_status ADD VALUE 'active';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_enum WHERE enumlabel = 'suspended'
    AND enumtypid = (SELECT oid FROM pg_type WHERE typname = 'account_status')) THEN
    ALTER TYPE account_status ADD VALUE 'suspended';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_enum WHERE enumlabel = 'rejected'
    AND enumtypid = (SELECT oid FROM pg_type WHERE typname = 'account_status')) THEN
    ALTER TYPE account_status ADD VALUE 'rejected';
  END IF;
END
$$;
