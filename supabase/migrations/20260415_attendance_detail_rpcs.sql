-- ==========================================
-- HIMA TI UNIKU - REKAP ABSENSI: DETAIL RPCs
-- ==========================================

-- ── 1. RPC: Detail Kehadiran Per Event ────────────────────────────────────
CREATE OR REPLACE FUNCTION public.rpc_event_attendance_detail(p_event_id bigint)
RETURNS TABLE (
  user_id       uuid,
  user_name     text,
  division_name text,
  status        text,
  check_in_time timestamptz,
  notes         text
) AS $$
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Akses ditolak: hanya admin.';
  END IF;
  RETURN QUERY
  SELECT
    p.id                                                AS user_id,
    COALESCE(p.full_name, 'Anggota')::text              AS user_name,
    COALESCE(d.name, 'Tanpa Divisi')::text              AS division_name,
    COALESCE(a.status, 'ABSENT')::text                  AS status,
    a.check_in_time                                     AS check_in_time,
    a.notes                                             AS notes
  FROM public.profiles p
  LEFT JOIN public.divisions d   ON d.id = p.division_id
  LEFT JOIN public.attendance a  ON a.user_id = p.id AND a.event_id = p_event_id
  WHERE p.is_active = true
  ORDER BY
    CASE COALESCE(a.status, 'ABSENT')
      WHEN 'PRESENT' THEN 1
      WHEN 'LATE'    THEN 2
      WHEN 'PERMIT'  THEN 3
      ELSE 4
    END,
    COALESCE(p.full_name, 'Anggota');
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ── 2. RPC: Detail Anggota Per Divisi ────────────────────────────────────
CREATE OR REPLACE FUNCTION public.rpc_division_member_detail(p_division_id bigint)
RETURNS TABLE (
  user_id         uuid,
  user_name       text,
  total_present   bigint,
  total_late      bigint,
  total_excused   bigint,
  total_records   bigint,
  attendance_rate numeric
) AS $$
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Akses ditolak: hanya admin.';
  END IF;
  RETURN QUERY
  SELECT
    p.id                                                AS user_id,
    COALESCE(p.full_name, 'Anggota')::text              AS user_name,
    COUNT(a.id) FILTER (WHERE a.status = 'PRESENT')     AS total_present,
    COUNT(a.id) FILTER (WHERE a.status = 'LATE')        AS total_late,
    COUNT(a.id) FILTER (WHERE a.status = 'PERMIT')      AS total_excused,
    COUNT(a.id)                                         AS total_records,
    CASE
      WHEN COUNT(a.id) = 0 THEN 0
      ELSE ROUND(
        (COUNT(a.id) FILTER (WHERE a.status IN ('PRESENT','LATE')) * 100.0)
        / COUNT(a.id), 1
      )
    END                                                 AS attendance_rate
  FROM public.profiles p
  LEFT JOIN public.attendance a ON a.user_id = p.id
  WHERE p.division_id = p_division_id AND p.is_active = true
  GROUP BY p.id, p.full_name
  ORDER BY attendance_rate DESC, COALESCE(p.full_name, 'Anggota');
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ── 3. RPC: Riwayat Event Per Anggota ────────────────────────────────────
CREATE OR REPLACE FUNCTION public.rpc_user_event_history(p_user_id uuid)
RETURNS TABLE (
  event_id      bigint,
  event_name    text,
  event_date    date,
  status        text,
  check_in_time timestamptz,
  notes         text
) AS $$
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Akses ditolak: hanya admin.';
  END IF;
  RETURN QUERY
  SELECT
    e.id                                               AS event_id,
    e.title::text                                      AS event_name,
    DATE(e.start_time)                                 AS event_date,
    COALESCE(a.status, 'ABSENT')::text                 AS status,
    a.check_in_time                                    AS check_in_time,
    a.notes                                            AS notes
  FROM public.events e
  LEFT JOIN public.attendance a ON a.event_id = e.id AND a.user_id = p_user_id
  ORDER BY e.start_time DESC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
