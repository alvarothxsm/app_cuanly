import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/app_data_refresh.dart';
import '../../core/rupiah_input_formatter.dart';
import '../../services/expense_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_date_field.dart';

class RecordExpenseScreen extends StatefulWidget {
  const RecordExpenseScreen({super.key});

  @override
  State<RecordExpenseScreen> createState() => _RecordExpenseScreenState();
}

class _RecordExpenseScreenState extends State<RecordExpenseScreen> {
  static const _categories = <String>['Transportasi', 'Packaging', 'Lainnya'];
  static const _quickAmounts = <int>[50000, 100000, 200000];

  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _amountFocus = FocusNode();
  final _service = const ExpenseService();

  String? _selectedCategory;
  DateTime _date = DateTime.now();
  bool _isSaving = false;
  bool _categoryMissing = false;

  @override
  void initState() {
    super.initState();
    _amountController.addListener(_refreshAmount);
  }

  @override
  void dispose() {
    _amountController
      ..removeListener(_refreshAmount)
      ..dispose();
    _noteController.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  int get _amount => parseRupiah(_amountController.text);

  void _refreshAmount() => setState(() {});

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _setAmount(int value) {
    final text = formatRupiahDigits(value);
    _amountController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'Pilih tanggal',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked == null || !mounted) return;
    setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (_isSaving) return;
    FocusScope.of(context).unfocus();

    final valid = _formKey.currentState?.validate() ?? false;
    if (_selectedCategory == null) {
      setState(() => _categoryMissing = true);
    }
    if (!valid || _selectedCategory == null) return;
    if (_amount <= 0) {
      _showMessage('Jumlah pengeluaran harus lebih dari 0.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      await _service.recordExpense(
        amount: _amount,
        category: _selectedCategory!,
        note: _noteController.text,
        date: _date,
      );
      if (!mounted) return;
      AppDataRefresh.notifyChanged();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Pengeluaran berhasil dicatat')),
        );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      _showMessage(
        error is ExpenseSaveException
            ? error.message
            : 'Gagal menyimpan pengeluaran. Coba lagi.',
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.background,
      appBar: AppBar(
        backgroundColor: context.appColors.background,
        surfaceTintColor: AppColors.transparent,
        centerTitle: true,
        title: Text(
          'Catat Pengeluaran',
          style: TextStyle(
            color: context.appColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildAmountCard(),
                const SizedBox(height: 12),
                _buildQuickAmounts(),
                const SizedBox(height: 22),
                AppDateField(
                  label: 'Tanggal',
                  date: _date,
                  onTap: _pickDate,
                  showTodayPrefix: true,
                ),
                const SizedBox(height: 20),
                _fieldLabel('Kategori'),
                const SizedBox(height: 8),
                _buildCategoryChips(),
                if (_categoryMissing) ...[
                  const SizedBox(height: 6),
                  const Text(
                    'Pilih kategori pengeluaran',
                    style: TextStyle(
                      color: AppColors.danger,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                _fieldLabel('Detail pengeluaran'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _noteController,
                  minLines: 2,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  style: TextStyle(
                    color: context.appColors.textPrimary,
                    fontSize: 14,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Contoh: ongkir kirim, plastik & box',
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Detail pengeluaran wajib diisi';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 28),
                Align(
                  alignment: Alignment.centerRight,
                  child: SizedBox(
                    width: 180,
                    child: AppButton(
                      label: 'Simpan',
                      loadingLabel: 'Menyimpan...',
                      isLoading: _isSaving,
                      height: 50,
                      onPressed: _save,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAmountCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.brandBlue700,
            AppColors.brandBlue600,
            AppColors.brandBlue500,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: context.appColors.blue600.withValues(alpha: 0.26),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Jumlah pengeluaran',
            style: TextStyle(
              color: AppColors.white.withValues(alpha: 0.75),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _amountController,
            focusNode: _amountFocus,
            keyboardType: TextInputType.number,
            inputFormatters: const [RupiahInputFormatter()],
            cursorColor: AppColors.white,
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
            decoration: InputDecoration(
              filled: false,
              isDense: true,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              errorStyle: TextStyle(
                color: AppColors.white.withValues(alpha: 0.90),
                fontSize: 11,
              ),
              hintText: '0',
              hintStyle: TextStyle(
                color: AppColors.white.withValues(alpha: 0.45),
                fontSize: 32,
                fontWeight: FontWeight.w800,
              ),
              prefixText: 'Rp ',
              prefixStyle: TextStyle(
                color: AppColors.white.withValues(alpha: 0.70),
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            validator: (value) {
              if ((value ?? '').trim().isEmpty) {
                return 'Jumlah pengeluaran wajib diisi';
              }
              if (parseRupiah(value ?? '') <= 0) {
                return 'Jumlah harus lebih dari 0';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAmounts() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final value in _quickAmounts)
          _QuickAmountChip(
            label: formatRupiahDigits(value),
            selected: _amount == value,
            onTap: () => _setAmount(value),
          ),
        _QuickAmountChip(
          label: 'Pilih',
          selected: false,
          onTap: () => _amountFocus.requestFocus(),
        ),
      ],
    );
  }

  Widget _buildCategoryChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final category in _categories)
          _CategoryChip(
            label: category,
            selected: category == _selectedCategory,
            onTap: () => setState(() {
              _selectedCategory = category;
              _categoryMissing = false;
            }),
          ),
      ],
    );
  }

  Widget _fieldLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        color: context.appColors.textPrimary,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _QuickAmountChip extends StatelessWidget {
  const _QuickAmountChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? context.appColors.blue100
              : context.appColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? context.appColors.blue500
                : context.appColors.blue200,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: context.appColors.blue700,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? null : context.appColors.surface,
          gradient: selected
              ? LinearGradient(
                  colors: [AppColors.brandBlue600, AppColors.brandBlue500],
                )
              : null,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? context.appColors.blue600
                : context.appColors.blue200,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.white : context.appColors.blue700,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
