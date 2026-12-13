import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart' hide Flow;
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/finance.dart';
import '../viewmodels/finance_viewmodel.dart';
import 'widget/transaction_filters.dart';

const monthNames = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];
void notice(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
Future<bool> confirmDelete(BuildContext context, String name) async =>
    await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text('Konfirmasi hapus'),
            content: Text('Hapus $name? Tindakan ini tidak dapat dibatalkan.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Hapus'),
              ),
            ],
          ),
    ) ??
    false;

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;
  bool exporting = false;

  Future<void> exportCsv(FinanceViewModel vm) async {
    if (exporting || vm.loading) return;
    final selectedMonth = vm.month;
    setState(() => exporting = true);

    try {
      final bytes = await vm.exportCsv(selectedMonth);
      if (!mounted) return;

      final year = selectedMonth.year;
      final month = selectedMonth.month.toString().padLeft(2, '0');
      final result = await FilePicker.saveFile(
        dialogTitle: 'Simpan laporan MySaku',
        fileName: 'MySaku_$year-$month.csv',
        bytes: bytes,
        mimeType: 'text/csv',
      );
      if (!mounted) return;

      notice(
        context,
        result == null
            ? 'Ekspor CSV dibatalkan.'
            : 'Laporan CSV berhasil disimpan.',
      );
    } catch (e) {
      if (mounted) notice(context, 'Gagal ekspor CSV: ${vm.message(e)}');
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  Future<void> openEditor(FinanceViewModel vm, [Entry? entry]) async {
    if (vm.categories.isEmpty) {
      notice(context, 'Buat kategori terlebih dahulu.');
      return;
    }
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EntryEditor(entry: entry, month: vm.month),
      ),
    );
    if (saved == true && mounted) {
      setState(() => tab = 0);
      notice(context, 'Transaksi berhasil disimpan.');
    }
  }

  Future<void> removeEntry(FinanceViewModel vm, Entry e) async {
    if (!await confirmDelete(context, 'transaksi ini') || !mounted) return;
    try {
      await vm.deleteEntry(e.id!);
      if (mounted) notice(context, 'Transaksi berhasil dihapus.');
    } catch (e) {
      if (mounted) notice(context, vm.message(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FinanceViewModel>();
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _teal,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.account_balance_wallet_outlined,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'MySaku',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: -0.8,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFDBF3ED),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                children: [
                  Icon(Icons.shield_outlined, size: 14, color: _teal),
                  SizedBox(width: 4),
                  Text(
                    'Offline',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _teal,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child:
            vm.loading
                ? const Center(child: CircularProgressIndicator())
                : vm.error != null
                ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 48,
                          color: _muted,
                        ),
                        const SizedBox(height: 12),
                        Text(vm.error!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: vm.load,
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                  ),
                )
                : tab == 0
                ? _dashboard(vm)
                : const CategoryPage(),
      ),
      floatingActionButton:
          vm.loading || vm.error != null
              ? null
              : FloatingActionButton.extended(
                onPressed: () async {
                  if (tab == 0) {
                    await openEditor(vm);
                  } else {
                    await editCategory(context, vm);
                  }
                },
                icon: const Icon(Icons.add_rounded),
                label: Text(tab == 0 ? 'Transaksi baru' : 'Kategori baru'),
              ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Ringkasan',
          ),
          NavigationDestination(
            icon: Icon(Icons.category_outlined),
            selectedIcon: Icon(Icons.category_rounded),
            label: 'Kategori',
          ),
        ],
      ),
    );
  }

  Widget _dashboard(FinanceViewModel vm) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 104),
    children: [
      const Text(
        'Keuangan saya',
        style: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.9,
        ),
      ),
      const SizedBox(height: 4),
      const Text(
        'Kelola uang, bangun kebiasaan baik.',
        style: TextStyle(color: _muted),
      ),
      const SizedBox(height: 20),
      Card(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              tooltip: 'Bulan sebelumnya',
              onPressed: () => vm.changeMonth(-1),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 16,
                    color: _teal,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '${monthNames[vm.month.month - 1]} ${vm.month.year}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Bulan berikutnya',
              onPressed: () => vm.changeMonth(1),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      ),
      const SizedBox(height: 4),
      _BalanceCard(vm: vm),
      const SizedBox(height: 14),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _MetricCard(
              title: 'Pemasukan',
              amount: vm.income,
              income: true,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _MetricCard(
              title: 'Pengeluaran',
              amount: vm.expense,
              income: false,
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      _CashFlow(vm: vm),
      const SizedBox(height: 14),
      Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          contentPadding: const EdgeInsets.all(14),
          leading: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFDBF3ED),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.table_chart_outlined, color: _teal),
          ),
          title: const Text(
            'Ekspor laporan CSV',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          subtitle: Text(
            exporting
                ? 'Sedang menyiapkan laporan...'
                : 'Simpan laporan keuangan bulanan',
            style: const TextStyle(fontSize: 12, color: _muted),
          ),
          trailing:
              exporting
                  ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                  : const Icon(Icons.download_rounded, color: _teal),
          onTap: exporting || vm.loading ? null : () => exportCsv(vm),
        ),
      ),
      const SizedBox(height: 24),
      Row(
        children: [
          const Expanded(
            child: Text(
              'Riwayat transaksi',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ),
          Text(
            '${vm.visibleEntries.length} transaksi',
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
        ],
      ),
      const SizedBox(height: 12),
      TextFormField(
        key: ValueKey('search-${vm.month.year}-${vm.month.month}'),
        initialValue: vm.search,
        onChanged: vm.setSearch,
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search_rounded),
          hintText: 'Cari transaksi atau kategori',
        ),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 7,
        runSpacing: 4,
        children: [
          ChoiceChip(
            label: const Text('Semua'),
            selected: vm.filter == null,
            onSelected: (_) => vm.setFilter(null),
          ),
          for (final f in Flow.values)
            ChoiceChip(
              label: Text(f.label),
              selected: vm.filter == f,
              onSelected: (_) => vm.setFilter(f),
            ),
        ],
      ),
      const SizedBox(height: 10),
      const TransactionFilters(),
      const SizedBox(height: 10),
      if (vm.visibleEntries.isEmpty)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDBF3ED),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.receipt_long_outlined,
                    color: _teal,
                    size: 29,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  vm.entries.isEmpty
                      ? 'Belum ada transaksi'
                      : 'Tidak ada hasil',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  vm.entries.isEmpty
                      ? 'Mulai catat pemasukan atau pengeluaran bulan ini.'
                      : 'Coba kata kunci atau filter yang lain.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _muted),
                ),
                if (vm.entries.isEmpty) ...[
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () => openEditor(vm),
                    icon: const Icon(Icons.add),
                    label: const Text('Catat transaksi'),
                  ),
                ],
              ],
            ),
          ),
        ),
      for (final e in vm.visibleEntries) _entryTile(vm, e),
    ],
  );

  Widget _entryTile(FinanceViewModel vm, Entry e) {
    final c = vm.categoryFor(e.categoryId);
    final income = c?.flow == Flow.income;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => openEditor(vm, e),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 2, 12),
          child: Row(
            children: [
              _FlowIcon(income: income),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c?.name ?? 'Kategori',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${e.date.day} ${monthNames[e.date.month - 1]}${e.note.isEmpty ? '' : ' • ${e.note}'}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  '${income ? '+' : '-'}${rupiah(e.amount)}',
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    color: income ? _teal : _expense,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Opsi transaksi',
                onSelected: (value) {
                  if (value == 'edit') {
                    openEditor(vm, e);
                  } else {
                    removeEntry(vm, e);
                  }
                },
                itemBuilder:
                    (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Hapus')),
                    ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const _teal = Color(0xFF087F72);
const _expense = Color(0xFFB44B40);
const _muted = Color(0xFF617575);

class _FlowIcon extends StatelessWidget {
  final bool income;
  const _FlowIcon({required this.income});
  @override
  Widget build(BuildContext context) => Container(
    width: 42,
    height: 42,
    decoration: BoxDecoration(
      color: income ? const Color(0xFFDBF3ED) : const Color(0xFFFCE9E5),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Icon(
      income ? Icons.south_west_rounded : Icons.north_east_rounded,
      size: 21,
      color: income ? _teal : _expense,
    ),
  );
}

class _BalanceCard extends StatelessWidget {
  final FinanceViewModel vm;
  const _BalanceCard({required this.vm});
  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF153840), Color(0xFF096B62)],
      ),
      borderRadius: BorderRadius.circular(24),
      boxShadow: const [
        BoxShadow(
          color: Color(0x22163840),
          blurRadius: 18,
          offset: Offset(0, 7),
        ),
      ],
    ),
    child: Stack(
      children: [
        Positioned(
          right: -43,
          top: -63,
          child: Container(
            width: 190,
            height: 190,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0x26FFFFFF), width: 22),
            ),
          ),
        ),
        Positioned(
          right: -8,
          bottom: -65,
          child: Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0x1AFFFFFF), width: 18),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.account_balance_wallet_outlined,
                    color: Color(0xFFBCE3D9),
                    size: 19,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Saldo bulan terpilih',
                    style: TextStyle(
                      color: Color(0xFFDBF3ED),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  rupiah(vm.balance),
                  style: const TextStyle(
                    fontSize: 36,
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.5,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Divider(color: Color(0x33FFFFFF), height: 1),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(
                    Icons.receipt_long_outlined,
                    color: Color(0xFFBCE3D9),
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${vm.entries.length} transaksi tercatat',
                      style: const TextStyle(
                        color: Color(0xFFDBF3ED),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _MetricCard extends StatelessWidget {
  final String title;
  final int amount;
  final bool income;
  const _MetricCard({
    required this.title,
    required this.amount,
    required this.income,
  });
  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _FlowIcon(income: income),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: _muted, fontSize: 12)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              rupiah(amount),
              style: TextStyle(
                color: income ? _teal : _expense,
                fontSize: 21,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _CashFlow extends StatelessWidget {
  final FinanceViewModel vm;
  const _CashFlow({required this.vm});
  @override
  Widget build(BuildContext context) {
    final total = vm.income + vm.expense;
    final fraction = total == 0 ? 0.0 : vm.income / total;
    final spent = total == 0 ? 0 : (100 * vm.expense / total).round();
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Arus kas bulanan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              'Komposisi pemasukan dan pengeluaran',
              style: TextStyle(fontSize: 12, color: _muted),
            ),
            const SizedBox(height: 16),
            Semantics(
              label:
                  total == 0
                      ? 'Belum ada arus kas'
                      : 'Pengeluaran $spent persen dari total arus kas',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 12,
                  child: LayoutBuilder(
                    builder:
                        (context, constraints) => Stack(
                          children: [
                            Container(
                              color:
                                  total == 0
                                      ? const Color(0xFFE1E9E8)
                                      : const Color(0xFFEAA194),
                            ),
                            if (total > 0)
                              Container(
                                width: constraints.maxWidth * fraction,
                                color: _teal,
                              ),
                          ],
                        ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                _legend(_teal, 'Pemasukan ${total == 0 ? 0 : 100 - spent}%'),
                _legend(const Color(0xFFEAA194), 'Pengeluaran $spent%'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _legend(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 11, color: _muted)),
    ],
  );
}

class EntryEditor extends StatefulWidget {
  final Entry? entry;
  final DateTime month;
  const EntryEditor({super.key, this.entry, required this.month});

  @override
  State<EntryEditor> createState() => _EntryEditorState();
}

class _EntryEditorState extends State<EntryEditor> {
  final form = GlobalKey<FormState>();
  late final TextEditingController amount;
  late final TextEditingController note;
  late DateTime date;
  int? categoryId;
  late Flow flow;
  bool saving = false;

  bool get isIncome => flow == Flow.income;
  Color get accent => isIncome ? _teal : _expense;
  Color get tint =>
      isIncome ? const Color(0xFFDBF3ED) : const Color(0xFFFCE9E5);

  @override
  void initState() {
    super.initState();
    final e = widget.entry;
    final vm = context.read<FinanceViewModel>();
    amount = TextEditingController(text: e?.amount.toString() ?? '');
    note = TextEditingController(text: e?.note ?? '');
    final now = DateTime.now();
    date =
        e?.date ??
        (now.year == widget.month.year && now.month == widget.month.month
            ? now
            : DateTime(widget.month.year, widget.month.month));
    flow =
        e == null
            ? (vm.categories.any((c) => c.flow == Flow.expense)
                ? Flow.expense
                : Flow.income)
            : vm.categoryFor(e.categoryId)?.flow ?? Flow.expense;
    categoryId = e?.categoryId;
  }

  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  void selectFlow(Flow next) {
    if (saving || next == flow) return;
    setState(() {
      flow = next;
      categoryId = null;
    });
  }

  void setAmount(int value) {
    if (saving) return;
    final text = value.toString();
    amount.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  Future<void> pickDate() async {
    FocusScope.of(context).unfocus();
    final selected = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (selected != null && mounted) {
      setState(() => date = selected);
    }
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    final vm = context.read<FinanceViewModel>();
    final id = categoryId;
    final nominal = int.tryParse(amount.text);
    if (id == null || nominal == null || nominal <= 0) return;
    FocusScope.of(context).unfocus();
    setState(() => saving = true);
    try {
      await vm.saveEntry(
        Entry(
          id: widget.entry?.id,
          categoryId: id,
          amount: nominal,
          date: date,
          note: note.text,
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        notice(context, vm.message(e));
        setState(() => saving = false);
      }
    }
  }

  Widget sectionLabel(String label, {String? detail}) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
        ),
        if (detail != null)
          Text(detail, style: const TextStyle(fontSize: 12, color: _muted)),
      ],
    ),
  );

  Widget flowTile(Flow option) {
    final income = option == Flow.income;
    final selected = flow == option;
    final color = income ? _teal : _expense;
    final background =
        income ? const Color(0xFFDBF3ED) : const Color(0xFFFCE9E5);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: saving ? null : () => selectFlow(option),
          borderRadius: BorderRadius.circular(18),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: selected ? background : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? color : const Color(0xFFE1E9E8),
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _FlowIcon(income: income),
                    const Spacer(),
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      color: selected ? color : const Color(0xFFB7C5C3),
                      size: 20,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  option.label,
                  style: TextStyle(
                    color: selected ? color : const Color(0xFF142C32),
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  income ? 'Uang masuk' : 'Uang keluar',
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget amountPanel() => AnimatedContainer(
    duration: const Duration(milliseconds: 180),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFFE1E9E8)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0B153840),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.payments_outlined, size: 18, color: accent),
            ),
            const SizedBox(width: 9),
            const Expanded(
              child: Text(
                'Nominal transaksi',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
            ),
            const Text(
              'IDR',
              style: TextStyle(
                color: _muted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: amount,
          enabled: !saving,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: TextStyle(
            color: accent,
            fontSize: 32,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
          ),
          decoration: InputDecoration(
            hintText: '0',
            hintStyle: const TextStyle(color: Color(0xFFB7C5C3)),
            prefixIcon: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                'Rp',
                style: TextStyle(
                  color: accent,
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 0,
              minHeight: 0,
            ),
            filled: false,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            disabledBorder: InputBorder.none,
            errorBorder: InputBorder.none,
            focusedErrorBorder: InputBorder.none,
            errorMaxLines: 2,
          ),
          validator: (value) {
            final n = int.tryParse(value ?? '');
            return n == null || n <= 0
                ? 'Nominal harus lebih besar dari nol.'
                : null;
          },
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: amount,
          builder: (_, value, _) {
            final parsed = int.tryParse(value.text);
            return Text(
              parsed == null || parsed <= 0
                  ? 'Masukkan jumlah dalam rupiah.'
                  : rupiah(parsed),
              style: const TextStyle(color: _muted, fontSize: 12),
            );
          },
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Divider(height: 1),
        ),
        const Text(
          'Nominal cepat',
          style: TextStyle(
            color: _muted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: amount,
          builder:
              (_, value, _) => Wrap(
                spacing: 7,
                runSpacing: 5,
                children: [
                  for (final preset in [10000, 25000, 50000, 100000])
                    ChoiceChip(
                      label: Text('${preset ~/ 1000} rb'),
                      selected: int.tryParse(value.text) == preset,
                      showCheckmark: false,
                      selectedColor: tint,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color:
                            int.tryParse(value.text) == preset
                                ? accent
                                : _muted,
                      ),
                      onSelected: saving ? null : (_) => setAmount(preset),
                    ),
                ],
              ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final cats =
        context
            .watch<FinanceViewModel>()
            .categories
            .where((c) => c.flow == flow && c.id != null)
            .toList();
    final editing = widget.entry != null;
    final chosen = cats.any((c) => c.id == categoryId) ? categoryId : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Edit transaksi' : 'Transaksi baru'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 18),
            child: Icon(Icons.account_balance_wallet_outlined, color: _teal),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Form(
          key: form,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Text(
                editing ? 'Perbarui catatanmu' : 'Catat arus uangmu',
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Kelola setiap pemasukan dan pengeluaran dengan mudah.',
                style: TextStyle(color: _muted, fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 22),
              sectionLabel('Jenis transaksi'),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: flowTile(Flow.income)),
                  const SizedBox(width: 10),
                  Expanded(child: flowTile(Flow.expense)),
                ],
              ),
              const SizedBox(height: 18),
              amountPanel(),
              const SizedBox(height: 24),
              sectionLabel('Detail transaksi'),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFE1E9E8)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    sectionLabel('Kategori', detail: 'Wajib'),
                    DropdownButtonFormField<int>(
                      key: ValueKey(flow),
                      initialValue: chosen,
                      isExpanded: true,
                      icon: const Icon(Icons.keyboard_arrow_down_rounded),
                      decoration: const InputDecoration(
                        hintText: 'Pilih kategori',
                        prefixIcon: Icon(Icons.category_outlined),
                        errorMaxLines: 3,
                      ),
                      items: [
                        for (final c in cats)
                          DropdownMenuItem<int>(
                            value: c.id!,
                            child: Text(
                              c.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged:
                          saving || cats.isEmpty
                              ? null
                              : (value) => setState(() => categoryId = value),
                      validator:
                          (_) =>
                              categoryId == null ||
                                      !cats.any((c) => c.id == categoryId)
                                  ? 'Pilih kategori terlebih dahulu.'
                                  : null,
                    ),
                    if (cats.isEmpty) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Belum ada kategori untuk jenis ini. Kembali ke menu Kategori untuk menambahkannya.',
                        style: TextStyle(
                          color: _expense,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    sectionLabel('Tanggal transaksi'),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: saving ? null : pickDate,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 15,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_month_outlined,
                              color: _teal,
                              size: 22,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${date.day} ${monthNames[date.month - 1]} ${date.year}',
                                style: const TextStyle(
                                  color: Color(0xFF142C32),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: _muted,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    sectionLabel('Catatan', detail: 'Opsional'),
                    TextFormField(
                      controller: note,
                      enabled: !saving,
                      minLines: 2,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Contoh: Makan siang di kampus',
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_outline_rounded, color: _muted, size: 17),
                  SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'Transaksi tersimpan secara lokal di perangkatmu.',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE1E9E8))),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: FilledButton.icon(
              onPressed: saving ? null : save,
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 56),
              ),
              icon:
                  saving
                      ? const SizedBox(
                        width: 19,
                        height: 19,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                      : const Icon(Icons.check_circle_outline_rounded),
              label: Text(
                saving
                    ? 'Menyimpan...'
                    : editing
                    ? 'Simpan perubahan'
                    : 'Simpan transaksi',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CategoryPage extends StatelessWidget {
  const CategoryPage({super.key});
  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FinanceViewModel>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 104),
      children: [
        const Text(
          'Kelola kategori',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          'Atur kategori agar pencatatan lebih rapi.',
          style: TextStyle(color: _muted),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFDBF3ED),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, color: _teal),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Kategori yang digunakan transaksi tidak dapat dihapus.',
                ),
              ),
            ],
          ),
        ),
        for (final flow in Flow.values) ...[
          const SizedBox(height: 16),
          Text(
            flow.label,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          if (!vm.categories.any((c) => c.flow == flow))
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Belum ada kategori.'),
            ),
          for (final c in vm.categories.where((c) => c.flow == flow))
            Card(
              child: ListTile(
                leading: _FlowIcon(income: flow == Flow.income),
                title: Text(c.name),
                onTap: () => editCategory(context, vm, c),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Edit',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => editCategory(context, vm, c),
                    ),
                    IconButton(
                      tooltip: 'Hapus',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        if (!await confirmDelete(
                              context,
                              'kategori ${c.name}',
                            ) ||
                            !context.mounted)
                          return;
                        final messenger = ScaffoldMessenger.of(context);
                        try {
                          await vm.deleteCategory(c.id!);
                          if (messenger.mounted)
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text('Kategori berhasil dihapus.'),
                              ),
                            );
                        } catch (e) {
                          if (messenger.mounted)
                            messenger.showSnackBar(
                              SnackBar(content: Text(vm.message(e))),
                            );
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}

Future<void> editCategory(
  BuildContext context,
  FinanceViewModel vm, [
  Category? category,
]) async {
  final messenger = ScaffoldMessenger.of(context);
  final result = await showDialog<Category>(
    context: context,
    builder: (_) => CategoryDialog(category: category),
  );
  if (result == null) return;
  try {
    await vm.saveCategory(result);
    if (messenger.mounted)
      messenger.showSnackBar(
        const SnackBar(content: Text('Kategori berhasil disimpan.')),
      );
  } catch (e) {
    if (messenger.mounted)
      messenger.showSnackBar(SnackBar(content: Text(vm.message(e))));
  }
}

class CategoryDialog extends StatefulWidget {
  final Category? category;
  const CategoryDialog({super.key, this.category});
  @override
  State<CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<CategoryDialog> {
  final form = GlobalKey<FormState>();
  late final TextEditingController name = TextEditingController(
    text: widget.category?.name ?? '',
  );
  late Flow flow = widget.category?.flow ?? Flow.expense;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.category == null ? 'Tambah kategori' : 'Edit kategori'),
    scrollable: true,
    content: Form(
      key: form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: name,
            decoration: const InputDecoration(labelText: 'Nama kategori'),
            validator:
                (v) => (v ?? '').trim().isEmpty ? 'Nama wajib diisi.' : null,
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<Flow>(
            initialValue: flow,
            decoration: const InputDecoration(labelText: 'Jenis'),
            items: [
              for (final f in Flow.values)
                DropdownMenuItem(value: f, child: Text(f.label)),
            ],
            onChanged: (v) {
              if (v != null) setState(() => flow = v);
            },
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: () {
          if (form.currentState!.validate())
            Navigator.pop(
              context,
              Category(id: widget.category?.id, name: name.text, flow: flow),
            );
        },
        child: const Text('Simpan'),
      ),
    ],
  );
}
