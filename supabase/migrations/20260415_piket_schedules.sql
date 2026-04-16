-- ==========================================
-- HIMA TI UNIKU - JADWAL PIKET DIVISI
-- Generated Date: 2026-04-15
-- Deskripsi: Tabel jadwal piket divisi bulanan (read-only info board).
-- Fitur absensi piket DIHAPUS sesuai perubahan PRD.
-- ==========================================

-- ── 1. Tabel piket_schedules ──────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.piket_schedules (
  id          uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
  division_id int         NOT NULL REFERENCES public.divisions(id) ON DELETE CASCADE,
  date        date        NOT NULL,
  created_at  timestamptz NOT NULL DEFAULT now(),
  UNIQUE(division_id, date)
);

-- Index untuk query kalender (filter by date range)
CREATE INDEX IF NOT EXISTS piket_schedules_date_idx      ON public.piket_schedules(date);
CREATE INDEX IF NOT EXISTS piket_schedules_division_idx  ON public.piket_schedules(division_id);

-- ── 2. Row Level Security ─────────────────────────────────────────────────
ALTER TABLE public.piket_schedules ENABLE ROW LEVEL SECURITY;

-- Semua user authenticated bisa SELECT (papan informasi publik)
CREATE POLICY "Authenticated users can view piket schedules"
  ON public.piket_schedules FOR SELECT
  USING (auth.role() = 'authenticated');

-- Hanya ADMIN yang bisa INSERT / UPDATE / DELETE
CREATE POLICY "Admins can manage piket schedules"
  ON public.piket_schedules FOR ALL
  USING (
    (SELECT role FROM public.profiles WHERE id = auth.uid()) = 'ADMIN'
  );
