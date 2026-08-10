import '../../../core/providers/base_provider.dart';
import '../../../core/services/notification_service.dart';
import '../../../shared/models/note_model.dart';
import '../services/notes_service.dart';

class NotesProvider extends BaseProvider {
  final NotificationService _notificationService = NotificationService();

  List<NoteModel> _notes = [];

  // Getters
  List<NoteModel> get notes => _notes;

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
    final result = await guard(
      NotesService.fetchAll,
      fallback: 'Notlar yüklenirken hata oluştu',
    );
    if (result != null) {
      _notes = result;
      notifyListeners();

      // Tüm hatırlatıcıları yeniden planla
      await _rescheduleAllReminders();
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
    // Bildirim ID oluştur
    final notificationId = hasReminder
        ? DateTime.now().millisecondsSinceEpoch.remainder(100000)
        : null;

    final noteId = await guard(
      () => NotesService.create(
        title: title,
        content: content,
        colorValue: colorValue,
        reminderDateTime: reminderDateTime,
        hasReminder: hasReminder,
        repeatType: repeatType,
        customDays: customDays,
        notificationId: notificationId,
      ),
      rethrowError: true,
      fallback: 'Not eklenirken hata oluştu',
    );
    if (noteId == null || noteId.isEmpty) return '';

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

    await guard(
      () => NotesService.update(
        noteId: noteId,
        title: title,
        content: content,
        colorValue: colorValue,
        reminderDateTime: reminderDateTime,
        hasReminder: hasReminder ?? false,
        repeatType: repeatType ?? RepeatType.none,
        customDays: customDays,
        notificationId: newNotificationId,
      ),
      rethrowError: true,
      fallback: 'Not güncellenirken hata oluştu',
    );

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
  }

  // Not sil (soft delete)
  Future<void> deleteNote(String noteId) async {
    // Hatırlatıcıyı iptal et
    final existingNote = getNoteById(noteId);
    if (existingNote?.notificationId != null) {
      await _notificationService.cancelReminder(
        existingNote!.notificationId!,
      );
    }

    await guard(
      () => NotesService.delete(noteId),
      rethrowError: true,
      fallback: 'Not silinirken hata oluştu',
    );

    // Listeyi yeniden yükle
    await loadNotes();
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
}
