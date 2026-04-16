-- ==========================================
-- HIMA TI UNIKU - RLS BUGFIX (Infinite Recursion 42P17)
-- Generated Date: 2026-04-13
-- Deskripsi: Menghapus policy yang menyebabkan infinite recursion dan membuat policy yang aman.
-- ==========================================

-- 1. Hapus policy UPDATE lama (untuk menuntaskan error yang muncul saat menyimpan di modal UI)
DROP POLICY IF EXISTS "Users can update own profile" ON public.profiles;

-- 2. Buat ulang policy UPDATE yang murni tanpa rekursi
CREATE POLICY "Users can update own profile" 
ON public.profiles 
FOR UPDATE 
USING ( auth.uid() = id )
WITH CHECK ( auth.uid() = id );

-- 3. Hapus policy SELECT yang berbahaya ("Admins can view all profiles")
-- ALASAN ERROR 42P17: SELECT ke tabel profiles untuk cek role di dalam scope Policy SELECT tabel profiles akan terjadi berulang tanpa henti.
DROP POLICY IF EXISTS "Admins can view all profiles" ON public.profiles;

-- 4. Buat fungsi helper bypass (SECURITY DEFINER)
-- Fungsi ini running sebagai postgres (superuser) sehingga kuerinya langsung menembus RLS tanpa memicu Policy.
CREATE OR REPLACE FUNCTION public.check_is_admin()
RETURNS boolean AS $$
DECLARE
  v_role text;
BEGIN
  SELECT role INTO v_role FROM public.profiles WHERE id = auth.uid() LIMIT 1;
  RETURN v_role = 'ADMIN';
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 5. Buat ulang policy "Admins view all" 
-- Sekarang aman karena ia memanggil public.check_is_admin() yang menge-bypass siklus RLS.
CREATE POLICY "Admins can view all profiles" 
ON public.profiles FOR SELECT 
USING ( public.check_is_admin() );
