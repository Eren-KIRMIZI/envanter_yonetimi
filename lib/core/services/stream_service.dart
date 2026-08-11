import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stokya/core/services/api_client.dart';

class StreamService {
  static final StreamService _instance = StreamService._internal();
  factory StreamService() => _instance;
  
  StreamSubscription? _subscription;
  http.Client? _httpClient;
  bool _isConnected = false;
  
  final _updateController = StreamController<void>.broadcast();
  Stream<void> get onUpdate => _updateController.stream;

  StreamService._internal();

  void connect() async {
    if (_isConnected) return;
    
    _disconnect();
    
    _httpClient = http.Client();
    final request = http.Request('GET', Uri.parse('${ApiClient.baseUrl}/stream'));
    
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    } else {
      return; // Token yoksa bağlanma
    }

    try {
      final response = await _httpClient!.send(request);
      _isConnected = true;
      
      _subscription = response.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(
        (String line) {
          if (line.startsWith('data: ')) {
            final dataString = line.substring(6);
            try {
              final data = jsonDecode(dataString);
              if (data['type'] == 'invalidate') {
                _updateController.add(null);
              }
            } catch (_) {}
          }
        },
        onError: (error) {
          _isConnected = false;
          Future.delayed(const Duration(seconds: 5), connect);
        },
        cancelOnError: true,
        onDone: () {
          _isConnected = false;
          Future.delayed(const Duration(seconds: 5), connect);
        },
      );
    } catch (e) {
      _isConnected = false;
      Future.delayed(const Duration(seconds: 5), connect);
    }
  }

  void _disconnect() {
    _isConnected = false;
    _subscription?.cancel();
    _subscription = null;
    _httpClient?.close();
    _httpClient = null;
  }

  void disconnect() {
    _disconnect();
  }

  void dispose() {
    _disconnect();
    _updateController.close();
  }
}
