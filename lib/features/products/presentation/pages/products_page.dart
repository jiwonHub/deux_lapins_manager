import 'dart:convert';

import 'package:deux_lapins_manager/app/app_routes.dart';
import 'package:deux_lapins_manager/core/theme/admin_theme.dart';
import 'package:deux_lapins_manager/core/theme/admin_typography.dart';
import 'package:deux_lapins_manager/shared/utils/formatters.dart';
import 'package:deux_lapins_manager/shared/widgets/admin_pagination.dart';
import 'package:deux_lapins_manager/shared/widgets/page_heading.dart';
import 'package:deux_lapins_manager/shared/widgets/admin_status_badges.dart';
import 'package:deux_lapins_manager/features/products/domain/models/admin_product.dart';
import 'package:deux_lapins_manager/features/inventory/presentation/viewmodels/inventory_view_model.dart';
import 'package:deux_lapins_manager/features/products/presentation/viewmodels/products_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ProductsPage extends ConsumerStatefulWidget {
  const ProductsPage({super.key});

  @override
  ConsumerState<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends ConsumerState<ProductsPage> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      ref.read(productsViewModelProvider.notifier).refresh();
    });
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    AdminProduct product,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('상품 삭제'),
        content: Text('「${product.name}」 상품을 목록에서 삭제하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(productsViewModelProvider.notifier)
          .deleteProduct(product.id);

      ref.invalidate(inventoryViewModelProvider);

      if (!context.mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('상품을 삭제했습니다.')));
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('상품 삭제 실패: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(productsViewModelProvider);
    final vm = ref.read(productsViewModelProvider.notifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 34, 32, 70),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: '판매 관리 / 상품',
            title: '상품 관리',
            description: '상품 등록·수정, 판매상태와 게시상태를 관리합니다.',
            trailing: FilledButton.icon(
              onPressed: () => context.go(AdminRoutePath.productCreate),
              icon: const Icon(Icons.add, size: 15),
              label: const Text('새 상품 등록'),
            ),
          ),
          const SizedBox(height: 30),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 320,
                child: TextField(
                  onChanged: vm.search,
                  decoration: InputDecoration(
                    hintText: '상품명 / 상품코드 / 시즌 검색',
                    prefixIcon: const Icon(Icons.search, size: 18),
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
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: state.loading || state.saving ? null : vm.refresh,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(
                  state.loading ? '갱신 중...' : '새로고침',
                ),
              ),
              _FilterGroup(
                title: '상품 라인',
                values: const ['전체', '클래식', '워크', '미분류'],
                selected: state.line,
                onTap: vm.selectLine,
              ),
              _FilterGroup(
                title: '판매 상태',
                values: const ['전체', '판매중', '품절', '비공개'],
                selected: state.status,
                onTap: vm.selectStatus,
              ),
              _FilterGroup(
                title: '게시 상태',
                values: const ['전체', '임시저장', '게시'],
                selected: state.publish,
                onTap: vm.selectPublish,
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (state.errorMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                state.errorMessage!,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: AdminTheme.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!state.loaded && state.errorMessage == null)
                  const SizedBox(
                    height: 280,
                    child: Center(
                      child: SizedBox(
                        width: 32,
                        height: 32,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AdminTheme.text,
                        ),
                      ),
                    ),
                  )
                else if (state.loaded) ...[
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
                            dataRowMinHeight: 72,
                            dataRowMaxHeight: 72,
                            columns: const [
                              DataColumn(label: Text('상품')),
                              DataColumn(label: Text('구분')),
                              DataColumn(label: Text('시즌')),
                              DataColumn(label: Text('가격')),
                              DataColumn(label: Text('재고')),
                              DataColumn(label: Text('판매상태')),
                              DataColumn(label: Text('게시상태')),
                              DataColumn(label: Text('수정일')),
                              DataColumn(label: Text('관리')),
                            ],
                            rows: state.paged.map((product) {
                              return DataRow(
                                cells: [
                                  DataCell(
                                    SizedBox(
                                      width: 285,
                                      child: Row(
                                        children: [
                                          _ProductThumbnail(
                                            product: product,
                                            imageUrl: product.mainImageUrl,
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  product.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: AdminTypography.serif(
                                                    fontSize: 19,
                                                  ),
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  product.sku,
                                                  style: AdminTypography.label(
                                                    fontSize: 9,
                                                    color: AdminTheme.muted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  DataCell(Text(product.line.label)),
                                  DataCell(Text(product.season)),
                                  DataCell(
                                    Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (product.salePrice != null)
                                          Text(
                                            formatWon(product.price),
                                            style: const TextStyle(
                                              decoration:
                                                  TextDecoration.lineThrough,
                                              color: AdminTheme.muted,
                                              fontSize: 11,
                                            ),
                                          ),
                                        Text(
                                          formatWon(
                                            product.salePrice ?? product.price,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  DataCell(
                                    stockQuantityBadge(
                                      quantity: product.stock,
                                      isLowStock:
                                      product.lowStockOptionCount > 0,
                                    ),
                                  ),
                                  DataCell(
                                    productSaleStatusBadge(product.status),
                                  ),
                                  DataCell(
                                    productPublishStatusBadge(
                                      product.publishStatus,
                                    ),
                                  ),
                                  DataCell(Text(formatDate(product.updatedAt))),
                                  DataCell(
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        TextButton(
                                          onPressed: state.saving
                                              ? null
                                              : () => context.go(
                                                  AdminRoutePath.productEdit(
                                                    product.id,
                                                  ),
                                                ),
                                          child: const Text('수정'),
                                        ),
                                        TextButton(
                                          onPressed: state.saving || state.loading
                                              ? null
                                              : () => _confirmDelete(context, ref, product),
                                          child: const Text('삭제'),
                                        ),
                                      ],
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterGroup extends StatelessWidget {
  const _FilterGroup({
    required this.title,
    required this.values,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final List<String> values;
  final String selected;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AdminTheme.surface,
        border: Border.all(color: AdminTheme.line),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AdminTypography.label(
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: values.map((value) {
              final active = value == selected;

              return ChoiceChip(
                label: Text(value),
                selected: active,
                showCheckmark: false,
                selectedColor: AdminTheme.text,
                backgroundColor: AdminTheme.surface,
                side: BorderSide(
                  color: active ? AdminTheme.text : AdminTheme.line,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                labelStyle: AdminTypography.label(
                  fontSize: 11,
                  color: active ? AdminTheme.background : AdminTheme.text,
                ),
                onSelected: (_) => onTap(value),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _ProductThumbnail extends StatelessWidget {
  const _ProductThumbnail({
    required this.product,
    this.imageUrl,
  });

  final AdminProduct product;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    Widget child = Center(
      child: Text(
        'DL',
        style: AdminTypography.serif(fontSize: 16, color: AdminTheme.muted),
      ),
    );

    final url = imageUrl ?? product.mainImageUrl;

    if (url?.isNotEmpty == true) {
      final fallback = child;

      child = Image.network(
        url!,
        fit: BoxFit.cover,
        width: 44,
        height: 54,
        errorBuilder: (_, __, ___) => fallback,
      );
    } else if (product.mainImageBase64?.isNotEmpty == true) {
      try {
        child = Image.memory(
          base64Decode(product.mainImageBase64!),
          fit: BoxFit.cover,
          width: 44,
          height: 54,
          gaplessPlayback: true,
        );
      } catch (_) {}
    }

    return Container(
      width: 44,
      height: 54,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AdminTheme.soft,
        border: Border.all(color: AdminTheme.line),
      ),
      child: child,
    );
  }
}
