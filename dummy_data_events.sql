-- Fixed Dummy Data Script
-- Run this in Supabase SQL Editor

-- 1. Ensure address column exists
ALTER TABLE locations ADD COLUMN IF NOT EXISTS address TEXT;

-- 2. Insert Locations (One by one for safety)
INSERT INTO locations (id, name, latitude, longitude, radius_meters, address)
VALUES (1, 'Sekretariat HIMA TI', -6.9744, 108.4878, 50, 'Gedung SC Lt. 2, Universitas Kuningan')
ON CONFLICT (id) DO UPDATE 
SET address = EXCLUDED.address, latitude = EXCLUDED.latitude, longitude = EXCLUDED.longitude;

INSERT INTO locations (id, name, latitude, longitude, radius_meters, address)
VALUES (2, 'Aula FKOM', -6.9740, 108.4880, 100, 'Gedung FKOM Lt. 3')
ON CONFLICT (id) DO UPDATE 
SET address = EXCLUDED.address, latitude = EXCLUDED.latitude, longitude = EXCLUDED.longitude;

INSERT INTO locations (id, name, latitude, longitude, radius_meters, address)
VALUES (3, 'Lab Komputer 1', -6.9738, 108.4875, 30, 'Gedung FKOM Lt. 2')
ON CONFLICT (id) DO UPDATE 
SET address = EXCLUDED.address, latitude = EXCLUDED.latitude, longitude = EXCLUDED.longitude;

-- 3. Insert Events
INSERT INTO events (title, description, start_time, end_time, location_id, requires_checkout, late_tolerance_minutes)
VALUES 
(
    'Rapat Mingguan Divisi', 
    'Evaluasi proker mingguan dan persiapan event besar.', 
    '2026-02-03 14:00:00+07', 
    '2026-02-03 16:00:00+07', 
    1, TRUE, 15
);

INSERT INTO events (title, description, start_time, end_time, location_id, requires_checkout, late_tolerance_minutes)
VALUES (
    'Workshop Flutter: State Management', 
    'Belajar Provider dan Riverpod bareng pemateri kece.', 
    '2026-02-04 09:00:00+07', 
    '2026-02-04 12:00:00+07', 
    3, FALSE, 30
);

INSERT INTO events (title, description, start_time, end_time, location_id, requires_checkout, late_tolerance_minutes)
VALUES (
    'Study Club: UI/UX Design', 
    'Bedah desain aplikasi mobile kekinian.', 
    '2026-02-05 13:00:00+07', 
    '2026-02-05 15:00:00+07', 
    1, TRUE, 10
);

INSERT INTO events (title, description, start_time, end_time, location_id, requires_checkout, late_tolerance_minutes)
VALUES (
    'HIMA TI Sport Day (Futsal)', 
    'Olahraga bareng biar sehat, jangan ngoding terus!', 
    '2026-02-06 16:00:00+07', 
    '2026-02-06 18:00:00+07', 
    2, FALSE, 20
);

INSERT INTO events (title, description, start_time, end_time, location_id, requires_checkout, late_tolerance_minutes)
VALUES (
    'Webinar: Tren Teknologi 2026', 
    'Diskusi santai mengenai AI dan Cloud Computing.', 
    '2026-02-07 10:00:00+07', 
    '2026-02-07 12:00:00+07', 
    2, TRUE, 15
);

INSERT INTO events (title, description, start_time, end_time, location_id, requires_checkout, late_tolerance_minutes)
VALUES (
    'HIMA TI Mengabdi', 
    'Sosialisasi internet sehat ke warga desa binaan.', 
    '2026-02-08 08:00:00+07', 
    '2026-02-08 14:00:00+07', 
    1, TRUE, 60
);

INSERT INTO events (title, description, start_time, end_time, location_id, requires_checkout, late_tolerance_minutes)
VALUES (
    'Koordinasi Dies Natalis', 
    'Pembentukan panitia dan brainstorming tema acara.', 
    '2026-02-09 15:00:00+07', 
    '2026-02-09 17:00:00+07', 
    1, TRUE, 15
);
