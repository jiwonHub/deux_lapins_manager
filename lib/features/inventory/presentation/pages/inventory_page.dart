import 'package:deux_lapins_manager/core/theme/admin_theme.dart';
import 'package:deux_lapins_manager/core/theme/admin_typography.dart';
import 'package:deux_lapins_manager/shared/widgets/admin_pagination.dart';
import 'package:deux_lapins_manager/shared/widgets/page_heading.dart';
import 'package:deux_lapins_manager/shared/widgets/admin_status_badges.dart';
import 'package:deux_lapins_manager/features/inventory/presentation/viewmodels/inventory_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class InventoryPage extends ConsumerWidget {
  const InventoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(inventoryViewModelProvider);
    final vm = ref.read(inventoryViewModelProvider.notifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 34, 32, 70),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHeading(
            eyebrow: '판매 관리 / 재고',
            title: '재고 관리',
            description: '상품 / 컬러 / 사이즈 단위로 재고를 관리합니다.',
          ),
          const SizedBox(height: 30),
          Wrap(
            spacing: 14,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 340,
                child: TextField(
                  onChanged: vm.search,
                  decoration: InputDecoration(
                    hintText: '상품명 / 상품코드 / 컬러 / 사이즈 검색',
                    prefixIcon: const Icon(Icons.search, size: 18),
                    contentPadding: const EdgeInsets.all(14),
                    filled: true,
                    fillColor: AdminTheme.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: const BorderSide(color: AdminTheme.line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: const BorderSide(color: AdminTheme.line),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: const BorderSide(color: AdminTheme.text),
                    ),
                  ),
                ),
              ),
              FilterChip(
                label: Text(
                  '재고 부족만 보기',
                  style: AdminTypography.label(fontSize: 9.5),
                ),
                selected: state.onlyLowStock,
                onSelected: vm.toggleLowStockOnly,
                shape: const RoundedRectangleBorder(),
                side: const BorderSide(color: AdminTheme.line),
                selectedColor: AdminTheme.soft,
                showCheckmark: false,
              ),
              OutlinedButton.icon(
                onPressed: state.loading || state.updating ? null : vm.refresh,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('새로고침'),
              ),
              _Summary(label: '전체 재고 부족', value: state.lowStockOptionCount),
              _Summary(label: '전체 품절', value: state.soldOutOptionCount),
            ],
          ),
          const SizedBox(height: 20),
          if (state.errorMessage != null) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    '재고 목록을 불러오지 못했습니다: ${state.errorMessage}',
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
                TextButton(
                  onPressed: state.loading || state.updating
                      ? null
                      : () => vm.refresh(),
                  child: const Text('다시 시도'),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          if (state.loading && state.sourceRows.isEmpty)
            const SizedBox(
              height: 220,
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AdminTheme.text,
                ),
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: AdminTheme.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minWidth: constraints.maxWidth,
                          ),
                          child: DataTable(
                            headingRowColor: const WidgetStatePropertyAll(
                              AdminTheme.surface,
                            ),
                            dataRowMinHeight: 60,
                            dataRowMaxHeight: 60,
                            columns: const [
                              DataColumn(label: Text('상품')),
                              DataColumn(label: Text('구분')),
                              DataColumn(label: Text('컬러')),
                              DataColumn(label: Text('사이즈')),
                              DataColumn(label: Text('재고')),
                              DataColumn(label: Text('상태')),
                            ],
                            rows: state.pagedRows.map((row) {
                              return DataRow(
                                cells: [
                                  DataCell(
                                    SizedBox(
                                      width: 250,
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            row.productName,
                                            style: AdminTypography.serif(
                                              fontSize: 18,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            row.sku,
                                            style: AdminTypography.label(
                                              fontSize: 9,
                                              color: AdminTheme.muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  DataCell(Text(row.lineLabel)),
                                  DataCell(
                                    ProductColorBadge(colorName: row.color),
                                  ),
                                  DataCell(Text(row.size)),
                                  DataCell(
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        SizedBox(
                                          width: 58,
                                          child: Text(
                                            '${row.quantity}개',
                                            style: AdminTypography.body(
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        OutlinedButton(
                                          onPressed:
                                              state.updating ||
                                                  state.loading ||
                                                  state.errorMessage != null
                                              ? null
                                              : () => showDialog<void>(
                                                  context: context,
                                                  barrierDismissible: false,
                                                  builder: (_) =>
                                                      _StockAdjustmentDialog(
                                                        row: row,
                                                        vm: vm,
                                                      ),
                                                ),
                                          child: Text(
                                            vm.pendingAdjustment(
                                                      row.variantId,
                                                    ) !=
                                                    null
                                                ? '재시도'
                                                : '조정',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  DataCell(
                                    row.active
                                        ? stockStatusBadge(
                                            isSoldOut: row.isSoldOut,
                                            isLowStock: row.isLowStock,
                                          )
                                        : const Text(
                                            '비활성 옵션',
                                            style: TextStyle(
                                              color: AdminTheme.muted,
                                            ),
                                          ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                      );
                    },
                  ),
                  AdminPagination(
                    totalItems: state.totalItems,
                    currentPage: state.effectivePage,
                    pageSize: state.pageSize,
                    onPageChanged: vm.setPage,
                    onPageSizeChanged: vm.setPageSize,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StockAdjustmentDialog extends StatefulWidget {
  const _StockAdjustmentDialog({required this.row, required this.vm});

  final InventoryRow row;
  final InventoryViewModel vm;

  @override
  State<_StockAdjustmentDialog> createState() => _StockAdjustmentDialogState();
}

class _StockAdjustmentDialogState extends State<_StockAdjustmentDialog> {
  late final TextEditingController _quantity;
  late final TextEditingController _reason;

  String _movementType = 'adjust';
  String? _quantityError;
  String? _requestError;

  bool _saving = false;

  bool get _retrying =>
      widget.vm.pendingAdjustment(widget.row.variantId) != null;

  int? get _delta => int.tryParse(_quantity.text.trim(), radix: 10);

  int? get _expectedQuantity {
    final delta = _delta;

    if (delta == null || _retrying) return null;

    return widget.row.quantity + delta;
  }

  @override
  void initState() {
    super.initState();

    final pending = widget.vm.pendingAdjustment(widget.row.variantId);

    _movementType = pending?.movementType ?? 'adjust';

    _quantity = TextEditingController(
      text: pending == null ? '' : '${pending.delta}',
    );

    _reason = TextEditingController(text: pending?.reason ?? '');
  }

  @override
  void dispose() {
    _quantity.dispose();
    _reason.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String hint, {String? errorText}) {
    return InputDecoration(
      hintText: hint,
      errorText: errorText,
      errorMaxLines: 3,
      errorStyle: const TextStyle(color: Colors.red, fontSize: 12),
      filled: true,
      fillColor: AdminTheme.surface,
      contentPadding: const EdgeInsets.all(14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: AdminTheme.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: AdminTheme.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: AdminTheme.text),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: Colors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: Colors.red, width: 1.5),
      ),
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: AdminTypography.label(fontSize: 12, fontWeight: FontWeight.w700),
    );
  }

  Future<void> _submit() async {
    if (_saving) return;

    final delta = _delta;

    String? validationError;

    if (delta == null || delta == 0) {
      validationError = '변동 수량을 입력해주세요.';
    } else if (delta < -2147483648 || delta > 2147483647) {
      validationError = '허용 범위를 초과했습니다.';
    } else if (_movementType == 'inbound' && delta < 0) {
      validationError = '입고는 양수만 입력할 수 있습니다.';
    } else if (!_retrying &&
        (widget.row.quantity + delta < 0 ||
            widget.row.quantity + delta > 2147483647)) {
      validationError = '조정 후 재고 수량이 허용 범위를 벗어납니다.';
    }

    if (validationError != null) {
      setState(() {
        _quantityError = validationError;
        _requestError = null;
      });
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _saving = true;
      _quantityError = null;
      _requestError = null;
    });

    try {
      await widget.vm.adjustQuantity(
        widget.row,
        movementType: _movementType,
        delta: delta!,
        reason: _reason.text,
      );

      if (!mounted) return;

      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _saving = false;
        _requestError = '재고 조정 실패: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final expected = _expectedQuantity;
    final editable = !_saving && !_retrying;

    return PopScope(
      canPop: !_saving,
      child: Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('재고 조정', style: AdminTypography.serif(fontSize: 30)),
                const SizedBox(height: 12),
                Text(
                  row.productName,
                  style: AdminTypography.body(fontSize: 16),
                ),
                const SizedBox(height: 6),
                Text(
                  '${row.color} / ${row.size} / ${row.sku}',
                  style: AdminTypography.body(
                    color: AdminTheme.muted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AdminTheme.surface,
                    border: Border.all(color: AdminTheme.line),
                  ),
                  child: Row(
                    children: [
                      const Text('현재 재고'),
                      const Spacer(),
                      Text(
                        '${row.quantity}개',
                        style: AdminTypography.serif(fontSize: 28),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                _label('조정 유형'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  children: [
                    for (final entry in const {
                      'inbound': '입고',
                      'adjust': '수동 조정',
                    }.entries)
                      ChoiceChip(
                        label: Text(entry.value),
                        selected: _movementType == entry.key,
                        showCheckmark: false,
                        selectedColor: AdminTheme.text,
                        backgroundColor: AdminTheme.surface,
                        side: const BorderSide(color: AdminTheme.line),
                        labelStyle: TextStyle(
                          color: _movementType == entry.key
                              ? AdminTheme.background
                              : AdminTheme.text,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                        onSelected: !editable
                            ? null
                            : (_) => setState(() {
                                _movementType = entry.key;
                                _quantityError = null;
                              }),
                      ),
                  ],
                ),
                const SizedBox(height: 22),
                _label('변동 수량'),
                const SizedBox(height: 8),
                TextField(
                  controller: _quantity,
                  enabled: editable,
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                  ),
                  decoration: _decoration(
                    '예: 5 또는 -3',
                    errorText: _quantityError,
                  ),
                  onChanged: (_) {
                    setState(() {
                      _quantityError = null;
                    });
                  },
                ),
                const SizedBox(height: 8),
                const Text(
                  '양수는 재고 증가, 음수는 재고 감소입니다.',
                  style: TextStyle(fontSize: 12, color: AdminTheme.muted),
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: AdminTheme.line),
                  ),
                  child: Row(
                    children: [
                      const Text('조정 후 예상 재고'),
                      const Spacer(),
                      Text(
                        expected == null ? '-' : '${expected}개',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: expected != null && expected < 0
                              ? Colors.red
                              : AdminTheme.text,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                _label('조정 사유 (선택)'),
                const SizedBox(height: 8),
                TextField(
                  controller: _reason,
                  enabled: editable,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: 500,
                  decoration: _decoration('입고, 실사 재고 조정 등의 사유'),
                ),
                if (_retrying) ...[
                  const SizedBox(height: 8),
                  const Text(
                    '이전 요청의 결과가 확인되지 않았습니다. '
                    '중복 조정을 방지하기 위해 동일한 요청으로 재시도합니다.',
                    style: TextStyle(color: AdminTheme.danger, fontSize: 12),
                  ),
                ],
                if (_requestError != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.05),
                      border: Border.all(color: Colors.red),
                    ),
                    child: Text(
                      _requestError!,
                      style: const TextStyle(color: Colors.red, fontSize: 12),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text('취소'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: _saving ? null : _submit,
                      child: Text(
                        _saving
                            ? '저장 중...'
                            : _retrying
                            ? '다시 시도'
                            : '저장',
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

class _Summary extends StatelessWidget {
  const _Summary({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(border: Border.all(color: AdminTheme.line)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AdminTypography.label(fontSize: 9, color: AdminTheme.muted),
          ),
          const SizedBox(width: 10),
          Text(
            '$value',
            style: AdminTypography.label(
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
