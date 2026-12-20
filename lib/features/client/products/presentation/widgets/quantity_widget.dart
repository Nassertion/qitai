
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:qitai/core/constants/colors.dart';
import 'package:qitai/core/constants/text_styles.dart';

class QuantityWidget extends StatefulWidget {
  const QuantityWidget({
    super.key,
    required this.initialQuantity,
    required this.maxQuantity,
    required this.unitPrice,
    required this.onConfirm,
  });

  final int initialQuantity;
  final int maxQuantity;
  final int unitPrice;
  final Future<void> Function(int quantity) onConfirm;

  @override
  State<QuantityWidget> createState() => _QuantityWidgetState();
}

class _QuantityWidgetState extends State<QuantityWidget> {
  late int _quantity;
  bool _saving = false;
  String? _requestError;

  bool get _invalidStock =>
      _quantity > widget.maxQuantity || widget.maxQuantity < 1;

  String? get _error {
    if (_invalidStock) {
      return 'عفوًا، الكمية المدخلة غير متوفرة حاليًا.';
    }
    return _requestError;
  }

  @override
  void initState() {
    super.initState();
    _quantity = widget.initialQuantity;
  }

  void _change(int delta) {
    if (_saving) return;

    setState(() {
      _quantity = (_quantity + delta).clamp(1, 999999).toInt();
      _requestError = null;
    });
  }

  Future<void> _confirm() async {
    if (_saving || _invalidStock) return;

    setState(() {
      _saving = true;
      _requestError = null;
    });

    try {
      await widget.onConfirm(_quantity);

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _requestError = 'تعذر حفظ الكمية، حاول مرة أخرى.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 70,
              height: 5,
              decoration: BoxDecoration(
                color: AppColors.disabledText,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                tooltip: 'إغلاق',
                icon: const Icon(Icons.close),
                onPressed:
                    _saving ? null : () => Navigator.pop(context),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'الكمية المطلوبة',
              style: AppTextStyles.boldSubtitle.copyWith(
                color: AppColors.primaryText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'ادخل العدد الذي ترغب في شرائه',
              style: AppTextStyles.regularBody.copyWith(
                color: AppColors.secondaryText,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.inputFieldAndCards,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _error == null
                      ? AppColors.border
                      : AppColors.errorText,
                ),
              ),
              child: Row(
                mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: 'زيادة الكمية',
                    onPressed:
                        _saving ? null : () => _change(1),
                    icon: const Icon(Icons.add),
                  ),
                  Text(
                    '$_quantity',
                    style: AppTextStyles.semiBoldBody,
                  ),
                  IconButton(
                    tooltip: 'تقليل الكمية',
                    onPressed: _saving || _quantity <= 1
                        ? null
                        : () => _change(-1),
                    icon: const Icon(Icons.remove),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 22,
              child: Align(
                alignment: Alignment.centerRight,
                child: Text(
                  _error ?? '',
                  style:
                      AppTextStyles.regularOverline.copyWith(
                    color: AppColors.errorText,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Text(
                  'الإجمالي: ',
                  style: AppTextStyles.regularBody,
                ),
                Text(
                  '${_quantity * widget.unitPrice}',
                  style: AppTextStyles.boldBody,
                ),
                const SizedBox(width: 4),
                SvgPicture.asset(
                  'assets/icons/common/saudi-riyal.svg',
                  width: 20,
                  height: 20,
                ),
                const SizedBox(width: 6),
                Text(
                  '(شامل الضريبة)',
                  style:
                      AppTextStyles.regularCaption.copyWith(
                    color: AppColors.blueText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton(
                onPressed:
                    _saving || _invalidStock ? null : _confirm,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryButton,
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  _saving ? 'جارٍ الحفظ...' : 'تأكيد',
                  style: AppTextStyles.boldBody.copyWith(
                    color: AppColors.whiteText,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
