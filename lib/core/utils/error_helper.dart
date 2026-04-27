import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

class ErrorHelper {
  static String getFriendlyMessage(dynamic error) {
    if (error == null) return 'Terjadi kesalahan yang tidak diketahui.';
    
    final errorString = error.toString().toLowerCase();

    // 1. Error Jaringan / Offline
    if (error is SocketException || 
        errorString.contains('socketexception') || 
        errorString.contains('failed host lookup') ||
        errorString.contains('network_error') ||
        errorString.contains('connection timeout')) {
      return 'Ups, koneksi internetmu sepertinya terputus. Cek jaringan dan coba lagi ya!';
    }
    
    // 2. Error Database / Supabase
    if (error is PostgrestException || errorString.contains('postgrest') || errorString.contains('x-custom-error')) {
      return 'Duh, database server kami sedang sibuk atau ada gangguan. Mohon tunggu sebentar.';
    }

    // 3. Error Auth
    if (error is AuthException) {
      if (errorString.contains('invalid login credentials')) return 'Email atau password salah nih.';
      return error.message; 
    }

    // 4. Default / General Error
    if (errorString.contains('type \'null\'') || errorString.contains('null check operator')) {
      return 'Aplikasi mendapat data kosong atau bermasalah dari server, tim kami akan memperbaikinya.';
    }

    return 'Terjadi kesalahan yang tidak terduga. Tim kami akan segera mengeceknya!';
  }
}
