import '../../../core/services/api_client.dart';
import '../../../shared/models/note_model.dart';

class NotesService {
  // Tüm notları getir
  static Future<List<NoteModel>> fetchAll() async {
    final data = await ApiClient.get('/notes');
    return (data as List)
        .map((e) => NoteModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // Yeni not ekle
  static Future<String> create({
    required String title,
    required String content,
    required int colorValue,
    DateTime? reminderDateTime,
    bool hasReminder = false,
    String repeatType = RepeatType.none,
    List<int>? customDays,
    int? notificationId,
  }) async {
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
    return (data['id'] ?? '').toString();
  }

  // Not güncelle
  static Future<void> update({
    required String noteId,
    required String title,
    required String content,
    int? colorValue,
    DateTime? reminderDateTime,
    bool hasReminder = false,
    String repeatType = RepeatType.none,
    List<int>? customDays,
    int? notificationId,
  }) async {
    await ApiClient.put('/notes/$noteId', {
      'title': title,
      'content': content,
      'reminderDateTime': reminderDateTime?.toIso8601String(),
      'hasReminder': hasReminder,
      'repeatType': repeatType,
      'customDays': customDays,
      'notificationId': notificationId,
      if (colorValue != null) 'colorValue': colorValue,
    });
  }

  // Not sil (soft delete)
  static Future<void> delete(String noteId) async {
    await ApiClient.delete('/notes/$noteId');
  }
}
