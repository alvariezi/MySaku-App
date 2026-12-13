import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show ChangeNotifier;
import '../data/finance_repository.dart';
import '../models/finance.dart';

/// Ordering applies only to the visible list, not the monthly summary.
enum EntrySort { newest, oldest, highestAmount, lowestAmount }

class FinanceViewModel extends ChangeNotifier {
  final FinanceRepository repository;

  FinanceViewModel(this.repository, {DateTime? initialMonth})
    : month = initialMonth ?? DateTime.now();

  DateTime month;
  List<Category> categories = [];
  List<Entry> entries = [];
  bool loading = false;
  String? error;
  String search = '';
  Flow? filter;

  DateTime? _rangeStart;
  DateTime? _rangeEnd;
  EntrySort _sort = EntrySort.newest;

  DateTime? get rangeStart => _rangeStart;
  DateTime? get rangeEnd => _rangeEnd;
  EntrySort get sort => _sort;

  DateTime get monthStart => DateTime(month.year, month.month);
  DateTime get monthEnd => DateTime(month.year, month.month + 1, 0);

  static DateTime _day(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  Category? categoryFor(int id) {
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  // ==================================================
  // RINGKASAN KEUANGAN
  // ==================================================

  int total(Flow flow) => entries
      .where((e) => categoryFor(e.categoryId)?.flow == flow)
      .fold<int>(0, (sum, e) => sum + e.amount);

  int get income => total(Flow.income);
  int get expense => total(Flow.expense);
  int get balance => income - expense;

  // ==================================================
  // PENCARIAN, FILTER DAN SORTING
  // ==================================================

  List<Entry> get visibleEntries {
    final q = search.trim().toLowerCase();

    final result =
        entries.where((e) {
          final c = categoryFor(e.categoryId);
          final day = _day(e.date);

          if (filter != null && c?.flow != filter) return false;

          if (_rangeStart != null && day.isBefore(_rangeStart!)) {
            return false;
          }

          if (_rangeEnd != null && day.isAfter(_rangeEnd!)) {
            return false;
          }

          return '${e.note} ${c?.name ?? ''} ${e.amount}'
              .toLowerCase()
              .contains(q);
        }).toList();

    result.sort(_compareEntries);
    return result;
  }

  int _newestFirst(Entry a, Entry b) {
    final byDate = _day(b.date).compareTo(_day(a.date));

    if (byDate != 0) return byDate;

    return (b.id ?? 0).compareTo(a.id ?? 0);
  }

  int _compareEntries(Entry a, Entry b) {
    switch (_sort) {
      case EntrySort.newest:
        return _newestFirst(a, b);

      case EntrySort.oldest:
        return _newestFirst(b, a);

      case EntrySort.highestAmount:
        final byAmount = b.amount.compareTo(a.amount);
        return byAmount == 0 ? _newestFirst(a, b) : byAmount;

      case EntrySort.lowestAmount:
        final byAmount = a.amount.compareTo(b.amount);
        return byAmount == 0 ? _newestFirst(a, b) : byAmount;
    }
  }

  void setSearch(String value) {
    if (search == value) return;

    search = value;
    notifyListeners();
  }

  void setFilter(Flow? value) {
    if (filter == value) return;

    filter = value;
    notifyListeners();
  }

  void setSort(EntrySort value) {
    if (_sort == value) return;

    _sort = value;
    notifyListeners();
  }

  /// Both endpoints are inclusive and must belong to the selected month.
  void setDateRange(DateTime start, DateTime end) {
    final first = _day(start);
    final last = _day(end);

    if (first.isAfter(last)) {
      throw ArgumentError('Tanggal awal tidak boleh setelah tanggal akhir.');
    }

    if (first.isBefore(monthStart) || last.isAfter(monthEnd)) {
      throw ArgumentError('Rentang tanggal harus berada pada bulan terpilih.');
    }

    if (_rangeStart == first && _rangeEnd == last) return;

    _rangeStart = first;
    _rangeEnd = last;

    notifyListeners();
  }

  void clearDateRange() {
    if (_rangeStart == null && _rangeEnd == null) return;

    _rangeStart = null;
    _rangeEnd = null;

    notifyListeners();
  }

  void resetListFilters() {
    search = '';
    filter = null;
    _rangeStart = null;
    _rangeEnd = null;
    _sort = EntrySort.newest;

    notifyListeners();
  }

  // ==================================================
  // PENGAMBILAN DATA
  // ==================================================

  Future<void> _read() async {
    final nextCategories = await repository.categories();
    final nextEntries = await repository.entries(month);

    categories = nextCategories;
    entries = nextEntries;
  }

  String message(Object e) {
    if (e is ArgumentError) return e.message.toString();
    if (e is StateError) return e.message;

    return 'Data tidak dapat diproses. Silakan coba lagi.';
  }

  Future<void> load() async {
    if (loading) return;

    loading = true;
    error = null;
    notifyListeners();

    try {
      await _read();
    } catch (e) {
      error = message(e);
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> changeMonth(int offset) async {
    if (loading) return;

    month = DateTime(month.year, month.month + offset);
    entries = [];

    // Reset rentang tanggal ketika bulan berubah.
    _rangeStart = null;
    _rangeEnd = null;

    await load();
  }

  // ==================================================
  // OPERASI CRUD
  // ==================================================

  Future<void> _mutate(Future<void> Function() action) async {
    if (loading) {
      throw StateError('Mohon tunggu proses sebelumnya.');
    }

    loading = true;
    error = null;
    notifyListeners();

    try {
      await action();

      try {
        await _read();
      } catch (e) {
        error =
            'Perubahan tersimpan, tetapi daftar gagal diperbarui. Tekan Coba lagi.';
      }
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> saveEntry(Entry entry) => _mutate(() async {
    validateAmount(entry.amount);

    await repository.saveEntry(entry);

    month = DateTime(entry.date.year, entry.date.month);

    filter = null;
    search = '';
    _rangeStart = null;
    _rangeEnd = null;
  });

  Future<void> deleteEntry(int id) => _mutate(() => repository.deleteEntry(id));

  Future<void> saveCategory(Category c) =>
      _mutate(() => repository.saveCategory(c));

  Future<void> deleteCategory(int id) =>
      _mutate(() => repository.deleteCategory(id));

  // ==================================================
  // EKSPOR LAPORAN CSV
  // ==================================================

  /// Mengekspor seluruh transaksi pada bulan terpilih.
  /// Pencarian, filter tanggal, dan sorting tidak memengaruhi
  /// isi laporan bulanan yang diekspor.
  Future<Uint8List> exportCsv(DateTime selectedMonth) async {
    final repo = repository;

    if (repo is! SqliteFinanceRepository) {
      throw StateError('Ekspor CSV tidak tersedia.');
    }

    final csv = await repo.monthlyCsv(selectedMonth);

    return Uint8List.fromList(utf8.encode(csv));
  }
}
