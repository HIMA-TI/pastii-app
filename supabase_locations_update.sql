-- 1. Tambahkan kolom koordinat dan radius (Default 100m)
ALTER TABLE public.locations ADD COLUMN IF NOT EXISTS latitude float8;
ALTER TABLE public.locations ADD COLUMN IF NOT EXISTS longitude float8;
ALTER TABLE public.locations ADD COLUMN IF NOT EXISTS radius_meters int DEFAULT 100;

-- 2. Update Lokasi Fakultas Ilmu Komputer (Coordinates provided by user)
-- 6°58'32.9"S 108°28'39.0"E -> -6.975806, 108.477500
-- Kita anggap lokasi ID 1 adalah lokasi utama/kampus. 
-- Jika belum ada, kita insert. Jika ada, kita update.

INSERT INTO public.locations (name, latitude, longitude, radius_meters)
VALUES ('Falkultas Ilmu Komputer (FKOM)', -6.975806, 108.477500, 100)
ON CONFLICT (id) DO UPDATE 
SET latitude = EXCLUDED.latitude, 
    longitude = EXCLUDED.longitude,
    radius_meters = 100;

-- 3. Pastikan events punya relasi ke locations (biasanya sudah ada location_id)
-- Jika null, kita set ke lokasi FKOM untuk testing hari ini.
-- Asumsi ID lokasi FKOM yang baru diinsert/update adalah 1 (atau ID yang valid).
-- Kita update event hari ini agar pakai lokasi ini.
UPDATE public.events 
SET location_id = (SELECT id FROM public.locations WHERE name = 'Falkultas Ilmu Komputer (FKOM)' LIMIT 1)
WHERE start_time > NOW() - INTERVAL '1 day';
