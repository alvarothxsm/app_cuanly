import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

/// Canonical columns expected by the app. Keep these in sync with
/// `supabase_schema.sql`; diagnostics name them when a DB error occurs.
const productTableColumns = <String>[
  'id',
  'user_id',
  'name',
  'variant',
  'category',
  'purchase_price',
  'image_url',
  'price',
  'stock',
  'status',
  'dp_paid',
  'dp_remaining',
  'customer_name',
  'customer_phone',
  'dp_due_date',
  'created_at',
  'updated_at',
];

const transactionTableColumns = <String>[
  'id',
  'user_id',
  'month',
  'revenue',
  'cogs',
  'expense',
  'dp_received',
  'dp_outstanding',
  'note',
  'created_at',
  'updated_at',
];

void logCuanlyWarning(String message) {
  debugPrint('[Cuanly][Peringatan] $message');
}

/// Builds a clear UI/console message for PostgREST failures, including the
/// affected table, expected columns, and raw Supabase diagnostics.
String describeSupabaseError(
  PostgrestException error, {
  required String action,
  required String table,
  required List<String> expectedColumns,
}) {
  final message = error.message.trim();
  final lower = message.toLowerCase();
  final code = (error.code ?? '').trim();
  final details = (error.details ?? '').toString().trim();
  final hint = (error.hint ?? '').trim();

  final isMissingColumn =
      code == 'PGRST204' ||
      (lower.contains('column') &&
          (lower.contains('could not find') ||
              lower.contains('does not exist') ||
              lower.contains('not found')));
  final isMissingTable =
      code == '42P01' ||
      code == 'PGRST205' ||
      ((lower.contains('relation') || lower.contains('table')) &&
          (lower.contains('does not exist') ||
              lower.contains('could not find') ||
              lower.contains('not found')));
  final isRls =
      code == '42501' ||
      lower.contains('row-level security') ||
      lower.contains('permission denied') ||
      lower.contains('not authorized');

  final kind = isMissingColumn
      ? 'kolom database tidak ditemukan'
      : isMissingTable
      ? 'tabel database tidak ditemukan'
      : isRls
      ? 'akses ditolak (RLS/policy)'
      : 'kesalahan database';

  final parts = <String>[
    'Gagal $action pada tabel public.$table: $kind.',
    'Kolom yang diharapkan: ${expectedColumns.join(', ')}.',
    if (message.isNotEmpty) 'Pesan Supabase: $message.',
    if (code.isNotEmpty) 'Kode: $code.',
    if (details.isNotEmpty) 'Detail: $details.',
    if (hint.isNotEmpty) 'Saran: $hint.',
  ];
  final text = parts.join(' ');
  debugPrint('[Cuanly][Supabase] $text');
  return text;
}

/// Message for writes that complete without an error but affect no rows,
/// which usually means a Row Level Security policy rejected the operation.
String describeAffectedZeroRows({
  required String action,
  required String table,
}) {
  final text =
      'Gagal $action pada tabel public.$table: tidak ada baris yang berubah. '
      'Kemungkinan akses ditolak oleh RLS/policy atau data tidak ditemukan. '
      'Periksa policy SELECT/INSERT/UPDATE/DELETE untuk tabel public.$table.';
  debugPrint('[Cuanly][Supabase] $text');
  return text;
}
