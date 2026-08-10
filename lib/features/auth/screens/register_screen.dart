import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_widgets.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _nameController = TextEditingController();
  final _businessNameController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _nameController.dispose();
    _businessNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Stack(
        children: [
          const _AmbientBlobs(),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppTheme.md),
                  child: Form(
                    key: _formKey,
                    child: Consumer<AuthProvider>(
                      builder: (context, authProvider, child) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Align(
                              alignment: Alignment.centerLeft,
                              child: IconButton(
                                tooltip: 'Geri',
                                icon: const Icon(Icons.arrow_back),
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                            ),
                            const SizedBox(height: 8),
                            _buildHeader(),
                            const SizedBox(height: 32),
                            AppCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const Text(
                                    'İşletmenizi kaydedin',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Envanter, satış ve veresiye yönetimine hemen başlayın.',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  AppTextField(
                                    controller: _businessNameController,
                                    label: 'İşletme Adı',
                                    hintText: 'Örnek: Mehmet Nalbur',
                                    prefixIcon: Icons.business,
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'İşletme adı gereklidir';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: AppTheme.gutter),
                                  AppTextField(
                                    controller: _nameController,
                                    label: 'Adınız Soyadınız',
                                    hintText: 'Örnek: Ahmet Yılmaz',
                                    prefixIcon: Icons.person,
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Ad soyad gereklidir';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: AppTheme.gutter),
                                  AppTextField(
                                    controller: _emailController,
                                    label: 'Email',
                                    hintText: 'ornek@email.com',
                                    prefixIcon: Icons.email,
                                    keyboardType: TextInputType.emailAddress,
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Email gereklidir';
                                      }
                                      if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value)) {
                                        return 'Geçerli bir email adresi giriniz';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: AppTheme.gutter),
                                  AppTextField(
                                    controller: _passwordController,
                                    label: 'Şifre',
                                    hintText: 'En az 6 karakter',
                                    prefixIcon: Icons.lock,
                                    obscureText: _obscurePassword,
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility
                                            : Icons.visibility_off,
                                        size: 20,
                                        color: AppTheme.onSurfaceVariant,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _obscurePassword = !_obscurePassword;
                                        });
                                      },
                                    ),
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Şifre gereklidir';
                                      }
                                      if (value.length < 6) {
                                        return 'Şifre en az 6 karakter olmalıdır';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: AppTheme.gutter),
                                  AppTextField(
                                    controller: _confirmPasswordController,
                                    label: 'Şifre Tekrar',
                                    hintText: 'Şifrenizi tekrar giriniz',
                                    prefixIcon: Icons.lock_outline,
                                    obscureText: _obscureConfirmPassword,
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscureConfirmPassword
                                            ? Icons.visibility
                                            : Icons.visibility_off,
                                        size: 20,
                                        color: AppTheme.onSurfaceVariant,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _obscureConfirmPassword =
                                              !_obscureConfirmPassword;
                                        });
                                      },
                                    ),
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Şifre tekrarı gereklidir';
                                      }
                                      if (value != _passwordController.text) {
                                        return 'Şifreler eşleşmiyor';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                  const _BusinessNotice(),
                                  if (authProvider.errorMessage != null) ...[
                                    const SizedBox(height: AppTheme.sm),
                                    _buildErrorMessage(authProvider.errorMessage!),
                                  ],
                                  const SizedBox(height: 24),
                                  GradientButton(
                                    label: authProvider.isLoading
                                        ? 'Kaydediliyor...'
                                        : 'Kayıt Ol',
                                    onPressed: authProvider.isLoading
                                        ? null
                                        : _handleRegister,
                                    icon: Icons.app_registration,
                                    isLoading: authProvider.isLoading,
                                    pill: true,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                            _buildLoginLink(),
                            const SizedBox(height: 40),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            gradient: AppTheme.gradientOrange,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33001F3F),
                blurRadius: 16,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: const Icon(Icons.store, size: 40, color: Colors.white),
        ),
        const SizedBox(height: 20),
        const Text(
          'Stokya\'ya Hoş Geldiniz',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: AppTheme.navyColor,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'İşletmenizi kaydedin ve yönetmeye başlayın',
          style: TextStyle(
            fontSize: 15,
            color: AppTheme.textSecondary,
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildErrorMessage(String message) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.sm),
      decoration: BoxDecoration(
        color: AppTheme.errorColor.withValues(alpha: 0.08),
        border: Border.all(color: AppTheme.errorColor.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      ),
      child: Row(
        children: [
          const Icon(Icons.error, color: AppTheme.errorColor, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppTheme.errorColor, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Zaten hesabınız var mı? ',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
        ),
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text(
            'Giriş Yap',
            style: TextStyle(
              color: AppTheme.navyColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _handleRegister() async {
    if (_formKey.currentState!.validate()) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      final success = await authProvider.registerUser(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        name: _nameController.text.trim(),
        businessName: _businessNameController.text.trim(),
      );

      if (success && mounted) {
        Navigator.of(context).pop();
      }
    }
  }
}

class _BusinessNotice extends StatelessWidget {
  const _BusinessNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.sm, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.navyColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.navyColor.withValues(alpha: 0.2)),
      ),
      child: const Row(
        children: [
          Icon(Icons.business_center, color: AppTheme.navyColor, size: 18),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Bu kayıt sadece işletmeler içindir',
              style: TextStyle(
                color: AppTheme.navyColor,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class _AmbientBlobs extends StatelessWidget {
  const _AmbientBlobs();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: -80,
          left: -80,
          child: Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  AppTheme.navyColor.withValues(alpha: 0.25),
                  AppTheme.navyColor.withValues(alpha: 0),
                ],
              ),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Positioned(
          bottom: -100,
          right: -100,
          child: Container(
            width: 300,
            height: 300,
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  AppTheme.secondaryContainer.withValues(alpha: 0.3),
                  AppTheme.secondaryContainer.withValues(alpha: 0),
                ],
              ),
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }
}
