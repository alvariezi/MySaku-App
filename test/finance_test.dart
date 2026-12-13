import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/models/finance.dart';
import 'package:fintrack/data/finance_repository.dart';
import 'package:fintrack/viewmodels/finance_viewmodel.dart';

class MemoryRepository implements FinanceRepository {
  final rows = <Entry>[];
  int nextId = 1;
  @override
  Future<List<Category>> categories() async => const [Category(id: 1, name: 'Uang saku', flow: Flow.income), Category(id: 2, name: 'Makanan', flow: Flow.expense)];
  @override
  Future<List<Entry>> entries(DateTime month) async => rows.where((e) => e.date.year == month.year && e.date.month == month.month).toList();
  @override
  Future<void> saveEntry(Entry e) async {
    validateAmount(e.amount);
    rows.removeWhere((r) => e.id != null && r.id == e.id);
    rows.add(Entry(id: e.id ?? nextId++, categoryId: e.categoryId, amount: e.amount, date: e.date, note: e.note));
  }
  @override
  Future<void> deleteEntry(int id) async { rows.removeWhere((e) => e.id == id); }
  @override
  Future<void> saveCategory(Category c) async => throw UnimplementedError();
  @override
  Future<void> deleteCategory(int id) async => throw UnimplementedError();
}
void main() {
  final date = DateTime(2026, 12, 10);
  test('Aturan bisnis: nominal nol dan negatif ditolak sebelum disimpan', () async {
    final repo = MemoryRepository();
    final vm = FinanceViewModel(repo, initialMonth: date);
    addTearDown(vm.dispose);
    for (final n in [0, -1000]) {
      await expectLater(vm.saveEntry(Entry(categoryId: 1, amount: n, date: date, note: '')), throwsArgumentError);
    }
    expect(repo.rows, isEmpty);
    expect(vm.loading, isFalse);
  });
  test('State: simpan, ubah, hapus memperbarui daftar dan ringkasan', () async {
    final repo = MemoryRepository();
    final vm = FinanceViewModel(repo, initialMonth: date);
    addTearDown(vm.dispose);
    var notifications = 0;
    vm.addListener(() => notifications++);
    await vm.load();
    await vm.saveEntry(Entry(categoryId: 1, amount: 1500000, date: date, note: 'Uang bulanan'));
    await vm.saveEntry(Entry(categoryId: 2, amount: 250000, date: date, note: 'Makan'));
    expect(vm.income, 1500000);
    expect(vm.expense, 250000);
    expect(vm.balance, 1250000);
    final id = vm.entries.last.id!;
    await vm.saveEntry(Entry(id: id, categoryId: 2, amount: 300000, date: date, note: 'Makan'));
    expect(vm.balance, 1200000);
    await vm.deleteEntry(id);
    expect(vm.entries.length, 1);
    expect(vm.balance, 1500000);
    expect(notifications, greaterThan(0));
  });
  test('Filter daftar tidak mengubah ringkasan; bulan lain tidak ikut dihitung', () async {
    final repo = MemoryRepository();
    final vm = FinanceViewModel(repo, initialMonth: date);
    addTearDown(vm.dispose);
    await vm.saveEntry(Entry(categoryId: 1, amount: 100000, date: date, note: 'A'));
    await vm.saveEntry(Entry(categoryId: 2, amount: 20000, date: date, note: 'B'));
    await repo.saveEntry(Entry(categoryId: 1, amount: 999999, date: DateTime(2027, 1, 1), note: 'C'));
    vm.setFilter(Flow.expense);
    expect(vm.visibleEntries.length, 1);
    expect(vm.balance, 80000);
    await vm.changeMonth(1);
    expect(vm.income, 999999);
  });
}
