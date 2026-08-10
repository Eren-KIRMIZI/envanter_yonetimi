import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/app_provider.dart';
import '../../../shared/models/user_model.dart';
import '../../../shared/widgets/business_qr_card.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../features/notes/providers/notes_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _offlineSync = true;
  bool _isGridViewDefault = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _offlineSync = prefs.getBool(AppConstants.offlineSyncKey) ?? true;
        _isGridViewDefault =
            prefs.getString(AppConstants.productsDefaultViewKey) != 'list';
      });
    } catch (e) {
      // Silent fail
    }
  }

  Future<void> _saveSetting(String key, bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, value);
    } catch (e) {
      // Silent fail
    }
  }

  Future<void> _showDefaultViewPicker(BuildContext context) async {
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Ürün Listesi Görünümü'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, 'grid'),
            child: const Row(
              children: [
                Icon(Icons.grid_view, color: AppTheme.primaryColor),
                SizedBox(width: 12),
                Text('Izgara (Grid)'),
              ],
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, 'list'),
            child: const Row(
              children: [
                Icon(Icons.view_list, color: AppTheme.primaryColor),
                SizedBox(width: 12),
                Text('Liste'),
              ],
            ),
          ),
        ],
      ),
    );

    if (selected != null && mounted) {
      setState(() => _isGridViewDefault = selected == 'grid');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.productsDefaultViewKey, selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        foregroundColor: AppTheme.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ayarlar',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            Text(
              'Uygulama ve hesap tercihleri',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: Consumer<AuthProvider>(
        builder: (context, authProvider, child) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // User Info Card
              _buildUserInfoCard(authProvider),

              const SizedBox(height: 24),

              // İşletme Ayarları
              _buildSettingsSection(
                context,
                title: 'İşletme',
                children: [
                  _buildSwitchTile(
                    icon: Icons.cloud_sync,
                    title: 'Offline Senkronizasyon',
                    subtitle:
                        'Kapalıyken çevrimdışı işlemler otomatik gönderilmez',
                    value: _offlineSync,
                    onChanged: (value) {
                      setState(() => _offlineSync = value);
                      _saveSetting(AppConstants.offlineSyncKey, value);
                      if (value) {
                        // Tekrar açılınca bekleyen kuyruğu hemen oynat
                        context.read<AppProvider>().syncNow();
                      }
                    },
                  ),
                  _buildSettingsTile(
                    icon: Icons.scanner,
                    title: 'Barkod Ayarları',
                    subtitle: 'Tarayıcı konfigürasyonu',
                    onTap: () => _showBarcodeSettings(context),
                  ),
                  _buildSettingsTile(
                    icon: Icons.qr_code,
                    title: 'Vitrin & QR Kodum',
                    subtitle: 'Mağazanızın vitrin linki ve QR kodu',
                    onTap: () => _showStorefrontQr(context, authProvider.currentUser),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Bildirim Ayarları
              _buildSettingsSection(
                context,
                title: 'Bildirimler',
                children: [
                  Consumer<NotesProvider>(
                    builder: (context, notesProvider, child) {
                      return Column(
                        children: [
                          _buildSwitchTile(
                            icon: Icons.note_alt,
                            title: 'Not Hatırlatıcıları',
                            subtitle: 'Not hatırlatma bildirimlerini al',
                            value: notesProvider.notificationsEnabled,
                            onChanged: (value) {
                              notesProvider.updateNotificationSettings(
                                notificationsEnabled: value,
                              );
                            },
                          ),
                          _buildSwitchTile(
                            icon: Icons.volume_up,
                            title: 'Sesli Uyarı',
                            subtitle: 'Bildirimlerde ses çal',
                            value: notesProvider.soundEnabled,
                            onChanged: (value) {
                              notesProvider.updateNotificationSettings(
                                soundEnabled: value,
                              );
                            },
                          ),
                          _buildSettingsTile(
                            icon: Icons.music_note,
                            title: 'Bildirim Sesi',
                            subtitle:
                                notesProvider.selectedSound == 'default'
                                    ? 'Varsayılan ses'
                                    : notesProvider.selectedSound,
                            onTap: () =>
                                _showSoundPicker(context, notesProvider),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Görünüm Ayarları
              _buildSettingsSection(
                context,
                title: 'Görünüm',
                children: [
                  _buildSettingsTile(
                    icon: Icons.grid_view,
                    title: 'Ürün Listesi Görünümü',
                    subtitle: _isGridViewDefault ? 'Izgara (Grid)' : 'Liste',
                    onTap: () => _showDefaultViewPicker(context),
                  ),
                ],
              ),

              // Güvenlik Ayarları - Tüm kullanıcılar için
              const SizedBox(height: 24),
              _buildSettingsSection(
                context,
                title: 'Güvenlik',
                children: [
                  _buildSettingsTile(
                    icon: Icons.security,
                    title: 'Şifre Değiştir',
                    subtitle: 'Hesap şifrenizi güncelleyin',
                    onTap: () => _showSecuritySettings(context, authProvider),
                  ),
                ],
              ),

              if (authProvider.isAdmin) ...[
                const SizedBox(height: 24),
                _buildSettingsSection(
                  context,
                  title: 'Yönetim',
                  children: [
                    _buildSettingsTile(
                      icon: Icons.people,
                      title: 'Kullanıcı Yönetimi',
                      subtitle: 'Çalışan hesapları yönet',
                      onTap: () => _showUserManagement(context),
                    ),
                    _buildSettingsTile(
                      icon: Icons.backup,
                      title: 'Veri Yedekleme',
                      subtitle: 'Verileri yedekle ve geri yükle',
                      onTap: () => _showBackupOptions(context),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 24),
              _buildSettingsSection(
                context,
                title: 'Hakkında',
                children: [
                  _buildSettingsTile(
                    icon: Icons.info,
                    title: 'Uygulama Bilgisi',
                    subtitle: 'Sürüm ${AppConstants.appVersion}',
                    onTap: () => _showAppInfo(context),
                  ),
                  _buildSettingsTile(
                    icon: Icons.help,
                    title: 'Yardım & Destek',
                    subtitle: 'Kullanım kılavuzu ve iletişim',
                    onTap: () => _showHelp(context),
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // Logout Button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () =>
                      _showLogoutConfirmation(context, authProvider),
                  icon: const Icon(Icons.logout, color: Colors.red),
                  label: const Text(
                    'Çıkış Yap',
                    style: TextStyle(color: Colors.red),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildUserInfoCard(AuthProvider authProvider) {
    final user = authProvider.currentUser;
    if (user == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.navyColor, Color(0xFF00335C)],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33001F3F),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppTheme.secondaryContainer,
            child: Text(
              user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
              style: const TextStyle(
                color: AppTheme.onSecondaryContainer,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text(
                  user.email,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                if (user.phone != null && user.phone!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    user.phone!,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: user.isAdmin
                        ? AppTheme.secondaryContainer
                        : Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  ),
                  child: Text(
                    user.isAdmin ? 'Yönetici' : 'Çalışan',
                    style: TextStyle(
                      color: user.isAdmin
                          ? AppTheme.onSecondaryContainer
                          : Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.white),
            onPressed: () => _showEditProfile(context, authProvider),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsSection(
    BuildContext context, {
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.navyColor,
          ),
        ),
        const SizedBox(height: AppTheme.base),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppTheme.radiusXl),
            border: Border.all(color: const Color(0x1AC4C6CF)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14000613),
                blurRadius: 24,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: _SettingsIconBox(icon: icon),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios,
        size: 16,
        color: AppTheme.outline,
      ),
      onTap: onTap,
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return ListTile(
      leading: _SettingsIconBox(icon: icon),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
      ),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: AppTheme.secondaryContainer,
        activeThumbColor: AppTheme.onSecondaryContainer,
      ),
    );
  }

  void _showStorefrontQr(BuildContext context, UserModel? user) {
    if (user == null || user.id.isEmpty) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppTheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Text(
                'Vitrin QR Kodum',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Bu QR kodu yazdırıp mağazanızın camına asın. Müşteriler tarayınca '
                'vitrininize ulaşır; işletmenizi tanıyıp ürünlerinize göz atabilir, '
                'randevu alabilir ve WhatsApp üzerinden sizinle iletişime geçebilir.',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              BusinessQrCard(
                businessName: user.businessName ?? user.name,
                storefrontUrl: AppConstants.storefrontUrl(user.id),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showBarcodeSettings(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: const [
            Icon(Icons.scanner, color: AppTheme.primaryColor),
            SizedBox(width: 8),
            Text('Barkod Ayarları'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Otomatik Tanıma'),
              subtitle: const Text('Barkod formatını otomatik algıla'),
              trailing: Switch(value: true, onChanged: (_) {}),
            ),
            ListTile(
              title: const Text('Sesli Uyarı'),
              subtitle: const Text('Tarama sonrası ses çal'),
              trailing: Switch(value: true, onChanged: (_) {}),
            ),
            ListTile(
              title: const Text('Titreşim'),
              subtitle: const Text('Tarama sonrası titret'),
              trailing: Switch(value: true, onChanged: (_) {}),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }

  void _showSoundPicker(BuildContext context, NotesProvider notesProvider) {
    // Mevcut ses seçenekleri - kullanıcı assets/sounds/ klasörüne eklediğinde buraya eklenecek
    final soundOptions = [
      {'id': 'default', 'name': 'Varsayılan Ses'},
      // Kullanıcı ses dosyalarını buraya ekleyecek
      // Örnek: {'id': 'alarm.mp3', 'name': 'Alarm'},
    ];

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: const [
            Icon(Icons.music_note, color: AppTheme.primaryColor),
            SizedBox(width: 8),
            Text('Bildirim Sesi'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: soundOptions.map((sound) {
            final isSelected = notesProvider.selectedSound == sound['id'];
            return ListTile(
              leading: Icon(
                isSelected ? Icons.check_circle : Icons.radio_button_off,
                color: isSelected ? AppTheme.primaryColor : Colors.grey,
              ),
              title: Text(sound['name']!),
              onTap: () {
                notesProvider.updateNotificationSettings(
                  selectedSound: sound['id'],
                );
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Bildirim sesi değiştirildi: ${sound['name']}',
                    ),
                    backgroundColor: AppTheme.successColor,
                  ),
                );
              },
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('İptal'),
          ),
        ],
      ),
    );
  }

  void _showUserManagement(BuildContext context) {
    // TODO: Implement full user management screen
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: const [
                Icon(Icons.people, color: AppTheme.primaryColor),
                SizedBox(width: 8),
                Text(
                  'Kullanıcı Yönetimi',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Bu bölümde işletmenize çalışan ekleyebilir ve yönetebilirsiniz.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppTheme.successColor,
                  child: Icon(Icons.add, color: Colors.white),
                ),
                title: const Text('Yeni Çalışan Ekle'),
                subtitle: const Text('Email ile davet gönder'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Çalışan ekleme özelliği yakında eklenecek',
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Kapat'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showBackupOptions(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: const [
            Icon(Icons.backup, color: AppTheme.primaryColor),
            SizedBox(width: 8),
            Text('Veri Yedekleme'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(
                Icons.cloud_upload,
                color: AppTheme.primaryColor,
              ),
              title: const Text('Yedekle'),
              subtitle: const Text('Verileri buluta yedekle'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Veriler sunucuya otomatik olarak yedekleniyor',
                    ),
                    backgroundColor: AppTheme.successColor,
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.cloud_download,
                color: AppTheme.warningColor,
              ),
              title: const Text('Geri Yükle'),
              subtitle: const Text('Yedekten verileri geri yükle'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Veriler sunucudan otomatik olarak senkronize ediliyor',
                    ),
                    backgroundColor: AppTheme.successColor,
                  ),
                );
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }

  void _showSecuritySettings(BuildContext context, AuthProvider authProvider) {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    bool isLoading = false;
    bool showCurrentPassword = false;
    bool showNewPassword = false;
    bool showConfirmPassword = false;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(
            children: const [
              Icon(Icons.security, color: AppTheme.primaryColor),
              SizedBox(width: 8),
              Text('Şifre Değiştir'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: currentPasswordController,
                  obscureText: !showCurrentPassword,
                  enabled: !isLoading,
                  decoration: InputDecoration(
                    labelText: 'Mevcut Şifre',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        showCurrentPassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setDialogState(() {
                          showCurrentPassword = !showCurrentPassword;
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: newPasswordController,
                  obscureText: !showNewPassword,
                  enabled: !isLoading,
                  decoration: InputDecoration(
                    labelText: 'Yeni Şifre',
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(
                        showNewPassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setDialogState(() {
                          showNewPassword = !showNewPassword;
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: confirmPasswordController,
                  obscureText: !showConfirmPassword,
                  enabled: !isLoading,
                  decoration: InputDecoration(
                    labelText: 'Yeni Şifre (Tekrar)',
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(
                        showConfirmPassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setDialogState(() {
                          showConfirmPassword = !showConfirmPassword;
                        });
                      },
                    ),
                  ),
                ),
                if (isLoading) ...[
                  const SizedBox(height: 16),
                  const Center(child: CircularProgressIndicator()),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isLoading ? null : () => Navigator.pop(dialogContext),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      if (newPasswordController.text !=
                          confirmPasswordController.text) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Şifreler eşleşmiyor'),
                            backgroundColor: AppTheme.errorColor,
                          ),
                        );
                        return;
                      }
                      if (newPasswordController.text.length < 6) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Şifre en az 6 karakter olmalı'),
                            backgroundColor: AppTheme.errorColor,
                          ),
                        );
                        return;
                      }

                      setDialogState(() => isLoading = true);

                      final success = await authProvider.updatePassword(
                        currentPassword: currentPasswordController.text,
                        newPassword: newPasswordController.text,
                      );

                      setDialogState(() => isLoading = false);

                      if (success) {
                        Navigator.pop(dialogContext);
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(
                            content: Text('Şifre başarıyla güncellendi'),
                            backgroundColor: AppTheme.successColor,
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              authProvider.errorMessage ??
                                  'Şifre güncellenirken hata oluştu',
                            ),
                            backgroundColor: AppTheme.errorColor,
                          ),
                        );
                      }
                    },
              child: const Text('Değiştir'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditProfile(BuildContext context, AuthProvider authProvider) {
    final user = authProvider.currentUser;
    if (user == null) return;

    final nameController = TextEditingController(text: user.name);
    final businessNameController = TextEditingController(
      text: user.businessName ?? '',
    );
    final phoneController = TextEditingController(text: user.phone ?? '');
    final newEmailController = TextEditingController();
    final passwordController = TextEditingController();
    bool isLoading = false;
    bool showEmailChange = false;
    bool showPassword = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: !isLoading,
      enableDrag: !isLoading,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 24,
            right: 24,
            top: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Başlık
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Profili Düzenle',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: isLoading
                        ? null
                        : () => Navigator.pop(dialogContext),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Form Alanları
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: nameController,
                        enabled: !isLoading,
                        decoration: const InputDecoration(
                          labelText: 'Ad Soyad',
                          prefixIcon: Icon(Icons.person),
                          border: OutlineInputBorder(),
                          filled: true,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: businessNameController,
                        enabled: !isLoading,
                        decoration: const InputDecoration(
                          labelText: 'İşletme Adı',
                          prefixIcon: Icon(Icons.business),
                          border: OutlineInputBorder(),
                          filled: true,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: phoneController,
                        enabled: !isLoading,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Telefon Numarası',
                          prefixIcon: Icon(Icons.phone),
                          hintText: '05XX XXX XX XX',
                          border: OutlineInputBorder(),
                          filled: true,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // E-posta Bölümü
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: showEmailChange
                                ? AppTheme.primaryColor
                                : Colors.grey[300]!,
                            width: showEmailChange ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.email,
                                  color: showEmailChange
                                      ? AppTheme.primaryColor
                                      : Colors.grey[600],
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'E-posta Adresi',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: showEmailChange
                                        ? AppTheme.primaryColor
                                        : Colors.grey[800],
                                  ),
                                ),
                                const Spacer(),
                                if (!showEmailChange)
                                  TextButton.icon(
                                    onPressed: isLoading
                                        ? null
                                        : () {
                                            setDialogState(() {
                                              showEmailChange = true;
                                              newEmailController.text =
                                                  user.email;
                                            });
                                          },
                                    icon: const Icon(Icons.edit, size: 18),
                                    label: const Text('Değiştir'),
                                    style: TextButton.styleFrom(
                                      foregroundColor: AppTheme.primaryColor,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Mevcut E-posta:',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              user.email,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (showEmailChange) ...[
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline,
                                      color: AppTheme.primaryColor,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'E-posta değiştirmek için mevcut şifrenizi girmeniz gerekiyor.',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppTheme.primaryColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              TextField(
                                controller: newEmailController,
                                enabled: !isLoading,
                                keyboardType: TextInputType.emailAddress,
                                decoration: InputDecoration(
                                  labelText: 'Yeni E-posta',
                                  prefixIcon: const Icon(Icons.email_outlined),
                                  border: const OutlineInputBorder(),
                                  filled: true,
                                  fillColor: Colors.white,
                                  helperText: 'Yeni e-posta adresinizi girin',
                                ),
                              ),
                              const SizedBox(height: 16),
                              TextField(
                                controller: passwordController,
                                enabled: !isLoading,
                                obscureText: !showPassword,
                                decoration: InputDecoration(
                                  labelText: 'Mevcut Şifre',
                                  prefixIcon: const Icon(Icons.lock_outline),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      showPassword
                                          ? Icons.visibility
                                          : Icons.visibility_off,
                                    ),
                                    onPressed: () {
                                      setDialogState(() {
                                        showPassword = !showPassword;
                                      });
                                    },
                                  ),
                                  border: const OutlineInputBorder(),
                                  filled: true,
                                  fillColor: Colors.white,
                                  helperText:
                                      'E-posta değiştirmek için şifrenizi girin',
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextButton(
                                onPressed: isLoading
                                    ? null
                                    : () {
                                        setDialogState(() {
                                          showEmailChange = false;
                                          newEmailController.clear();
                                          passwordController.clear();
                                        });
                                      },
                                child: const Text('İptal'),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (isLoading) ...[
                        const SizedBox(height: 24),
                        const Center(child: CircularProgressIndicator()),
                      ],
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),

              // Butonlar
              SafeArea(
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isLoading
                            ? null
                            : () async {
                                setDialogState(() => isLoading = true);

                                // E-posta değişikliği varsa
                                if (showEmailChange &&
                                    newEmailController.text.isNotEmpty &&
                                    newEmailController.text != user.email) {
                                  if (passwordController.text.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'E-posta değiştirmek için şifre gerekli',
                                        ),
                                        backgroundColor: AppTheme.errorColor,
                                      ),
                                    );
                                    setDialogState(() => isLoading = false);
                                    return;
                                  }

                                  if (newEmailController.text == user.email) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Yeni e-posta mevcut e-posta ile aynı olamaz',
                                        ),
                                        backgroundColor: AppTheme.errorColor,
                                      ),
                                    );
                                    setDialogState(() => isLoading = false);
                                    return;
                                  }

                                  final emailSuccess = await authProvider
                                      .updateEmail(
                                        newEmail: newEmailController.text
                                            .trim(),
                                        password: passwordController.text,
                                      );

                                  if (!emailSuccess) {
                                    setDialogState(() => isLoading = false);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          authProvider.errorMessage ??
                                              'E-posta güncellenirken hata oluştu',
                                        ),
                                        backgroundColor: AppTheme.errorColor,
                                      ),
                                    );
                                    return;
                                  }
                                }

                                // Profil bilgilerini güncelle
                                final profileSuccess = await authProvider
                                    .updateProfile(
                                      name: nameController.text.trim(),
                                      businessName:
                                          businessNameController.text
                                              .trim()
                                              .isEmpty
                                          ? null
                                          : businessNameController.text.trim(),
                                      phone: phoneController.text.trim().isEmpty
                                          ? null
                                          : phoneController.text.trim(),
                                    );

                                setDialogState(() => isLoading = false);

                                if (profileSuccess) {
                                  Navigator.pop(dialogContext);
                                  ScaffoldMessenger.of(
                                    this.context,
                                  ).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        showEmailChange &&
                                                newEmailController
                                                    .text
                                                    .isNotEmpty
                                            ? 'Profil ve e-posta başarıyla güncellendi. Yeni e-posta ile giriş yapabilirsiniz.'
                                            : 'Profil başarıyla güncellendi',
                                      ),
                                      backgroundColor: AppTheme.successColor,
                                      duration: const Duration(seconds: 3),
                                    ),
                                  );
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        authProvider.errorMessage ??
                                            'Profil güncellenirken hata oluştu',
                                      ),
                                      backgroundColor: AppTheme.errorColor,
                                    ),
                                  );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : const Text(
                                'Kaydet',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: isLoading
                            ? null
                            : () => Navigator.pop(dialogContext),
                        child: const Text('İptal'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAppInfo(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.inventory_2, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Text(AppConstants.appName),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoRow('Sürüm', AppConstants.appVersion),
            _buildInfoRow('Platform', 'Flutter'),
            _buildInfoRow('Veritabanı', 'PostgreSQL'),
            const SizedBox(height: 16),
            const Text(
              'Nalbur, hırdavat ve boya satış işletmeleri için geliştirilmiş envanter ve veresiye yönetim sistemi.',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600])),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  void _showHelp(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: const [
                Icon(Icons.help, color: AppTheme.primaryColor),
                SizedBox(width: 8),
                Text(
                  'Yardım & Destek',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _buildHelpItem(
              icon: Icons.book,
              title: 'Kullanım Kılavuzu',
              subtitle: 'Uygulama özelliklerini öğrenin',
            ),
            _buildHelpItem(
              icon: Icons.video_library,
              title: 'Video Eğitimler',
              subtitle: 'Adım adım video anlatımlar',
            ),
            _buildHelpItem(
              icon: Icons.email,
              title: 'İletişim',
              subtitle: 'destek@stokya.com',
            ),
            _buildHelpItem(
              icon: Icons.bug_report,
              title: 'Hata Bildir',
              subtitle: 'Sorunları bize bildirin',
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Kapat'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHelpItem({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: AppTheme.primaryColor),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          Navigator.pop(context);
          ScaffoldMessenger.of(
            this.context,
          ).showSnackBar(SnackBar(content: Text('$title yakında eklenecek')));
        },
      ),
    );
  }

  void _showLogoutConfirmation(
    BuildContext context,
    AuthProvider authProvider,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Çıkış Yap'),
        content: const Text('Uygulamadan çıkmak istediğinizden emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              authProvider.signOut();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Çıkış Yap'),
          ),
        ],
      ),
    );
  }
}

class _SettingsIconBox extends StatelessWidget {
  final IconData icon;

  const _SettingsIconBox({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppTheme.secondaryContainer.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      ),
      child: Icon(icon, size: 20, color: AppTheme.secondaryContainer),
    );
  }
}
