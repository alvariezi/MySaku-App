import 'dart:io';
import '../models/finance.dart';
import 'app_database.dart';
import 'csv_export_service.dart';

// Existing interface intentionally unchanged: ViewModel and memory tests
// continue to work without edits.
abstract class FinanceRepository {
  Future<List<Category>> categories();
  Future<List<Entry>> entries(DateTime month);
  Future<void> saveCategory(Category category);
  Future<void> deleteCategory(int id);
  Future<void> saveEntry(Entry entry);
  Future<void> deleteEntry(int id);
}

class SqliteFinanceRepository implements FinanceRepository {
  final AppDatabase source;
  SqliteFinanceRepository(this.source);

  List<String> _monthBounds(DateTime month) => [
    dateKey(DateTime(month.year, month.month)),
    dateKey(DateTime(month.year, month.month + 1)),
  ];

  void _validateId(int id, String field) {
    if (id <= 0) throw ArgumentError('$field tidak valid.');
  }

  @override
  Future<List<Category>> categories() async =>
      (await (await source.database).query('categories', orderBy: 'flow, name'))
          .map(Category.fromMap).toList();

  @override
  Future<List<Entry>> entries(DateTime month) async {
    final db = await source.database;
    // Keep the indexed date range (no strftime on the indexed column).
    return (await db.query(
      'entries',
      where: 'entry_date >= ? AND entry_date < ?',
      whereArgs: _monthBounds(month),
      orderBy: 'entry_date DESC, id DESC',
    )).map(Entry.fromMap).toList();
  }

  @override
  Future<void> saveCategory(Category category) async {
    if (category.name.trim().isEmpty) {
      throw ArgumentError('Nama kategori wajib diisi.');
    }
    if (category.id != null) _validateId(category.id!, 'ID kategori');
    final db = await source.database;
    await db.transaction((tx) async {
      final duplicate = await tx.query(
        'categories', columns: ['id'],
        where: 'name = ? COLLATE NOCASE AND flow = ? AND id != ?',
        whereArgs: [category.name.trim(), category.flow.name, category.id ?? -1],
        limit: 1,
      );
      if (duplicate.isNotEmpty) throw StateError('Kategori tersebut sudah ada.');
      if (category.id == null) {
        await tx.insert('categories', category.toMap());
      } else {
        final old = await tx.query('categories', columns: ['flow'],
          where: 'id = ?', whereArgs: [category.id], limit: 1);
        if (old.isEmpty) throw StateError('Kategori tidak ditemukan.');
        if (old.first['flow'] != category.flow.name) {
          final used = await tx.query('entries', columns: ['id'],
            where: 'category_id = ?', whereArgs: [category.id], limit: 1);
          if (used.isNotEmpty) {
            throw StateError('Jenis kategori yang sudah digunakan tidak dapat diubah.');
          }
        }
        await tx.update('categories', category.toMap(),
          where: 'id = ?', whereArgs: [category.id]);
      }
    });
  }

  @override
  Future<void> deleteCategory(int id) async {
    _validateId(id, 'ID kategori');
    final db = await source.database;
    await db.transaction((tx) async {
      final used = await tx.query('entries', columns: ['id'],
        where: 'category_id = ?', whereArgs: [id], limit: 1);
      if (used.isNotEmpty) {
        throw StateError('Kategori masih digunakan. Ubah atau hapus transaksi terkait terlebih dahulu.');
      }
      final affected = await tx.delete('categories', where: 'id = ?', whereArgs: [id]);
      if (affected == 0) throw StateError('Kategori tidak ditemukan.');
    });
  }

  @override
  Future<void> saveEntry(Entry entry) async {
    validateAmount(entry.amount);
    _validateId(entry.categoryId, 'ID kategori');
    if (entry.id != null) _validateId(entry.id!, 'ID transaksi');
    if (entry.date.year < 1900 || entry.date.year > 2200) {
      throw ArgumentError('Tanggal transaksi harus berada pada tahun 1900–2200.');
    }
    final db = await source.database;
    // Validate and write within the same SQLite transaction.
    await db.transaction((tx) async {
      final category = await tx.query('categories', columns: ['id'],
        where: 'id = ?', whereArgs: [entry.categoryId], limit: 1);
      if (category.isEmpty) throw StateError('Kategori tidak ditemukan.');
      if (entry.id == null) {
        await tx.insert('entries', entry.toMap());
      } else {
        final affected = await tx.update('entries', entry.toMap(),
          where: 'id = ?', whereArgs: [entry.id]);
        if (affected == 0) throw StateError('Transaksi tidak ditemukan.');
      }
    });
  }

  @override
  Future<void> deleteEntry(int id) async {
    _validateId(id, 'ID transaksi');
    final db = await source.database;
    final affected = await db.delete('entries', where: 'id = ?', whereArgs: [id]);
    if (affected == 0) throw StateError('Transaksi tidak ditemukan.');
  }

  /// All transactions in the selected month, independent of UI search/filter.
  /// One JOIN reads category names and entries in the same SQL statement.
  Future<String> monthlyCsv(DateTime month) async {
    final db = await source.database;
    final rows = await db.rawQuery('''
      SELECT e.entry_date, c.flow, c.name AS category_name, e.amount, e.note
      FROM entries AS e
      INNER JOIN categories AS c ON c.id = e.category_id
      WHERE e.entry_date >= ? AND e.entry_date < ?
      ORDER BY e.entry_date DESC, e.id DESC
    ''', _monthBounds(month));
    return const CsvExportService().encodeRows(rows);
  }

  Future<File> exportMonthlyCsv(DateTime month, {required Directory directory}) async {
    final csv = await monthlyCsv(month);
    return const CsvExportService().writeMonthlyFile(
      directory: directory, month: month, csv: csv,
    );
  }
}
