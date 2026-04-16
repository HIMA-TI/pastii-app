-- ==========================================
-- HIMA TI UNIKU - ADMIN USER MANAGEMENT
-- Generated Date: 2026-04-13
-- Deskripsi: Modifikasi schema profiles, menambahkan RLS, 
-- dan RPC untuk update status oleh admin admin_update_user_status.
-- ==========================================

-- 1. Tambahkan Kolom Baru
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS is_validated boolean DEFAULT false;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS is_active boolean DEFAULT true;

-- Pastikan tabel mengaktifkan RLS
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- 2. CREATE RPC FUNCTION admin_update_user_status
-- Fungsi ini akan dijalankan dengan hak istimewa tinggi (SECURITY DEFINER)
-- Tapi secara logis, divalidasi apakah yang memanggil (auth.uid) adalah sang admin
CREATE OR REPLACE FUNCTION public.admin_update_user_status(p_user_id uuid, p_is_validated boolean, p_is_active boolean)
RETURNS void AS $$
DECLARE
  v_caller_role text;
BEGIN
  -- Dapatkan role dari yang mengeksekusi
  SELECT role INTO v_caller_role FROM public.profiles WHERE id = auth.uid();
  
  IF v_caller_role != 'ADMIN' THEN
    RAISE EXCEPTION 'Akses Ditolak: Hanya ADMIN yang bisa mengubah status user.';
  END IF;

  UPDATE public.profiles
  SET is_validated = p_is_validated,
      is_active = p_is_active
  WHERE id = p_user_id;

END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 3. RLS POLICIES FOR PROFILES
-- Policy 1: Semua orang bisa membaca datanya SENDIRI
CREATE POLICY "Users can view own profile" 
ON public.profiles FOR SELECT 
USING ( auth.uid() = id );

-- Policy 2: User biasa hanya bisa membaca profile user lain yang AKTIF dan TERVALIDASI 
-- (berguna untuk fitur chat/komunitas)
CREATE POLICY "Users can view active validated profiles" 
ON public.profiles FOR SELECT 
USING ( is_active = true AND is_validated = true );

-- Policy 3: ADMIN bisa membaca SEMUA data
CREATE POLICY "Admins can view all profiles" 
ON public.profiles FOR SELECT 
USING ( 
  (SELECT role FROM public.profiles WHERE id = auth.uid()) = 'ADMIN' 
);

-- Policy 4: Modifikasi hanya bisa dilakukan pada datanya sendiri 
-- (Admin memodifikasi lewat RPC, jadi tidak perlu policy update bebas)
CREATE POLICY "Users can update own profile" 
ON public.profiles FOR UPDATE 
USING ( auth.uid() = id );
