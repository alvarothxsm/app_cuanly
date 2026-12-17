import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/app_data_refresh.dart';
import '../../core/rupiah_input_formatter.dart';
import '../../services/expense_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_date_field.dart';
import '../../widgets/ui_helpers.dart';

class RecordExpenseScreen extends StatefulWidget {
  const RecordExpenseScreen({super.key});

  @override
  State<RecordExpenseScreen> createState() => _RecordExpenseScreenState();
}

class _RecordExpenseScreenState extends State<RecordExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _amountFocus = FocusNode();
  final _service = const ExpenseService();

  DateTime _date = DateTime.now();
  bool _isSaving = false;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  int get _amount => parseRupiah(_amountController.text);

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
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
    if (!valid) return;
    if (_amount <= 0) {
      _showMessage('Jumlah pengeluaran harus lebih dari 0.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      await _service.recordExpense(
        amount: _amount,
        category: _noteController.text.trim(),
        note: '',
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
                const SizedBox(height: 22),
                AppDateField(
                  label: 'Tanggal',
                  date: _date,
                  onTap: _pickDate,
                  showTodayPrefix: true,
                ),
                const SizedBox(height: 20),
                _fieldLabel('Untuk apa?'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _noteController,
                  textCapitalization: TextCapitalization.sentences,
                  style: TextStyle(
                    color: context.appColors.textPrimary,
                    fontSize: 14,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Contoh: bensin, plastik kemasan',
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Keterangan pengeluaran wajib diisi';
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
    return AppCard(
      padding: const EdgeInsets.all(20),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppColors.brandBlue700,
          AppColors.brandBlue600,
          AppColors.brandBlue500,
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Text(
                'Rp',
                style: TextStyle(
                  color: AppColors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  controller: _amountController,
                  focusNode: _amountFocus,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [RupiahInputFormatter()],
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: false,
                    hintText: '0',
                    hintStyle: TextStyle(
                      color: AppColors.white.withValues(alpha: 0.45),
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                    contentPadding: const EdgeInsets.only(bottom: 6),
                    border: _underline(0.35),
                    enabledBorder: _underline(0.35),
                    focusedBorder: _underline(1.0),
                    disabledBorder: _underline(0.35),
                    errorBorder: _underline(0.7),
                    focusedErrorBorder: _underline(1.0),
                    errorStyle: const TextStyle(
                      color: Color(0xFFFFDAD5),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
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
              ),
            ],
          ),
        ],
      ),
    );
  }

  UnderlineInputBorder _underline(double alpha) => UnderlineInputBorder(
    borderSide: BorderSide(
      color: AppColors.white.withValues(alpha: alpha),
      width: 1.4,
    ),
  );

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

