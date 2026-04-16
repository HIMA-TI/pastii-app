-- ==========================================
-- HIMA TI UNIKU - SECURE CHECK-OUT RPC
-- Generated Date: 2026-04-13
-- Deskripsi: Fungsi untuk checkout cerdas.
-- ==========================================

CREATE OR REPLACE FUNCTION public.secure_checkout(
  p_event_id int
)
RETURNS text AS $$
DECLARE
  v_user_id uuid;
  v_status text;
  v_checkout_time timestamptz;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  -- Ambil status saat ini
  SELECT status, check_out_time INTO v_status, v_checkout_time
  FROM public.attendance
  WHERE event_id = p_event_id AND user_id = v_user_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Kamu belum check-in!';
  END IF;

  IF v_checkout_time IS NOT NULL THEN
    RAISE EXCEPTION 'Sudah check-out sebelumnya!';
  END IF;

  IF v_status NOT IN ('PRESENT', 'LATE') THEN
    RAISE EXCEPTION 'Status % otomatis diselesaikan, tidak perlu check-out.', v_status;
  END IF;

  -- Update waktu checkout dengan waktu absolut server
  UPDATE public.attendance
  SET check_out_time = now()
  WHERE event_id = p_event_id AND user_id = v_user_id;

  RETURN 'SUCCESS_CHECKOUT';
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
