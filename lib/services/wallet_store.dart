import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/wallet_entry.dart';

class WalletStore extends ChangeNotifier {
  static const _entriesKey = 'swa_entries_v3';
  static const _budgetKey = 'swa_budget_v2';
  static const _goalKey = 'swa_goal_v2';

  final List<WalletEntry> entries = [];

  double monthlyBudget = 5000;
  double savingsGoal = 10000;

  double get income => _sum('Income');
  double get expenses => _sum('Expense');
  double get balance => income - expenses;

  double _sum(String type) {
    return entries
        .where((e) => e.type == type)
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  double get thisMonthExpenses => _thisMonth('Expense');
  double get thisMonthIncome => _thisMonth('Income');

  double _thisMonth(String type) {
    final now = DateTime.now();

    return entries
        .where((e) =>
            e.type == type &&
            e.date.year == now.year &&
            e.date.month == now.month)
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();

    monthlyBudget = prefs.getDouble(_budgetKey) ??
        prefs.getDouble('swa_monthly_budget_v1') ??
        5000;

    savingsGoal = prefs.getDouble(_goalKey) ??
        prefs.getDouble('swa_savings_goal_v1') ??
        10000;

    final raw = prefs.getString(_entriesKey) ??
        prefs.getString('swa_entries_v2') ??
        prefs.getString('student_wallet_transactions_v1');

    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;

        entries
          ..clear()
          ..addAll(
            decoded.map(
              (x) => WalletEntry.fromJson(
                Map<String, dynamic>.from(x as Map),
              ),
            ),
          );

        entries.sort((a, b) => b.date.compareTo(a.date));
      } catch (_) {
        // Ignore invalid old data instead of crashing.
      }
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _entriesKey,
      jsonEncode(entries.map((e) => e.toJson()).toList()),
    );

    await prefs.setDouble(_budgetKey, monthlyBudget);
    await prefs.setDouble(_goalKey, savingsGoal);
  }

  Future<void> upsert(WalletEntry entry) async {
    final index = entries.indexWhere((e) => e.id == entry.id);

    if (index < 0) {
      entries.insert(0, entry);
    } else {
      entries[index] = entry;
    }

    entries.sort((a, b) => b.date.compareTo(a.date));

    await _save();
    notifyListeners();
  }

  Future<void> remove(String id) async {
    entries.removeWhere((e) => e.id == id);
    await _save();
    notifyListeners();
  }

  Future<void> setTargets(double budget, double goal) async {
    monthlyBudget = budget;
    savingsGoal = goal;

    await _save();
    notifyListeners();
  }
}
