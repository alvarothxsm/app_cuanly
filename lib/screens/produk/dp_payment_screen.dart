import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/app_data_refresh.dart';
import '../../core/rupiah_input_formatter.dart';
import '../../services/product_service.dart';
import '../../services/sale_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_date_field.dart';
import '../../widgets/ui_helpers.dart';

enum DpPaymentType { downPayment, settlement }

class DpPaymentScreen extends StatefulWidget {
  const DpPaymentScreen({super.key, required this.product, required this.type});

  final Product product;
  final DpPaymentType type;

  @override
  State<DpPaymentScreen> createState() => _DpPaymentScreenState();
}

class _DpPaymentScreenState extends State<DpPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _amountFocus = FocusNode();
  final _saleService = const SaleService();

  late DateTime _dueDate;
  bool _isSaving = false;

  bool get _isDownPayment => widget.type == DpPaymentType.downPayment;

  int get _amount => parseRupiah(_amountController.text);

  int get _dpRemaining {
    final raw = widget.product.dpRemaining > 0
        ? widget.product.dpRemaining
        : widget.product.price - widget.product.dpPaid;
    return raw < 0 ? 0 : raw;
  }

  int get _presetBase => _isDownPayment ? widget.product.price : _dpRemaining;

  int _presetValue(double ratio) => (_presetBase * ratio).round();

  int get _dpPaidAfter =>
      _isDownPayment ? _amount : widget.product.dpPaid + _amount;

  int get _remainingAfter {
    final remaining = _presetBase - _amount;
    return remaining < 0 ? 0 : remaining;
  }

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    _nameController.text = product.customerName;
    _phoneController.text = product.customerPhone;
    _dueDate = product.dpDueDate ?? DateTime.now().add(const Duration(days: 7));
    if (!_isDownPayment) {
      _amountController.text = formatRupiahDigits(_dpRemaining);
    }
    _amountController.addListener(_refreshAmount);
  }

  @override
  void dispose() {
    _amountController
      ..removeListener(_refreshAmount)
      ..dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  void _refreshAmount() => setState(() {});

  void _setAmount(int value) {
    final text = formatRupiahDigits(value);
    _amountController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _selectPreset(double ratio) {
    final value = _presetValue(ratio);
    final maxValue = _presetBase;
    _setAmount(value > maxValue ? maxValue : value);
  }

  bool _isPresetSelected(double ratio) {
    final value = _presetValue(ratio);
    return value > 0 && _amount == value;
  }

  bool get _isCustomSelected {
    if (_amount <= 0) return false;
    return !_isPresetSelected(0.25) && !_isPresetSelected(0.5);
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial = _dueDate.isBefore(today) ? today : _dueDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: today.add(const Duration(days: 365)),
      helpText: 'Pilih tanggal jatuh tempo',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked == null || !mounted) return;
    setState(() => _dueDate = picked);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    if (_isSaving) return;
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final customerName = _nameController.text.trim();
    final customerPhone = _phoneController.text.trim();

    setState(() => _isSaving = true);
    try {
      if (_isDownPayment) {
        await _saleService.recordDp(
          widget.product,
          downPayment: _amount,
          customerName: customerName,
          customerPhone: customerPhone,
          dueDate: _dueDate,
        );
      } else {
        await _saleService.payDp(
          widget.product,
          amount: _amount,
          customerName: customerName,
          customerPhone: customerPhone,
          dueDate: _dueDate,
        );
      }
      if (!mounted) return;
      AppDataRefresh.notifyChanged();
      final settled =
          !_isDownPayment && _amount >= _dpRemaining && _dpRemaining > 0;
      _showMessage(
        _isDownPayment
            ? 'DP ${formatRupiah(_amount)} berhasil dicatat'
            : settled
            ? 'DP ${widget.product.name} berhasil dilunasi'
            : 'Pembayaran DP berhasil dicatat',
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      _showMessage(
        error is SaleSaveException
            ? error.message
            : error is ProductSaveException
            ? error.message
            : 'Gagal menyimpan pembayaran DP. Coba lagi.',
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
          'Pembayaran DP',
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
                _buildProductCard(),
                const SizedBox(height: 20),
                _fieldLabel(_isDownPayment ? 'Nominal DP' : 'Nominal bayar'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _amountController,
                  focusNode: _amountFocus,
                  autofocus: _isDownPayment,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [RupiahInputFormatter()],
                  style: TextStyle(
                    color: context.appColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                  decoration: const InputDecoration(
                    hintText: '0',
                    prefixText: 'Rp ',
                  ),
                  validator: (value) {
                    final amount = parseRupiah(value ?? '');
                    if (amount <= 0) {
                      return _isDownPayment
                          ? 'Nominal DP wajib diisi'
                          : 'Nominal pembayaran wajib diisi';
                    }
                    if (_isDownPayment) {
                      if (widget.product.price <= 0) {
                        return 'Harga jual produk belum diatur';
                      }
                      if (amount >= widget.product.price) {
                        return 'DP harus kurang dari harga jual';
                      }
                    } else if (amount > _dpRemaining) {
                      return 'Pembayaran melebihi sisa DP';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _PresetChip(
                      label: '25%',
                      selected: _isPresetSelected(0.25),
                      onTap: () => _selectPreset(0.25),
                    ),
                    _PresetChip(
                      label: '50%',
                      selected: _isPresetSelected(0.5),
                      onTap: () => _selectPreset(0.5),
                    ),
                    _PresetChip(
                      label: 'Lainnya',
                      selected: _isCustomSelected,
                      onTap: () => _amountFocus.requestFocus(),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                _buildSummaryCard(),
                const SizedBox(height: 22),
                _fieldLabel('Data pembeli'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  style: TextStyle(
                    color: context.appColors.textPrimary,
                    fontSize: 14,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Nama pembeli',
                    hintText: 'Contoh: Budi Santoso',
                    prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Nama pembeli wajib diisi';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s]')),
                  ],
                  style: TextStyle(
                    color: context.appColors.textPrimary,
                    fontSize: 14,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Nomor telepon / WhatsApp',
                    hintText: 'Contoh: 081234567890',
                    prefixIcon: Icon(Icons.phone_outlined, size: 20),
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Nomor telepon wajib diisi';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                AppDateField(
                  label: 'Janji pelunasan',
                  date: _dueDate,
                  onTap: _pickDueDate,
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: AppButton(
                    label: _isDownPayment
                        ? 'Simpan DP'
                        : (_amount >= _dpRemaining && _dpRemaining > 0
                              ? 'Lunasi DP'
                              : 'Simpan pembayaran'),
                    loadingLabel: 'Menyimpan...',
                    isLoading: _isSaving,
                    height: 50,
                    onPressed: _save,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProductCard() {
    final product = widget.product;
    final subtitle = product.displayCategory.isEmpty
        ? product.variant
        : product.displayCategory;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: context.appColors.blue100,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.shopping_bag_outlined,
              color: context.appColors.blue600,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.appColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtitle.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.appColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  formatRupiah(product.price),
                  style: TextStyle(
                    color: context.appColors.blue700,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    final remaining = _remainingAfter;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.appColors.blue200),
      ),
      child: Column(
        children: [
          InfoRow(
            label: 'Harga Barang',
            value: formatRupiah(widget.product.price),
            valueColor: context.appColors.textPrimary,
          ),
          const SizedBox(height: 12),
          InfoRow(
            label: 'DP Dibayarkan',
            value: formatRupiah(_dpPaidAfter),
            valueColor: context.appColors.blue600,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1),
          ),
          InfoRow(
            label: 'Sisa Pembayaran',
            value: formatRupiah(remaining),
            valueColor: remaining == 0
                ? context.appColors.success
                : context.appColors.blue700,
            bold: true,
          ),
        ],
      ),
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

class _PresetChip extends StatelessWidget {
  const _PresetChip({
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
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? context.appColors.blue600
              : context.appColors.surface,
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
