import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/app_data_refresh.dart';
import '../../core/rupiah_input_formatter.dart';
import '../../core/supabase_diagnostics.dart';
import '../../services/product_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_date_field.dart';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key, this.product});

  final Product? product;

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  static const _defaultCategories = <String>[
    'james boogie',
    'tshirt',
    'Sepatu',
    'stone island',
    'jacket all',
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _purchaseController = TextEditingController();
  final _sellingController = TextEditingController();
  final _stockController = TextEditingController();
  final _service = const ProductService();
  final _imagePicker = ImagePicker();

  late final List<String> _categories;
  String? _selectedCategory;
  DateTime _date = DateTime.now();
  Uint8List? _imageBytes;
  String? _imageName;
  String? _existingImageUrl;
  bool _isSaving = false;
  bool _categoryMissing = false;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    _categories = List<String>.of(_defaultCategories);
    final product = widget.product;
    if (product != null) {
      _nameController.text = product.name;
      _purchaseController.text = formatRupiahDigits(product.purchasePrice);
      _sellingController.text = formatRupiahDigits(product.price);
      _stockController.text = product.stock.toString();
      _date = product.createdAt ?? DateTime.now();
      _existingImageUrl = product.imageUrl;
      final category = product.displayCategory;
      if (category.isNotEmpty) {
        final existing = _categories.where(
          (item) => item.toLowerCase() == category.toLowerCase(),
        );
        if (existing.isEmpty) _categories.insert(0, category);
        _selectedCategory = existing.isEmpty ? category : existing.first;
      }
    }
    _purchaseController.addListener(_refreshProfit);
    _sellingController.addListener(_refreshProfit);
  }

  @override
  void dispose() {
    _purchaseController
      ..removeListener(_refreshProfit)
      ..dispose();
    _sellingController
      ..removeListener(_refreshProfit)
      ..dispose();
    _nameController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  int get _purchasePrice => parseRupiah(_purchaseController.text);
  int get _sellingPrice => parseRupiah(_sellingController.text);
  int get _profit => _sellingPrice - _purchasePrice;

  void _refreshProfit() => setState(() {});

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickImage() async {
    if (_isSaving) return;
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _imageBytes = bytes;
        _imageName = picked.name;
      });
    } catch (_) {
      if (!mounted) return;
      _showMessage('Tidak bisa membuka galeri. Coba lagi.');
    }
  }

  void _removeImage() {
    if (_isSaving) return;
    setState(() {
      _imageBytes = null;
      _imageName = null;
      _existingImageUrl = null;
    });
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

  Future<void> _addCategory() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: context.appColors.surface,
          surfaceTintColor: AppColors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            'Kategori baru',
            style: TextStyle(
              color: context.appColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            style: TextStyle(
              color: context.appColors.textPrimary,
              fontSize: 14,
            ),
            decoration: const InputDecoration(hintText: 'Contoh: Hoodie'),
            onSubmitted: (value) =>
                Navigator.of(dialogContext).pop(value.trim()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text.trim()),
              style: ElevatedButton.styleFrom(
                backgroundColor: context.appColors.primary,
                foregroundColor: AppColors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Tambah',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (!mounted || result == null || result.isEmpty) return;

    final existing = _categories.where(
      (category) => category.toLowerCase() == result.toLowerCase(),
    );
    setState(() {
      if (existing.isEmpty) _categories.add(result);
      _selectedCategory = existing.isEmpty ? result : existing.first;
      _categoryMissing = false;
    });
  }

  Future<void> _save() async {
    if (_isSaving) return;
    FocusScope.of(context).unfocus();

    final valid = _formKey.currentState?.validate() ?? false;
    final category = _selectedCategory;
    if (category == null) {
      setState(() => _categoryMissing = true);
    }
    if (!valid || category == null) return;

    setState(() => _isSaving = true);

    try {
      var photoFailed = false;
      String? imageUrl = _existingImageUrl;
      if (_imageBytes != null) {
        try {
          imageUrl = await _service.uploadProductImage(
            bytes: _imageBytes!,
            fileName: _imageName ?? 'produk.jpg',
          );
        } catch (error) {
          // The product is still useful without its photo; keep saving it.
          logCuanlyWarning('Gagal mengunggah foto: $error');
          photoFailed = true;
          imageUrl = _existingImageUrl;
        }
      }

      final product = widget.product;
      if (product != null) {
        final stock = int.tryParse(_stockController.text) ?? 0;
        await _service.updateProduct(
          id: product.id,
          name: _nameController.text,
          category: category,
          purchasePrice: _purchasePrice,
          price: _sellingPrice,
          stock: stock,
          date: _date,
          imageUrl: imageUrl,
          // Produk yang sedang DP tidak diubah statusnya.
          status: product.status == ProductStatus.dp
              ? null
              : stock > 0
              ? ProductStatus.available
              : ProductStatus.sold,
        );
      } else {
        await _service.createProduct(
          name: _nameController.text,
          category: category,
          purchasePrice: _purchasePrice,
          price: _sellingPrice,
          stock: int.tryParse(_stockController.text) ?? 0,
          date: _date,
          imageUrl: imageUrl,
        );
      }

      if (!mounted) return;
      AppDataRefresh.notifyChanged();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              photoFailed
                  ? 'Produk tersimpan, tetapi foto gagal diunggah'
                  : _isEditing
                  ? 'Produk berhasil diperbarui'
                  : 'Produk berhasil disimpan',
            ),
          ),
        );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      _showMessage(
        error is ProductSaveException
            ? error.message
            : _isEditing
            ? 'Gagal memperbarui produk. Coba lagi.'
            : 'Gagal menyimpan produk. Coba lagi.',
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
          _isEditing ? 'Edit Produk' : 'Tambah Produk',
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
                _buildPhotoPicker(),
                const SizedBox(height: 22),
                _fieldLabel('Nama produk'),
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
                    hintText: 'Contoh: Hoodie Oversize',
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Nama produk wajib diisi';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                _fieldLabel('Kategori'),
                const SizedBox(height: 8),
                _buildCategoryChips(),
                if (_categoryMissing) ...[
                  const SizedBox(height: 6),
                  const Text(
                    'Pilih kategori produk',
                    style: TextStyle(
                      color: AppColors.danger,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _buildMoneyField(
                        label: 'Harga Beli',
                        controller: _purchaseController,
                        requiredMessage: 'Harga beli wajib diisi',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildMoneyField(
                        label: 'Harga Jual',
                        controller: _sellingController,
                        requiredMessage: 'Harga jual wajib diisi',
                        mustBePositive: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _fieldLabel('Stock Awal'),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _stockController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            style: TextStyle(
                              color: context.appColors.textPrimary,
                              fontSize: 14,
                            ),
                            decoration: const InputDecoration(
                              hintText: '0',
                              suffixText: 'pcs',
                            ),
                            validator: (value) {
                              if ((value ?? '').trim().isEmpty) {
                                return 'Stock wajib diisi';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppDateField(
                        label: 'Atur Tanggal',
                        date: _date,
                        onTap: _pickDate,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _buildProfitCard(),
                const SizedBox(height: 28),
                Align(
                  alignment: Alignment.centerRight,
                  child: SizedBox(
                    width: 180,
                    child: AppButton(
                      label: _isEditing ? 'Simpan perubahan' : 'Simpan produk',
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

  Widget _buildPhotoPicker() {
    if (_imageBytes == null && _existingImageUrl == null) {
      return GestureDetector(
        onTap: _pickImage,
        child: CustomPaint(
          foregroundPainter: _DashedBorderPainter(
            color: context.appColors.blue300,
          ),
          child: Container(
            width: double.infinity,
            height: 150,
            decoration: BoxDecoration(
              color: context.appColors.blue100.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_photo_alternate_outlined,
                  color: context.appColors.blue600,
                  size: 28,
                ),
                SizedBox(height: 8),
                Text(
                  'Tambah foto produk',
                  style: TextStyle(
                    color: context.appColors.blue600,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              if (_imageBytes != null)
                Image.memory(
                  _imageBytes!,
                  width: double.infinity,
                  height: 180,
                  fit: BoxFit.cover,
                )
              else
                Image.network(
                  _existingImageUrl!,
                  width: double.infinity,
                  height: 180,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: double.infinity,
                    height: 180,
                    color: context.appColors.blue100,
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.image_not_supported_outlined,
                      color: context.appColors.blue500,
                      size: 32,
                    ),
                  ),
                ),
              Positioned(
                top: 10,
                right: 10,
                child: Material(
                  color: context.appColors.blue900.withValues(alpha: 0.55),
                  shape: const CircleBorder(),
                  child: InkWell(
                    onTap: _removeImage,
                    customBorder: const CircleBorder(),
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(
                        Icons.close_rounded,
                        color: AppColors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        TextButton.icon(
          onPressed: _pickImage,
          icon: const Icon(Icons.photo_library_outlined, size: 18),
          label: const Text('Ganti foto'),
          style: TextButton.styleFrom(
            foregroundColor: context.appColors.primary,
            textStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryChips() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          if (index == _categories.length) {
            return _CategoryChip(
              label: '+ Kategori',
              selected: false,
              onTap: _addCategory,
            );
          }
          final category = _categories[index];
          return _CategoryChip(
            label: category,
            selected: category == _selectedCategory,
            onTap: () => setState(() {
              _selectedCategory = category;
              _categoryMissing = false;
            }),
          );
        },
      ),
    );
  }

  Widget _buildMoneyField({
    required String label,
    required TextEditingController controller,
    required String requiredMessage,
    bool mustBePositive = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(label),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: const [RupiahInputFormatter()],
          style: TextStyle(color: context.appColors.textPrimary, fontSize: 14),
          decoration: const InputDecoration(hintText: '0', prefixText: 'Rp '),
          validator: (value) {
            if ((value ?? '').trim().isEmpty) return requiredMessage;
            if (mustBePositive && parseRupiah(value ?? '') <= 0) {
              return 'Harga jual harus lebih dari 0';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildProfitCard() {
    final isLoss = _profit < 0;
    final color = isLoss ? AppColors.danger : context.appColors.blue600;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: context.appColors.blue100,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.appColors.blue200),
      ),
      child: Row(
        children: [
          Icon(
            isLoss ? Icons.trending_down_rounded : Icons.trending_up_rounded,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isLoss ? 'Rugi Per Barang' : 'Untung Per Barang',
              style: TextStyle(
                color: context.appColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            formatRupiah(_profit),
            style: TextStyle(
              color: color,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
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
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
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

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color});

  static const _radius = 20.0;
  static const _dash = 7.0;
  static const _gap = 5.0;
  static const _strokeWidth = 1.4;

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(_radius),
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + _dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}
