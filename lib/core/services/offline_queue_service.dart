import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';

/// Testlerde ağ katmanını taklit eden taşıyıcı.
/// 2xx varsayılır; hata [ApiException] veya başka bir exception fırlatılabilir.
typedef OfflineTransport = Future<void> Function(OfflineOperation op);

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

  /// Backend'e gönderilecek gövde: idempotency için `clientOpId` eklenir.
  /// Böylece kuyruk retry'ları ve çoklu cihaz tekrarı sunucuda çift etki
  /// yaratmaz (satış/veresiye/ödeme uçları `clientOpId` tanır).
  Map<String, dynamic>? get requestBody {
    if (method == 'DELETE' || body == null) return body;
    return {...body!, 'clientOpId': id};
  }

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
  static final Random _random = Random();

  /// Yeni, benzersiz bir istemci işlem kimliği üretir (idempotency anahtarı).
  /// Kullanıcı bir satış/veresiye/ödeme onayladığında bir kez üretilir ve
  /// hem online istek hem de (ağ hatasında) kuyruk retry'ı aynı anahtarı
  /// taşır; böylece sunucu çift etki yaratmaz.
  static String newOperationId() {
    final now = DateTime.now();
    return '${now.microsecondsSinceEpoch}_${now.millisecond}_'
        '${_random.nextInt(1 << 32)}';
  }

  /// Kuyruk degistikce UI'a bildirim verir (bekleyen islem sayaci).
  static final ValueNotifier<int> pendingNotifier = ValueNotifier<int>(0);

  static Future<void> _refreshPendingNotifier() async {
    pendingNotifier.value = await pendingCount();
  }

  /// Test enjeksiyonu: ayarlanırsa gerçek HTTP yerine bu kullanılır.
  @visibleForTesting
  static OfflineTransport? debugTransport;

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

  /// Bekleyen işlem listesi (test ve hata ayıklama için).
  @visibleForTesting
  static Future<List<OfflineOperation>> pending() => _load();

  /// Bir mutasyon işlemini kuyruğa ekler.
  /// Aynı method+path+gövde zaten kuyrukta bekliyorsa ikincisi eklenmez
  /// (çift dokunuş/otomatik retry çoğaltmasını önler).
  /// Gövdede `clientOpId` varsa işlem kimliği olarak korunur (online deneme
  /// sunucuda işlenmiş ama yanıt kaybolmuşsa, kuyruk oynatımı aynı anahtarla
  /// dedupe eder); kalıcı gövdeye ise yazılmaz.
  static Future<void> enqueue({
    required String method,
    required String path,
    Map<String, dynamic>? body,
    String? id,
  }) async {
    final ops = await _load();
    final bodyOpId = body?['clientOpId']?.toString();
    Map<String, dynamic>? cleanBody;
    if (body != null) {
      cleanBody = Map<String, dynamic>.from(body);
      cleanBody.remove('clientOpId');
    }
    final existing = ops.any((o) {
      if (o.method != method || o.path != path) return false;
      if (jsonEncode(o.body ?? {}) != jsonEncode(cleanBody ?? {})) return false;
      // clientOpId'li işlemlerde kimlik anahtarı da eşleşmeli; farklı anahtar
      // (örn. kullanıcının aynı içerikle ikinci satışı) ayrı işlemdir.
      if (bodyOpId != null && bodyOpId.isNotEmpty) return o.id == bodyOpId;
      return true;
    });
    if (existing) return;

    final opId = id ??
        (bodyOpId != null && bodyOpId.isNotEmpty ? bodyOpId : newOperationId());

    ops.add(OfflineOperation(
      id: opId,
      method: method,
      path: path,
      body: cleanBody,
      createdAt: DateTime.now(),
    ));
    await _save(ops);
    await _refreshPendingNotifier();
  }

  /// Tek bir işlemi backend'e gönderir (test enjeksiyonu destekli).
  static Future<void> _send(OfflineOperation op) async {
    final transport = debugTransport;
    if (transport != null) return transport(op);

    switch (op.method) {
      case 'POST':
        await ApiClient.postRaw(op.path, op.requestBody);
        break;
      case 'PUT':
        await ApiClient.putRaw(op.path, op.requestBody);
        break;
      case 'DELETE':
        await ApiClient.deleteRaw(op.path);
        break;
      default:
        throw UnsupportedError('Tanınmayan method: ${op.method}');
    }
  }

  /// Kuyruktaki işlemleri sırayla backend'e gönderir.
  /// - 2xx  -> kuyruktan düşer
  /// - 4xx  -> kalıcı hata, kuyruktan düşer
  /// - 5xx/401/ağ hatası -> kuyrukta kalır, oynamaya devam edilmez
  static Future<void> flush() async {
    if (_flushing) return;
    _flushing = true;
    try {
      final ops = await _load();
      final remaining = <OfflineOperation>[];

      for (var i = 0; i < ops.length; i++) {
        final op = ops[i];
        try {
          await _send(op);
        } on ApiException catch (e) {
          if (e.statusCode == 401 || e.statusCode >= 500) {
            // İşlenmemiş işlemler de kuyrukta kalmalı; aksi halde kaybolur.
            remaining.add(op);
            remaining.addAll(ops.sublist(i + 1));
            break;
          }
          // Diğer 4xx kalıcı hatadır; işlem atlanır.
        } catch (_) {
          // Ağ hatası; bu ve işlenmemiş işlemler kuyrukta kalır.
          remaining.add(op);
          remaining.addAll(ops.sublist(i + 1));
          break;
        }
      }

      await _save(remaining);
      await _refreshPendingNotifier();
    } finally {
      _flushing = false;
    }
  }
}
