import 'package:intl/intl.dart';

final money = NumberFormat("#,##0.00");

String ymKey(int year, int month) => "$year-${month.toString().padLeft(2, '0')}";

String toYmd(DateTime d) {
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return "$y-$m-$day";
}

String monthName(int month) => DateFormat.MMMM().format(DateTime(2000, month, 1));