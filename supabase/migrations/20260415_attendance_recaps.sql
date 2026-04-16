-- ==========================================
-- HIMA TI UNIKU - REKAP ABSENSI (ATTENDANCE REPORTS)
-- Final Fix: Menggunakan is_active = true, Admin tetap ikut direkap.
-- ==========================================

-- ── 1. VIEW: Recap Per Event ─────────────────────────────────────────────
CREATE OR REPLACE VIEW public.view_recap_per_event AS
SELECT
  e.id                                                  AS event_id,
  e.title::text                                         AS event_name,
  DATE(e.start_time)                                    AS event_date,
  e.start_time,
  COUNT(p.id)                                           AS total_records,
  COUNT(p.id) FILTER (WHERE a.status = 'PRESENT')       AS total_present,
  COUNT(p.id) FILTER (WHERE a.status = 'LATE')          AS total_late,
  COUNT(p.id) FILTER (WHERE a.status = 'PERMIT')        AS total_excused,
  CASE
    WHEN COUNT(p.id) = 0 THEN 0
    ELSE ROUND(
      (COUNT(p.id) FILTER (WHERE a.status IN ('PRESENT', 'LATE')) * 100.0)
      / COUNT(p.id), 1
    )
  END                                                   AS attendance_rate
FROM public.events e
LEFT JOIN public.attendance a ON a.event_id = e.id
LEFT JOIN public.profiles p ON p.id = a.user_id AND p.is_active = true
GROUP BY e.id, e.title, e.start_time
ORDER BY e.start_time DESC;

-- ── 2. VIEW: Recap Per Division ───────────────────────────────────────────
CREATE OR REPLACE VIEW public.view_recap_per_division AS
SELECT
  d.id                                                  AS division_id,
  d.name                                                AS division_name,
  COUNT(DISTINCT p.id)                                  AS total_members,
  COUNT(a.id)                                           AS total_attendance_records,
  COUNT(a.id) FILTER (WHERE a.status = 'PRESENT')       AS total_present,
  COUNT(a.id) FILTER (WHERE a.status = 'LATE')          AS total_late,
  COUNT(a.id) FILTER (WHERE a.status = 'PERMIT')        AS total_excused,
  CASE
    WHEN COUNT(a.id) = 0 THEN 0
    ELSE ROUND(
      (COUNT(a.id) FILTER (WHERE a.status IN ('PRESENT', 'LATE')) * 100.0)
      / COUNT(a.id), 1
    )
  END                                                   AS attendance_rate
FROM public.divisions d
LEFT JOIN public.profiles p  ON p.division_id = d.id AND p.is_active = true
LEFT JOIN public.attendance a ON a.user_id = p.id
GROUP BY d.id, d.name
ORDER BY attendance_rate DESC;

-- ── 3. VIEW: Recap Per User ────────────────────────────────────────────────
CREATE OR REPLACE VIEW public.view_recap_per_user AS
SELECT
  p.id                                                  AS user_id,
  COALESCE(p.full_name, 'Anggota')                      AS user_name,
  d.name                                                AS division_name,
  COUNT(a.id)                                           AS total_records,
  COUNT(a.id) FILTER (WHERE a.status = 'PRESENT')       AS total_present,
  COUNT(a.id) FILTER (WHERE a.status = 'LATE')          AS total_late,
  COUNT(a.id) FILTER (WHERE a.status = 'PERMIT')        AS total_excused,
  CASE
    WHEN COUNT(a.id) = 0 THEN 0
    ELSE ROUND(
      (COUNT(a.id) FILTER (WHERE a.status IN ('PRESENT', 'LATE')) * 100.0)
      / COUNT(a.id), 1
    )
  END                                                   AS attendance_rate
FROM public.profiles p
LEFT JOIN public.divisions d  ON d.id = p.division_id
LEFT JOIN public.attendance a ON a.user_id = p.id
WHERE p.is_active = true
GROUP BY p.id, p.full_name, d.name
ORDER BY attendance_rate DESC;

-- ── 4. Row Level Security ─────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid() AND role = 'ADMIN'
  );
$$ LANGUAGE sql SECURITY DEFINER STABLE;

CREATE OR REPLACE FUNCTION public.rpc_recap_per_event()
RETURNS SETOF public.view_recap_per_event AS $$
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Akses ditolak: hanya admin yang dapat melihat rekap absensi.';
  END IF;
  RETURN QUERY SELECT * FROM public.view_recap_per_event;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION public.rpc_recap_per_division()
RETURNS SETOF public.view_recap_per_division AS $$
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Akses ditolak: hanya admin yang dapat melihat rekap absensi.';
  END IF;
  RETURN QUERY SELECT * FROM public.view_recap_per_division;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION public.rpc_recap_per_user()
RETURNS SETOF public.view_recap_per_user AS $$
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Akses ditolak: hanya admin yang dapat melihat rekap absensi.';
  END IF;
  RETURN QUERY SELECT * FROM public.view_recap_per_user;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
