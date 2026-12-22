import 'package:deux_lapins_manager/core/theme/admin_theme.dart';
import 'package:deux_lapins_manager/core/theme/admin_typography.dart';
import 'package:deux_lapins_manager/shared/utils/formatters.dart';
import 'package:deux_lapins_manager/shared/widgets/page_heading.dart';
import 'package:deux_lapins_manager/shared/widgets/admin_pagination.dart';
import 'package:deux_lapins_manager/features/customers/domain/models/admin_customer.dart';
import 'package:deux_lapins_manager/features/orders/domain/models/admin_order_record.dart';
import 'package:deux_lapins_manager/features/customers/presentation/viewmodels/customers_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CustomersPage extends ConsumerWidget {
  const CustomersPage({super.key});

  String _display(String? value) {
    return value == null || value.trim().isEmpty
        ? '—'
        : value;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(customersViewModelProvider);
    final vm = ref.read(customersViewModelProvider.notifier);

    final busy = state.loading || state.saving;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 34, 32, 70),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: '고객 관리 / 회원',
            title: '회원 관리',
            description: '회원 정보, 이용 상태 및 주문내역을 관리합니다.',
            trailing: TextButton.icon(
              onPressed: busy ? null : vm.refresh,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('새로고침'),
            ),
          ),
          const SizedBox(height: 30),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 340,
                child: TextField(
                  enabled: !state.saving,
                  onChanged: vm.search,
                  decoration: const InputDecoration(
                    hintText: '이름 / 닉네임 / 이메일 / 연락처',
                    prefixIcon: Icon(
                      Icons.search,
                      size: 17,
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 160,
                child: DropdownButtonFormField<String>(
                  value: state.status ?? 'all',
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: '회원 상태',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'all',
                      child: Text('전체'),
                    ),
                    DropdownMenuItem(
                      value: 'active',
                      child: Text('정상'),
                    ),
                    DropdownMenuItem(
                      value: 'suspended',
                      child: Text('이용 정지'),
                    ),
                    DropdownMenuItem(
                      value: 'withdrawn',
                      child: Text('탈퇴'),
                    ),
                  ],
                  onChanged: state.saving
                      ? null
                      : (value) => vm.selectStatus(
                    value == 'all' ? null : value,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (state.errorMessage != null)
            Text(
              '회원 조회 실패: ${state.errorMessage}',
              style: const TextStyle(color: Colors.red),
            ),
          if (state.loading)
            const SizedBox(
              height: 220,
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AdminTheme.text,
                ),
              ),
            )
          else if (state.visible.isEmpty &&
              state.errorMessage == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text('조건에 해당하는 회원이 없습니다.'),
            )
          else if (state.visible.isNotEmpty)
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: AdminTheme.line),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowColor:
                    const WidgetStatePropertyAll(
                      AdminTheme.surface,
                    ),
                    dataRowMinHeight: 62,
                    dataRowMaxHeight: 62,
                    columns: const [
                      DataColumn(label: Text('회원')),
                      DataColumn(label: Text('닉네임')),
                      DataColumn(label: Text('이메일')),
                      DataColumn(label: Text('연락처')),
                      DataColumn(label: Text('회원 상태')),
                      DataColumn(label: Text('이메일 인증')),
                      DataColumn(label: Text('가입일')),
                      DataColumn(label: Text('관리')),
                    ],
                    rows: state.visible.map((customer) {
                      return DataRow(
                        cells: [
                          DataCell(Text(
                            _display(customer.name),
                            style: AdminTypography.serif(
                              fontSize: 20,
                            ),
                          )),
                          DataCell(Text(
                            _display(customer.nickname),
                          )),
                          DataCell(Text(
                            _display(customer.email),
                          )),
                          DataCell(Text(
                            _display(customer.phone),
                          )),
                          DataCell(Text(
                            customer.statusLabel,
                            style: TextStyle(
                              color: customer.status ==
                                  'suspended'
                                  ? Colors.red
                                  : AdminTheme.text,
                            ),
                          )),
                          DataCell(Text(
                            customer.emailVerified == true
                                ? '완료'
                                : '미인증',
                          )),
                          DataCell(Text(
                            customer.joinedAt == null
                                ? '—'
                                : formatDate(customer.joinedAt!),
                          )),
                          DataCell(
                            TextButton(
                              onPressed: state.saving
                                  ? null
                                  : () => _detail(
                                context,
                                customer,
                              ),
                              child: const Text('상세'),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
          if (state.errorMessage == null &&
              state.totalItems > 0)
            AdminPagination(
              totalItems: state.totalItems,
              currentPage: state.page,
              pageSize: state.pageSize,
              onPageChanged: vm.setPage,
              onPageSizeChanged: vm.setPageSize,
            ),
        ],
      ),
    );
  }

  void _detail(
      BuildContext context,
      AdminCustomer customer,
      ) {
    showDialog<void>(
      context: context,
      builder: (_) => _CustomerDetailDialog(
        customerId: customer.id,
      ),
    );
  }
}

class _CustomerDetailDialog extends ConsumerStatefulWidget {
  const _CustomerDetailDialog({
    required this.customerId,
  });

  final String customerId;

  @override
  ConsumerState<_CustomerDetailDialog> createState() =>
      _CustomerDetailDialogState();
}

class _CustomerDetailDialogState
    extends ConsumerState<_CustomerDetailDialog> {
  int _orderPage = 1;
  int _pageSize = 20;
  bool _saving = false;

  String _display(String? value) {
    return value == null || value.trim().isEmpty
        ? '—'
        : value;
  }

  String _date(DateTime? value) {
    return value == null ? '—' : formatDate(value);
  }

  String _providerLabel(String provider) {
    return switch (provider) {
      'local' => '이메일',
      'kakao' => '카카오',
      'naver' => '네이버',
      _ => provider,
    };
  }

  Widget _info(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                color: AdminTheme.muted,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Future<void> _changeStatus(
      AdminCustomer customer,
      ) async {
    if (_saving ||
        !const {
          'active',
          'suspended',
        }.contains(customer.status)) {
      return;
    }

    final nextStatus = customer.status == 'active'
        ? 'suspended'
        : 'active';

    final suspending = nextStatus == 'suspended';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          suspending ? '회원 이용 정지' : '이용 정지 해제',
        ),
        content: Text(
          suspending
              ? '해당 회원의 이용을 정지하시겠습니까?'
              : '해당 회원의 이용 정지를 해제하시겠습니까?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: Text(suspending ? '정지' : '해제'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);

    try {
      await ref.read(customersViewModelProvider.notifier)
          .changeStatus(
        customerId: customer.id,
        status: nextStatus,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('회원 상태를 변경했습니다.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('상태 변경 실패: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(
      customerDetailProvider(widget.customerId),
    );

    final orderProvider = customerOrdersProvider((
    customerId: widget.customerId,
    page: _orderPage - 1,
    size: _pageSize,
    ));

    final orders = ref.watch(orderProvider);

    return PopScope(
      canPop: !_saving,
      child: Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 760,
            maxHeight: 760,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                detail.when(
                  loading: () => const SizedBox(
                    height: 180,
                    child: Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    ),
                  ),
                  error: (error, _) => Column(
                    children: [
                      Text('회원 상세 조회 실패: $error'),
                      TextButton(
                        onPressed: () => ref.invalidate(
                          customerDetailProvider(
                            widget.customerId,
                          ),
                        ),
                        child: const Text('다시 조회'),
                      ),
                    ],
                  ),
                  data: (customer) => Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        _display(customer.name),
                        style: AdminTypography.serif(
                          fontSize: 40,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _info('회원 ID', customer.id),
                      _info(
                        '닉네임',
                        _display(customer.nickname),
                      ),
                      _info(
                        '이메일',
                        _display(customer.email),
                      ),
                      _info(
                        '연락처',
                        _display(customer.phone),
                      ),
                      _info('회원 상태', customer.statusLabel),
                      _info(
                        '이메일 인증',
                        customer.emailVerified == true
                            ? '완료'
                            : '미인증',
                      ),
                      _info(
                        '가입일',
                        _date(customer.joinedAt),
                      ),
                      _info(
                        '마지막 로그인',
                        customer.lastLoginAt == null
                            ? '—'
                            : customer.lastLoginAt!
                            .toLocal()
                            .toString()
                            .substring(0, 16),
                      ),
                      if (customer.withdrawnAt != null)
                        _info(
                          '탈퇴일',
                          _date(customer.withdrawnAt),
                        ),
                      _info(
                        '로그인 수단',
                        customer.loginMethods.isEmpty
                            ? '—'
                            : customer.loginMethods
                            .map((method) =>
                            _providerLabel(
                              method.provider,
                            ))
                            .join(', '),
                      ),
                      const SizedBox(height: 16),
                      if (customer.status == 'active' ||
                          customer.status == 'suspended')
                        OutlinedButton(
                          onPressed: _saving
                              ? null
                              : () => _changeStatus(customer),
                          child: Text(
                            _saving
                                ? '처리 중'
                                : customer.status == 'active'
                                ? '회원 이용 정지'
                                : '이용 정지 해제',
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Divider(height: 1),
                const SizedBox(height: 18),
                Text(
                  '주문 내역',
                  style: AdminTypography.serif(
                    fontSize: 28,
                  ),
                ),
                const SizedBox(height: 12),
                orders.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    ),
                  ),
                  error: (error, _) => Column(
                    children: [
                      Text('주문내역 조회 실패: $error'),
                      TextButton(
                        onPressed: () =>
                            ref.invalidate(orderProvider),
                        child: const Text('다시 조회'),
                      ),
                    ],
                  ),
                  data: (data) {
                    if (data.orders.isEmpty) {
                      return const Text(
                        '주문내역이 없습니다.',
                      );
                    }

                    return Column(
                      children: [
                        for (final order in data.orders)
                          Container(
                            padding:
                            const EdgeInsets.symmetric(
                              vertical: 13,
                            ),
                            decoration: const BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: AdminTheme.line,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(order.orderNumber),
                                      Text(
                                        formatDate(
                                          order.orderedAt,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AdminTheme.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(formatWon(
                                  order.totalAmount,
                                )),
                                const SizedBox(width: 18),
                                Text(
                                  OrderLabels.order(
                                    order.orderStatus,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        AdminPagination(
                          totalItems: data.totalElements,
                          currentPage: _orderPage,
                          pageSize: _pageSize,
                          onPageChanged: (page) {
                            setState(() => _orderPage = page);
                          },
                          onPageSizeChanged: (size) {
                            setState(() {
                              _pageSize = size;
                              _orderPage = 1;
                            });
                          },
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 22),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _saving
                        ? null
                        : () => Navigator.pop(context),
                    child: const Text('닫기'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}