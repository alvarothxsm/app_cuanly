import 'package:material_ui/material_ui.dart';

import '../../../core/app_colors.dart';
import '../../../core/date_labels.dart';
import '../../../services/product_service.dart';
import '../../../widgets/ui_helpers.dart';

/// Product list row, including sale actions and the overflow menu.
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.item,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.onMarkSold,
    this.onRecordDp,
    this.onPayDp,
  });

  final Product item;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onMarkSold;
  final VoidCallback? onRecordDp;
  final VoidCallback? onPayDp;

  (Color bg, Color fg) get _badgeColors => switch (item.status) {
    ProductStatus.available => (AppColors.blue100, AppColors.blue600),
    ProductStatus.dp => (AppColors.blue500, AppColors.white),
    ProductStatus.sold => (AppColors.blue700, AppColors.white),
  };

  String get _initials {
    final parts = item.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'PR';
    if (parts.length == 1) {
      final word = parts.first;
      return word.length >= 2
          ? word.substring(0, 2).toUpperCase()
          : word.toUpperCase();
    }
    return (parts.first[0] + parts[1][0]).toUpperCase();
  }

  Widget _buildFallbackThumbnail() {
    return Container(
      width: 58,
      height: 58,
      decoration: const BoxDecoration(
        color: AppColors.blue100,
        borderRadius: BorderRadius.all(Radius.circular(18)),
      ),
      alignment: Alignment.center,
      child: Text(
        _initials,
        style: const TextStyle(
          color: AppColors.blue600,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildThumbnail() {
    final url = item.imageUrl?.trim() ?? '';
    if (url.isEmpty) return _buildFallbackThumbnail();
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Image.network(
        url,
        width: 58,
        height: 58,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return _buildFallbackThumbnail();
        },
        errorBuilder: (_, _, _) => _buildFallbackThumbnail(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (badgeBg, badgeFg) = _badgeColors;
    final dueDate = item.dpDueDate;
    final dueDays = dueDate == null ? null : _daysUntil(dueDate);
    final dueOverdue = dueDays != null && dueDays < 0;
    final dueSoon = dueDays != null && dueDays <= 3;
    final dueLabel = switch (dueDays) {
      null => '',
      < 0 => 'Terlambat ${-dueDays} hari · ${formatDateId(dueDate!)}',
      0 => 'Jatuh tempo hari ini · ${formatDateId(dueDate!)}',
      <= 3 => 'Jatuh tempo ${formatDateId(dueDate!)}',
      _ => 'Pelunasan ${formatDateId(dueDate!)}',
    };
    final buyerLabel = [
      item.customerName.trim(),
      item.customerPhone.trim(),
    ].where((part) => part.isNotEmpty).join(' · ');
    final card = AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildThumbnail(),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        item.badge,
                        style: TextStyle(
                          color: badgeFg,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  item.displayCategory,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.blue500,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      item.priceLabel,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.stockLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: item.status == ProductStatus.dp
                              ? AppColors.blue600
                              : AppColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                if (item.status == ProductStatus.dp &&
                    (buyerLabel.isNotEmpty || dueDate != null)) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.blue50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (buyerLabel.isNotEmpty)
                          Row(
                            children: [
                              const Icon(
                                Icons.person_outline_rounded,
                                color: AppColors.blue500,
                                size: 14,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  buyerLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        if (buyerLabel.isNotEmpty && dueDate != null)
                          const SizedBox(height: 4),
                        if (dueDate != null)
                          Row(
                            children: [
                              Icon(
                                Icons.event_outlined,
                                color: dueSoon
                                    ? (dueOverdue
                                          ? AppColors.danger
                                          : AppColors.blue600)
                                    : AppColors.blue500,
                                size: 14,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  dueLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: dueOverdue
                                        ? AppColors.danger
                                        : dueSoon
                                        ? AppColors.blue600
                                        : AppColors.textSecondary,
                                    fontSize: 11,
                                    fontWeight: dueSoon
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
                if (item.status == ProductStatus.available) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _SaleActionButton(
                          label: 'Terjual',
                          onPressed: onMarkSold,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SaleActionButton(
                          label: 'DP',
                          onPressed: onRecordDp,
                        ),
                      ),
                    ],
                  ),
                ],
                if (item.status == ProductStatus.dp) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: _SaleActionButton(
                      label: 'Lunasi',
                      onPressed: onPayDp,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 4),
          if (onEdit != null || onDelete != null)
            ConstrainedBox(
              constraints: const BoxConstraints.tightFor(width: 32, height: 32),
              child: PopupMenuButton<_ProductMenuAction>(
                tooltip: 'Aksi produk',
                padding: EdgeInsets.zero,
                iconSize: 20,
                icon: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.blue300,
                  size: 20,
                ),
                color: AppColors.white,
                surfaceTintColor: AppColors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                onSelected: (action) {
                  switch (action) {
                    case _ProductMenuAction.edit:
                      onEdit?.call();
                      break;
                    case _ProductMenuAction.delete:
                      onDelete?.call();
                      break;
                  }
                },
                itemBuilder: (_) => [
                  if (onEdit != null)
                    const PopupMenuItem<_ProductMenuAction>(
                      value: _ProductMenuAction.edit,
                      child: Row(
                        children: [
                          Icon(
                            Icons.edit_outlined,
                            color: AppColors.blue600,
                            size: 18,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Edit produk',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (onDelete != null)
                    PopupMenuItem<_ProductMenuAction>(
                      value: _ProductMenuAction.delete,
                      child: const Row(
                        children: [
                          Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.danger,
                            size: 18,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Hapus produk',
                            style: TextStyle(
                              color: AppColors.danger,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            )
          else
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(
                Icons.chevron_right_rounded,
                color: AppColors.blue300,
                size: 20,
              ),
            ),
        ],
      ),
    );
    if (onTap == null) return card;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: card,
    );
  }
}

enum _ProductMenuAction { edit, delete }

int _daysUntil(DateTime due) {
  final now = DateTime.now();
  final today = DateTime.utc(now.year, now.month, now.day);
  final date = DateTime.utc(due.year, due.month, due.day);
  return date.difference(today).inDays;
}

class _SaleActionButton extends StatelessWidget {
  const _SaleActionButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 32,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.blue600,
          backgroundColor: AppColors.blue50,
          side: const BorderSide(color: AppColors.blue200),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
