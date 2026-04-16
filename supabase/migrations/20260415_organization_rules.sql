-- ==========================================
-- HIMA TI UNIKU - PERATURAN ORGANISASI
-- Generated Date: 2026-04-15
-- Deskripsi: Tabel peraturan/tata tertib organisasi HIMA-TI.
-- Admin dapat CRUD, anggota hanya bisa baca.
-- ==========================================

CREATE TABLE IF NOT EXISTS public.organization_rules (
  id          uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
  title       text        NOT NULL,
  content     text        NOT NULL,
  order_index int         NOT NULL DEFAULT 0,
  created_at  timestamptz NOT NULL DEFAULT now(),
  updated_at  timestamptz NOT NULL DEFAULT now()
);

-- Index untuk ordering cepat
CREATE INDEX IF NOT EXISTS organization_rules_order_idx
  ON public.organization_rules(order_index ASC);

-- Trigger: auto-update updated_at on every UPDATE
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER organization_rules_updated_at
  BEFORE UPDATE ON public.organization_rules
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- ── Row Level Security ─────────────────────────────────────────────────
ALTER TABLE public.organization_rules ENABLE ROW LEVEL SECURITY;

-- Semua authenticated users bisa SELECT
CREATE POLICY "Authenticated users can view organization rules"
  ON public.organization_rules FOR SELECT
  USING (auth.role() = 'authenticated');

-- Hanya ADMIN yang bisa INSERT / UPDATE / DELETE
CREATE POLICY "Admins can manage organization rules"
  ON public.organization_rules FOR ALL
  USING (
    (SELECT role FROM public.profiles WHERE id = auth.uid()) = 'ADMIN'
  );

-- ── Seed Data Contoh ──────────────────────────────────────────────────
INSERT INTO public.organization_rules (title, content, order_index) VALUES
  (
    'BAB I — Ketentuan Umum',
    $$Pasal 1 - Nama Organisasi
Organisasi ini bernama Himpunan Mahasiswa Teknik Informatika Universitas Kuningan, disingkat HIMA-TI UNIKU.

Pasal 2 - Kedudukan
HIMA-TI UNIKU berkedudukan di Universitas Kuningan, Kabupaten Kuningan, Jawa Barat.

Pasal 3 - Sifat
Organisasi ini bersifat independen, demokratis, dan bertanggung jawab.$$,
    1
  ),
  (
    'BAB II — Keanggotaan',
    $$Pasal 4 - Syarat Keanggotaan
Anggota HIMA-TI UNIKU adalah mahasiswa aktif Program Studi Teknik Informatika Universitas Kuningan yang telah mendaftar dan disetujui oleh pengurus.

Pasal 5 - Hak Anggota
1. Hak untuk menghadiri dan berpartisipasi dalam setiap kegiatan organisasi.
2. Hak untuk memilih dan dipilih dalam kepengurusan.
3. Hak untuk menyampaikan pendapat dan aspirasi.

Pasal 6 - Kewajiban Anggota
1. Wajib menjaga nama baik organisasi dan almamater.
2. Wajib menghadiri kegiatan resmi organisasi.
3. Wajib mematuhi seluruh peraturan yang berlaku.$$,
    2
  ),
  (
    'BAB III — Kepengurusan',
    $$Pasal 7 - Struktur Kepengurusan
Struktur kepengurusan HIMA-TI UNIKU terdiri dari Ketua Umum, Wakil Ketua, Sekretaris, Bendahara, dan Kepala Divisi.

Pasal 8 - Masa Jabatan
Masa jabatan pengurus adalah satu tahun akademik dan tidak dapat diperpanjang untuk jabatan yang sama.

Pasal 9 - Pergantian Pengurus
Pergantian pengurus dilakukan melalui musyawarah besar (Mubes) yang dihadiri oleh seluruh anggota aktif.$$,
    3
  ),
  (
    'BAB IV — Disiplin & Sanksi',
    $$Pasal 10 - Ketentuan Disiplin
1. Setiap anggota wajib hadir tepat waktu pada setiap kegiatan resmi.
2. Ketidakhadiran tanpa izin sebanyak 3 kali berturut-turut dapat dikenai sanksi.
3. Penggunaan aplikasi PASTII untuk absensi adalah kewajiban setiap anggota.

Pasal 11 - Sanksi
Sanksi diberikan secara bertahap: teguran lisan, teguran tertulis, skorsing sementara, hingga pemberhentian keanggotaan.$$,
    4
  )
ON CONFLICT DO NOTHING;
