import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import 'offline_queue_service.dart';
import 'mock_api.dart';
import '../errors/app_exception.dart';

// Eski import'lar (provider/servis) bu dosyadan exception siniflarini
// gorebilsin diye yeniden ihrac edilir.
export '../errors/app_exception.dart';

/// REST API istemcisi.
/// Tüm HTTP çağrıları bu sınıf üzerinden yapılır; JWT token
/// [setToken]/[clearToken] ile yönetilir.
class ApiClient {
  ApiClient._();

  static const String _defaultBaseUrl = 'http://localhost:3000/api';

  /// --dart-define=API_URL=... ile farklı adres verilebilir.
  static const String baseUrl = String.fromEnvironment('API_URL',
      defaultValue: _defaultBaseUrl);

  /// --dart-define=MOCK_DATA=true ile gerçek sunucuya istek atılmaz;
  /// tüm uçlar [MockApi] üzerinden dolu, gerçekçi veri döndürür.
  static const bool mockEnabled = bool.fromEnvironment('MOCK_DATA');

  static String? _token;
  static String? _baseUploadUrl;

  /// 401 alındığında token yenilemek için çağrılacak callback
  static Future<bool> Function()? onTokenRefresh;

  static bool get hasToken => _token != null;

  static void setToken(String? token) => _token = token;

  static void setBaseUploadUrl(String url) => _baseUploadUrl = url;

  static Uri _uri(String path) {
    final base = path.startsWith('http') ? path : '$baseUrl$path';
    return Uri.parse(base);
  }

  static Map<String, String> _headers({bool json = true}) {
    final headers = <String, String>{};
    if (json) headers['Content-Type'] = 'application/json';
    if (_token != null) headers['Authorization'] = 'Bearer $_token';
    return headers;
  }

  static void _checkStatus(http.Response resp) {
    final apiError = tryParseApiError(resp.statusCode, resp.body);
    if (apiError != null) throw apiError;
  }

  /// HTTP yanıtını [ApiException]'a çevirir (saf; birim test edilebilir).
  /// 2xx dışı durumlar için null döner.
  @visibleForTesting
  static ApiException? tryParseApiError(int statusCode, String body) {
    if (statusCode >= 200 && statusCode < 300) return null;
    String message = 'İstek başarısız ($statusCode)';
    String? code;
    try {
      final parsed = jsonDecode(body);
      if (parsed is Map) {
        final err = parsed['error'];
        if (err is String) {
          // Eski format: { error: 'mesaj' }
          message = err;
        } else if (err is Map) {
          // Standardize format: { error: { code, message, fieldErrors? } }
          message = err['message']?.toString() ?? message;
          code = err['code']?.toString();
        }
      }
    } catch (_) {}
    return ApiException(statusCode, message, code: code);
  }

  /// Bağlantı/timeout kaynaklı hata mı? (sunucu yanıtı yok)
  static bool _isNetworkError(Object e) =>
      e is http.ClientException || e is TimeoutException;

