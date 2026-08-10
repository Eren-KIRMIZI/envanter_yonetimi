import '../../../core/services/api_client.dart';

class UploadService {
  // Dosyaları sunucuya yükler ve dönen URL'leri verir
  static Future<List<String>> uploadFiles(
    String fieldName,
    List<Object> files, {
    List<String>? fileNames,
  }) {
    return ApiClient.uploadFiles(fieldName, files, fileNames: fileNames);
  }
}
