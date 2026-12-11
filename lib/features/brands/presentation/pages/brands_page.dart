import 'package:deux_lapins_manager/core/theme/admin_theme.dart';
import 'package:deux_lapins_manager/core/theme/admin_typography.dart';
import 'package:deux_lapins_manager/features/brands/domain/models/admin_managed_brand.dart';
import 'package:deux_lapins_manager/features/brands/presentation/viewmodels/brands_view_model.dart';
import 'package:deux_lapins_manager/shared/widgets/page_heading.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

InputDecoration _brandInputDecoration(
    String hint, {
      Widget? prefixIcon,
    }) {
  const normal = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(4)),
    borderSide: BorderSide(
      color: AdminTheme.line,
      width: 1,
    ),
  );

  const focused = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(4)),
    borderSide: BorderSide(
      color: AdminTheme.text,
      width: 1,
    ),
  );

  const error = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(4)),
    borderSide: BorderSide(
      color: Colors.red,
      width: 1,
    ),
  );

  return InputDecoration(
    hintText: hint,
    prefixIcon: prefixIcon,
    filled: true,
    fillColor: AdminTheme.surface,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 14,
      vertical: 14,
    ),
    border: normal,
    enabledBorder: normal,
    focusedBorder: focused,
    disabledBorder: normal,
    errorBorder: error,
    focusedErrorBorder: error,
    errorMaxLines: 3,
    errorStyle: const TextStyle(
      color: Colors.red,
      fontSize: 12,
    ),
  );
}

class BrandsPage extends ConsumerStatefulWidget {
  const BrandsPage({super.key});

  @override
  ConsumerState<BrandsPage> createState() =>
      _BrandsPageState();
}

