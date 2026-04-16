-- ==========================================
-- HIMA TI UNIKU - PIKET NOTIFICATION CRON JOB
-- Generated Date: 2026-04-15
-- Deskripsi: Mendaftarkan cron job pg_cron untuk
-- mengirim notifikasi piket setiap jam 19:00 WIB
-- (12:00 UTC) via Supabase Edge Function.
--
-- CARA PAKAI:
-- 1. Deploy Edge Function `send-piket-notification` terlebih dahulu via:
--    supabase functions deploy send-piket-notification
-- 2. Jalankan SQL ini di Supabase Dashboard → SQL Editor
--    (Pastikan extension pg_cron dan pg_net sudah aktif di project Supabase kamu)
-- ==========================================

-- Pastikan extension pg_net aktif
CREATE EXTENSION IF NOT EXISTS pg_net SCHEMA extensions;

-- Pastikan extension pg_cron aktif
-- (pg_cron sudah diaktifkan secara default di semua project Supabase)

-- Hapus jadwal lama jika ada (idempotent)
SELECT cron.unschedule('send-piket-notification-daily')
WHERE EXISTS (
  SELECT 1 FROM cron.job WHERE jobname = 'send-piket-notification-daily'
);

-- Daftarkan cron job baru
-- Schedule: 0 12 * * * = Setiap hari jam 12:00 UTC = 19:00 WIB
SELECT cron.schedule(
  'send-piket-notification-daily',
  '0 12 * * *',
  $$
  SELECT extensions.http_post(
    url       := current_setting('app.settings.supabase_url') || '/functions/v1/send-piket-notification',
    headers   := jsonb_build_object(
                   'Content-Type',  'application/json',
                   'Authorization', 'Bearer ' || current_setting('app.settings.service_role_key')
                 ),
    body      := '{}'::jsonb
  );
  $$
);

-- ─────────────────────────────────────────────────────────────────────────────
-- ALTERNATIF: Jika menggunakan pg_net (net.http_post) secara langsung
-- Supabase menyediakan net.http_post sebagai wrapper pg_net standard.
-- Ganti SQL di atas dengan yang berikut jika proyek kamu menggunakan pg_net:
-- ─────────────────────────────────────────────────────────────────────────────
--
-- SELECT cron.schedule(
--   'send-piket-notification-daily',
--   '0 12 * * *',
--   $$
--   SELECT net.http_post(
--     url     := '<SUPABASE_PROJECT_URL>/functions/v1/send-piket-notification',
--     headers := '{"Content-Type": "application/json", "Authorization": "Bearer <SUPABASE_ANON_KEY>"}'::jsonb,
--     body    := '{}'::jsonb
--   );
--   $$
-- );
--
-- Ganti <SUPABASE_PROJECT_URL> dan <SUPABASE_ANON_KEY> dengan nilai dari:
-- Supabase Dashboard → Project Settings → API
-- ─────────────────────────────────────────────────────────────────────────────

-- Untuk cek cron job yang terdaftar:
-- SELECT * FROM cron.job;

-- Untuk cek log eksekusi cron:
-- SELECT * FROM cron.job_run_details ORDER BY start_time DESC LIMIT 10;
