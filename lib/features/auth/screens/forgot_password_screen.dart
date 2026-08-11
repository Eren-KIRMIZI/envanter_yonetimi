import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  
  bool _isLoading = false;
  bool _codeSent = false;
  String _demoCode = ''; // Sadece demo için

  Future<void> _sendCode() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen e-posta adresinizi girin')),
      );
      return;
    }

    setState(() => _isLoading = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    
    final demoCode = await authProvider.forgotPassword(email);
    
    if (mounted) {
      setState(() {
        _isLoading = false;
        if (demoCode != null) {
          _codeSent = true;
          _demoCode = demoCode;
          // Demo olduğu için kodu ekranda gösteriyoruz
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Demo Mod: Sıfırlama kodunuz: $demoCode'),
              duration: const Duration(seconds: 10),
            ),
          );
        } else if (authProvider.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(authProvider.errorMessage ?? 'Hata oluştu')),
          );
        } else {
          _codeSent = true;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Şifre sıfırlama talebi gönderildi')),
          );
        }
      });
    }
  }

  Future<void> _resetPassword() async {
    final code = _codeController.text.trim();
    final newPassword = _passwordController.text.trim();
    
    if (code.isEmpty || newPassword.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen kod ve yeni şifrenizi girin')),
      );
      return;
    }

    setState(() => _isLoading = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    
    final success = await authProvider.resetPassword(
      code: code,
      newPassword: newPassword,
    );
    
    if (mounted) {
      setState(() => _isLoading = false);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Şifreniz başarıyla sıfırlandı. Yeni şifrenizle giriş yapabilirsiniz.')),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(authProvider.errorMessage ?? 'Sıfırlama başarısız')),
        );
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Şifremi Unuttum')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.lock_reset, size: 64, color: AppTheme.primaryColor),
            const SizedBox(height: 24),
            Text(
              _codeSent 
                ? 'Sıfırlama kodunu ve yeni şifrenizi girin' 
                : 'Kayıtlı e-posta adresinizi girin. Size bir sıfırlama kodu oluşturacağız.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            if (_codeSent && _demoCode.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber),
                ),
                child: Text(
                  'Demo Modu\nKodu e-posta olarak gönderilmiş varsayıyoruz.\nKod: $_demoCode',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
            const SizedBox(height: 32),
            
            if (!_codeSent) ...[
              AppTextField(
                controller: _emailController,
                label: 'E-posta Adresi',
                keyboardType: TextInputType.emailAddress,
                prefixIcon: Icons.email,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isLoading ? null : _sendCode,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Kodu Gönder'),
              ),
            ] else ...[
              AppTextField(
                controller: _codeController,
                label: 'Sıfırlama Kodu',
                prefixIcon: Icons.pin,
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _passwordController,
                label: 'Yeni Şifre',
                obscureText: true,
                prefixIcon: Icons.lock,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isLoading ? null : _resetPassword,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Şifreyi Sıfırla'),
              ),
              TextButton(
                onPressed: () => setState(() => _codeSent = false),
                child: const Text('Farklı bir e-posta dene'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