class _BrandsPageState
    extends ConsumerState<BrandsPage> {
  String _query = '';
  bool _dialogOpen = false;

  Future<void> _open({
    AdminManagedBrand? brand,
  }) async {
    if (_dialogOpen) return;

    final brands = ref
        .read(brandsViewModelProvider)
        .asData
        ?.value;

    if (brands == null) return;

    var reloadRequired = false;

    setState(() {
      _dialogOpen = true;
    });

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        useRootNavigator: false,
        builder: (_) => _BrandEditorDialog(
          brand: brand,
          brands: brands,
          onSave: (name, slug) async {
            if (!mounted) {
              throw const BrandSaveException(
                '브랜드 관리 화면이 종료되었습니다.',
              );
            }

            try {
              await ref
                  .read(brandsViewModelProvider.notifier)
                  .save(
                id: brand?.id,
                name: name,
                slug: slug,
              );
            } on BrandSaveException catch (error) {
              reloadRequired =
                  reloadRequired || error.requiresReload;
              rethrow;
            }
          },
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _dialogOpen = false;
        });

        if (reloadRequired) {
          ref.invalidate(brandsViewModelProvider);
        }
      }
    }
  }

  Widget _buildTable(
      List<AdminManagedBrand> brands,
      bool canEdit,
      ) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AdminTheme.surface,
        border: Border.all(color: AdminTheme.line),
      ),
      child: brands.isEmpty
          ? const Padding(
        padding: EdgeInsets.all(32),
        child: Center(
          child: Text('표시할 브랜드가 없습니다.'),
        ),
      )
          : LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: constraints.maxWidth,
              ),
              child: DataTable(
                horizontalMargin: 20,
                columnSpacing: 30,
                headingRowHeight: 54,
                dataRowMinHeight: 62,
                dataRowMaxHeight: 80,
                columns: const [
                  DataColumn(label: Text('ID')),
                  DataColumn(label: Text('브랜드명')),
                  DataColumn(label: Text('Slug')),
                  DataColumn(label: Text('관리')),
                ],
                rows: brands.map((brand) {
                  return DataRow(
                    key: ValueKey(brand.id),
                    cells: [
                      DataCell(Text('${brand.id}')),
                      DataCell(
                        Text(
                          brand.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      DataCell(Text(brand.slug)),
                      DataCell(
                        OutlinedButton(
                          onPressed: canEdit
                              ? () => _open(
                            brand: brand,
                          )
                              : null,
                          child: const Text('수정'),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(brandsViewModelProvider);

    final canEdit =
        !_dialogOpen &&
            !state.isLoading &&
            state.asData != null;

    final query = _query.trim().toLowerCase();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        32, 34, 32, 70,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: '판매 관리 / 브랜드',
            title: '브랜드 관리',
            description:
            '상품에 연결할 브랜드 정보를 등록하고 수정합니다.',
            trailing: FilledButton.icon(
              onPressed: canEdit ? () => _open() : null,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('브랜드 등록'),
            ),
          ),
          const SizedBox(height: 30),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 320,
                ),
                child: TextField(
                  enabled: !_dialogOpen,
                  onChanged: (value) {
                    setState(() {
                      _query = value;
                    });
                  },
                  decoration: _brandInputDecoration(
                    '브랜드명 / Slug 검색',
                    prefixIcon: const Icon(
                      Icons.search,
                      size: 18,
                    ),
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _dialogOpen || state.isLoading
                    ? null
                    : () => ref.invalidate(
                  brandsViewModelProvider,
                ),
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('새로고침'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          state.when(
            skipLoadingOnRefresh: false,
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (error, _) => Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.red),
              ),
              child: Text(
                '브랜드 조회 실패: $error',
                style: const TextStyle(
                  color: Colors.red,
                  fontSize: 12,
                ),
              ),
            ),
            data: (all) {
              final brands = all.where((brand) {
                return query.isEmpty ||
                    brand.name.toLowerCase().contains(query) ||
                    brand.slug.toLowerCase().contains(query);
              }).toList();

              return Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    '전체 ${all.length}개 / '
                        '조회 ${brands.length}개',
                    style: AdminTypography.body(
                      fontSize: 12,
                      color: AdminTheme.muted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildTable(brands, canEdit),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BrandEditorDialog extends StatefulWidget {
  const _BrandEditorDialog({
    required this.brand,
    required this.brands,
    required this.onSave,
  });

  final AdminManagedBrand? brand;
  final List<AdminManagedBrand> brands;

  final Future<void> Function(
      String name,
      String slug,
      ) onSave;

  @override
  State<_BrandEditorDialog> createState() =>
      _BrandEditorDialogState();
}

class _BrandEditorDialogState
    extends State<_BrandEditorDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _slug;

  bool _saving = false;
  bool _requiresReload = false;
  bool _slugEdited = false;

  String? _errorMessage;

  bool get _editing => widget.brand != null;
  bool get _enabled => !_saving && !_requiresReload;

  @override
  void initState() {
    super.initState();

    _name = TextEditingController(
      text: widget.brand?.name ?? '',
    );

    _slug = TextEditingController(
      text: widget.brand?.slug ?? '',
    );

    _slugEdited = _editing;
  }

  @override
  void dispose() {
    _name.dispose();
    _slug.dispose();
    super.dispose();
  }

  void _onNameChanged(String value) {
    if (_slugEdited) return;

    final normalized = value.trim().toLowerCase();

    // 영문 브랜드명에 대해서만 자동 식별자를 생성합니다.
    if (!RegExp(r'^[a-z0-9\s-]*$')
        .hasMatch(normalized)) {
      _slug.clear();
      return;
    }

    final generated = normalized
        .replaceAll(RegExp(r'\s+'), '-')
        .replaceAll(RegExp(r'-+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');

    _slug.value = TextEditingValue(
      text: generated,
      selection: TextSelection.collapsed(
        offset: generated.length,
      ),
    );
  }

  Future<void> _submit() async {
    if (!_enabled) return;

    if (_formKey.currentState?.validate() != true) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _saving = true;
      _errorMessage = null;
    });

    try {
      await widget.onSave(
        _name.text.trim(),
        _slug.text.trim(),
      );

      if (!mounted) return;

      Navigator.of(context).pop();
    } on BrandSaveException catch (error) {
      if (!mounted) return;

      setState(() {
        _saving = false;
        _requiresReload = error.requiresReload;

        _errorMessage = _requiresReload
            ? '${error.message}\n'
            '창을 닫고 실제 저장 결과를 확인해주세요.'
            : error.message;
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
            maxWidth: 500,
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
                    _editing ? '브랜드 수정' : '브랜드 등록',
                    style: AdminTypography.serif(
                      fontSize: 30,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '상품에 연결할 브랜드 정보를 설정합니다.',
                    style: AdminTypography.body(
                      fontSize: 12,
                      color: AdminTheme.muted,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (_editing) ...[
                    Text(
                      '브랜드 ID: ${widget.brand!.id}',
                      style: AdminTypography.body(
                        fontSize: 12,
                        color: AdminTheme.muted,
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  Text(
                    '브랜드명 *',
                    style: AdminTypography.label(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _name,
                    enabled: _enabled,
                    maxLength: 100,
                    decoration: _brandInputDecoration(
                      '예: DEUX LAPINS',
                    ),
                    onChanged: _onNameChanged,
                    validator: BrandsViewModel.validateName,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'URL 식별자 (Slug) *',
                    style: AdminTypography.label(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _slug,
                    enabled: _enabled,
                    maxLength: 100,
                    decoration: _brandInputDecoration(
                      '예: deux-lapins',
                    ),
                    onChanged: (_) {
                      _slugEdited = true;
                    },
                    validator: (value) {
                      return BrandsViewModel.validateSlug(
                        value,
                        brands: widget.brands,
                        editingId: widget.brand?.id,
                      );
                    },
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '영문 소문자, 숫자, 하이픈을 사용할 수 있습니다.',
                    style: AdminTypography.body(
                      fontSize: 12,
                      color: AdminTheme.muted,
                    ),
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.red),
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
                            : () => Navigator.of(context).pop(),
                        child: Text(
                          _requiresReload ? '닫기' : '취소',
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed: _enabled ? _submit : null,
                        child: Text(
                          _saving
                              ? '저장 중...'
                              : _editing
                              ? '수정사항 저장'
                              : '등록',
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