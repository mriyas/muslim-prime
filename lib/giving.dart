/// All calculations use integer hundredths. No live exchange or metal rates.
int? parseMoney(String input) {
  final value = input
      .trim()
      .replaceAllMapped(
        RegExp('[٠-٩]'),
        (m) => (m[0]!.codeUnitAt(0) - 0x660).toString(),
      )
      .replaceAll('٫', '.');
  if (!RegExp(r'^\d{1,12}(\.\d{1,2})?$').hasMatch(value)) return null;
  final parts = value.split('.');
  return int.parse(parts.first) * 100 +
      (parts.length == 1 ? 0 : int.parse(parts.last.padRight(2, '0')));
}

String money(int amount) =>
    '${amount ~/ 100}.${(amount % 100).toString().padLeft(2, "0")}';

class ZakatEstimate {
  final int net, nisab;
  final bool yearComplete;
  ZakatEstimate({
    required int assets,
    required int debts,
    required this.nisab,
    required this.yearComplete,
  }) : net = assets > debts ? assets - debts : 0 {
    if (nisab <= 0 || assets < 0 || debts < 0) {
      throw ArgumentError('Invalid amount');
    }
  }
  int get estimate => yearComplete && net >= nisab ? (net + 20) ~/ 40 : 0;
}

class Gift {
  final String id, date, currency, note;
  final int amount, kind;
  const Gift(
    this.id,
    this.date,
    this.currency,
    this.amount,
    this.kind,
    this.note,
  );
  factory Gift.fromJson(Map<String, dynamic> data) => Gift(
    data['id'],
    data['date'],
    data['currency'],
    data['amount'],
    data['kind'],
    data['note'],
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date,
    'currency': currency,
    'amount': amount,
    'kind': kind,
    'note': note,
  };
}
