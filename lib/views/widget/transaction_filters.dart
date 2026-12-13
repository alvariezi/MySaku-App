import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/finance.dart' show dateKey;
import '../../viewmodels/finance_viewmodel.dart';

/// Place under the existing search and income/expense chips.
class TransactionFilters extends StatelessWidget {
  const TransactionFilters({super.key});

  static const labels = <EntrySort, String>{
    EntrySort.newest: 'Tanggal terbaru',
    EntrySort.oldest: 'Tanggal terlama',
    EntrySort.highestAmount: 'Nominal terbesar',
    EntrySort.lowestAmount: 'Nominal terkecil',
  };

  Future<void> _pickRange(BuildContext context, FinanceViewModel vm) async {
    final first = vm.monthStart;
    final last = vm.monthEnd;
    final start = vm.rangeStart;
    final end = vm.rangeEnd;
    final result = await showDateRangePicker(
      context: context,
      firstDate: first,
      lastDate: last,
      initialDateRange: start != null && end != null
          ? DateTimeRange(start: start, end: end)
          : null,
      helpText: 'Pilih rentang tanggal',
      saveText: 'Terapkan',
      cancelText: 'Batal',
    );
    if (!context.mounted || result == null) return;
    // Protect against a month change while the picker was open.
    if (vm.monthStart != first) return;
    vm.setDateRange(result.start, result.end);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FinanceViewModel>();
    final start = vm.rangeStart;
    final end = vm.rangeEnd;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Filter & urutan',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: vm.loading ? null : () => _pickRange(context, vm),
              icon: const Icon(Icons.date_range_outlined),
              label: Text(start == null || end == null
                  ? 'Semua tanggal bulan ini'
                  : '${dateKey(start)} – ${dateKey(end)}'),
            ),
            if (start != null)
              TextButton.icon(
                onPressed: vm.loading ? null : vm.clearDateRange,
                icon: const Icon(Icons.close),
                label: const Text('Hapus filter tanggal'),
              ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.sort, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButton<EntrySort>(
                    value: vm.sort,
                    isExpanded: true,
                    onChanged: vm.loading ? null : (value) {
                      if (value != null) vm.setSort(value);
                    },
                    items: labels.entries.map((item) => DropdownMenuItem(
                      value: item.key,
                      child: Text(item.value),
                    )).toList(),
                  ),
                ),
              ],
            ),
            const Text('Ringkasan saldo tetap mengikuti seluruh bulan terpilih.',
                style: TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
