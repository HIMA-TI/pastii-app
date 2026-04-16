-- ==========================================
-- FILE 2 dari 2: Migrasi data & buat RPC
-- JALANKAN INI SETELAH 20260413_refactor_user_status.sql berhasil
-- ==========================================

-- STEP 1: Tambahkan kolom status (dengan default enum)
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS status account_status NOT NULL DEFAULT 'pending';

-- STEP 2: Migrasi boolean lama → nilai enum baru
-- Nilai enum sudah di-commit, aman digunakan
UPDATE public.profiles
SET status = CASE
  WHEN is_active = true AND is_validated = true THEN 'active'::account_status
  WHEN is_active = false                        THEN 'suspended'::account_status
  ELSE                                               'pending'::account_status
END;

-- STEP 3: Buat RPC admin_update_member_status
CREATE OR REPLACE FUNCTION public.admin_update_member_status(
  p_user_id uuid,
  p_status  text
)
RETURNS void AS $$
DECLARE
  v_caller_role text;
  v_enum_status account_status;
BEGIN
  -- Cast & validasi status
  BEGIN
    v_enum_status := p_status::account_status;
  EXCEPTION WHEN invalid_text_representation THEN
    RAISE EXCEPTION 'Status tidak valid: %. Gunakan: pending, active, suspended, rejected.', p_status;
  END;

  -- Pastikan pemanggil adalah ADMIN
  SELECT role INTO v_caller_role FROM public.profiles WHERE id = auth.uid();
  IF v_caller_role != 'ADMIN' THEN
    RAISE EXCEPTION 'Akses Ditolak: Hanya ADMIN yang bisa mengubah status user.';
  END IF;

  -- Update
  UPDATE public.profiles
  SET
    status       = v_enum_status,
    is_validated = (p_status = 'active'),
    is_active    = (p_status IN ('active', 'pending'))
  WHERE id = p_user_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
