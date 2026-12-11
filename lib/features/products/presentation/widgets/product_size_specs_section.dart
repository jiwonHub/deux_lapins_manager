import 'package:deux_lapins_manager/core/theme/admin_theme.dart';
import 'package:deux_lapins_manager/core/theme/admin_typography.dart';
import 'package:deux_lapins_manager/features/products/domain/models/admin_size_spec.dart';
import 'package:deux_lapins_manager/features/products/presentation/viewmodels/product_size_specs_view_model.dart';
import 'package:deux_lapins_manager/features/products/presentation/viewmodels/product_variants_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

String _formatCm(double value) {
  if (value == value.roundToDouble()) {
    return value.toStringAsFixed(0);
  }

  return value.toString();
}

List<String> _measurementNames(
    List<AdminSizeSpec> specs,
    ) {
  final sorted = List<AdminSizeSpec>.of(specs)
    ..sort((a, b) {
      final result = a.sortOrder.compareTo(b.sortOrder);

      if (result != 0) {
        return result;
      }

      return a.specName.compareTo(b.specName);
    });

  return sorted
      .map((spec) => spec.specName)
      .toSet()
      .toList();
}

class ProductSizeSpecsSection extends ConsumerWidget {
  const ProductSizeSpecsSection({
    super.key,
    required this.productId,
    this.enabled = true,
  });

  final String productId;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider =
    productSizeSpecsViewModelProvider(productId);

    final state = ref.watch(provider);

    final variants = ref.watch(
      productVariantsViewModelProvider(productId),
    );

    final sizes = (variants.asData?.value ?? [])
        .map((variant) => variant.sizeName)
        .toSet()
        .toList();

    return state.when(
      skipLoadingOnRefresh: true,
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (error, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '실측표 조회 실패: $error',
            style: const TextStyle(
              color: Colors.red,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: enabled
                ? () => ref.invalidate(provider)
                : null,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('다시 조회'),
          ),
        ],
      ),
      data: (specs) => SizeSpecsPanel(
        specs: specs,
        availableSizes: sizes,
        enabled: enabled &&
            !state.isLoading &&
            !variants.isLoading,
        onSave: (updated) {
          return ref
              .read(provider.notifier)
              .replace(updated);
        },
      ),
    );
  }
}

class SizeSpecsPanel extends StatelessWidget {
  const SizeSpecsPanel({
    super.key,
    required this.specs,
    required this.availableSizes,
    required this.onSave,
    this.enabled = true,
    this.draft = false,
  });

  final List<AdminSizeSpec> specs;
  final List<String> availableSizes;

  final Future<void> Function(
      List<AdminSizeSpec> specs,
      ) onSave;

  final bool enabled;
  final bool draft;

