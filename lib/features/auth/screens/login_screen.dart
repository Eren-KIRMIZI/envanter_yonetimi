import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_widgets.dart';
import 'register_screen.dart';
import 'forgot_password_screen.dart';

/// Stokya giriş ekranı — Yeni 2 sütunlu, web ve mobil uyumlu (responsive) tasarım.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width > 900; // Breakpoint for 2 columns

    return Scaffold(
      backgroundColor: const Color(0xFFFCF9F5), // Light warm background
      body: Stack(
        children: [
          // Background ambient shapes
          const _AmbientBlobs(),
          
          SafeArea(
            child: Row(
              children: [
                // Left Column (Hidden on mobile)
                if (isDesktop)
                  Expanded(
                    flex: 5,
                    child: _buildLeftColumn(),
                  ),
                  
                // Right Column (Centered on mobile, takes half on desktop)
                Expanded(
                  flex: isDesktop ? 6 : 1,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
                      child: _buildRightColumn(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeftColumn() {
    return Stack(
      children: [
        // Dotted pattern top left
        Positioned(
          top: 40,
          left: 40,
          child: _buildDottedPattern(),
        ),
        
        Padding(
          padding: const EdgeInsets.only(left: 80.0, top: 80.0, right: 40.0, bottom: 40.0),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Logo
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(color: AppTheme.primaryColor.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 8)),
                    ],
                  ),
                  child: const Center(
                    child: Text('S', style: TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w900)),
                  ),
                ),
                const SizedBox(height: 24),
                const Text('Stokya', style: TextStyle(fontSize: 42, fontWeight: FontWeight.w900, color: AppTheme.primaryColor, letterSpacing: -1)),
                const SizedBox(height: 8),
                const Text('Envanter & Veresiye Yönetimi', style: TextStyle(fontSize: 18, color: AppTheme.textSecondary, fontWeight: FontWeight.w500)),
                const SizedBox(height: 24),
                const Text('İşletmenizi kolay yönetin,\nstoklarınızı kontrol altında tutun.', style: TextStyle(fontSize: 15, color: AppTheme.textPrimary, height: 1.5)),
                const SizedBox(height: 48),

                // Features list
                _buildFeatureItem(Icons.auto_awesome, 'Kolay Yönetim', 'Stok, müşteri ve satışlarınızı\ntek yerden yönetin.'),
                const SizedBox(height: 32),
                _buildFeatureItem(Icons.speed, 'Hızlı İşlemler', 'Zaman kazandıran arayüz ile\nişlerinizi hızlandırın.'),
                const SizedBox(height: 32),
                _buildFeatureItem(Icons.security, 'Güvenli Altyapı', 'Verileriniz bizimle güvende,\nsiz işinize odaklanın.'),

                const SizedBox(height: 48),

                // Bottom illustration placeholder (Warehouse, boxes)
                _buildIllustrationPlaceholder(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureItem(IconData icon, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppTheme.primaryColor, size: 24),
        ),
        const SizedBox(width: 20),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textPrimary)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13, height: 1.4)),
          ],
        )
      ],
    );
  }

  Widget _buildIllustrationPlaceholder() {
    // A simple composition of containers and icons to mimic the warehouse illustration
    return SizedBox(
      height: 180,
      width: 280,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          // Base line
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(height: 4, decoration: BoxDecoration(color: const Color(0xFFE5D5C5), borderRadius: BorderRadius.circular(4))),
          ),
          // Warehouse building
          Positioned(
            bottom: 4,
            left: 10,
            child: Container(
              width: 140,
              height: 120,
              decoration: const BoxDecoration(
                color: Color(0xFFD49A6A),
                borderRadius: BorderRadius.only(topLeft: Radius.circular(8), topRight: Radius.circular(8)),
              ),
              child: Stack(
                children: [
                  // Roof
                  Positioned(
                    top: -20, left: -10, right: -10,
                    child: Container(height: 30, color: const Color(0xFF8B5A2B)),
                  ),
                  // Garage door
                  Positioned(
                    bottom: 0, left: 30, right: 30,
                    child: Container(height: 70, color: const Color(0xFF3E3E3E)),
                  ),
                ],
              ),
            ),
          ),
          // Boxes
          Positioned(
            bottom: 4,
            left: 50,
            child: Container(width: 30, height: 30, color: const Color(0xFFC18753), margin: const EdgeInsets.all(2)),
          ),
          Positioned(
            bottom: 36,
            left: 50,
            child: Container(width: 30, height: 30, color: const Color(0xFFC18753), margin: const EdgeInsets.all(2)),
          ),
          Positioned(
            bottom: 4,
            left: 82,
            child: Container(width: 30, height: 30, color: const Color(0xFFC18753), margin: const EdgeInsets.all(2)),
          ),
          // Clipboard
          Positioned(
            bottom: 10,
            right: 20,
            child: Container(
              width: 70,
              height: 90,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFC18753), width: 3),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (int i=0; i<4; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      child: Row(
                        children: [
                          Container(width: 8, height: 8, color: const Color(0xFFC18753)),
                          const SizedBox(width: 6),
                          Expanded(child: Container(height: 4, color: const Color(0xFFE5D5C5))),
                        ],
                      ),
                    )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildDottedPattern() {
    return SizedBox(
      width: 100,
      height: 100,
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5, crossAxisSpacing: 10, mainAxisSpacing: 10),
        itemCount: 25,
        physics: const NeverScrollableScrollPhysics(),
        itemBuilder: (context, index) => Container(
          decoration: BoxDecoration(color: AppTheme.primaryColor.withValues(alpha: 0.2), shape: BoxShape.circle),
        ),
      ),
    );
  }

  Widget _buildRightColumn() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Main Card
        Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(color: Color(0x0A000000), blurRadius: 40, offset: Offset(0, 20)),
            ],
          ),
          child: Consumer<AuthProvider>(
            builder: (context, authProvider, child) {
              return Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Lock Icon
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.lock_outline, color: AppTheme.primaryColor, size: 28),
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // Welcome Texts
                    const Text(
                      'Hoş geldiniz!',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Hesabınıza giriş yapın.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 32),
                    
                    // Inputs
                    AppTextField(
                      controller: _emailController,
                      label: 'E-posta Adresi',
                      hintText: 'E-posta Adresi',
                      prefixIcon: Icons.mail_outline,
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'E-posta gereklidir';
                        if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value)) return 'Geçerli bir e-posta adresi giriniz';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: _passwordController,
                      label: 'Şifre',
                      hintText: 'Şifre',
                      prefixIcon: Icons.lock_outline,
                      obscureText: _obscurePassword,
                      suffixIcon: IconButton(
                        icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20, color: AppTheme.onSurfaceVariant),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'Şifre gereklidir';
                        if (value.length < 6) return 'Şifre en az 6 karakter olmalıdır';
                        return null;
                      },
                    ),
                    
                    // Forgot Password
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
                        style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 8), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                        child: const Text('Şifremi Unuttum', style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.w600, fontSize: 13)),
                      ),
                    ),
                    
                    if (authProvider.errorMessage != null) ...[
                      const SizedBox(height: 16),
                      _buildErrorMessage(authProvider.errorMessage!),
                    ],
                    
                    const SizedBox(height: 24),
                    
                    // Login Button
                    ElevatedButton(
                      onPressed: authProvider.isLoading ? null : _handleLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: authProvider.isLoading
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('Giriş Yap', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                SizedBox(width: 8),
                                Icon(Icons.arrow_forward, size: 18),
                              ],
                            ),
                    ),
                    
                    const _OrDivider(label: 'veya'),
                    
                    // Demo Button
                    OutlinedButton.icon(
                      onPressed: authProvider.isLoading ? null : _handleDemoLogin,
                      icon: const Icon(Icons.play_circle_fill, color: AppTheme.textSecondary, size: 20),
                      label: const Text('Demo ile Otomatik Giriş', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: const BorderSide(color: Color(0x20000000)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        
        const SizedBox(height: 32),
        
        // Register Links
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Hesabınız yok mu?', style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
            const SizedBox(width: 4),
            GestureDetector(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => const RegisterScreen())),
              child: const Text('Kayıt Ol', style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 14)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text('İşletmeler için ücretsiz kayıt', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
        
        // Dotted pattern bottom right for mobile/smaller screens padding
        const SizedBox(height: 48),
      ],
    );
  }

  Widget _buildErrorMessage(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.red.withValues(alpha: 0.3))),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: const TextStyle(color: Colors.red, fontSize: 13))),
        ],
      ),
    );
  }

  Future<void> _handleLogin() async {
    if (_formKey.currentState!.validate()) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final success = await authProvider.signInWithEmail(_emailController.text.trim(), _passwordController.text);
      if (success && mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _handleDemoLogin() async {
    _emailController.text = 'admin@stokya.com';
    _passwordController.text = 'admin123';
    setState(() {});
    await _handleLogin();
  }
}

/// "veya" ayırıcısı (mockup divider).
class _OrDivider extends StatelessWidget {
  final String label;

  const _OrDivider({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Row(
        children: [
          const Expanded(child: Divider(color: Color(0x20000000))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(label, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
          ),
          const Expanded(child: Divider(color: Color(0x20000000))),
        ],
      ),
    );
  }
}

/// Dekoratif arka plan blob'ları (mockup ambient bg)
class _AmbientBlobs extends StatelessWidget {
  const _AmbientBlobs();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Top right big orange circle
        Positioned(
          top: -100,
          right: -100,
          child: Container(
            width: 400,
            height: 400,
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [AppTheme.primaryColor.withValues(alpha: 0.15), AppTheme.primaryColor.withValues(alpha: 0)],
              ),
              shape: BoxShape.circle,
            ),
          ),
        ),
        // Top right medium orange ring
        Positioned(
          top: 50,
          right: -50,
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.1), width: 40),
              shape: BoxShape.circle,
            ),
          ),
        ),
        // Bottom left orange blob
        Positioned(
          bottom: -200,
          left: -100,
          child: Container(
            width: 500,
            height: 500,
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [AppTheme.primaryColor.withValues(alpha: 0.1), AppTheme.primaryColor.withValues(alpha: 0)],
              ),
              shape: BoxShape.circle,
            ),
          ),
        ),
        // Bottom right dotted pattern
        Positioned(
          bottom: 40,
          right: 40,
          child: SizedBox(
            width: 100,
            height: 100,
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5, crossAxisSpacing: 10, mainAxisSpacing: 10),
              itemCount: 25,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (context, index) => Container(
                decoration: BoxDecoration(color: AppTheme.primaryColor.withValues(alpha: 0.2), shape: BoxShape.circle),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
