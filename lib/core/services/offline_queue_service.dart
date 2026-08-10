import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';

/// Çevrimdışıyken yapılan mutasyon işlemlerini (satış, stok, veresiye, ...)
/// kalıcı olarak kuyruğa alır ve bağlantı geri gelince backend'e oynatır.
class OfflineOperation {
  final String id;
  final String method; // POST | PUT | DELETE
  final String path;
  final Map<String, dynamic>? body;
  final DateTime createdAt;

  const OfflineOperation({
    required this.id,
    required this.method,
    required this.path,
    this.body,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'method': method,
        'path': path,
        'body': body,
        'createdAt': createdAt.toIso8601String(),
      };

  factory OfflineOperation.fromJson(Map<String, dynamic> json) =>
      OfflineOperation(
        id: json['id'] as String,
        method: json['method'] as String,
        path: json['path'] as String,
        body: json['body'] as Map<String, dynamic>?,
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
            DateTime.now(),
      );
}

class OfflineQueueService {
  OfflineQueueService._();

  static const String _key = 'offline_queue';
  static bool _flushing = false;

  static Future<List<OfflineOperation>> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => OfflineOperation.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _save(List<OfflineOperation> ops) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode(ops.map((e) => e.toJson()).toList()));
  }

  /// Bekleyen işlem sayısı.
  static Future<int> pendingCount() async => (await _load()).length;

  /// Bir mutasyon işlemini kuyruğa ekler.
  static Future<void> enqueue({
    required String method,
    required String path,
    Map<String, dynamic>? body,
  }) async {
    final ops = await _load();
    ops.add(OfflineOperation(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      method: method,
      path: path,
      body: body,
      createdAt: DateTime.now(),
    ));
    await _save(ops);
  }

  /// Kuyruktaki işlemleri sırayla backend'e gönderir.
  /// - 2xx  -> kuyruktan düşer
  /// - 4xx  -> kalıcı hata, kuyruktan düşer
  /// - 5xx/401/ağ hatası -> kuyrukta kalır, oynamaya devam edilmez
  static Future<void> flush() async {
    if (_flushing) return;
    _flushing = true;
    try {
      var ops = await _load();
      final remaining = <OfflineOperation>[];

      for (final op in ops) {
        try {
          switch (op.method) {
            case 'POST':
              await ApiClient.postRaw(op.path, op.body);
              break;
            case 'PUT':
              await ApiClient.putRaw(op.path, op.body);
              break;
            case 'DELETE':
              await ApiClient.deleteRaw(op.path);
              break;
            default:
              // Tanınmayan method: veri kaybını önlemek için kuyrukta tut.
              remaining.add(op);
              break;
          }
        } on ApiException catch (e) {
          if (e.statusCode == 401 || e.statusCode >= 500) {
            remaining.add(op);
            break;
          }
          // Diğer 4xx kalıcı hatadır; işlem atlanır.
        } catch (_) {
          // Ağ hatası; işlem kuyrukta kalır.
          remaining.add(op);
          break;
        }
      }

      await _save(remaining);
    } finally {
      _flushing = false;
    }
  }
}
