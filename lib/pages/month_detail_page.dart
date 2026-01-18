import 'package:flutter/material.dart';
import 'package:hmc_expense/common_widgets/custom_app_bar_view.dart';
import 'package:hmc_expense/utils/colors.dart';
import '../db/app_db.dart';
import '../models/MonthlyBudget.dart';
import '../utils/format.dart';

class MonthDetailPage extends StatefulWidget {
  final int year;
  final int month;
  final double salary;

  const MonthDetailPage({
    super.key,
    required this.year,
    required this.month,
    required this.salary,
  });

  @override
  State<MonthDetailPage> createState() => _MonthDetailPageState();
}

class _MonthDetailPageState extends State<MonthDetailPage> {
  bool loading = true;
  List<Txn> txns = [];
  List<double> balances = [];

  static const double tableWidth = 420;

  double get totalIncome =>
      txns.where((e) => e.type == 'income').fold(0.0, (s, e) => s + e.amount);

  double get totalOutcome =>
      txns.where((e) => e.type == 'outcome').fold(0.0, (s, e) => s + e.amount);

  double get finalBalance =>
      balances.isEmpty ? widget.salary : balances.last;


  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);

    final list = await AppDb.instance.listTxns(widget.year, widget.month);

    final bal = <double>[];
    double running = widget.salary;
    for (final t in list) {
      running += t.type == 'income' ? t.amount : -t.amount;
      bal.add(running);
    }

    setState(() {
      txns = list;
      balances = bal;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = "${monthName(widget.month)} ${widget.year}";

    return Scaffold(
      appBar: CustomAppBarView(title: title, isShowRightIcon: false),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.all(12),
        child: ListView(
          children: [
            _SummaryCard(
              salary: widget.salary,
              income: totalIncome,
              outcome: totalOutcome,
              balance: finalBalance,
            ),
            const SizedBox(height: 12),

            // ✅ Horizontal scroll table (but vertical scroll handled by ListView above)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: tableWidth,
                child: Column(
                  children: [
                    _TableHeader(),
                    const SizedBox(height: 8),

                    // ✅ IMPORTANT: inner list must NOT scroll vertically
                    ListView.separated(
                      itemCount: txns.length,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final t = txns[i];
                        return _TableRow(
                          index: i + 1,
                          txn: t,
                          balance: balances[i],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

  }
}
class _TableHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: kSoftYellow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: const [
          SizedBox(
            width: 32,
            child: Text(
              "No",
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),

          Expanded(
            flex: 3,
            child: Text(
              "Description",
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),

          Expanded(
            flex: 2,
            child: Text(
              "Income",
              textAlign: TextAlign.right,
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),

          Expanded(
            flex: 2,
            child: Text(
              "Outcome",
              textAlign: TextAlign.right,
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),

          Expanded(
            flex: 2,
            child: Text(
              "Balance",
              textAlign: TextAlign.right,
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  final int index;
  final Txn txn;
  final double balance;

  const _TableRow({
    required this.index,
    required this.txn,
    required this.balance,
  });

  @override
  Widget build(BuildContext context) {
    final income = txn.type == 'income' ? txn.amount : 0.0;
    final outcome = txn.type == 'outcome' ? txn.amount : 0.0;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            blurRadius: 10,
            offset: const Offset(0, 4),
            color: Colors.black.withOpacity(0.05),
          ),
        ],
      ),
      child: Row(
        children: [
          // No
          SizedBox(
            width: 32,
            child: Text(
              "$index",
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),

          // Description + Date
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  txn.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  txn.date,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),

          // Income
          Expanded(
            flex: 2,
            child: Text(
              income == 0 ? "-" : money.format(income),
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: income > 0 ? Colors.green : Colors.black,
              ),
            ),
          ),

          Expanded(
            flex: 2,
            child: Text(
              outcome == 0 ? "-" : money.format(outcome),
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: outcome > 0 ? Colors.red : Colors.black,
              ),
            ),
          ),

          Expanded(
            flex: 2,
            child: Text(
              money.format(balance),
              textAlign: TextAlign.right,
              style:  TextStyle(
                fontWeight: FontWeight.w800,
                color: balance < 0 ? Colors.red : Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final double salary;
  final double income;
  final double outcome;
  final double balance;

  const _SummaryCard({
    required this.salary,
    required this.income,
    required this.outcome,
    required this.balance,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            blurRadius: 14,
            offset: const Offset(0, 6),
            color: Colors.black.withOpacity(0.06),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: const [
              Icon(Icons.insights_rounded, size: 20),
              SizedBox(width: 8),
              Text(
                "Monthly Summary",
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              _SummaryItem(
                label: "Salary",
                value: money.format(salary),
                icon: Icons.wallet,
                color: Colors.blue,
              ),
              _SummaryItem(
                label: "Income",
                value: money.format(income),
                icon: Icons.arrow_downward,
                color: Colors.green,
              ),
            ],
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              _SummaryItem(
                label: "Outcome",
                value: money.format(outcome),
                icon: Icons.arrow_upward,
                color: Colors.red,
              ),
              _SummaryItem(
                label: "Balance",
                value: money.format(balance),
                icon: Icons.account_balance_wallet,
                color: balance >= 0 ? Colors.green : Colors.red,
                bold: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final bool bold;

  const _SummaryItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: bold ? FontWeight.w900 : FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}




