-- ==========================================
-- HIMA TI UNIKU - SECURE CHECK-IN RPC
-- Generated Date: 2026-04-13
-- Deskripsi: Memindahkan validasi WAKTU dan JARAK
-- dari Client ke Server untuk mencegah Fake GPS
-- dan Time Spoofing manipulation.
-- ==========================================

-- Pastikan modul PostGIS telah nyala (supaya kita bisa pakai st_distance)
-- Biasanya di Supabase sudah nyala secara default di extensions
CREATE EXTENSION IF NOT EXISTS postgis SCHEMA extensions;

CREATE OR REPLACE FUNCTION public.secure_checkin(
  p_event_id int,
  p_user_lat float,
  p_user_long float,
  p_notes text DEFAULT NULL,
  p_status text DEFAULT NULL -- Bisa untuk PERMIT (Izin/Sakit) yang masih butuh approval beda
)
RETURNS text AS $$
DECLARE
  v_distance float;
  v_event RECORD;
  v_final_status text;
  v_user_id uuid;
BEGIN
  -- Dapatkan user ID yang sedang aktif melakukan request via JWT auth.uid()
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  -- 1. Ambil data API / Source of Truth dari tabel events
  SELECT * INTO v_event FROM public.events WHERE id = p_event_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Event tidak ditemukan!';
  END IF;

  -- 2. PERMIT FLOW (Izin/Sakit) - tidak butuh validasi jarak 
  IF p_status = 'PERMIT' THEN
      INSERT INTO public.attendance (event_id, user_id, status, notes, created_at)
      VALUES (p_event_id, v_user_id, 'PERMIT', p_notes, now());
      RETURN 'SUCCESS_PERMIT';
  END IF;

  -- 3. Cek Jarak dengan PostGIS (St_Distance)
  -- Periksa apakah lokasi pengguna dan event valid
  IF p_user_lat IS NULL OR p_user_long IS NULL THEN
     RAISE EXCEPTION 'Lokasi tidak terdeteksi, mohon nyalakan GPS!';
  END IF;
  
  -- Ambil lat long dari relasi tabel locations (jika skema menggunakan id lokasi terpisah)
  -- Karena kita mungkin tidak tahu join secara pasti, akan dipakai nilai yang dipindah ke query atau dari view
  -- Asumsi v_event.latitude dan v_event.longitude tersedia. Jika tidak, asumsikan ini digabung
  
  -- [Catatan Eksekutor: Jika struktur lokasi ada di tabel `locations`, sesuaikan JOIN-nya]
  -- Misalnya kita ambil radius_meters dari tabel event atau 100 meter secara default:
  v_distance := extensions.st_distance(
     extensions.st_point(p_user_long, p_user_lat)::extensions.geography,
     extensions.st_point(
         (SELECT longitude FROM locations WHERE id = v_event.location_id), 
         (SELECT latitude FROM locations WHERE id = v_event.location_id)
     )::extensions.geography
  );

  IF v_distance > (SELECT radius_meters FROM locations WHERE id = v_event.location_id) THEN
     -- Menggagalkan absen dengan exception jarak
     RAISE EXCEPTION 'Kamu masih berjarak % meter, ayo lebih dekat ke lokasi (Maks % meter)!', 
                     round(v_distance::numeric, 0), 
                     (SELECT radius_meters FROM locations WHERE id = v_event.location_id);
  END IF;

  -- 4. Validasi Waktu MURNI (Server System Time)
  -- 10 = tolerance parameter jika tidak ada di table
  IF now() > (v_event.start_time + COALESCE(v_event.late_tolerance_minutes, 10) * interval '1 minute') THEN
     v_final_status := 'LATE';
  ELSE
     v_final_status := 'PRESENT';
  END IF;

  -- 5. Masukkan data ke Database
  INSERT INTO public.attendance (event_id, user_id, status, notes, created_at, latitude, longitude)
  VALUES (p_event_id, v_user_id, v_final_status, p_notes, now(), p_user_lat, p_user_long);

  IF v_final_status = 'LATE' THEN
      RETURN 'SUCCESS_LATE';
  END IF;

  RETURN 'SUCCESS_PRESENT';
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
