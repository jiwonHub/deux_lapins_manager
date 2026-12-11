import 'package:deux_lapins_manager/core/theme/admin_theme.dart';
import 'package:deux_lapins_manager/core/theme/admin_typography.dart';
import 'package:deux_lapins_manager/features/products/domain/models/admin_product_variant.dart';
import 'package:deux_lapins_manager/features/products/presentation/viewmodels/product_variants_view_model.dart';
import 'package:deux_lapins_manager/features/products/presentation/widgets/product_variant_group_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ProductVariantsSection extends ConsumerWidget {
  const ProductVariantsSection({
    super.key,
    required this.productId,
    this.enabled = true,
  });

  final String productId;
  final bool enabled;

  Future<void> _openGroup(
      BuildContext context,
      WidgetRef ref, {
        required List<AdminProductVariant> variants,
        String? colorName,
      }) async {
    final provider =
    productVariantsViewModelProvider(productId);

    final vm = ref.read(provider.notifier);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ProductVariantGroupDialog(
        existingVariants: variants,
        initialColor: colorName,
        onSave: (newVariants) async {
          var savedCount = 0;

          for (final variant in newVariants) {
            try {
              final saved = await vm.save(variant);

              if (saved.active != variant.active ||
                  saved.colorHex?.toUpperCase() !=
                      variant.colorHex?.toUpperCase()) {
                throw StateError(
                  '서버에 저장된 활성 상태가 '
                      '요청값과 일치하지 않습니다.',
                );
              }

              savedCount++;
            } catch (error) {
              throw StateError(
                '옵션 등록 완료 확인: '
                    '$savedCount/${newVariants.length}개\n'
                    '실패 옵션: '
                    '${variant.colorName} / '
                    '${variant.sizeName}\n'
                    '$error\n'
                    '창을 닫고 실제 등록된 목록을 '
                    '확인해주세요.',
              );
            }
          }
        },
      ),
    );

    if (context.mounted) {
      ref.invalidate(provider);
    }
  }

  Future<void> _open(
      BuildContext context,
      WidgetRef ref, {
        AdminProductVariant? variant,
      }) async {
    final vm = ref.read(
      productVariantsViewModelProvider(productId).notifier,
    );

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ProductVariantDialog(
        variant: variant,
        onSave: vm.save,
      ),
    );

    if (context.mounted) {
      ref.invalidate(
        productVariantsViewModelProvider(productId),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider =
    productVariantsViewModelProvider(productId);

    final state = ref.watch(provider);

    final canEdit =
        enabled && !state.isLoading && state.asData != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: canEdit
                  ? () => _openGroup(
                context,
                ref,
                variants: state.asData!.value,
              )
                  : null,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('컬러 그룹 추가'),
            ),
            OutlinedButton.icon(
              onPressed: enabled && !state.isLoading
                  ? () => ref.invalidate(provider)
                  : null,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('새로고침'),
            ),
          ],
        ),
        const SizedBox(height: 18),
        state.when(
          skipLoadingOnRefresh: true,
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          ),
          error: (error, _) => Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.red),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '상품 옵션 조회 실패: $error',
              style: const TextStyle(
                color: Colors.red,
                fontSize: 12,
              ),
            ),
          ),
          data: (variants) {
            return ProductVariantGroups(
              variants: variants,
              enabled: canEdit,
              onEdit: (index) {
                _open(
                  context,
                  ref,
                  variant: variants[index],
                );
              },
              onAddSizes: (colorName) {
                _openGroup(
                  context,
                  ref,
                  variants: variants,
                  colorName: colorName,
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class DraftProductVariantsSection extends StatelessWidget {
  const DraftProductVariantsSection({
    super.key,
    required this.variants,
    required this.onChanged,
    this.enabled = true,
  });

  final List<AdminProductVariant> variants;
  final ValueChanged<List<AdminProductVariant>> onChanged;
  final bool enabled;

  Future<void> _openGroup(
      BuildContext context, {
        String? colorName,
      }) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ProductVariantGroupDialog(
        existingVariants: variants,
        initialColor: colorName,
        localDraft: true,
        onSave: (newVariants) async {
          final updated =
          List<AdminProductVariant>.of(variants);

          for (final variant in newVariants) {
            final duplicate = updated.any(
                  (item) =>
              item.colorName.trim().toLowerCase() ==
                  variant.colorName.trim().toLowerCase() &&
                  item.sizeName.trim().toLowerCase() ==
                      variant.sizeName.trim().toLowerCase(),
            );

            if (duplicate) {
              throw FormatException(
                '${variant.colorName} / '
                    '${variant.sizeName} 옵션이 '
                    '이미 존재합니다.',
              );
            }

            updated.add(variant);
          }

          onChanged(updated);
        },
      ),
    );
  }

  Future<void> _open(
      BuildContext context, {
        int? index,
      }) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ProductVariantDialog(
        variant: index == null ? null : variants[index],
        localDraft: true,
        onSave: (variant) async {
          final duplicate = variants.asMap().entries.any(
                (entry) =>
            entry.key != index &&
                entry.value.colorName.trim().toLowerCase() ==
                    variant.colorName.trim().toLowerCase() &&
                entry.value.sizeName.trim().toLowerCase() ==
                    variant.sizeName.trim().toLowerCase(),
          );

          if (duplicate) {
            throw const FormatException(
              '동일한 컬러와 사이즈의 옵션이 이미 존재합니다.',
            );
          }

          final updated = List<AdminProductVariant>.of(variants);

          if (index == null) {
            updated.add(variant);
          } else {
            updated[index] = variant;
          }

          onChanged(updated);

          return variant;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            FilledButton.icon(
              onPressed: enabled
                  ? () => _openGroup(context)
                  : null,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('컬러 그룹 추가'),
            ),
            const SizedBox(width: 12),
            Text(
              '작성한 옵션 ${variants.length}개',
              style: AdminTypography.body(
                color: AdminTheme.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ProductVariantGroups(
          variants: variants,
          enabled: enabled,
          draft: true,
          onEdit: (index) {
            _open(
              context,
              index: index,
            );
          },
          onAddSizes: (colorName) {
            _openGroup(
              context,
              colorName: colorName,
            );
          },
          onRemove: (index) {
            final updated =
            List<AdminProductVariant>.of(variants)
              ..removeAt(index);

            onChanged(updated);
          },
        ),
        const SizedBox(height: 12),
        const Text(
          '상품 저장 시 작성한 옵션도 함께 서버에 등록됩니다.',
          style: TextStyle(
            color: AdminTheme.muted,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _ProductVariantDialog extends StatefulWidget {
  const _ProductVariantDialog({
    required this.variant,
    required this.onSave,
    this.localDraft = false,
  });

  final bool localDraft;
  final AdminProductVariant? variant;
  final Future<AdminProductVariant> Function(
      AdminProductVariant variant,
      ) onSave;

  @override
  State<_ProductVariantDialog> createState() =>
      _ProductVariantDialogState();
}

class _ProductVariantDialogState
    extends State<_ProductVariantDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _sku;
  late final TextEditingController _color;
  late final TextEditingController _colorHex;
  late final TextEditingController _size;
  late final TextEditingController _price;
  late final TextEditingController _stock;
  late final TextEditingController _threshold;

  late bool _active;

  bool _saving = false;
  bool _requiresReload = false;

  String? _errorMessage;

  bool get _creating => widget.variant == null;

  bool get _initialStockEditable =>
      _creating || widget.localDraft;

  @override
  void initState() {
    super.initState();

    final variant = widget.variant;

    _sku = TextEditingController(
      text: variant?.variantSku ?? '',
    );

    _color = TextEditingController(
      text: variant?.colorName ?? '',
    );

    _colorHex = TextEditingController(
      text: variant?.colorHex ?? '',
    );

    _size = TextEditingController(
      text: variant?.sizeName ?? '',
    );

    _price = TextEditingController(
      text: '${variant?.additionalPrice ?? 0}',
    );

    _stock = TextEditingController(
      text: '${variant?.stockQuantity ?? 0}',
    );

    _threshold = TextEditingController(
      text: '${variant?.lowStockThreshold ?? 2}',
    );

    _active = variant?.active ?? true;
  }

  @override
  void dispose() {
    _sku.dispose();
    _color.dispose();
    _colorHex.dispose();
    _size.dispose();
    _price.dispose();
    _stock.dispose();
    _threshold.dispose();

    super.dispose();
  }

  InputDecoration _decoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AdminTheme.surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 14,
      ),
      errorMaxLines: 3,
      errorStyle: const TextStyle(
        color: Colors.red,
        fontSize: 12,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(
          color: AdminTheme.line,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(
          color: AdminTheme.line,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(
          color: AdminTheme.text,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(
          color: Colors.red,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(
          color: Colors.red,
          width: 1.5,
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required String hint,
    bool requiredField = false,
    bool numeric = false,
    int? maxLength,
    int maxValue = 2147483647,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            requiredField ? '$label *' : label,
            style: AdminTypography.label(
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: controller,
            enabled: !_saving && !_requiresReload,
            maxLength: maxLength,
            keyboardType: numeric
                ? TextInputType.number
                : TextInputType.text,
            inputFormatters: numeric
                ? [FilteringTextInputFormatter.digitsOnly]
                : null,
            decoration: _decoration(hint),
            autovalidateMode:
            AutovalidateMode.onUserInteraction,
            validator: (value) {
              final text = value?.trim() ?? '';

              if (requiredField && text.isEmpty) {
                return '$label 항목을 입력해주세요.';
              }

              if (maxLength != null &&
                  text.length > maxLength) {
                return '$maxLength자 이내로 입력해주세요.';
              }

              if (numeric) {
                final number = int.tryParse(text);

                if (number == null ||
                    number < 0 ||
                    number > maxValue) {
                  return '올바른 0 이상의 정수를 입력해주세요.';
                }
              }

              return null;
            },
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (_saving || _requiresReload) return;

    if (_formKey.currentState?.validate() != true) {
      return;
    }

    FocusScope.of(context).unfocus();

    final sku = _sku.text.trim();

    final variant = AdminProductVariant(
      id: widget.variant?.id,
      variantSku: sku.isEmpty ? null : sku,
      colorName: _color.text.trim(),
      colorHex: _colorHex.text.trim().isEmpty
          ? null
          : _colorHex.text.trim().toUpperCase(),
      sizeName: _size.text.trim(),
      additionalPrice: int.parse(_price.text.trim()),
      stockQuantity: _initialStockEditable
          ? int.parse(_stock.text.trim())
          : widget.variant!.stockQuantity,
      lowStockThreshold:
      int.parse(_threshold.text.trim()),
      active: _active,
    );

    setState(() {
      _saving = true;
      _errorMessage = null;
    });

    try {
      final saved = await widget.onSave(variant);

      if (!mounted) return;

      if (saved.active != variant.active ||
          saved.colorHex?.toUpperCase() !=
              variant.colorHex?.toUpperCase()) {
        setState(() {
          _saving = false;
          _requiresReload = true;
          _errorMessage =
          '서버에 저장된 활성 상태가 요청값과 다릅니다. '
              '목록에서 실제 저장 결과를 확인해주세요.';
        });

        return;
      }

      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _saving = false;
        _requiresReload = _creating && !widget.localDraft;

        _errorMessage = widget.localDraft
            ? '$error'
            : _creating
            ? '옵션 등록 요청 실패: $error\n'
            '중복 등록을 방지하기 위해 창을 닫고 '
            '목록을 확인한 후 다시 시도해주세요.'
            : '옵션 수정 실패: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 520,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    _creating ? '옵션 추가' : '옵션 수정',
                    style: AdminTypography.serif(
                      fontSize: 30,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.localDraft
                        ? '상품과 함께 등록할 옵션 정보를 입력합니다.'
                        : _creating
                        ? '컬러와 사이즈별 판매 옵션을 등록합니다.'
                        : '옵션 정보를 수정합니다. 재고는 변경되지 않습니다.',
                    style: AdminTypography.body(
                      fontSize: 12,
                      color: AdminTheme.muted,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _field(
                    label: '컬러',
                    controller: _color,
                    hint: '예: 네이비',
                    requiredField: true,
                    maxLength: 50,
                  ),
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: RegExp(
                            r'^#[0-9A-Fa-f]{6}$',
                          ).hasMatch(_colorHex.text.trim())
                              ? Color(
                            0xFF000000 |
                            int.parse(
                              _colorHex.text.trim().substring(1),
                              radix: 16,
                            ),
                          )
                              : AdminTheme.surface,
                          border: Border.all(
                            color: AdminTheme.line,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _colorHex,
                          enabled: !_saving && !_requiresReload,
                          maxLength: 7,
                          decoration: _decoration(
                            '컬러 HEX (예: #18283E)',
                          ),
                          onChanged: (_) => setState(() {}),
                          validator: (value) {
                            final hex = value?.trim() ?? '';

                            if (hex.isEmpty) return null;

                            if (!RegExp(
                              r'^#[0-9A-Fa-f]{6}$',
                            ).hasMatch(hex)) {
                              return '#RRGGBB 형식으로 입력해주세요.';
                            }

                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _field(
                    label: '사이즈',
                    controller: _size,
                    hint: '예: M, L, FREE, 28, 30',
                    requiredField: true,
                    maxLength: 20,
                  ),
                  _field(
                    label: '옵션 SKU',
                    controller: _sku,
                    hint: '선택 입력',
                    maxLength: 50,
                  ),
                  _field(
                    label: '추가 금액 (원)',
                    controller: _price,
                    hint: '0',
                    numeric: true,
                    requiredField: true,
                    maxValue: 9007199254740991,
                  ),
                  if (_initialStockEditable)
                    _field(
                      label: '초기 재고',
                      controller: _stock,
                      hint: '0',
                      numeric: true,
                      requiredField: true,
                    )
                  else ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AdminTheme.surface,
                        border: Border.all(
                          color: AdminTheme.line,
                        ),
                        borderRadius:
                        BorderRadius.circular(4),
                      ),
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            '현재 재고: ${widget.variant!.stockQuantity}개',
                            style: AdminTypography.body(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            '재고 수량은 재고 관리 메뉴에서 변경할 수 있습니다.',
                            style: TextStyle(
                              fontSize: 11,
                              color: AdminTheme.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                  _field(
                    label: '재고 부족 기준',
                    controller: _threshold,
                    hint: '2',
                    numeric: true,
                    requiredField: true,
                  ),
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: AdminTheme.line,
                      ),
                      borderRadius:
                      BorderRadius.circular(4),
                    ),
                    child: SwitchListTile.adaptive(
                      contentPadding:
                      const EdgeInsets.symmetric(
                        horizontal: 14,
                      ),
                      title: const Text('옵션 활성화'),
                      subtitle: Text(
                        _active
                            ? '판매 가능한 옵션으로 설정'
                            : '비활성 옵션으로 설정',
                      ),
                      value: _active,
                      onChanged:
                      _saving || _requiresReload
                          ? null
                          : (value) {
                        setState(() {
                          _active = value;
                        });
                      },
                    ),
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(
                          alpha: 0.05,
                        ),
                        border: Border.all(
                          color: Colors.red,
                        ),
                        borderRadius:
                        BorderRadius.circular(4),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment:
                    MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.of(
                          context,
                        ).pop(),
                        child: Text(
                          _requiresReload ? '닫기' : '취소',
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed:
                        _saving || _requiresReload
                            ? null
                            : _submit,
                        child: Text(
                          _saving
                              ? '저장 중...'
                              : _creating
                              ? '등록'
                              : '수정사항 저장',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}