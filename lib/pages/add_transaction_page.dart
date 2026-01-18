import 'package:flutter/material.dart';
import 'package:hmc_expense/common_widgets/custom_app_bar_view.dart';
import '../db/app_db.dart';
import '../models/MonthlyBudget.dart';
import '../utils/format.dart';

class AddTransactionPage extends StatefulWidget {
  final int year;
  final int month;

  const AddTransactionPage({
    super.key,
    required this.year,
    required this.month,
  });

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  DateTime date = DateTime.now();
  String type = 'outcome'; // default
  final descCtrl = TextEditingController();
  final amountCtrl = TextEditingController();

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2035, 12, 31),
      initialDate: date,
    );
    if (picked != null) setState(() => date = picked);
  }

  Future<void> _save() async {
    final desc = descCtrl.text.trim();
    final amount = double.tryParse(amountCtrl.text.trim());

    if (desc.isEmpty) return;
    if (amount == null || amount <= 0) return;

    final txn = Txn(
      date: toYmd(date),
      year: widget.year,
      month: widget.month,
      type: type,
      description: desc,
      amount: amount,
    );

    await AppDb.instance.insertTxn(txn);

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final title = "Add Transaction (${monthName(widget.month)} ${widget.year})";

    return Scaffold(
      appBar: CustomAppBarView(title: title, isShowRightIcon: false,isShowBackIcon: true,),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Type
            DropdownButtonFormField<String>(
              value: type,
              items: const [
                DropdownMenuItem(value: 'income', child: Text('Income')),
                DropdownMenuItem(value: 'outcome', child: Text('Outcome')),
              ],
              onChanged: (v) => setState(() => type = v ?? 'outcome'),
              decoration: const InputDecoration(labelText: "Type"),
            ),
            const SizedBox(height: 12),

            // Date
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(12),
              child: InputDecorator(
                decoration: const InputDecoration(labelText: "Date"),
                child: Row(
                  children: [
                    Text(toYmd(date)),
                    const Spacer(),
                    const Icon(Icons.date_range),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Description
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: "Description"),
            ),
            const SizedBox(height: 12),

            // Amount
            TextField(
              controller: amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: "Amount"),
            ),

            const Spacer(),

            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                child: const Text("Save"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
