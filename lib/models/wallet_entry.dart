class WalletEntry {
  const WalletEntry({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.type,
    required this.date,
    required this.payment,
    this.note = '',
  });

  final String id, title, category, type, payment, note;
  final double amount;
  final DateTime date;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'amount': amount,
    'category': category,
    'type': type,
    'date': date.toIso8601String(),
    'payment': payment,
    'note': note,
  };

  factory WalletEntry.fromJson(Map<String, dynamic> j) => WalletEntry(
    id: j['id'] as String,
    title: j['title'] as String,
    amount: (j['amount'] as num).toDouble(),
    category: j['category'] as String,
    type: j['type'] as String,
    date: DateTime.parse(j['date'] as String),
    payment: (j['payment'] ?? 'Cash') as String,
    note: (j['note'] ?? '') as String,
  );
}
