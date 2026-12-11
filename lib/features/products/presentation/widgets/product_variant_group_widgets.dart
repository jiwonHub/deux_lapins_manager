import 'package:deux_lapins_manager/core/theme/admin_theme.dart';
import 'package:deux_lapins_manager/core/theme/admin_typography.dart';
import 'package:deux_lapins_manager/features/products/domain/models/admin_product_variant.dart';
import 'package:deux_lapins_manager/shared/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

String _normalize(String value) {
  return value.trim().toLowerCase();
}

class ProductVariantGroups extends StatelessWidget {
  const ProductVariantGroups({
    super.key,
    required this.variants,
    required this.onEdit,
    required this.onAddSizes,
    this.onRemove,
    this.enabled = true,
    this.draft = false,
  });

  final List<AdminProductVariant> variants;
  final ValueChanged<int> onEdit;
  final ValueChanged<String> onAddSizes;
  final ValueChanged<int>? onRemove;
  final bool enabled;
  final bool draft;

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<int>>{};

    for (var i = 0; i < variants.length; i++) {
      final key = _normalize(variants[i].colorName);

      groups.putIfAbsent(key, () => []).add(i);
    }

    if (groups.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AdminTheme.surface,
          border: Border.all(color: AdminTheme.line),
        ),
        child: const Center(
          child: Text('등록된 상품 옵션이 없습니다.'),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final indexes in groups.values)
          _buildGroup(indexes),
      ],
    );
  }

  Widget _buildGroup(List<int> indexes) {
    final colorName = variants[indexes.first].colorName;
    final hex = variants[indexes.first].colorHex;

    final swatch = hex != null &&
        RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(hex)
        ? Color(
      0xFF000000 |
      int.parse(hex.substring(1), radix: 16),
    )
        : null;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AdminTheme.surface,
        border: Border.all(color: AdminTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: AdminTheme.soft,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (swatch != null) ...[
                            Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: swatch,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AdminTheme.line,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Flexible(
                            child: Text(
                              hex == null
                                  ? colorName
                                  : '$colorName ($hex)',
                              style: AdminTypography.body(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${indexes.length}개 사이즈',
                        style: AdminTypography.body(
                          fontSize: 12,
                          color: AdminTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: enabled
                      ? () => onAddSizes(colorName)
                      : null,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('사이즈 추가'),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              horizontalMargin: 16,
              columnSpacing: 24,
              dataRowMinHeight: 58,
              dataRowMaxHeight: 72,
              columns: [
                const DataColumn(label: Text('사이즈')),
                const DataColumn(label: Text('추가금')),
                DataColumn(
                  label: Text(draft ? '초기 재고' : '현재 재고'),
                ),
                const DataColumn(label: Text('부족 기준')),
                const DataColumn(label: Text('상태')),
                const DataColumn(label: Text('관리')),
              ],
              rows: indexes.map((index) {
                final variant = variants[index];

                return DataRow(
                  cells: [
                    DataCell(
                      Column(
                        mainAxisAlignment:
                        MainAxisAlignment.center,
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            variant.sizeName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (variant.variantSku != null)
                            Text(
                              variant.variantSku!,
                              style: const TextStyle(
                                color: AdminTheme.muted,
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                    ),
                    DataCell(
                      Text(formatWon(variant.additionalPrice)),
                    ),
                    DataCell(
                      Text('${variant.stockQuantity}개'),
                    ),
                    DataCell(
                      Text('${variant.lowStockThreshold}개'),
                    ),
                    DataCell(
                      Text(
                        variant.active ? '활성' : '비활성',
                        style: TextStyle(
                          color: variant.active
                              ? AdminTheme.success
                              : AdminTheme.muted,
                        ),
                      ),
                    ),
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          OutlinedButton(
                            onPressed: enabled
                                ? () => onEdit(index)
                                : null,
                            child: const Text('수정'),
                          ),
                          if (onRemove != null) ...[
                            const SizedBox(width: 6),
                            IconButton(
                              tooltip: '옵션 제거',
                              onPressed: enabled
                                  ? () => onRemove!(index)
                                  : null,
                              icon: const Icon(
                                Icons.delete_outline,
                                color: AdminTheme.danger,
                                size: 18,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class ProductVariantGroupDialog extends StatefulWidget {
  const ProductVariantGroupDialog({
    super.key,
    required this.existingVariants,
    required this.onSave,
    this.initialColor,
    this.localDraft = false,
  });

  final List<AdminProductVariant> existingVariants;
  final Future<void> Function(
      List<AdminProductVariant> variants,
      ) onSave;

  final String? initialColor;
  final bool localDraft;

  @override
  State<ProductVariantGroupDialog> createState() =>
      _ProductVariantGroupDialogState();
}

class _VariantGroupFields {
  final stock = TextEditingController(text: '0');
  final price = TextEditingController(text: '0');
  final threshold = TextEditingController(text: '2');
  final sku = TextEditingController();

  bool active = true;

  void dispose() {
    stock.dispose();
    price.dispose();
    threshold.dispose();
    sku.dispose();
  }
}

class _ProductVariantGroupDialogState
    extends State<ProductVariantGroupDialog> {
  static const _defaultSizes = [
    'XS',
    'S',
    'M',
    'L',
    'XL',
    'XXL',
    'FREE',
  ];

  final _formKey = GlobalKey<FormState>();
  final _customSize = TextEditingController();

  late final TextEditingController _color;
  late final TextEditingController _colorHex;

  final _availableSizes = <String>[..._defaultSizes];
  final _selectedSizes = <String>{};
  final _fields = <String, _VariantGroupFields>{};

  bool _saving = false;
  bool _requiresReload = false;
  String? _errorMessage;

  bool get _enabled => !_saving && !_requiresReload;

  @override
  void initState() {
    super.initState();

    _color = TextEditingController(
      text: widget.initialColor ?? '',
    );

    String? existingHex;

    if (widget.initialColor != null) {
      for (final variant in widget.existingVariants) {
        if (_normalize(variant.colorName) ==
            _normalize(widget.initialColor!) &&
            variant.colorHex != null) {
          existingHex = variant.colorHex;
          break;
        }
      }
    }

    _colorHex = TextEditingController(
      text: existingHex ?? '',
    );
  }

  @override
  void dispose() {
    _color.dispose();
    _colorHex.dispose();
    _customSize.dispose();

    for (final fields in _fields.values) {
      fields.dispose();
    }

    super.dispose();
  }

  bool _alreadyExists(String size) {
    return widget.existingVariants.any(
          (variant) =>
      _normalize(variant.colorName) ==
          _normalize(_color.text) &&
          _normalize(variant.sizeName) ==
              _normalize(size),
    );
  }

  void _selectSize(String size, bool selected) {
    if (!_enabled) return;

    if (selected && _alreadyExists(size)) {
      return;
    }

    setState(() {
      _errorMessage = null;

      if (selected) {
        _selectedSizes.add(size);

        _fields.putIfAbsent(
          size,
              () => _VariantGroupFields(),
        );
      } else {
        _selectedSizes.remove(size);
      }
    });
  }

  void _addCustomSize() {
    if (!_enabled) return;

    final size = _customSize.text.trim();

    if (size.isEmpty || size.length > 20) {
      setState(() {
        _errorMessage =
        '사이즈를 1~20자 이내로 입력해주세요.';
      });
      return;
    }

    if (_alreadyExists(size)) {
      setState(() {
        _errorMessage = '이미 등록된 사이즈입니다: $size';
      });
      return;
    }

    final matchingSizes = _availableSizes.where(
          (item) => _normalize(item) == _normalize(size),
    );

    final selectedSize = matchingSizes.isEmpty
        ? size
        : matchingSizes.first;

    setState(() {
      if (!_availableSizes.contains(selectedSize)) {
        _availableSizes.add(selectedSize);
      }

      _selectedSizes.add(selectedSize);

      _fields.putIfAbsent(
        selectedSize,
            () => _VariantGroupFields(),
      );

      _customSize.clear();
      _errorMessage = null;
    });
  }

  InputDecoration _decoration(String label) {
    return InputDecoration(
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      filled: true,
      fillColor: AdminTheme.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 14,
      ),
      errorMaxLines: 3,
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(4)),
        borderSide: BorderSide(
          color: AdminTheme.line,
          width: 1,
        ),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(4)),
        borderSide: BorderSide(
          color: AdminTheme.line,
          width: 1,
        ),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(4)),
        borderSide: BorderSide(
          color: AdminTheme.text,
          width: 1,
        ),
      ),
      disabledBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(4)),
        borderSide: BorderSide(
          color: AdminTheme.line,
          width: 1,
        ),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(4)),
        borderSide: BorderSide(
          color: Colors.red,
          width: 1,
        ),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(4)),
        borderSide: BorderSide(
          color: Colors.red,
          width: 1,
        ),
      ),
    );
  }

  Widget _numberField({
    required String label,
    required TextEditingController controller,
    int maxValue = 2147483647,
  }) {
    return SizedBox(
      width: 150,
      child: TextFormField(
        controller: controller,
        enabled: _enabled,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
        ],
        decoration: _decoration(label),
        validator: (value) {
          final number = int.tryParse(value?.trim() ?? '');

          if (number == null ||
              number < 0 ||
              number > maxValue) {
            return '올바른 수량 또는 금액을 입력해주세요.';
          }

          return null;
        },
      ),
    );
  }

  Widget _buildSizeFields(String size) {
    final fields = _fields[size]!;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminTheme.surface,
        border: Border.all(color: AdminTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_color.text.trim()} / $size',
                  style: AdminTypography.body(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: '사이즈 제거',
                onPressed: _enabled
                    ? () => _selectSize(size, false)
                    : null,
                icon: const Icon(
                  Icons.close,
                  size: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _numberField(
                label: '초기 재고',
                controller: fields.stock,
              ),
              _numberField(
                label: '추가 금액 (원)',
                controller: fields.price,
                maxValue: 9007199254740991,
              ),
              _numberField(
                label: '재고 부족 기준',
                controller: fields.threshold,
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: fields.sku,
            enabled: _enabled,
            maxLength: 50,
            decoration: _decoration('옵션 SKU (선택)'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('옵션 활성화'),
            value: fields.active,
            onChanged: _enabled
                ? (value) {
              setState(() {
                fields.active = value;
              });
            }
                : null,
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (!_enabled) return;

    if (_formKey.currentState?.validate() != true) {
      return;
    }

    if (_selectedSizes.isEmpty) {
      setState(() {
        _errorMessage =
        '등록할 사이즈를 하나 이상 선택해주세요.';
      });
      return;
    }

    for (final size in _selectedSizes) {
      if (_alreadyExists(size)) {
        setState(() {
          _errorMessage =
          '${_color.text.trim()} / $size 옵션이 '
              '이미 존재합니다.';
        });
        return;
      }
    }

    final variants = _availableSizes
        .where(_selectedSizes.contains)
        .map((size) {
      final fields = _fields[size]!;
      final sku = fields.sku.text.trim();

      return AdminProductVariant(
        variantSku: sku.isEmpty ? null : sku,
        colorName: _color.text.trim(),
        colorHex: _colorHex.text.trim().isEmpty
            ? null
            : _colorHex.text.trim().toUpperCase(),
        sizeName: size,
        additionalPrice: int.parse(fields.price.text),
        stockQuantity: int.parse(fields.stock.text),
        lowStockThreshold:
        int.parse(fields.threshold.text),
        active: fields.active,
      );
    }).toList();

    FocusScope.of(context).unfocus();

    setState(() {
      _saving = true;
      _errorMessage = null;
    });

    try {
      await widget.onSave(variants);

      if (!mounted) return;

      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _saving = false;
        _requiresReload = !widget.localDraft;
        _errorMessage = '$error';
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
            maxWidth: 720,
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
                    widget.initialColor == null
                        ? '컬러 그룹 추가'
                        : '사이즈 추가',
                    style: AdminTypography.serif(
                      fontSize: 30,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '하나의 컬러에 여러 사이즈를 '
                        '선택하여 옵션을 생성합니다.',
                    style: TextStyle(
                      color: AdminTheme.muted,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _color,
                    enabled: _enabled,
                    readOnly: widget.initialColor != null,
                    maxLength: 50,
                    decoration: _decoration('컬러명 *'),
                    onChanged: (_) => setState(() {}),
                    validator: (value) {
                      final name = value?.trim() ?? '';

                      if (name.isEmpty ||
                          name.length > 50) {
                        return '컬러명을 입력해주세요.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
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
                          enabled: _enabled,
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
                  Text(
                    '판매 사이즈 선택',
                    style: AdminTypography.label(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _availableSizes.map((size) {
                      final exists = _alreadyExists(size);
                      final selected =
                      _selectedSizes.contains(size);

                      return FilterChip(
                        label: Text(
                          exists ? '$size (등록됨)' : size,
                        ),
                        selected: selected,
                        onSelected: !_enabled ||
                            (exists && !selected)
                            ? null
                            : (value) =>
                            _selectSize(size, value),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _customSize,
                          enabled: _enabled,
                          decoration: _decoration(
                            '직접 입력 (예: 28, 30, 105)',
                          ),
                          onSubmitted: (_) =>
                              _addCustomSize(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: _enabled
                            ? _addCustomSize
                            : null,
                        child: const Text('추가'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    '생성된 옵션 ${_selectedSizes.length}개',
                    style: AdminTypography.body(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final size in _availableSizes)
                    if (_selectedSizes.contains(size))
                      _buildSizeFields(size),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Colors.red,
                        ),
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
                            : () =>
                            Navigator.of(context).pop(),
                        child: Text(
                          _requiresReload ? '닫기' : '취소',
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed:
                        _enabled ? _submit : null,
                        child: Text(
                          _saving
                              ? '등록 중...'
                              : '옵션 ${_selectedSizes.length}개 등록',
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