  static Future<dynamic> get(String path) async {
    if (mockEnabled) return MockApi.handle('GET', path, null);
    try {
      var resp = await http.get(_uri(path), headers: _headers());
      if (resp.statusCode == 401 && onTokenRefresh != null) {
        final refreshed = await onTokenRefresh!();
        if (refreshed) {
          resp = await http.get(_uri(path), headers: _headers());
        }
      }
      _checkStatus(resp);
      return resp.body.isEmpty ? null : jsonDecode(resp.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      if (_isNetworkError(e)) {
        throw NetworkException(
            'Bağlantı kurulamadı. İnternet bağlantınızı kontrol edin.');
      }
      rethrow;
    }
  }

  static Future<dynamic> post(String path, [Map<String, dynamic>? body]) async {
    if (mockEnabled) return MockApi.handle('POST', path, body);
    try {
      return await postRaw(path, body);
    } on ApiException {
      rethrow;
    } catch (e) {
      // Sadece ağ hatası kuyruğa alınır; parse vb. hatalar olduğu gibi fırlar.
      if (!_isNetworkError(e)) rethrow;
      if (!path.startsWith('/auth/')) {
        await OfflineQueueService.enqueue(method: 'POST', path: path, body: body);
      }
      throw const OfflineQueueException(
          'Bağlantı kurulamadı. İşlem kuyruğa alındı, çevrimiçi olunca senkronize edilecek.');
    }
  }

  static Future<dynamic> put(String path, [Map<String, dynamic>? body]) async {
    if (mockEnabled) return MockApi.handle('PUT', path, body);
    try {
      return await putRaw(path, body);
    } on ApiException {
      rethrow;
    } catch (e) {
      if (!_isNetworkError(e)) rethrow;
      if (!path.startsWith('/auth/')) {
        await OfflineQueueService.enqueue(method: 'PUT', path: path, body: body);
      }
      throw const OfflineQueueException(
          'Bağlantı kurulamadı. İşlem kuyruğa alındı, çevrimiçi olunca senkronize edilecek.');
    }
  }

  static Future<dynamic> delete(String path) async {
    if (mockEnabled) return MockApi.handle('DELETE', path, null);
    try {
      return await deleteRaw(path);
    } on ApiException {
      rethrow;
    } catch (e) {
      if (!_isNetworkError(e)) rethrow;
      if (!path.startsWith('/auth/')) {
        await OfflineQueueService.enqueue(method: 'DELETE', path: path, body: null);
      }
      throw const OfflineQueueException(
          'Bağlantı kurulamadı. İşlem kuyruğa alındı, çevrimiçi olunca senkronize edilecek.');
    }
  }

  /// Kuyruk oynatımı için ham istekler (ağ hatasında kuyruğa ekleme yapmaz).
  static Future<dynamic> postRaw(
      String path, [Map<String, dynamic>? body]) async {
    if (mockEnabled) return MockApi.handle('POST', path, body);
    var resp = await http.post(
      _uri(path),
      headers: _headers(),
      body: body == null ? null : jsonEncode(body),
    );
    if (resp.statusCode == 401 && onTokenRefresh != null && !path.startsWith('/auth/')) {
      final refreshed = await onTokenRefresh!();
      if (refreshed) {
        resp = await http.post(
          _uri(path),
          headers: _headers(),
          body: body == null ? null : jsonEncode(body),
        );
      }
    }
    _checkStatus(resp);
    return resp.body.isEmpty ? null : jsonDecode(resp.body);
  }

  static Future<dynamic> putRaw(String path, [Map<String, dynamic>? body]) async {
    if (mockEnabled) return MockApi.handle('PUT', path, body);
    var resp = await http.put(
      _uri(path),
      headers: _headers(),
      body: body == null ? null : jsonEncode(body),
    );
    if (resp.statusCode == 401 && onTokenRefresh != null && !path.startsWith('/auth/')) {
      final refreshed = await onTokenRefresh!();
      if (refreshed) {
        resp = await http.put(
          _uri(path),
          headers: _headers(),
          body: body == null ? null : jsonEncode(body),
        );
      }
    }
    _checkStatus(resp);
    return resp.body.isEmpty ? null : jsonDecode(resp.body);
  }

  static Future<dynamic> deleteRaw(String path) async {
    if (mockEnabled) return MockApi.handle('DELETE', path, null);
    var resp = await http.delete(_uri(path), headers: _headers());
    if (resp.statusCode == 401 && onTokenRefresh != null && !path.startsWith('/auth/')) {
      final refreshed = await onTokenRefresh!();
      if (refreshed) {
        resp = await http.delete(_uri(path), headers: _headers());
      }
    }
    _checkStatus(resp);
    return resp.body.isEmpty ? null : jsonDecode(resp.body);
  }

  /// Dosya(ları) yükler ve dönen URL'leri verir.
  static Future<List<String>> uploadFiles(
    String fieldName,
    List<Object> files, {
    List<String>? fileNames,
  }) async {
    if (mockEnabled) {
      final result = await MockApi.handle('POST', '/upload/many', null);
      return (result['urls'] as List).map((u) => u.toString()).toList();
    }
    try {
      final request = http.MultipartRequest('POST', _uri('/upload/many'));
      request.headers['Authorization'] =
          _token != null ? 'Bearer $_token' : '';
      for (int i = 0; i < files.length; i++) {
        final file = files[i];
        final name = (fileNames != null && i < fileNames.length)
            ? fileNames[i]
            : 'file_$i.jpg';
        if (kIsWeb) {
          final bytes = file as Uint8List;
          request.files.add(http.MultipartFile.fromBytes(
            fieldName,
            bytes,
            filename: name,
            contentType: MediaType('image', 'jpeg'),
          ));
        } else {
          final path = (file as File).path;
          request.files.add(await http.MultipartFile.fromPath(fieldName, path));
        }
      }
      final streamed = await request.send();
      final resp = await http.Response.fromStream(streamed);
      _checkStatus(resp);
      final body = jsonDecode(resp.body) as Map<String, dynamic>;
      return List<String>.from(body['urls'] ?? []);
    } on ApiException {
      rethrow;
    } catch (e) {
      if (_isNetworkError(e)) {
        throw NetworkException(
            'Bağlantı kurulamadı. Dosya yüklenemedi. İnternet bağlantınızı kontrol edin.');
      }
      rethrow;
    }
  }

  static String resolveUrl(String url) {
    if (url.isEmpty) return url;
    if (url.startsWith('http')) return url;
    if (_baseUploadUrl != null && _baseUploadUrl!.isNotEmpty) {
      return '$_baseUploadUrl$url';
    }
    return '$baseUrl$url'.replaceFirst('/api', '');
  }

  static String stripBaseUrl(String url) {
    if (url.startsWith('http') == false) return url;
    final origin = baseUrl.replaceFirst('/api', '');
    return url.startsWith(origin) ? url.substring(origin.length) : url;
  }
}
