enum Flow { income, expense }

extension FlowLabel on Flow {
  String get label => this == Flow.income ? 'Pemasukan' : 'Pengeluaran';
}

class Category {
  final int? id;
  final String name;
  final Flow flow;
  const Category({this.id, required this.name, required this.flow});
  factory Category.fromMap(Map<String, Object?> row) => Category(
    id: row['id'] as int,
    name: row['name'] as String,
    flow: Flow.values.byName(row['flow'] as String),
  );
  Map<String, Object?> toMap() => {'name': name.trim(), 'flow': flow.name};
}

class Entry {
  final int? id;
  final int categoryId;
  final int amount;
  final DateTime date;
  final String note;
  const Entry({
    this.id,
    required this.categoryId,
    required this.amount,
    required this.date,
    required this.note,
  });
  factory Entry.fromMap(Map<String, Object?> row) => Entry(
    id: row['id'] as int,
    categoryId: row['category_id'] as int,
    amount: row['amount'] as int,
    date: DateTime.parse(row['entry_date'] as String),
    note: row['note'] as String,
  );
  Map<String, Object?> toMap() => {
    'category_id': categoryId,
    'amount': amount,
    'entry_date': dateKey(date),
    'note': note.trim(),
  };
}

String dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
String rupiah(int amount) {
  final digits = amount.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '${amount < 0 ? '-' : ''}Rp$buffer';
}

void validateAmount(int amount) {
  if (amount <= 0) throw ArgumentError('Nominal harus lebih besar dari nol.');
}
