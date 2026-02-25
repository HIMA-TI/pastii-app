-- 1. Tambahkan kolom late_tolerance_minutes (Default 10 menit)
ALTER TABLE public.events ADD COLUMN IF NOT EXISTS late_tolerance_minutes int DEFAULT 10;
ALTER TABLE public.events ADD COLUMN IF NOT EXISTS type text DEFAULT 'RAPAT'; -- 'RAPAT', 'PROKER'

-- 2. Dummy Data: Rapat Mingguan (HARI INI)
-- Waktu: 1 jam yang lalu s/d 1 jam ke depan (Sedang berlangsung)
INSERT INTO public.events (title, description, start_time, end_time, type, late_tolerance_minutes)
VALUES (
  'Rapat Mingguan HIMA TI', 
  'Evaluasi proker mingguan dan persiapan event bulan depan.',
  NOW() - INTERVAL '1 hour', -- Mulai 1 jam lalu
  NOW() + INTERVAL '2 hours', -- Selesai 2 jam lagi
  'RAPAT',
  15 -- Toleransi 15 menit
);

-- 3. Dummy Data: Proker Workshop (HARI INI, Nanti)
-- Waktu: 3 jam lagi
INSERT INTO public.events (title, description, start_time, end_time, type, late_tolerance_minutes)
VALUES (
  'Workshop Flutter Pemula', 
  'Pelatihan dasar Flutter untuk anggota baru.',
  NOW() + INTERVAL '3 hours', 
  NOW() + INTERVAL '6 hours', 
  'PROKER',
  10
);

-- Note: Data ini akan langsung muncul di Home Screen jika query benar.
