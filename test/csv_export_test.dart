import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/data/csv_export_service.dart';

void main() {
  const service = CsvExportService();
  Map<String, Object?> row({String name = 'Makanan', String note = 'Makan siang'}) => {
    'entry_date': '2026-12-13', 'flow': 'expense',
    'category_name': name, 'amount': 25000, 'note': note,
  };

  test('CSV kosong berisi BOM dan header', () {
    expect(service.encodeRows([]), '\uFEFFTanggal,Jenis,Kategori,Nominal (Rp),Catatan\r\n');
  });
  test('CSV menjaga koma, kutip, baris baru dan nominal numerik', () {
    final csv = service.encodeRows([row(name: 'Makan, minum', note: 'Dia bilang "enak"\nSelesai')]);
    expect(csv, contains('"2026-12-13","Pengeluaran","Makan, minum",25000,"Dia bilang ""enak""\nSelesai"\r\n'));
  });
  test('CSV menetralkan formula pada teks pengguna', () {
    final csv = service.encodeRows([row(name: '=1+1', note: '  @SUM(1,2)')]);
    expect(csv, contains('"\'=1+1"'));
    expect(csv, contains('"\'  @SUM(1,2)"'));
  });
  test('CSV disimpan sebagai file UTF-8 tanpa menimpa ekspor sebelumnya', () async {
    final dir = await Directory.systemTemp.createTemp('mysaku_test_');
    addTearDown(() async { await dir.delete(recursive: true); });
    final month = DateTime(2026, 12);
    final csv = service.encodeRows([row()]);
    final a = await service.writeMonthlyFile(directory: dir, month: month, csv: csv);
    final b = await service.writeMonthlyFile(directory: dir, month: month, csv: csv);
    expect(a.path, endsWith('MySaku_2026-12.csv'));
    expect(a.path, isNot(b.path));
    final bytes = await a.readAsBytes();
    expect(bytes.take(3).toList(), [0xEF, 0xBB, 0xBF]);
    expect(await a.readAsString(), contains('Makan siang'));
  });
}
