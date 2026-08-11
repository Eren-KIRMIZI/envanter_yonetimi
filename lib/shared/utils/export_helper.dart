import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';

class ExportHelper {
  static Future<String?> exportToPdf({
    required String title,
    required List<List<String>> headers,
    required List<List<String>> data,
  }) async {
    if (kIsWeb) return null; // Web desteği için url_launcher gerekir, şimdilik atla

    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Text(title, style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
            ),
            pw.SizedBox(height: 20),
            pw.TableHelper.fromTextArray(
              headers: headers.first,
              data: data,
              border: pw.TableBorder.all(width: 1, color: PdfColors.grey300),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
              cellHeight: 30,
              cellAlignments: {
                for (var i = 0; i < headers.first.length; i++) i: pw.Alignment.centerLeft,
              },
            ),
          ];
        },
      ),
    );

    try {
      final dir = await getApplicationDocumentsDirectory();
      final dateStr = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final safeTitle = title.replaceAll(' ', '_').toLowerCase();
      final file = File('${dir.path}/${safeTitle}_$dateStr.pdf');
      
      await file.writeAsBytes(await pdf.save());
      return file.path;
    } catch (e) {
      return null;
    }
  }

  static Future<String?> exportToExcel({
    required String title,
    required List<String> headers,
    required List<List<String>> data,
  }) async {
    if (kIsWeb) return null;

    var excel = Excel.createExcel();
    Sheet sheetObject = excel['Sheet1'];

    // Header ekle
    for (var i = 0; i < headers.length; i++) {
      var cell = sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.grey200,
      );
    }

    // Verileri ekle
    for (var rowIdx = 0; rowIdx < data.length; rowIdx++) {
      for (var colIdx = 0; colIdx < data[rowIdx].length; colIdx++) {
        var cell = sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: colIdx, rowIndex: rowIdx + 1));
        cell.value = TextCellValue(data[rowIdx][colIdx]);
      }
    }

    try {
      final dir = await getApplicationDocumentsDirectory();
      final dateStr = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final safeTitle = title.replaceAll(' ', '_').toLowerCase();
      final file = File('${dir.path}/${safeTitle}_$dateStr.xlsx');
      
      final fileBytes = excel.save();
      if (fileBytes != null) {
        await file.writeAsBytes(fileBytes);
        return file.path;
      }
    } catch (e) {
      return null;
    }
    return null;
  }
}
