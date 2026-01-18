class MonthlyBudget {
  final int? id;
  final int year;
  final int month; // 1-12
  final double salary;

  MonthlyBudget({
    this.id,
    required this.year,
    required this.month,
    required this.salary,
  });

  factory MonthlyBudget.fromMap(Map<String, dynamic> map) => MonthlyBudget(
    id: map['id'] as int?,
    year: map['year'] as int,
    month: map['month'] as int,
    salary: (map['salary'] as num).toDouble(),
  );
}

class Txn {
  final int? id;
  final String date; // YYYY-MM-DD
  final int year;
  final int month; // 1-12
  final String type; // income|outcome
  final String description;
  final double amount;

  Txn({
    this.id,
    required this.date,
    required this.year,
    required this.month,
    required this.type,
    required this.description,
    required this.amount,
  });

  factory Txn.fromMap(Map<String, dynamic> map) => Txn(
    id: map['id'] as int?,
    date: map['date'] as String,
    year: map['year'] as int,
    month: map['month'] as int,
    type: map['type'] as String,
    description: map['description'] as String,
    amount: (map['amount'] as num).toDouble(),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'date': date,
    'year': year,
    'month': month,
    'type': type,
    'description': description,
    'amount': amount,
  };
}
