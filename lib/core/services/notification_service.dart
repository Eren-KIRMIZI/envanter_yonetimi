import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';
import '../../shared/models/note_model.dart';

/// Bildirim servisi - Zamanlanmış hatırlatıcılar için
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  final AudioPlayer _audioPlayer = AudioPlayer();

  bool _isInitialized = false;

  // Ayarlar
  bool _notificationsEnabled = true;
  bool _soundEnabled = true;
  String _selectedSound = 'default';

  // Getters
  bool get isInitialized => _isInitialized;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get soundEnabled => _soundEnabled;
  String get selectedSound => _selectedSound;

  /// Servisi başlat
  Future<void> initialize() async {
    if (_isInitialized) return;

    // Timezone'u başlat
    tz.initializeTimeZones();

    // Android ayarları
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/launcher_icon',
    );

    // iOS ayarları
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Tercihlerden ayarları yükle
    await _loadSettings();

    _isInitialized = true;
    debugPrint('NotificationService initialized');
  }

  /// Bildirime tıklandığında
  void _onNotificationTapped(NotificationResponse response) {
    debugPrint('Notification tapped: ${response.payload}');
    // Buraya navigasyon eklenebilir
  }

  /// İzinleri kontrol et ve iste
  Future<bool> requestPermissions() async {
    if (kIsWeb) return true;

    if (Platform.isAndroid) {
      // Android 13+ için bildirim izni
      final status = await Permission.notification.request();
      if (status.isDenied) {
        return false;
      }

      // Tam alarm izni
      final alarmStatus = await Permission.scheduleExactAlarm.request();
      if (alarmStatus.isDenied) {
        debugPrint('Exact alarm permission denied');
      }
    }

    if (Platform.isIOS) {
      final result = await _notifications
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      return result ?? false;
    }

    return true;
  }

  /// Ayarları yükle
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _notificationsEnabled = prefs.getBool('note_notifications_enabled') ?? true;
    _soundEnabled = prefs.getBool('note_sound_enabled') ?? true;
    _selectedSound = prefs.getString('note_notification_sound') ?? 'default';
  }

  /// Ayarları kaydet
  Future<void> saveSettings({
    bool? notificationsEnabled,
    bool? soundEnabled,
    String? selectedSound,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    if (notificationsEnabled != null) {
      _notificationsEnabled = notificationsEnabled;
      await prefs.setBool('note_notifications_enabled', notificationsEnabled);
    }

    if (soundEnabled != null) {
      _soundEnabled = soundEnabled;
      await prefs.setBool('note_sound_enabled', soundEnabled);
    }

    if (selectedSound != null) {
      _selectedSound = selectedSound;
      await prefs.setString('note_notification_sound', selectedSound);
    }
  }

  /// Not hatırlatıcısı planla
  Future<int?> scheduleNoteReminder(NoteModel note) async {
    if (!_isInitialized || !_notificationsEnabled || !note.hasReminder) {
      return null;
    }

    final nextReminder = note.getNextReminderTime();
    if (nextReminder == null) return null;

    // Eğer zaman geçmişse planlama yapma
    if (nextReminder.isBefore(DateTime.now())) {
      return null;
    }

    final notificationId =
        note.notificationId ??
        DateTime.now().millisecondsSinceEpoch.remainder(100000);

    // Android bildirim detayları
    const androidDetails = AndroidNotificationDetails(
      'note_reminders',
      'Not Hatırlatıcıları',
      channelDescription: 'Not hatırlatıcı bildirimleri',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      icon: '@mipmap/launcher_icon',
    );

    // iOS bildirim detayları
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    try {
      await _notifications.zonedSchedule(
        notificationId,
        '📝 ${note.title}',
        note.content,
        tz.TZDateTime.from(nextReminder, tz.local),
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: note.id,
      );

      debugPrint('Scheduled notification for: ${note.title} at $nextReminder');
      return notificationId;
    } catch (e) {
      debugPrint('Error scheduling notification: $e');
      return null;
    }
  }

  /// Hatırlatıcıyı iptal et
  Future<void> cancelReminder(int notificationId) async {
    try {
      await _notifications.cancel(notificationId);
      debugPrint('Cancelled notification: $notificationId');
    } catch (e) {
      debugPrint('Error cancelling notification: $e');
    }
  }

  /// Tüm hatırlatıcıları iptal et
  Future<void> cancelAllReminders() async {
    try {
      await _notifications.cancelAll();
      debugPrint('Cancelled all notifications');
    } catch (e) {
      debugPrint('Error cancelling all notifications: $e');
    }
  }

  /// Bildirim sesi çal
  Future<void> playNotificationSound() async {
    if (!_soundEnabled) return;

    try {
      if (_selectedSound == 'default') {
        // Varsayılan sistem sesini kullan (bildirim zaten çalacak)
        return;
      }

      // Özel ses dosyası çal
      await _audioPlayer.play(AssetSource('sounds/$_selectedSound'));
    } catch (e) {
      debugPrint('Error playing sound: $e');
    }
  }

  /// Mevcut ses dosyalarını al
  Future<List<String>> getAvailableSounds() async {
    // assets/sounds klasöründeki dosyaları döndür
    // Not: Gerçek dosya listesi için asset manifest kullanılabilir
    return [
      'default',
      // Kullanıcı ses dosyalarını buraya ekleyecek
    ];
  }

  /// Servisi kapat
  Future<void> dispose() async {
    await _audioPlayer.dispose();
  }
}
