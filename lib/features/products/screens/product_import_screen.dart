import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:stokya/core/theme/app_theme.dart';
import 'package:stokya/shared/providers/app_provider.dart';
import 'package:stokya/core/services/api_client.dart';

class ProductImportScreen extends StatefulWidget {
  const ProductImportScreen({super.key});

  @override
  State<ProductImportScreen> createState() => _ProductImportScreenState();
}

class _ProductImportScreenState extends State<ProductImportScreen> {
  final TextEditingController _jsonController = TextEditingController();
  bool _isImporting = false;

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppTheme.errorColor),
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(message), backgroundColor: AppTheme.successColor),
    );
  }

  Future<void> _importData() async {
    final text = _jsonController.text.trim();
    if (text.isEmpty) {
      _showError('Lütfen import edilecek JSON verisini yapıştırın.');
      return;
    }

    List<dynamic> products;
    try {
      final parsed = jsonDecode(text);
      if (parsed is! List) {
        throw const FormatException('JSON verisi bir dizi (array) olmalıdır.');
      }
      products = parsed;
    } catch (e) {
      _showError('Geçersiz JSON formatı: ${e.toString()}');
      return;
    }

    if (products.isEmpty) {
      _showError('Liste boş.');
      return;
    }

    setState(() => _isImporting = true);

    try {
      final response = await ApiClient.post(
        '/products/import',
        {'products': products},
      ) as Map<String, dynamic>;

      if (mounted) {
        _showSuccess(
            '${response['count']} adet ürün başarıyla içe aktarıldı.');
        context.read<AppProvider>().syncNow();
        Navigator.pop(context, true);
      }
    } catch (e) {
      _showError('İçe aktarma sırasında hata: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() => _isImporting = false);
      }
    }
  }

  @override
  void dispose() {
    _jsonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Toplu Ürün İçe Aktar'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Aşağıdaki alana ürünlerinizi JSON formatında yapıştırın.',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Örnek Format:\n'
              '[\n'
              '  {\n'
              '    "name": "Çimento",\n'
              '    "price": 150,\n'
              '    "purchasePrice": 120,\n'
              '    "stock": 50,\n'
              '    "category": "İnşaat"\n'
              '  }\n'
              ']',
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: TextField(
                controller: _jsonController,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                decoration: const InputDecoration(
                  hintText: '[ { "name": "..." } ]',
                  border: OutlineInputBorder(),
                  filled: true,
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _isImporting ? null : _importData,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isImporting
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('İçe Aktar'),
            ),
          ],
        ),
      ),
    );
  }
}
