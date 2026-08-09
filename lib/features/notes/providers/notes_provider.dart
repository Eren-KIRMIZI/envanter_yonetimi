import 'package:flutter/foundation.dart';
import '../../../shared/models/note_model.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/notification_service.dart';

class NotesProvider with ChangeNotifier {
  final NotificationService _notificationService = NotificationService();

  List<NoteModel> _notes = [];
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  List<NoteModel> get notes => _notes;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Not sayısı
  int get noteCount => _notes.length;

  // Hatırlatıcılı not sayısı
  int get reminderCount => _notes.where((n) => n.hasReminder).length;

  // Bildirim servisi getters
  bool get notificationsEnabled => _notificationService.notificationsEnabled;
  bool get soundEnabled => _notificationService.soundEnabled;
  String get selectedSound => _notificationService.selectedSound;

  /// Provider'ı başlat
  Future<void> initialize() async {
    await _notificationService.initialize();
    await _notificationService.requestPermissions();
  }

  // Notları yükle
  Future<void> loadNotes() async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final data = await ApiClient.get('/notes');
      _notes = (data as List)
          .map((e) => NoteModel.fromJson(e as Map<String, dynamic>))
          .toList();

      // Tüm hatırlatıcıları yeniden planla
      await _rescheduleAllReminders();
    } catch (e) {
      _errorMessage = 'Notlar yüklenirken hata oluştu: $e';
      print('Error loading notes: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Yeni not ekle
  Future<String> addNote({
    required String title,
    required String content,
    required int colorValue,
    required String createdBy,
    DateTime? reminderDateTime,
    bool hasReminder = false,
    String repeatType = RepeatType.none,
    List<int>? customDays,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      // Bildirim ID oluştur
      final notificationId = hasReminder
          ? DateTime.now().millisecondsSinceEpoch.remainder(100000)
          : null;

      final data = await ApiClient.post('/notes', {
        'title': title,
        'content': content,
        'colorValue': colorValue,
        'reminderDateTime': reminderDateTime?.toIso8601String(),
        'hasReminder': hasReminder,
        'repeatType': repeatType,
        'customDays': customDays,
        'notificationId': notificationId,
      });

      final noteId = (data['id'] ?? '').toString();

      // Hatırlatıcı varsa planla
      if (hasReminder && reminderDateTime != null) {
        final savedNote = NoteModel(
          id: noteId,
          title: title,
          content: content,
          createdAt: DateTime.now(),
          colorValue: colorValue,
          createdBy: createdBy,
          isActive: true,
          reminderDateTime: reminderDateTime,
          hasReminder: hasReminder,
          repeatType: repeatType,
          customDays: customDays,
          notificationId: notificationId,
        );
        await _notificationService.scheduleNoteReminder(savedNote);
      }

      // Listeyi yeniden yükle
      await loadNotes();

      return noteId;
    } catch (e) {
      _errorMessage = 'Not eklenirken hata oluştu: $e';
      print('Error adding note: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Not güncelle
  Future<void> updateNote({
    required String noteId,
    required String title,
    required String content,
    int? colorValue,
    DateTime? reminderDateTime,
    bool? hasReminder,
    String? repeatType,
    List<int>? customDays,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      // Mevcut notu al
      final existingNote = getNoteById(noteId);

      // Eski hatırlatıcıyı iptal et
      if (existingNote?.notificationId != null) {
        await _notificationService.cancelReminder(
          existingNote!.notificationId!,
        );
      }

      // Yeni bildirim ID
      final newNotificationId = (hasReminder ?? false)
          ? DateTime.now().millisecondsSinceEpoch.remainder(100000)
          : null;

      final body = <String, dynamic>{
        'title': title,
        'content': content,
        'reminderDateTime': reminderDateTime?.toIso8601String(),
        'hasReminder': hasReminder ?? false,
        'repeatType': repeatType ?? RepeatType.none,
        'customDays': customDays,
        'notificationId': newNotificationId,
        if (colorValue != null) 'colorValue': colorValue,
      };

      await ApiClient.put('/notes/$noteId', body);

      // Yeni hatırlatıcı planla
      if ((hasReminder ?? false) && reminderDateTime != null) {
        final updatedNote = NoteModel(
          id: noteId,
          title: title,
          content: content,
          createdAt: existingNote?.createdAt ?? DateTime.now(),
          colorValue: colorValue ?? existingNote?.colorValue ?? 0xFF2196F3,
          createdBy: existingNote?.createdBy ?? '',
          reminderDateTime: reminderDateTime,
          hasReminder: true,
          repeatType: repeatType ?? RepeatType.none,
          customDays: customDays,
          notificationId: newNotificationId,
        );
        await _notificationService.scheduleNoteReminder(updatedNote);
      }

      // Listeyi yeniden yükle
      await loadNotes();
    } catch (e) {
      _errorMessage = 'Not güncellenirken hata oluştu: $e';
      print('Error updating note: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Not sil (soft delete)
  Future<void> deleteNote(String noteId) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      // Hatırlatıcıyı iptal et
      final existingNote = getNoteById(noteId);
      if (existingNote?.notificationId != null) {
        await _notificationService.cancelReminder(
          existingNote!.notificationId!,
        );
      }

      await ApiClient.delete('/notes/$noteId');

      // Listeyi yeniden yükle
      await loadNotes();
    } catch (e) {
      _errorMessage = 'Not silinirken hata oluştu: $e';
      print('Error deleting note: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ID ile not bul
  NoteModel? getNoteById(String noteId) {
    try {
      return _notes.firstWhere((note) => note.id == noteId);
    } catch (e) {
      return null;
    }
  }

  // Notları ara
  List<NoteModel> searchNotes(String query) {
    if (query.isEmpty) return _notes;

    query = query.toLowerCase().trim();
    return _notes.where((note) {
      return note.title.toLowerCase().contains(query) ||
          note.content.toLowerCase().contains(query);
    }).toList();
  }

  // Hatırlatıcılı notları getir
  List<NoteModel> getNotesWithReminders() {
    return _notes.where((note) => note.hasReminder).toList();
  }

  /// Tüm hatırlatıcıları yeniden planla
  Future<void> _rescheduleAllReminders() async {
    for (final note in _notes) {
      if (note.hasReminder && note.reminderDateTime != null) {
        await _notificationService.scheduleNoteReminder(note);
      }
    }
  }

  /// Bildirim ayarlarını güncelle
  Future<void> updateNotificationSettings({
    bool? notificationsEnabled,
    bool? soundEnabled,
    String? selectedSound,
  }) async {
    await _notificationService.saveSettings(
      notificationsEnabled: notificationsEnabled,
      soundEnabled: soundEnabled,
      selectedSound: selectedSound,
    );
    notifyListeners();
  }

  // Hata mesajını temizle
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
