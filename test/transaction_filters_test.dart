import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/models/finance.dart';
import 'package:fintrack/viewmodels/finance_viewmodel.dart';
import 'finance_test.dart' show MemoryRepository;

void main() {
  late MemoryRepository repo;
  late FinanceViewModel vm;

  Entry entry(int day, int amount, int categoryId, String note) => Entry(
    date: DateTime(2026, 12, day, 15), amount: amount,
    categoryId: categoryId, note: note,
  );

  setUp(() async {
    repo = MemoryRepository();
    await repo.saveEntry(entry(1, 100000, 1, 'Uang saku'));
    await repo.saveEntry(entry(10, 20000, 2, 'Makan siang'));
    await repo.saveEntry(entry(20, 40000, 2, 'Makan malam'));
    await repo.saveEntry(entry(31, 50000, 1, 'Bonus'));
    vm = FinanceViewModel(repo, initialMonth: DateTime(2026, 12));
    await vm.load();
  });
  tearDown(() => vm.dispose());

  List<int> amounts() => vm.visibleEntries.map((e) => e.amount).toList();

  test('Rentang tanggal inklusif dan ringkasan bulanan tidak berubah', () {
    vm.setDateRange(DateTime(2026, 12, 10), DateTime(2026, 12, 20));
    expect(amounts(), [40000, 20000]);
    expect(vm.income, 150000);
    expect(vm.expense, 60000);
    expect(vm.balance, 90000);
  });

  test('Rentang terbalik dan lintas bulan ditolak', () {
    expect(() => vm.setDateRange(DateTime(2026, 12, 20), DateTime(2026, 12, 10)), throwsArgumentError);
    expect(() => vm.setDateRange(DateTime(2026, 11, 30), DateTime(2026, 12, 10)), throwsArgumentError);
    expect(vm.rangeStart, isNull);
    expect(vm.visibleEntries.length, 4);
  });

  test('Empat urutan daftar tidak mengubah data sumber', () {
    final original = vm.entries.map((e) => e.id).toList();
    expect(amounts(), [50000, 40000, 20000, 100000]);
    vm.setSort(EntrySort.oldest);
    expect(amounts(), [100000, 20000, 40000, 50000]);
    vm.setSort(EntrySort.highestAmount);
    expect(amounts(), [100000, 50000, 40000, 20000]);
    vm.setSort(EntrySort.lowestAmount);
    expect(amounts(), [20000, 40000, 50000, 100000]);
    expect(vm.entries.map((e) => e.id), original);
  });

  test('Pencarian, jenis, dan tanggal dapat digabung serta direset', () {
    vm.setSearch('MAKAN');
    vm.setFilter(Flow.expense);
    vm.setDateRange(DateTime(2026, 12, 1), DateTime(2026, 12, 15));
    expect(amounts(), [20000]);
    vm.clearDateRange();
    expect(amounts(), [40000, 20000]);
    vm.resetListFilters();
    expect(vm.visibleEntries.length, 4);
    expect(vm.search, isEmpty);
    expect(vm.filter, isNull);
  });

  test('Perpindahan bulan membersihkan rentang lama dan saldo kosong nol', () async {
    vm.setDateRange(DateTime(2026, 12, 10), DateTime(2026, 12, 20));
    await vm.changeMonth(1);
    expect(vm.rangeStart, isNull);
    expect(vm.rangeEnd, isNull);
    expect(vm.visibleEntries, isEmpty);
    expect(vm.balance, 0);
    expect(vm.loading, isFalse);
  });

  test('Perubahan filter dan urutan mengirim notifikasi state', () {
    var notifications = 0;
    vm.addListener(() => notifications++);
    vm.setSort(EntrySort.highestAmount);
    vm.setDateRange(DateTime(2026, 12, 1), DateTime(2026, 12, 10));
    vm.clearDateRange();
    expect(notifications, 3);
    vm.setSort(EntrySort.highestAmount);
    expect(notifications, 3);
  });

  test('Simpan pengeluaran baru membersihkan rentang dan saldo bisa negatif', () async {
    vm.setDateRange(DateTime(2026, 12, 1), DateTime(2026, 12, 10));
    await vm.saveEntry(entry(25, 200000, 2, 'Biaya kuliah'));
    expect(vm.rangeStart, isNull);
    expect(vm.visibleEntries.any((e) => e.amount == 200000), isTrue);
    expect(vm.balance, -110000);
  });
}
