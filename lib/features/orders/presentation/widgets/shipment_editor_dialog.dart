import 'package:deux_lapins_manager/core/theme/admin_theme.dart';
import 'package:deux_lapins_manager/core/theme/admin_typography.dart';
import 'package:deux_lapins_manager/features/orders/domain/models/admin_order_record.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ShipmentEditorDialog extends StatefulWidget {
  const ShipmentEditorDialog({
    super.key,
    required this.details,
    this.shipment,
  });

  final OrderDetails details;
  final OrderShipment? shipment;

  @override
  State<ShipmentEditorDialog> createState() =>
      _ShipmentEditorDialogState();
}

class _ShipmentEditorDialogState
    extends State<ShipmentEditorDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _carrier;
  late final TextEditingController _tracking;

  final _quantities =
  <int, TextEditingController>{};

  final _remaining = <int, int>{};

  String? _errorMessage;

  bool get _editing => widget.shipment != null;

  @override
  void initState() {
    super.initState();

    _carrier = TextEditingController(
      text: widget.shipment?.carrier ?? '',
    );

    _tracking = TextEditingController(
      text: widget.shipment?.trackingNumber ?? '',
    );

    if (!_editing) {
      for (final item in widget.details.order.items) {
        final remaining = remainingOrderQuantity(
          item,
          widget.details.shipments,
        );

        if (remaining <= 0) continue;

        _remaining[item.id] = remaining;

        _quantities[item.id] =
            TextEditingController(
              text: '$remaining',
            );
      }
    }
  }

  @override
  void dispose() {
    _carrier.dispose();
    _tracking.dispose();

    for (final controller in _quantities.values) {
      controller.dispose();
    }

    super.dispose();
  }

  InputDecoration _decoration(String label) {
    const normal = OutlineInputBorder(
      borderRadius: BorderRadius.all(
        Radius.circular(4),
      ),
      borderSide: BorderSide(
        color: AdminTheme.line,
        width: 1,
      ),
    );

    const focused = OutlineInputBorder(
      borderRadius: BorderRadius.all(
        Radius.circular(4),
      ),
      borderSide: BorderSide(
        color: AdminTheme.text,
        width: 1,
      ),
    );

    const error = OutlineInputBorder(
      borderRadius: BorderRadius.all(
        Radius.circular(4),
      ),
      borderSide: BorderSide(
        color: Colors.red,
        width: 1,
      ),
    );

    return InputDecoration(
      labelText: label,
      floatingLabelBehavior:
      FloatingLabelBehavior.always,
      filled: true,
      fillColor: AdminTheme.surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 14,
      ),
      border: normal,
      enabledBorder: normal,
      focusedBorder: focused,
      disabledBorder: normal,
      errorBorder: error,
      focusedErrorBorder: error,
    );
  }

  void _submit() {
    if (_formKey.currentState?.validate() != true) {
      return;
    }

    final items = <ShipmentLine>[];

    for (final entry in _quantities.entries) {
      final quantity = int.parse(entry.value.text);

      if (quantity > 0) {
        items.add((
        orderItemId: entry.key,
        quantity: quantity,
        ));
      }
    }

    if (!_editing && items.isEmpty) {
      setState(() {
        _errorMessage =
        '발송할 상품을 하나 이상 선택해주세요.';
      });

      return;
    }

    final ShipmentDraft draft = (
    carrier: _carrier.text.trim(),
    trackingNumber: _tracking.text.trim(),
    items: items,
    );

    Navigator.of(context).pop(draft);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 620,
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
                  _editing ? '발송 처리' : '송장 등록',
                  style: AdminTypography.serif(
                    fontSize: 30,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _editing
                      ? '택배사와 송장번호를 확인해주세요.'
                      : '이번 송장에 포함할 상품과 수량을 설정합니다.',
                  style: AdminTypography.body(
                    color: AdminTheme.muted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _carrier,
                  maxLength: 30,
                  decoration: _decoration(
                    '택배사 코드 (예: cj)',
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return '택배사 코드를 입력해주세요.';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _tracking,
                  maxLength: 50,
                  decoration: _decoration('송장번호'),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return '송장번호를 입력해주세요.';
                    }

                    return null;
                  },
                ),
                if (!_editing) ...[
                  const SizedBox(height: 18),
                  const Divider(),
                  for (final item in widget.details.order.items)
                    if (_quantities.containsKey(item.id))
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.productName,
                                    style: AdminTypography.body(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    '${item.colorName} / '
                                        '${item.sizeName}\n'
                                        '발송 가능 ${_remaining[item.id]}개',
                                    style: AdminTypography.body(
                                      fontSize: 12,
                                      color: AdminTheme.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: 110,
                              child: TextFormField(
                                controller:
                                _quantities[item.id],
                                keyboardType:
                                TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter
                                      .digitsOnly,
                                ],
                                decoration:
                                _decoration('발송 수량'),
                                validator: (value) {
                                  final quantity = int.tryParse(
                                    value ?? '',
                                  );

                                  if (quantity == null ||
                                      quantity < 0 ||
                                      quantity >
                                          _remaining[item.id]!) {
                                    return '수량 확인';
                                  }

                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                  const Text(
                    '발송하지 않을 상품의 수량은 0으로 입력하세요.',
                    style: TextStyle(
                      color: AdminTheme.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _errorMessage!,
                    style: const TextStyle(
                      color: Colors.red,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment:
                  MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () =>
                          Navigator.of(context).pop(),
                      child: const Text('취소'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: _submit,
                      child: Text(
                        _editing
                            ? '발송 처리'
                            : '송장 등록',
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