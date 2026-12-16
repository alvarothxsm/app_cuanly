import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../core/date_labels.dart';
import '../core/supabase_client.dart';
import '../core/supabase_diagnostics.dart';
import 'report_service.dart';

class ExpenseSaveException implements Exception {
  const ExpenseSaveException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Stores operating expenses as expense-only transaction rows.
///
/// Reports already sum `transactions.expense`, so a recorded expense shows up
/// in the monthly profit and expense breakdown without a separate table.
class ExpenseService {
  const ExpenseService();

  Future<void> recordExpense({
    required int amount,
    required String category,
    required String note,
    required DateTime date,
  }) async {
    if (!isSupabaseConfigured) return;

    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      throw const ExpenseSaveException(
        'Sesi tidak ditemukan. Silakan masuk ulang.',
      );
    }

    final details = note.trim();
    try {
      final rows = await supabase
          .from('transactions')
          .insert({
            'month': formatMonthYearId(date),
            'revenue': 0,
            'cogs': 0,
            'expense': amount,
            'dp_received': 0,
            'dp_outstanding': 0,
            'note': details.isEmpty ? category : '$category · $details',
            'created_at': date.toUtc().toIso8601String(),
          })
          .select('id');
      if (rows.isEmpty) {
        throw ExpenseSaveException(
          describeAffectedZeroRows(
            action: 'mencatat pengeluaran',
            table: 'transactions',
          ),
        );
      }
    } on PostgrestException catch (error) {
      throw ExpenseSaveException(
        describeSupabaseError(
          error,
          action: 'mencatat pengeluaran',
          table: 'transactions',
          expectedColumns: transactionTableColumns,
        ),
      );
    }
    ReportService.clearCache();
  }
}
