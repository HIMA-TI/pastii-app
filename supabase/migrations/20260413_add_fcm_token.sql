-- Migrasi: Tambah kolom fcm_token ke tabel profiles
-- Versi: 20260413_add_fcm_token.sql

ALTER TABLE public.profiles
ADD COLUMN IF NOT EXISTS fcm_token TEXT;

-- Indexing untuk pencarian cepat jika diperlukan
CREATE INDEX IF NOT EXISTS idx_profiles_fcm_token ON public.profiles(fcm_token);

COMMENT ON COLUMN public.profiles.fcm_token IS 'Firebase Cloud Messaging Registration Token for Push Notifications';
