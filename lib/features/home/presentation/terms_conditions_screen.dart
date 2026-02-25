import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class TermsConditionsScreen extends StatelessWidget {
  const TermsConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Terms & Conditions', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black87),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Syarat & Ketentuan (Terms of Service)',
              style: AppTheme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Update terakhir: Hari ini banget',
              style: TextStyle(color: Colors.grey[500], fontSize: 12),
            ),
            const SizedBox(height: 24),
            
            _buildSection(
              'Selamat Datang, Sobat HIMA!',
              'Welcome di Official App HIMA TI Uniku! Sebelum lanjut gaspol pake aplikasi ini, baca dulu aturan mainnya ya. Kita bikin santai biar enak dibaca, tapi tetep, ini serius loh. Dengan make aplikasi ini, lo dianggap udah setuju sama semua poin di bawah ini.',
            ),
            
            _buildSection(
              'Akun & Keamanan',
              '1. **Jaga Akun Lo**: Lo bertanggung jawab penuh sama keamanan akun lo. Jangan kasih password ke orang lain, apalagi ke mantan.\n2. **Data Valid**: Pastiin data yang lo input (NIM, Nama, dll) itu beneran punya lo. Jangan pasang data palsu, nanti bingung sendiri pas absensi.',
            ),

            _buildSection(
              'Aturan Absensi (Check-In)',
              '1. **Jujur itu Keren**: Fitur check-in make lokasi (GPS). Jadi, pastiin lo beneran ada di lokasi acara pas absen. Jangan pake Fake GPS ya, ketauan sistem ntar malu.\n2. **Telat = Konsekuensi**: Kalo lo telat check-in dari waktu toleransi, status lo bakal jadi "LATE" dan lo harus kasih alesan yang jelas. Jangan alesan "macet" mulu kalo padahal bangun kesiangan.\n3. **Izin/Sakit**: Kalo ga bisa hadir atau lagi di luar jangkauan, pake fitur "Izin" yang udah disediain. Lampirin alesan yang valid.',
            ),

            _buildSection(
              'Larangan Keras',
              'Jangan coba-coba iseng nge-hack, nge-spam, atau bikin rusuh di aplikasi ini. Kalo ketauan aneh-aneh, akun lo bisa di-suspend atau dilaporin ke pihak prodi/kampus. Santai aja, kita sesama mahasiswa harus saling support, bukan saling hancurin.',
            ),

            _buildSection(
              'Privasi Data',
              'Data lo aman sama kita. Kita cuma pake data lo buat keperluan organisasi, absensi, dan akademik. Gak bakal kita jual ke pinjol kok, tenang aja.',
            ),
            
            _buildSection(
              'Update & Perubahan',
              'Peraturan ini bisa berubah sewaktu-waktu tergantung mood... eh maksudnya tergantung kebutuhan organisasi. Jadi rajin-rajin cek sini ya kalo ada notif update.',
            ),

             const SizedBox(height: 24),
             Center(
               child: Text(
                 'Have fun & Be Productive!',
                 style: TextStyle(
                   color: AppTheme.primaryColor,
                   fontWeight: FontWeight.bold,
                   fontSize: 16,
                 ),
               ),
             ),
             const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(
              color: Colors.grey[700],
              height: 1.6,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
