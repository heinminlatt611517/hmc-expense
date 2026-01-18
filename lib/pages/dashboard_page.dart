import 'package:flutter/material.dart';
import 'package:hmc_expense/utils/colors.dart';
import '../db/app_db.dart';
import '../utils/format.dart';
import 'calendar_page.dart';
import 'add_transaction_page.dart';
import 'month_detail_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  DateTime selectedMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);

  bool loading = true;
  double? salary;
  double income = 0;
  double outcome = 0;

  @override
  void initState() {
    super.initState();
    _loadMonth();
  }

  Future<void> _loadMonth() async {
    setState(() => loading = true);
    final y = selectedMonth.year;
    final m = selectedMonth.month;

    final s = await AppDb.instance.getSalary(y, m);
    final inc = await AppDb.instance.sumIncome(y, m);
    final out = await AppDb.instance.sumOutcome(y, m);

    setState(() {
      salary = s;
      income = inc;
      outcome = out;
      loading = false;
    });

    if (s == null && mounted) {
      await _askSalary();
      await _loadMonth();
    }
  }

  double get balance {
    final s = salary ?? 0;
    return s + income - outcome;
  }

  Future<void> _askSalary() async {
    final ctrl = TextEditingController();

    final result = await showDialog<double>(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return AlertDialog(
          title: Text('Enter Salary (${monthName(selectedMonth.month)} ${selectedMonth.year})'),
          content: TextField(
            controller: ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Monthly salary',
              hintText: '',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, null),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final value = double.tryParse(ctrl.text.trim());
                if (value == null || value <= 0) return;
                Navigator.pop(context, value);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (result != null) {
      await AppDb.instance.upsertSalary(selectedMonth.year, selectedMonth.month, result);
      setState(() {
        salary = result;
      });
    }
  }

  Future<void> _openCalendar() async {
    final picked = await Navigator.push<DateTime?>(
      context,
      MaterialPageRoute(
        builder: (_) => CalendarPage(initialMonth: selectedMonth),
      ),
    );
    if (picked != null) {
      setState(() => selectedMonth = DateTime(picked.year, picked.month, 1));
      await _loadMonth();
    }
  }

  Future<void> _openAddTxn() async {
    final ok = await Navigator.push<bool?>(
      context,
      MaterialPageRoute(
        builder: (_) => AddTransactionPage(
          year: selectedMonth.year,
          month: selectedMonth.month,
        ),
      ),
    );
    if (ok == true) {
      await _loadMonth();
    }
  }

  Future<void> _openMonthDetail() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MonthDetailPage(
          year: selectedMonth.year,
          month: selectedMonth.month,
          salary: salary ?? 0,
        ),
      ),
    );
    await _loadMonth();
  }

  @override
  Widget build(BuildContext context) {
    final title = "${monthName(selectedMonth.month)} ${selectedMonth.year}";

    return Scaffold(
      appBar: AppBar(
        backgroundColor: kSecondaryColor,
        title: Text(title,style: TextStyle(color: Colors.white,fontSize: 18,fontWeight: FontWeight.bold),),
        actions: [
          IconButton(
            onPressed: _openCalendar,
            icon: const Icon(Icons.calendar_month,color: Colors.white,),
            tooltip: 'Calendar',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddTxn,
        backgroundColor: kSecondaryColor,
        icon: const Icon(Icons.add,color: Colors.white,),
        label: const Text('Add',style: TextStyle(color: Colors.white),),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            children: [
              /// Summary card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: kSoftYellow,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                      color: Colors.black.withOpacity(0.08),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.paid_rounded),
                        const SizedBox(width: 8),
                        const Text(
                          "Monthly Summary",
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: _askSalary,
                          child: const Text("Edit Salary"),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _row("Salary", money.format(salary ?? 0)),
                    const SizedBox(height: 8),
                    _row("Income", money.format(income)),
                    const SizedBox(height: 8),
                    _row("Outcome", money.format(outcome)),
                    const SizedBox(height: 10),
                    const Divider(height: 1),
                    const SizedBox(height: 10),
                    _row("Balance", money.format(balance), bold: true),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton(
                        onPressed: _openMonthDetail,
                        child: const Text("View Details"),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              MonthlyBarGraph(
                salary: salary ?? 0,
                income: income,
                outcome: outcome,
                balance: balance,
              ),

              const SizedBox(height: 16),

              /// Tips
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  "Tip: Add Outcome transactions to reduce your salary balance automatically.",
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Color(0xFF475569), fontWeight: FontWeight.w600),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
            fontSize: bold ? 16 : 14,
          ),
        ),
      ],
    );
  }
}


class MonthlyBarGraph extends StatelessWidget {
  final double salary;
  final double income;
  final double outcome;
  final double balance;

  const MonthlyBarGraph({
    super.key,
    required this.salary,
    required this.income,
    required this.outcome,
    required this.balance,
  });

  @override
  Widget build(BuildContext context) {
    final maxValue = [
      salary,
      income,
      outcome,
      balance.abs(),
    ].reduce((a, b) => a > b ? a : b);

    double h(double v) => maxValue == 0 ? 0 : (v / maxValue);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            blurRadius: 12,
            offset: const Offset(0, 6),
            color: Colors.black.withOpacity(0.06),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.bar_chart_rounded),
              SizedBox(width: 8),
              Text(
                "Monthly Overview",
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 16),

          SizedBox(
            height: 160,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _Bar(
                  label: "Salary",
                  value: salary,
                  factor: h(salary),
                  color: Colors.blue,
                ),
                _Bar(
                  label: "Income",
                  value: income,
                  factor: h(income),
                  color: Colors.green,
                ),
                _Bar(
                  label: "Outcome",
                  value: outcome,
                  factor: h(outcome),
                  color: Colors.red,
                ),
                _Bar(
                  label: "Balance",
                  value: balance,
                  factor: h(balance.abs()),
                  color: balance >= 0 ? Colors.green : Colors.red,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final String label;
  final double value;
  final double factor;
  final Color color;

  const _Bar({
    required this.label,
    required this.value,
    required this.factor,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Reserve space for texts + spacing
        const double topTextHeight = 18;
        const double bottomTextHeight = 18;
        const double spacing = 6 + 8;

        final double maxBarHeight =
            constraints.maxHeight - topTextHeight - bottomTextHeight - spacing;

        final double barHeight =
        (maxBarHeight * factor).clamp(0, maxBarHeight);

        return Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            SizedBox(
              height: topTextHeight,
              child: Text(
                money.format(value),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),

            const SizedBox(height: 6),

            Container(
              width: 32,
              height: barHeight,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(8),
              ),
            ),

            const SizedBox(height: 8),

            SizedBox(
              height: bottomTextHeight,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
