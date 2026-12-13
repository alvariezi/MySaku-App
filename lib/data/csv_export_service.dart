import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import '../models/finance.dart';

/// CSV serialization and local file writing. No network or cloud service.
class CsvExportService {
  const CsvExportService();

  String encodeRows(Iterable<Map<String, Object?>> rows) {
    // UTF-8 BOM makes Indonesian text easier to open in Excel.
    final out = StringBuffer('\uFEFF');
    out.write('Tanggal,Jenis,Kategori,Nominal (Rp),Catatan\r\n');
    for (final row in rows) {
      final flow = Flow.values.byName(row['flow'] as String);
      out.write([
        _cell(row['entry_date'] as String),
        _cell(flow.label),
        _cell(row['category_name'] as String, userText: true),
        (row['amount'] as int).toString(),
        _cell(row['note'] as String, userText: true),
      ].join(','));
      out.write('\r\n');
    }
    return out.toString();
  }

  String _cell(String text, {bool userText = false}) {
    // Prevent spreadsheet formula execution from user-entered text.
    if (userText &&
        (RegExp(r'^[\s\uFEFF]*[=+\-@]').hasMatch(text) ||
            RegExp(r'^[\t\r\n]').hasMatch(text))) {
      text = "'$text";
    }
    return '"${text.replaceAll('"', '""')}"';
  }

  Future<File> writeMonthlyFile({
    required Directory directory,
    required DateTime month,
    required String csv,
  }) async {
    await directory.create(recursive: true);
    final stamp = dateKey(DateTime(month.year, month.month)).substring(0, 7);
    // Create a unique directory to avoid overwriting earlier exports.
    final exportDir = await directory.createTemp('mysaku_');
    final file = File(p.join(exportDir.path, 'MySaku_$stamp.csv'));
    return file.writeAsString(csv, encoding: utf8, flush: true);
  }
}
