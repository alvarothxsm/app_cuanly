import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../core/supabase_client.dart';
import '../core/supabase_diagnostics.dart';

/// Default store name shown when the account has no saved store name.
const defaultStoreName = 'Toko Saya';

class DashboardSummary {
  final String storeName;
  final String storeSubtitle;
  final int monthlyProfit;
  final int weeklyProfit;
  final int productCount;
  final int? availableCount;
  final int soldCount;
  final int dpCount;
  final int targetPercent;
  final List<int> weeklySeries; // 7 values
  final int todayProfit;
  final int dpOutstanding;

  const DashboardSummary({
    required this.storeName,
    required this.storeSubtitle,
    required this.monthlyProfit,
    required this.weeklyProfit,
    required this.productCount,
    this.availableCount,
    required this.soldCount,
    required this.dpCount,
    required this.targetPercent,
    required this.weeklySeries,
    this.todayProfit = 0,
    this.dpOutstanding = 0,
  });

  static const empty = DashboardSummary(
    storeName: defaultStoreName,
    storeSubtitle: 'Mulai kelola produk dan penjualanmu',
    monthlyProfit: 0,
    weeklyProfit: 0,
    productCount: 0,
    availableCount: 0,
    soldCount: 0,
    dpCount: 0,
    targetPercent: 0,
    weeklySeries: [0, 0, 0, 0, 0, 0, 0],
  );
}

class ReportLoadException implements Exception {
  const ReportLoadException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// One real sale row shown in the "Pembeli" report tab.
class ReportTransaction {
  final String group;
  final String title;
  final String subtitle;
  final int amount;

  const ReportTransaction({
    required this.group,
    required this.title,
    required this.subtitle,
    required this.amount,
  });
}

/// One product currently sitting in DP, shown in the "DP" report tab.
class DpItem {
  final String name;
  final String variant;
  final String customerName;
  final String customerPhone;
  final DateTime? dueDate;
  final int price;
  final int dpPaid;
  final int dpRemaining;

  const DpItem({
    required this.name,
    required this.variant,
    this.customerName = '',
    this.customerPhone = '',
    this.dueDate,
    this.price = 0,
    this.dpPaid = 0,
    this.dpRemaining = 0,
  });
}

class ReportSummary {
  final int revenue;
  final int cogs;
  final int expense;
  final int dpReceived;
  final int dpOutstanding;
  final int soldCount;
  final int dpCount;
  final List<ReportTransaction> transactions;
  final List<DpItem> dpItems;

  const ReportSummary({
    required this.revenue,
    required this.cogs,
    required this.expense,
    required this.dpReceived,
    required this.dpOutstanding,
    this.soldCount = 0,
    this.dpCount = 0,
    this.transactions = const [],
    this.dpItems = const [],
  });

  static const empty = ReportSummary(
    revenue: 0,
    cogs: 0,
    expense: 0,
    dpReceived: 0,
    dpOutstanding: 0,
  );

  int get grossProfit => revenue - cogs;
  int get netProfit => grossProfit - expense;
}

class ReportService {
  const ReportService();

  static DashboardSummary? _dashboardCache;
  static final Map<String, ReportSummary> _reportCache =
      <String, ReportSummary>{};
  static String? _cacheUserId;
  static int _epoch = 0;

  /// Drops cached summaries. Called on logout so another account starts empty.
  static void clearCache() {
    _dashboardCache = null;
    _reportCache.clear();
    _cacheUserId = null;
    _epoch++;
  }

  /// If the signed-in account changed, never reuse another user's figures.
  static void _ensureCacheOwner(String? userId) {
    if (_cacheUserId == userId) return;
    _dashboardCache = null;
    _reportCache.clear();
    _cacheUserId = userId;
    _epoch++;
  }

  Future<DashboardSummary> fetchDashboard({bool forceRefresh = false}) async {
    if (!isSupabaseConfigured) return DashboardSummary.empty;

    // Switching accounts must not keep the previous user's charts on screen.
    _ensureCacheOwner(_currentUserId);

    if (!forceRefresh && _dashboardCache != null) return _dashboardCache!;
    final epoch = _epoch;
    final products = await _guardQuery(
      () => supabase.from('products').select('status,dp_remaining'),
      action: 'memuat status produk untuk dashboard',
      table: 'products',
      expectedColumns: productTableColumns,
    );
    final counts = _countProductStatuses(products);
    final soldRows = await _guardQuery(
      () => supabase.from('transactions').select('id').gt('revenue', 0),
      action: 'memuat jumlah barang terjual untuk dashboard',
      table: 'transactions',
      expectedColumns: transactionTableColumns,
    );
    var dpOutstanding = 0;
    for (final row in products) {
      final s = (row['status'] ?? '').toString().toLowerCase();
      if (s == 'dp' || s == 'pending_dp') {
        dpOutstanding += _i(row['dp_remaining']);
      }
    }

    // Real (configured) session: derive every figure from this user's actual
    // Supabase transactions. Days without rows stay at exactly 0.
    final weeklySeries = await _fetchWeeklyProfit();
    final monthlyProfit = await fetchMonthProfit(DateTime.now());
    final weeklyProfit = weeklySeries.fold<int>(0, (sum, v) => sum + v);
    final todayProfit = weeklySeries[DateTime.now().weekday - 1];

    final summary = DashboardSummary(
      storeName: _currentStoreName,
      storeSubtitle: 'Mulai kelola produk dan penjualanmu',
      monthlyProfit: monthlyProfit,
      weeklyProfit: weeklyProfit,
      productCount: counts.available + counts.sold + counts.dp,
      availableCount: counts.available,
      soldCount: soldRows.length,
      dpCount: counts.dp,
      targetPercent: 0,
      weeklySeries: weeklySeries,
      todayProfit: todayProfit,
      dpOutstanding: dpOutstanding,
    );
    // Do not repopulate the cache if the session changed mid-request.
    if (epoch == _epoch) _dashboardCache = summary;
    return summary;
  }