  Future<void> _open(BuildContext context) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _SizeSpecsDialog(
        specs: specs,
        availableSizes: availableSizes,
        onSave: onSave,
        draft: draft,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sizes = specs
        .map((spec) => spec.sizeName)
        .toSet()
        .toList();

    final measurements = _measurementNames(specs);

    final values = <(String, String), double>{
      for (final spec in specs)
        (spec.sizeName, spec.specName): spec.valueCm,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: enabled
                  ? () => _open(context)
                  : null,
              icon: const Icon(
                Icons.straighten,
                size: 18,
              ),
              label: Text(
                specs.isEmpty
                    ? '실측표 작성'
                    : '실측표 수정',
              ),
            ),
            Text(
              '단위: cm',
              style: AdminTypography.body(
                color: AdminTheme.muted,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AdminTheme.surface,
            border: Border.all(color: AdminTheme.line),
          ),
          child: specs.isEmpty
              ? const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: Text(
                '등록된 실측 사이즈표가 없습니다.',
              ),
            ),
          )
              : SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              horizontalMargin: 16,
              columnSpacing: 24,
              columns: [
                const DataColumn(
                  label: Text('사이즈'),
                ),
                for (final name in measurements)
                  DataColumn(label: Text(name)),
              ],
              rows: [
                for (final size in sizes)
                  DataRow(
                    cells: [
                      DataCell(
                        Text(
                          size,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      for (final name in measurements)
                        DataCell(
                          Text(
                            values[(size, name)] == null
                                ? '-'
                                : _formatCm(
                              values[(size, name)]!,
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          draft
              ? '작성한 실측표는 상품 저장 시 함께 등록됩니다.'
              : '실측표 저장 시 사용자 상품 상세에 반영됩니다.',
          style: AdminTypography.body(
            color: AdminTheme.muted,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _SizeSpecsDialog extends StatefulWidget {
  const _SizeSpecsDialog({
    required this.specs,
    required this.availableSizes,
    required this.onSave,
    required this.draft,
  });

  final List<AdminSizeSpec> specs;
  final List<String> availableSizes;

  final Future<void> Function(
      List<AdminSizeSpec> specs,
      ) onSave;

  final bool draft;

  @override
  State<_SizeSpecsDialog> createState() =>
      _SizeSpecsDialogState();
}

class _SizeSpecsDialogState
    extends State<_SizeSpecsDialog> {
  static const _suggestedMeasurements = [
    '총장',
    '어깨너비',
    '가슴단면',
    '소매길이',
    '허리단면',
    '엉덩이단면',
    '허벅지단면',
    '밑위',
    '밑단',
  ];

  final _sizeController = TextEditingController();
  final _measurementController =
  TextEditingController();

  final _sizes = <String>[];
  final _measurements = <String>[];

  final _controllers =
  <(String, String), TextEditingController>{};

  bool _saving = false;
  String? _errorMessage;
  (String, String)? _invalidCell;

  @override
  void initState() {
    super.initState();

    for (final spec in widget.specs) {
      if (!_sizes.contains(spec.sizeName)) {
        _sizes.add(spec.sizeName);
      }

      _controller(
        spec.sizeName,
        spec.specName,
      ).text = _formatCm(spec.valueCm);
    }

    for (final size in widget.availableSizes) {
      if (size.trim().isNotEmpty &&
          !_containsName(_sizes, size)) {
        _sizes.add(size);
      }
    }

    _measurements.addAll(
      _measurementNames(widget.specs),
    );
  }

  @override
  void dispose() {
    _sizeController.dispose();
    _measurementController.dispose();

    for (final controller in _controllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  bool _containsName(
      List<String> names,
      String value,
      ) {
    final normalized = value.trim().toLowerCase();

    return names.any(
          (name) =>
      name.trim().toLowerCase() == normalized,
    );
  }

  TextEditingController _controller(
      String size,
      String measurement,
      ) {
    return _controllers.putIfAbsent(
      (size, measurement),
      TextEditingController.new,
    );
  }

  void _addName({
    required List<String> target,
    required String value,
    TextEditingController? input,
  }) {
    if (_saving) return;

    final name = value.trim();

    if (name.isEmpty || name.length > 20) {
      setState(() {
        _errorMessage =
        '항목명을 1~20자 이내로 입력해주세요.';
      });
      return;
    }

    if (_containsName(target, name)) {
      setState(() {
        _errorMessage = '이미 존재하는 항목입니다: $name';
      });
      return;
    }

    setState(() {
      target.add(name);
      input?.clear();
      _errorMessage = null;
      _invalidCell = null;
    });
  }

  InputDecoration _decoration({
    String? hint,
    bool invalid = false,
  }) {
    const normalBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(
        Radius.circular(4),
      ),
      borderSide: BorderSide(
        color: AdminTheme.line,
        width: 1,
      ),
    );

    const focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(
        Radius.circular(4),
      ),
      borderSide: BorderSide(
        color: AdminTheme.text,
        width: 1,
      ),
    );

    const invalidBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(
        Radius.circular(4),
      ),
      borderSide: BorderSide(
        color: Colors.red,
        width: 1,
      ),
    );

    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AdminTheme.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 12,
      ),
      border: normalBorder,
      enabledBorder:
      invalid ? invalidBorder : normalBorder,
      focusedBorder:
      invalid ? invalidBorder : focusedBorder,
      disabledBorder: normalBorder,
      errorBorder: invalidBorder,
      focusedErrorBorder: invalidBorder,
    );
  }

  Widget _addField({
    required TextEditingController controller,
    required String hint,
    required List<String> target,
  }) {
    void add() {
      _addName(
        target: target,
        value: controller.text,
        input: controller,
      );
    }

    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            enabled: !_saving,
            decoration: _decoration(hint: hint),
            onSubmitted: (_) => add(),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton(
          onPressed: _saving ? null : add,
          child: const Text('추가'),
        ),
      ],
    );
  }

  Widget _buildMatrix() {
    if (_sizes.isEmpty || _measurements.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          border: Border.all(
            color: AdminTheme.line,
          ),
        ),
        child: const Center(
          child: Text(
            '사이즈와 측정 항목을 추가해주세요.',
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: AdminTheme.line),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          horizontalMargin: 12,
          columnSpacing: 14,
          headingRowHeight: 56,
          dataRowMinHeight: 58,
          dataRowMaxHeight: 58,
          columns: [
            const DataColumn(
              label: Text('사이즈'),
            ),
            for (final measurement in _measurements)
              DataColumn(
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(measurement),
                    IconButton(
                      tooltip: '측정 항목 제거',
                      onPressed: _saving
                          ? null
                          : () {
                        setState(() {
                          _measurements.remove(
                            measurement,
                          );
                          _errorMessage = null;
                          _invalidCell = null;
                        });
                      },
                      icon: const Icon(
                        Icons.close,
                        size: 15,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          rows: [
            for (final size in _sizes)
              DataRow(
                key: ValueKey(size),
                cells: [
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          size,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        IconButton(
                          tooltip: '실측 사이즈 제거',
                          onPressed: _saving
                              ? null
                              : () {
                            setState(() {
                              _sizes.remove(size);
                              _errorMessage = null;
                              _invalidCell = null;
                            });
                          },
                          icon: const Icon(
                            Icons.close,
                            size: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (final measurement in _measurements)
                    DataCell(
                      SizedBox(
                        width: 110,
                        child: TextField(
                          key: ValueKey(
                            (size, measurement),
                          ),
                          controller: _controller(
                            size,
                            measurement,
                          ),
                          enabled: !_saving,
                          keyboardType:
                          const TextInputType
                              .numberWithOptions(
                            decimal: true,
                          ),
                          textAlign: TextAlign.center,
                          decoration: _decoration(
                            hint: '-',
                            invalid: _invalidCell ==
                                (size, measurement),
                          ),
                          onChanged: (_) {
                            if (_invalidCell ==
                                (size, measurement)) {
                              setState(() {
                                _invalidCell = null;
                                _errorMessage = null;
                              });
                            }
                          },
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_saving) return;

    final specs = <AdminSizeSpec>[];

    for (final size in _sizes) {
      for (var i = 0; i < _measurements.length; i++) {
        final measurement = _measurements[i];

        final raw = _controller(
          size,
          measurement,
        ).text.trim();

        if (raw.isEmpty) {
          continue;
        }

        final value = double.tryParse(raw);

        if (value == null ||
            !value.isFinite ||
            value <= 0 ||
            !RegExp(r'^\d+(\.\d+)?$').hasMatch(raw)) {
          setState(() {
            _invalidCell = (size, measurement);

            _errorMessage =
            '$size / $measurement 항목에 '
                '0보다 큰 실측값을 입력해주세요.';
          });

          return;
        }

        specs.add(
          AdminSizeSpec(
            sizeName: size,
            specName: measurement,
            valueCm: value,
            sortOrder: i,
          ),
        );
      }
    }

    if (specs.isEmpty && widget.specs.isEmpty) {
      setState(() {
        _errorMessage =
        '측정값을 하나 이상 입력해주세요.';
      });
      return;
    }

    if (specs.isEmpty && widget.specs.isNotEmpty) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('실측표 전체 삭제'),
          content: const Text(
            '기존 실측표의 모든 측정값을 제거하시겠습니까?',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.of(context).pop(false),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(context).pop(true),
              child: const Text('삭제'),
            ),
          ],
        ),
      );

      if (confirmed != true || !mounted) {
        return;
      }
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _saving = true;
      _errorMessage = null;
      _invalidCell = null;
    });

    try {
      await widget.onSave(specs);

      if (!mounted) return;

      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _saving = false;
        _errorMessage = '실측표 저장 실패: $error';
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
            maxWidth: 960,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  '실측 사이즈표 설정',
                  style: AdminTypography.serif(
                    fontSize: 30,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '사이즈별 실제 측정값을 입력합니다. '
                      '모든 측정값의 단위는 cm입니다.',
                  style: AdminTypography.body(
                    color: AdminTheme.muted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  '사이즈',
                  style: AdminTypography.label(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final size in _sizes)
                      Chip(
                        label: Text(size),
                        onDeleted: _saving
                            ? null
                            : () {
                          setState(() {
                            _sizes.remove(size);
                            _invalidCell = null;
                            _errorMessage = null;
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _addField(
                  controller: _sizeController,
                  hint: '사이즈 추가 (예: XL, 30)',
                  target: _sizes,
                ),
                const SizedBox(height: 24),
                Text(
                  '측정 항목',
                  style: AdminTypography.label(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final name
                    in _suggestedMeasurements)
                      FilterChip(
                        label: Text(name),
                        selected: _containsName(
                          _measurements,
                          name,
                        ),
                        onSelected: _saving
                            ? null
                            : (selected) {
                          if (selected) {
                            _addName(
                              target: _measurements,
                              value: name,
                            );
                          } else {
                            setState(() {
                              _measurements.removeWhere(
                                    (item) =>
                                item.trim() == name,
                              );
                              _invalidCell = null;
                              _errorMessage = null;
                            });
                          }
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _addField(
                  controller: _measurementController,
                  hint: '사용자 지정 측정 항목 추가',
                  target: _measurements,
                ),
                const SizedBox(height: 24),
                _buildMatrix(),
                const SizedBox(height: 12),
                const Text(
                  '빈칸은 저장하지 않습니다. 기존 항목을 '
                      '비우거나 제거하면 해당 측정값이 삭제됩니다.\n'
                      '실측표에서 사이즈를 제거해도 '
                      '판매 옵션과 재고에는 영향을 주지 않습니다.',
                  style: TextStyle(
                    color: AdminTheme.muted,
                    fontSize: 12,
                  ),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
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
                          : () =>
                          Navigator.of(context).pop(),
                      child: const Text('취소'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed:
                      _saving ? null : _submit,
                      child: Text(
                        _saving
                            ? '저장 중...'
                            : widget.draft
                            ? '실측표 적용'
                            : '실측표 저장',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}