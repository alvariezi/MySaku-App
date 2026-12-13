import 'package:flutter/foundation.dart' show ChangeNotifier;
import '../data/finance_repository.dart';
import '../models/finance.dart';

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

  Category? categoryFor(int id) {
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  int total(Flow flow) => entries
      .where((e) => categoryFor(e.categoryId)?.flow == flow)
      .fold<int>(0, (sum, e) => sum + e.amount);
  int get income => total(Flow.income);
  int get expense => total(Flow.expense);
  int get balance => income - expense;
  List<Entry> get visibleEntries =>
      entries.where((e) {
        final c = categoryFor(e.categoryId);
        final q = search.trim().toLowerCase();
        return (filter == null || c?.flow == filter) &&
            ('${e.note} ${c?.name ?? ''} ${e.amount}'.toLowerCase().contains(
              q,
            ));
      }).toList();
  void setSearch(String value) {
    search = value;
    notifyListeners();
  }

  void setFilter(Flow? value) {
    filter = value;
    notifyListeners();
  }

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
    await load();
  }

  Future<void> _mutate(Future<void> Function() action) async {
    if (loading) throw StateError('Mohon tunggu proses sebelumnya.');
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
  });
  Future<void> deleteEntry(int id) => _mutate(() => repository.deleteEntry(id));
  Future<void> saveCategory(Category c) =>
      _mutate(() => repository.saveCategory(c));
  Future<void> deleteCategory(int id) =>
      _mutate(() => repository.deleteCategory(id));
}