  static ({int sold, int dp, int available}) _countProductStatuses(
    List<Map<String, dynamic>> products,
  ) {
    var sold = 0, dp = 0, available = 0;
    for (final row in products) {
      final s = (row['status'] ?? '').toString().toLowerCase();
      if (s == 'sold' || s == 'terjual') {
        sold++;
      } else if (s == 'dp' || s == 'pending_dp') {
        dp++;
      } else {
        available++;
      }
    }
    return (sold: sold, dp: dp, available: available);
  }

  /// Profit per weekday (Mon..Sun) for the current week, from real rows only.
  ///
  /// Any day without transactions stays 0, so the chart cannot grow on its own.
  Future<List<int>> _fetchWeeklyProfit() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = today.subtract(Duration(days: now.weekday - 1));
    final weekEnd = weekStart.add(const Duration(days: 7));

    final series = List<int>.filled(7, 0);
    final rows = await _fetchTransactions(weekStart, weekEnd);
    for (final row in rows) {
      final created = _createdAt(row);
      if (created == null) continue;
      final index = created.weekday - 1;
      if (index < 0 || index >= series.length) continue;
      series[index] += _netProfit(row);
    }
    return series;
  }

  /// Net profit for the calendar month containing [month], from real rows only.
  Future<int> fetchMonthProfit(DateTime month) async {
    if (!isSupabaseConfigured) return 0;

    final monthStart = DateTime(month.year, month.month, 1);
    final monthEnd = DateTime(month.year, month.month + 1, 1);

    var total = 0;
    final rows = await _fetchTransactions(monthStart, monthEnd);
    for (final row in rows) {
      total += _netProfit(row);
    }
    return total;
  }

  Future<List<Map<String, dynamic>>> _fetchTransactions(
    DateTime start,
    DateTime end,
  ) => _guardQuery(
    () => supabase
        .from('transactions')
        .select('revenue,cogs,expense,created_at')
        .gte('created_at', start.toUtc().toIso8601String())
        .lt('created_at', end.toUtc().toIso8601String()),
    action: 'memuat data laba transaksi',
    table: 'transactions',
    expectedColumns: transactionTableColumns,
  );

  Future<List<Map<String, dynamic>>> _guardQuery(
    Future<dynamic> Function() run, {
    required String action,
    required String table,
    required List<String> expectedColumns,
  }) async {
    try {
      final rows = await run();
      return (rows as List).cast<Map<String, dynamic>>();
    } on PostgrestException catch (error) {
      throw ReportLoadException(
        describeSupabaseError(
          error,
          action: action,
          table: table,
          expectedColumns: expectedColumns,
        ),
      );
    } catch (error) {
      if (error is ReportLoadException) rethrow;
      throw ReportLoadException(
        'Gagal $action pada tabel public.$table: $error',
      );
    }
  }

  static DateTime? _createdAt(Map<String, dynamic> row) {
    final raw = row['created_at'];
    if (raw == null) return null;
    return DateTime.tryParse(raw.toString())?.toLocal();
  }

  static int _netProfit(Map<String, dynamic> row) =>
      _i(row['revenue']) - _i(row['cogs']) - _i(row['expense']);

  static String _dayGroup(DateTime? created) {
    if (created == null) return 'Transaksi';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(created.year, created.month, created.day);
    final diff = today.difference(date).inDays;
    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Kemarin';
    return _shortDate(date);
  }

  static String _shortDate(DateTime date) =>
      '${date.day} ${_monthShort[date.month - 1]} ${date.year}';

