import 'package:deux_lapins_manager/core/theme/admin_theme.dart';
import 'package:deux_lapins_manager/core/theme/admin_typography.dart';
import 'package:deux_lapins_manager/shared/widgets/page_heading.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/admin_category.dart';
import '../viewmodels/categories_view_model.dart';

class CategoriesPage extends ConsumerWidget {
  const CategoriesPage({super.key});

  Future<void> _run(
      BuildContext context,
      Future<void> Function() action,
      String message,
      ) async {
    try {
      await action();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error')),
      );
    }
  }

  Future<void> _openEditor(
      BuildContext context,
      WidgetRef ref,
      List<AdminCategory> categories, {
        AdminCategory? category,
      }) async {
    final nextOrder = categories.fold<int>(
      0,
          (value, item) =>
      item.sortOrder >= value
          ? item.sortOrder + 1
          : value,
    );

    final draft = await showDialog<AdminCategoryDraft>(
      context: context,
      builder: (_) => _CategoryEditorDialog(
        category: category,
        nextOrder: nextOrder,
      ),
    );

    if (draft == null || !context.mounted) return;

    await _run(
      context,
          () => ref.read(categoriesViewModelProvider.notifier).save(
        id: category?.id,
        draft: draft,
      ),
      '카테고리를 저장했습니다.',
    );
  }

  Future<void> _delete(
      BuildContext context,
      WidgetRef ref,
      AdminCategory category,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('카테고리 삭제'),
        content: Text('${category.name} 카테고리를 삭제할까요?'),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    await _run(
      context,
          () => ref.read(categoriesViewModelProvider.notifier)
          .delete(category),
      '카테고리를 삭제했습니다.',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(categoriesViewModelProvider);
    final items = state.asData?.value;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 34, 32, 70),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: '판매 관리 / 카테고리',
            title: '카테고리 관리',
            description: '상품 카테고리와 표시 순서를 관리합니다.',
            trailing: FilledButton.icon(
              onPressed: items == null || state.isLoading
                  ? null
                  : () => _openEditor(context, ref, items),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('카테고리 등록'),
            ),
          ),
          const SizedBox(height: 24),
          TextButton.icon(
            onPressed: state.isLoading
                ? null
                : () => ref.invalidate(
              categoriesViewModelProvider,
            ),
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('새로고침'),
          ),
          const SizedBox(height: 16),
          state.when(
            loading: () => const SizedBox(
              height: 220,
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              ),
            ),
            error: (error, _) => Text(
              '카테고리 요청 실패: $error',
              style: const TextStyle(color: Colors.red),
            ),
            data: (categories) {
              if (categories.isEmpty) {
                return const Text(
                  '등록된 카테고리가 없습니다.',
                );
              }

              return Container(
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
                    dataRowMinHeight: 64,
                    dataRowMaxHeight: 64,
                    columns: const [
                      DataColumn(label: Text('순서')),
                      DataColumn(label: Text('카테고리명')),
                      DataColumn(label: Text('코드')),
                      DataColumn(label: Text('연결 상품')),
                      DataColumn(label: Text('상태')),
                      DataColumn(label: Text('관리')),
                    ],
                    rows: List.generate(categories.length, (index) {
                      final item = categories[index];

                      return DataRow(
                        cells: [
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('${index + 1}'),
                                IconButton(
                                  tooltip: '위로 이동',
                                  onPressed: index == 0
                                      ? null
                                      : () => _run(
                                    context,
                                        () => ref.read(
                                      categoriesViewModelProvider
                                          .notifier,
                                    ).move(index, -1),
                                    '표시 순서를 변경했습니다.',
                                  ),
                                  icon: const Icon(
                                    Icons.keyboard_arrow_up,
                                  ),
                                ),
                                IconButton(
                                  tooltip: '아래로 이동',
                                  onPressed:
                                  index == categories.length - 1
                                      ? null
                                      : () => _run(
                                    context,
                                        () => ref.read(
                                      categoriesViewModelProvider
                                          .notifier,
                                    ).move(index, 1),
                                    '표시 순서를 변경했습니다.',
                                  ),
                                  icon: const Icon(
                                    Icons.keyboard_arrow_down,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          DataCell(Text(
                            item.name,
                            style: AdminTypography.serif(
                              fontSize: 20,
                            ),
                          )),
                          DataCell(Text(item.code)),
                          DataCell(Text('${item.productCount}개')),
                          DataCell(
                            Text(
                              item.isActive
                                  ? '활성'
                                  : '비활성',
                              style: TextStyle(
                                color: item.isActive
                                    ? AdminTheme.text
                                    : AdminTheme.muted,
                              ),
                            ),
                          ),
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextButton(
                                  onPressed: () => _openEditor(
                                    context,
                                    ref,
                                    categories,
                                    category: item,
                                  ),
                                  child: const Text('수정'),
                                ),
                                TextButton(
                                  onPressed: item.deletable
                                      ? () => _delete(
                                    context,
                                    ref,
                                    item,
                                  )
                                      : null,
                                  child: const Text('삭제'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CategoryEditorDialog extends StatefulWidget {
  const _CategoryEditorDialog({
    this.category,
    required this.nextOrder,
  });

  final AdminCategory? category;
  final int nextOrder;

  @override
  State<_CategoryEditorDialog> createState() =>
      _CategoryEditorDialogState();
}

class _CategoryEditorDialogState
    extends State<_CategoryEditorDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _code;
  late final TextEditingController _name;
  late bool _active;

  @override
  void initState() {
    super.initState();

    _code = TextEditingController(
      text: widget.category?.code ?? '',
    );

    _name = TextEditingController(
      text: widget.category?.name ?? '',
    );

    _active = widget.category?.isActive ?? true;
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() != true) return;

    Navigator.pop<AdminCategoryDraft>(
      context,
      (
      code: _code.text.trim().toUpperCase(),
      name: _name.text.trim(),
      sortOrder:
      widget.category?.sortOrder ?? widget.nextOrder,
      isActive: _active,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(
        widget.category == null
            ? '카테고리 등록'
            : '카테고리 수정',
      ),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _code,
                readOnly: widget.category != null,
                maxLength: 20,
                decoration: const InputDecoration(
                  labelText: '카테고리 코드 *',
                  hintText: '예: OUTER',
                ),
                validator: (value) {
                  final code = value?.trim().toUpperCase() ?? '';

                  if (!RegExp(
                    r'^[A-Z0-9_]{1,20}$',
                  ).hasMatch(code) || code == 'ALL') {
                    return '영문, 숫자, _만 사용할 수 있습니다.';
                  }

                  return null;
                },
              ),
              if (widget.category != null)
                const Text(
                  '기존 링크 보호를 위해 코드는 변경하지 않습니다.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AdminTheme.muted,
                  ),
                ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                maxLength: 50,
                decoration: const InputDecoration(
                  labelText: '카테고리명 *',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return '카테고리명을 입력해주세요.';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('카테고리 활성화'),
                subtitle: const Text(
                  '비활성화하면 사용자 카테고리 목록에서 제외됩니다.',
                ),
                value: _active,
                onChanged: (value) {
                  setState(() => _active = value);
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('저장'),
        ),
      ],
    );
  }
}