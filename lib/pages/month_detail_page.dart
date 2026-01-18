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

  Future<void> _deleteTxn(Txn t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete transaction?"),
        content: Text("Delete: ${t.description}"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (ok == true) {
      await AppDb.instance.deleteTxn(t.id ??0);
      await _load();
    }
  }

  Future<void> _editTxn(Txn t) async {
    final descCtrl = TextEditingController(text: t.description);
    final amountCtrl = TextEditingController(text: t.amount.toString());
    String type = t.type; // income / outcome

    final updated = await showDialog<bool>(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text("Edit Transaction"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(labelText: "Description"),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: "Amount"),
              ),
              const SizedBox(height: 10),

              DropdownButtonFormField<String>(
                value: type,
                items: const [
                  DropdownMenuItem(value: "income", child: Text("Income")),
                  DropdownMenuItem(value: "outcome", child: Text("Outcome")),
                ],
                onChanged: (v) => type = v ?? type,
                decoration: const InputDecoration(labelText: "Type"),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
            FilledButton(
              onPressed: () {
                final amount = double.tryParse(amountCtrl.text.trim());
                if (descCtrl.text.trim().isEmpty) return;
                if (amount == null || amount <= 0) return;
                Navigator.pop(context, true);
              },
              child: const Text("Save"),
            ),
          ],
        );
      },
    );

    if (updated == true) {
      final amount = double.parse(amountCtrl.text.trim());

      await AppDb.instance.updateTxn(
        id: t.id ?? 0,
        description: descCtrl.text.trim(),
        amount: amount,
        type: type,
      );

      await _load();
    }
  }

  Future<void> _showRowActions(Txn t) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),

            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text("Edit"),
              onTap: () => Navigator.pop(context, "edit"),
            ),

            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text("Delete", style: TextStyle(color: Colors.red)),
              onTap: () => Navigator.pop(context, "delete"),
            ),

            ListTile(
              leading: const Icon(Icons.close),
              title: const Text("Cancel"),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );

    if (action == "edit") {
      _editTxn(t);
    }

    if (action == "delete") {
      _deleteTxn(t); // ✅ confirm happens here
    }
  }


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
      appBar: CustomAppBarView(title: title, isShowRightIcon: false,isShowBackIcon: true,),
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

            const _LongPressTipCard(),  // ✅ ADD THIS
            const SizedBox(height: 10),

            /// ✅ Horizontal scroll table (but vertical scroll handled by ListView above)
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
                          onLongPress: () => _showRowActions(t),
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
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: kSoftYellow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: DefaultTextStyle(
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 13,
          color: Colors.black,
        ),
        child: Row(
          children: const [
            SizedBox(
              width: 32,
              child: Text("No"),
            ),

            SizedBox(width: 8),

            Expanded(
              flex: 4,
              child: Text("Description"),
            ),

            Expanded(
              flex: 3,
              child: Text("Income", textAlign: TextAlign.right),
            ),

            Expanded(
              flex: 3,
              child: Text("Outcome", textAlign: TextAlign.right),
            ),

            Expanded(
              flex: 3,
              child: Text("Balance", textAlign: TextAlign.right),
            ),

          ],
        ),
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  final int index;
  final Txn txn;
  final double balance;
  final VoidCallback onLongPress;

  const _TableRow({
    required this.index,
    required this.txn,
    required this.balance,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final income = txn.type == 'income' ? txn.amount : 0.0;
    final outcome = txn.type == 'outcome' ? txn.amount : 0.0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onLongPress: onLongPress,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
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
              SizedBox(
                width: 32,
                child: Text("$index", style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 8),

              Expanded(
                flex: 4,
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

              Expanded(
                flex: 3,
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
                flex: 3,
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
                flex: 3,
                child: Text(
                  money.format(balance),
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: balance < 0 ? Colors.red : Colors.black,
                  ),
                ),
              ),
            ],
          ),
        ),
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

class _LongPressTipCard extends StatelessWidget {
  const _LongPressTipCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: const Row(
        children: [
          Icon(Icons.touch_app_rounded, size: 20, color: Color(0xFF334155)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              "Tip: Long press a row to Edit or Delete.",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF334155),
              ),
            ),
          ),
        ],
      ),
    );
  }
}





