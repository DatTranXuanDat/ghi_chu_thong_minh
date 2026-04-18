// lib/screens/auth/forgot_password_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/auth_service.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _authService = AuthService();
  bool _loading = false;
  bool _sent = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_emailCtrl.text.isEmpty) return;
    setState(() => _loading = true);
    try {
      await _authService.sendPasswordResetEmail(_emailCtrl.text.trim());
      setState(() => _sent = true);
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gửi email thất bại.'),
              backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Đặt lại mật khẩu')),
      body: Padding(
        padding: const EdgeInsets.all(28),
        child: _sent ? _sentWidget() : _formWidget(),
      ),
    );
  }

  Widget _formWidget() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Nhập email của bạn và chúng tôi sẽ gửi link đặt lại mật khẩu.',
            style: GoogleFonts.nunito(fontSize: 15, color: const Color(0xFF5F6368))),
        const SizedBox(height: 28),
        TextField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
              labelText: 'Email', prefixIcon: Icon(Icons.email_outlined)),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: _loading ? null : _send,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF202124),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            child: _loading
                ? const CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2)
                : Text('Gửi email',
                    style: GoogleFonts.nunito(
                        fontSize: 16, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }

  Widget _sentWidget() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.mark_email_read_outlined,
            size: 80, color: Color(0xFFFBBC04)),
        const SizedBox(height: 24),
        Text('Email đã được gửi!',
            style: GoogleFonts.nunito(
                fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Text('Kiểm tra hộp thư của bạn để đặt lại mật khẩu.',
            style: GoogleFonts.nunito(
                fontSize: 15, color: const Color(0xFF5F6368)),
            textAlign: TextAlign.center),
        const SizedBox(height: 32),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Quay lại đăng nhập',
              style: GoogleFonts.nunito(
                  color: const Color(0xFFFBBC04), fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}