  Future<ReportSummary> fetchReport(
    String month, {
    bool forceRefresh = false,
  }) async {
    if (!isSupabaseConfigured) return ReportSummary.empty;

    // Switching accounts must not keep the previous user's report on screen.
    _ensureCacheOwner(_currentUserId);

    if (!forceRefresh) {
      final cached = _reportCache[month];
      if (cached != null) return cached;
    }
    final epoch = _epoch;
    final range = _monthRange(month);
    // Expected table: public.transactions(revenue, cogs, expense, dp_received, dp_outstanding, created_at, ...)
    final results = await Future.wait([
      _guardQuery(
        () => supabase
            .from('transactions')
            .select(
              'revenue,cogs,expense,dp_received,dp_outstanding,note,created_at',
            )
            .gte('created_at', range.start.toUtc().toIso8601String())
            .lt('created_at', range.end.toUtc().toIso8601String())
            .order('created_at', ascending: false),
        action: 'memuat transaksi laporan',
        table: 'transactions',
        expectedColumns: transactionTableColumns,
      ),
      _guardQuery(
        () => supabase
            .from('products')
            .select()
            .order('created_at', ascending: false),
        action: 'memuat produk laporan',
        table: 'products',
        expectedColumns: productTableColumns,
      ),
    ]);
    final list = results[0];
    final products = results[1];
    final counts = _countProductStatuses(products);
    final dpItems = <DpItem>[];
    for (final p in products) {
      final status = (p['status'] ?? '').toString().toLowerCase();
      if (status != 'dp' && status != 'pending_dp') continue;
      final name = (p['name'] ?? '').toString().trim();
      if (name.isEmpty) continue;
      final price = _i(p['price']);
      final dpPaid = _i(p['dp_paid']);
      final rawRemaining = _i(p['dp_remaining']);
      final fallbackRemaining = price - dpPaid;
      final dpRemaining = rawRemaining > 0
          ? rawRemaining
          : (fallbackRemaining > 0 ? fallbackRemaining : 0);
      dpItems.add(
        DpItem(
          name: name,
          variant: (p['variant'] ?? '').toString().trim(),
          customerName: (p['customer_name'] ?? '').toString().trim(),
          customerPhone: (p['customer_phone'] ?? '').toString().trim(),
          dueDate: _optionalDate(p['dp_due_date']),
          price: price,
          dpPaid: dpPaid,
          dpRemaining: dpRemaining,
        ),
      );
    }

    int revenue = 0, cogs = 0, expense = 0, dpReceived = 0, dpOut = 0;
    var soldCount = 0;
    final transactions = <ReportTransaction>[];
    for (final r in list) {
      revenue += _i(r['revenue']);
      cogs += _i(r['cogs']);
      expense += _i(r['expense']);
      dpReceived += _i(r['dp_received']);
      dpOut += _i(r['dp_outstanding']);

      final amount = _i(r['revenue']);
      if (amount <= 0) continue;
      soldCount++;
      final created = _createdAt(r);
      final note = (r['note'] ?? '').toString().trim();
      transactions.add(
        ReportTransaction(
          group: _dayGroup(created),
          title: note.isEmpty ? 'Transaksi penjualan' : note,
          subtitle: created == null
              ? 'Lunas'
              : '${_shortDate(created)} · Lunas',
          amount: amount,
        ),
      );
    }

    final summary = ReportSummary(
      revenue: revenue,
      cogs: cogs,
      expense: expense,
      dpReceived: dpReceived,
      dpOutstanding: dpOut,
      soldCount: soldCount,
      dpCount: counts.dp,
      transactions: transactions,
      dpItems: dpItems,
    );
    if (epoch == _epoch) _reportCache[month] = summary;
    return summary;
  }

  String? get _currentUserId => supabase.auth.currentUser?.id;

  String get _currentStoreName {
    final meta = supabase.auth.currentUser?.userMetadata;
    final name = (meta?['store_name'] ?? meta?['full_name'] ?? '')
        .toString()
        .trim();
    return name.isEmpty ? defaultStoreName : name;
  }
}

DateTime? _optionalDate(Object? v) {
  if (v == null) return null;
  if (v is DateTime) return v;
  return DateTime.tryParse(v.toString());
}

int _i(Object? v) =>
    v is int ? v : (v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0);

const _monthShort = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

const _monthNumbers = <String, int>{
  'jan': 1,
  'feb': 2,
  'mar': 3,
  'apr': 4,
  'mei': 5,
  'may': 5,
  'jun': 6,
  'jul': 7,
  'agu': 8,
  'aug': 8,
  'sep': 9,
  'okt': 10,
  'oct': 10,
  'nov': 11,
  'des': 12,
  'dec': 12,
};

({DateTime start, DateTime end}) _monthRange(String month) {
  final parts = month.trim().split(RegExp(r'\s+'));
  if (parts.length != 2) {
    throw FormatException('Bulan tidak valid: $month');
  }
  final monthNumber = _monthNumbers[parts[0].toLowerCase()];
  final year = int.tryParse(parts[1]);
  if (monthNumber == null || year == null) {
    throw FormatException('Bulan tidak valid: $month');
  }
  return (
    start: DateTime(year, monthNumber),
    end: DateTime(year, monthNumber + 1),
  );
}
