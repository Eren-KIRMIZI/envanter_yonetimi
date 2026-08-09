/// Tekrar türleri için enum benzeri sabitler
class RepeatType {
  static const String none = 'none'; // Tek seferlik
  static const String daily = 'daily'; // Her gün
  static const String weekly = 'weekly'; // Her hafta
  static const String monthly = 'monthly'; // Her ay
  static const String custom = 'custom'; // Özel günler

  static String getDisplayName(String type) {
    switch (type) {
      case none:
        return 'Tek Seferlik';
      case daily:
        return 'Her Gün';
      case weekly:
        return 'Her Hafta';
      case monthly:
        return 'Her Ay';
      case custom:
        return 'Özel Günler';
      default:
        return 'Tek Seferlik';
    }
  }
}

class NoteModel {
  final String id;
  final String title;
  final String content;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final int colorValue; // Color.value olarak saklanır
  final String createdBy;
  final bool isActive;

  // Hatırlatıcı alanları
  final DateTime? reminderDateTime; // Hatırlatıcı zamanı
  final bool hasReminder; // Hatırlatıcı var mı?
  final String repeatType; // 'none', 'daily', 'weekly', 'monthly', 'custom'
  final List<int>? customDays; // Özel günler (1-31 arası)
  final int? notificationId; // Bildirim ID (iptal için)

  NoteModel({
    required this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    this.updatedAt,
    required this.colorValue,
    required this.createdBy,
    this.isActive = true,
    this.reminderDateTime,
    this.hasReminder = false,
    this.repeatType = RepeatType.none,
    this.customDays,
    this.notificationId,
  });

  factory NoteModel.fromJson(Map<String, dynamic> json) {
    return NoteModel(
      id: (json['id'] ?? '').toString(),
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'].toString())
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'].toString())
          : null,
      colorValue: json['colorValue'] ?? 0xFF2196F3,
      createdBy: (json['createdBy'] ?? '').toString(),
      isActive: json['isActive'] ?? true,
      reminderDateTime: json['reminderDateTime'] != null
          ? DateTime.parse(json['reminderDateTime'].toString())
          : null,
      hasReminder: json['hasReminder'] ?? false,
      repeatType: json['repeatType'] ?? RepeatType.none,
      customDays: json['customDays'] != null
          ? List<int>.from(json['customDays'])
          : null,
      notificationId: json['notificationId'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'content': content,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'colorValue': colorValue,
      'createdBy': createdBy,
      'isActive': isActive,
      'reminderDateTime': reminderDateTime?.toIso8601String(),
      'hasReminder': hasReminder,
      'repeatType': repeatType,
      'customDays': customDays,
      'notificationId': notificationId,
    };
  }

  NoteModel copyWith({
    String? id,
    String? title,
    String? content,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? colorValue,
    String? createdBy,
    bool? isActive,
    DateTime? reminderDateTime,
    bool? hasReminder,
    String? repeatType,
    List<int>? customDays,
    int? notificationId,
  }) {
    return NoteModel(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      colorValue: colorValue ?? this.colorValue,
      createdBy: createdBy ?? this.createdBy,
      isActive: isActive ?? this.isActive,
      reminderDateTime: reminderDateTime ?? this.reminderDateTime,
      hasReminder: hasReminder ?? this.hasReminder,
      repeatType: repeatType ?? this.repeatType,
      customDays: customDays ?? this.customDays,
      notificationId: notificationId ?? this.notificationId,
    );
  }

  /// Sonraki hatırlatıcı zamanını hesapla (tekrar için)
  DateTime? getNextReminderTime() {
    if (!hasReminder || reminderDateTime == null) return null;

    final now = DateTime.now();

    switch (repeatType) {
      case RepeatType.none:
        return reminderDateTime!.isAfter(now) ? reminderDateTime : null;

      case RepeatType.daily:
        var next = reminderDateTime!;
        while (next.isBefore(now)) {
          next = next.add(const Duration(days: 1));
        }
        return next;

      case RepeatType.weekly:
        var next = reminderDateTime!;
        while (next.isBefore(now)) {
          next = next.add(const Duration(days: 7));
        }
        return next;

      case RepeatType.monthly:
        var next = reminderDateTime!;
        while (next.isBefore(now)) {
          next = DateTime(
            next.year,
            next.month + 1,
            next.day,
            next.hour,
            next.minute,
          );
        }
        return next;

      case RepeatType.custom:
        if (customDays == null || customDays!.isEmpty) return null;
        // Ayın özel günlerinden bir sonrakini bul
        final currentDay = now.day;
        final sortedDays = List<int>.from(customDays!)..sort();

        // Bu ayda kalan günleri kontrol et
        for (final day in sortedDays) {
          if (day > currentDay ||
              (day == currentDay &&
                  now.isBefore(
                    DateTime(
                      now.year,
                      now.month,
                      day,
                      reminderDateTime!.hour,
                      reminderDateTime!.minute,
                    ),
                  ))) {
            return DateTime(
              now.year,
              now.month,
              day,
              reminderDateTime!.hour,
              reminderDateTime!.minute,
            );
          }
        }
        // Bu ayda kalan gün yoksa gelecek ayın ilk gününü döndür
        final nextMonth = now.month == 12 ? 1 : now.month + 1;
        final nextYear = now.month == 12 ? now.year + 1 : now.year;
        return DateTime(
          nextYear,
          nextMonth,
          sortedDays.first,
          reminderDateTime!.hour,
          reminderDateTime!.minute,
        );

      default:
        return reminderDateTime;
    }
  }
}
