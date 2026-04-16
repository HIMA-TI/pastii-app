import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/social_button.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _agreeToTerms = false;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _register() {
    if (_formKey.currentState!.validate()) {
      if (!_agreeToTerms) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Harap setujui Syarat & Ketentuan"),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      // Mock Registration Success
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Registrasi Berhasil! Silakan Login.")),
      );
      Navigator.pop(context); // Go back to login
    }
  }

  void _socialLogin() {
    // Mock Social Login
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Google Sign-In Clicked")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),
                // Logo or Icon
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_add_outlined,
                      size: 40,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  "Daftar Akun",
                  style: Theme.of(context).textTheme.displayMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  "Halo, silakan daftar untuk melanjutkan",
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                
                const SizedBox(height: 32),
                
                // Fields
                CustomTextField(
                  label: "Nama Depan",
                  hint: "Masukkan Nama Depan",
                  controller: _firstNameController,
                  validator: (v) => v!.isEmpty ? "Wajib diisi" : null,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: "Nama Belakang",
                  hint: "Masukkan Nama Belakang",
                  controller: _lastNameController,
                  validator: (v) => v!.isEmpty ? "Wajib diisi" : null,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: "Alamat Email",
                  hint: "Masukkan Alamat Email",
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    if (v == null || v.isEmpty) return "Wajib diisi";
                    if (!v.contains("@")) return "Email tidak valid";
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: "Kata Sandi",
                  hint: "Masukkan Kata Sandi",
                  obscureText: true,
                  controller: _passwordController,
                  suffixIcon: const Icon(Icons.visibility_off_outlined),
                  validator: (v) => v!.length < 6 ? "Minimal 6 karakter" : null,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: "Konfirmasi Kata Sandi",
                  hint: "Ulangi Kata Sandi",
                  obscureText: true,
                  controller: _confirmPasswordController,
                  suffixIcon: const Icon(Icons.visibility_off_outlined),
                  validator: (v) {
                    if (v != _passwordController.text) return "Kata sandi tidak cocok";
                    return null;
                  },
                ),
                
                const SizedBox(height: 24),
                
                // Terms
                Row(
                  children: [
                    SizedBox(
                      height: 24,
                      width: 24,
                      child: Checkbox(
                        value: _agreeToTerms,
                        activeColor: AppTheme.primaryColor,
                        onChanged: (val) {
                          setState(() {
                            _agreeToTerms = val ?? false;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "Saya menyetujui Syarat & Ketentuan & Kebijakan Privasi situs ini.",
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 24),
                
                CustomButton(
                  text: "Daftar",
                  onPressed: _register,
                ),
                
                const SizedBox(height: 24),
                
                Row(
                  children: [
                    Expanded(child: Divider(color: Colors.grey[300])),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text("Atau lanjut dengan", style: TextStyle(color: Colors.grey[500])),
                    ),
                    Expanded(child: Divider(color: Colors.grey[300])),
                  ],
                ),
                
                const SizedBox(height: 24),
                
                SocialButton(
                  text: "Google",
                  iconPath: "assets/icons/google.svg", // Ensure this exists or fallback logic handles it
                  onPressed: _socialLogin,
                ),
                
                const SizedBox(height: 24),
                
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("Sudah punya akun? ", style: Theme.of(context).textTheme.bodyMedium),
                    GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                      },
                      child: Text(
                        "Masuk",
                        style: GoogleFonts.inter(
                          color: AppTheme.primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
