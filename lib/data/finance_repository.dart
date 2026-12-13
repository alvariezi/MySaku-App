import '../models/finance.dart';
import 'app_database.dart';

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
  @override
  Future<List<Category>> categories() async =>
      (await (await source.database).query(
        'categories',
        orderBy: 'flow, name',
      )).map(Category.fromMap).toList();
  @override
  Future<List<Entry>> entries(DateTime month) async {
    final from = dateKey(DateTime(month.year, month.month));
    final to = dateKey(DateTime(month.year, month.month + 1));
    return (await (await source.database).query(
      'entries',
      where: 'entry_date >= ? AND entry_date < ?',
      whereArgs: [from, to],
      orderBy: 'entry_date DESC, id DESC',
    )).map(Entry.fromMap).toList();
  }

  @override
  Future<void> saveCategory(Category category) async {
    if (category.name.trim().isEmpty)
      throw ArgumentError('Nama kategori wajib diisi.');
    final db = await source.database;
    await db.transaction((tx) async {
      final duplicate = await tx.query(
        'categories',
        where: 'name = ? COLLATE NOCASE AND flow = ? AND id != ?',
        whereArgs: [
          category.name.trim(),
          category.flow.name,
          category.id ?? -1,
        ],
      );
      if (duplicate.isNotEmpty)
        throw StateError('Kategori tersebut sudah ada.');
      if (category.id == null) {
        await tx.insert('categories', category.toMap());
      } else {
        final old = await tx.query(
          'categories',
          where: 'id = ?',
          whereArgs: [category.id],
        );
        if (old.isEmpty) throw StateError('Kategori tidak ditemukan.');
        if (old.first['flow'] != category.flow.name) {
          final used = await tx.query(
            'entries',
            where: 'category_id = ?',
            whereArgs: [category.id],
            limit: 1,
          );
          if (used.isNotEmpty)
            throw StateError(
              'Jenis kategori yang sudah digunakan tidak dapat diubah.',
            );
        }
        await tx.update(
          'categories',
          category.toMap(),
          where: 'id = ?',
          whereArgs: [category.id],
        );
      }
    });
  }

  @override
  Future<void> deleteCategory(int id) async {
    final db = await source.database;
    await db.transaction((tx) async {
      if ((await tx.query(
        'entries',
        where: 'category_id = ?',
        whereArgs: [id],
        limit: 1,
      )).isNotEmpty) {
        throw StateError(
          'Kategori masih digunakan. Ubah atau hapus transaksi terkait terlebih dahulu.',
        );
      }
      await tx.delete('categories', where: 'id = ?', whereArgs: [id]);
    });
  }

  @override
  Future<void> saveEntry(Entry entry) async {
    validateAmount(entry.amount);
    final db = await source.database;
    if (entry.id == null) {
      await db.insert('entries', entry.toMap());
    } else {
      await db.update(
        'entries',
        entry.toMap(),
        where: 'id = ?',
        whereArgs: [entry.id],
      );
    }
  }

  @override
  Future<void> deleteEntry(int id) async {
    await (await source.database).delete(
      'entries',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
