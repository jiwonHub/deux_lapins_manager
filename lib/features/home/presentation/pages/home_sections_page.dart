import 'package:deux_lapins_manager/core/theme/admin_theme.dart';
import 'package:deux_lapins_manager/core/theme/admin_typography.dart';
import 'package:deux_lapins_manager/features/home/domain/models/admin_home_section.dart';
import 'package:deux_lapins_manager/features/home/presentation/viewmodels/home_sections_view_model.dart';
import 'package:deux_lapins_manager/shared/widgets/page_heading.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HomeSectionsPage extends ConsumerStatefulWidget {
  const HomeSectionsPage({super.key});

  @override
  ConsumerState<HomeSectionsPage> createState() =>
      _HomeSectionsPageState();
}

class _HomeSectionsPageState
    extends ConsumerState<HomeSectionsPage> {
  bool _busy = false;

  Future<void> _execute(
      Future<void> Function() action,
      String message,
      ) async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      await action();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('요청 실패: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _edit(
      List<AdminHomeSection> sections, {
        AdminHomeSection? section,
      }) async {
    if (_busy) return;

    final result = await showDialog<AdminHomeSection>(
      context: context,
      builder: (_) => _HomeSectionEditor(
        section: section,
        existingKeys: sections
            .where((item) => item.id != section?.id)
            .map((item) => item.contentKey)
            .toSet(),
      ),
    );

    if (!mounted || result == null) return;

    await _execute(
          () => ref
          .read(homeSectionsViewModelProvider.notifier)
          .save(result),
      '콘텐츠를 저장했습니다.',
    );
  }

  Future<void> _delete(AdminHomeSection section) async {
    if (_busy || section.id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('콘텐츠 삭제'),
        content: Text('${section.label} 콘텐츠를 삭제하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    await _execute(
          () => ref
          .read(homeSectionsViewModelProvider.notifier)
          .delete(section.id!),
      '콘텐츠를 삭제했습니다.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(homeSectionsViewModelProvider);
    final sections = state.asData?.value;

    final disabled =
        _busy || state.isLoading || sections == null;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 34, 32, 70),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: '콘텐츠 관리 / 홈페이지',
            title: '홈페이지 관리',
            description: '메인 배너, 컬렉션, 신규 상품 콘텐츠를 관리합니다.',
            trailing: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _busy || state.isLoading
                      ? null
                      : () => ref.invalidate(
                    homeSectionsViewModelProvider,
                  ),
                  icon: const Icon(Icons.refresh),
                  label: const Text('새로고침'),
                ),
                FilledButton.icon(
                  onPressed: disabled
                      ? null
                      : () => _edit(sections!),
                  icon: const Icon(Icons.add),
                  label: const Text('콘텐츠 등록'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          state.when(
            skipLoadingOnRefresh: true,
            loading: () => const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Text('콘텐츠 조회 실패: $error'),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => ref.invalidate(
                        homeSectionsViewModelProvider,
                      ),
                      child: const Text('다시 시도'),
                    ),
                  ],
                ),
              ),
            ),
            data: (items) {
              if (items.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(48),
                  decoration: BoxDecoration(
                    color: AdminTheme.surface,
                    border: Border.all(color: AdminTheme.line),
                  ),
                  child: const Center(
                    child: Text('등록된 홈 콘텐츠가 없습니다.'),
                  ),
                );
              }

              return Column(
                children: [
                  for (final item in items) ...[
                    _contentCard(item, items),
                    const SizedBox(height: 12),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _contentCard(
      AdminHomeSection item,
      List<AdminHomeSection> sections,
      ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AdminTheme.surface,
        border: Border.all(color: AdminTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.contentKey,
            style: AdminTypography.label(color: AdminTheme.muted),
          ),
          const SizedBox(height: 8),
          Text(
            item.label,
            style: AdminTypography.serif(fontSize: 28),
          ),
          const SizedBox(height: 12),
          if (item.mainText?.isNotEmpty == true)
            Text(item.mainText!),
          if (item.subText?.isNotEmpty == true)
            Text(item.subText!),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              Text('ID: ${item.id}'),
              Text('순서: ${item.sortOrder}'),
              Text(
                item.isPublished ? '게시' : '임시저장',
                style: TextStyle(
                  color: item.isPublished
                      ? AdminTheme.success
                      : AdminTheme.muted,
                ),
              ),
              Text(item.visible ? '노출' : '숨김'),
              Text('미디어: ${item.mediaType ?? '없음'}'),
              Text('연결 상품: ${item.productIds.length}개'),
            ],
          ),
          if (item.mediaUrl?.isNotEmpty == true) ...[
            const SizedBox(height: 12),
            SelectableText(
              item.mediaUrl!,
              style: AdminTypography.body(color: AdminTheme.muted),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: _busy
                    ? null
                    : () => _edit(sections, section: item),
                child: const Text('수정'),
              ),
              TextButton(
                onPressed: _busy ? null : () => _delete(item),
                child: const Text(
                  '삭제',
                  style: TextStyle(color: AdminTheme.danger),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HomeSectionEditor extends StatefulWidget {
  const _HomeSectionEditor({
    required this.section,
    required this.existingKeys,
  });

  final AdminHomeSection? section;
  final Set<String> existingKeys;

  @override
  State<_HomeSectionEditor> createState() =>
      _HomeSectionEditorState();
}

class _HomeSectionEditorState
    extends State<_HomeSectionEditor> {
  final _formKey = GlobalKey<FormState>();

  late String _contentKey =
      widget.section?.contentKey ?? 'main_banner';

  late String _mainText = widget.section?.mainText ?? '';
  late String _subText = widget.section?.subText ?? '';
  late String _buttonText = widget.section?.buttonText ?? '';
  late String _buttonRoute = widget.section?.buttonRoute ?? '';
  late String _mediaUrl = widget.section?.mediaUrl ?? '';
  late String _mediaType = widget.section?.mediaType ?? '';
  late String _sortOrder = '${widget.section?.sortOrder ?? 0}';

  late String _productIds =
      widget.section?.productIds.join(', ') ?? '';

  late String _publishStatus =
      widget.section?.publishStatus ?? 'draft';

  late bool _visible = widget.section?.visible ?? true;

  String? _optional(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  List<int> _parseProductIds(String value) {
    if (value.trim().isEmpty) return [];

    return value
        .trim()
        .split(RegExp(r'[\s,]+'))
        .map(int.parse)
        .toList();
  }

  void _submit() {
    if (_formKey.currentState?.validate() != true) return;

    _formKey.currentState!.save();

    if ((_mediaUrl.trim().isEmpty) != _mediaType.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('미디어 URL과 종류를 함께 설정해주세요.'),
        ),
      );

      return;
    }

    Navigator.of(context).pop(
      AdminHomeSection(
        id: widget.section?.id,
        contentKey: _contentKey.trim(),
        mainText: _optional(_mainText),
        subText: _optional(_subText),
        buttonText: _optional(_buttonText),
        buttonRoute: _optional(_buttonRoute),
        mediaUrl: _optional(_mediaUrl),
        mediaType: _optional(_mediaType),
        sortOrder: int.parse(_sortOrder.trim()),
        publishStatus: _publishStatus,
        productIds: _parseProductIds(_productIds),
        visible: _visible,
      ),
    );
  }

  Widget _field({
    required String label,
    required String initialValue,
    required ValueChanged<String> onSaved,
    int? maxLength,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? hint,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        initialValue: initialValue,
        maxLength: maxLength,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
        ),
        validator: validator,
        onSaved: (value) => onSaved(value ?? ''),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.section == null
            ? '홈 콘텐츠 등록'
            : '홈 콘텐츠 수정',
      ),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _field(
                  label: '콘텐츠 식별자',
                  initialValue: _contentKey,
                  maxLength: 50,
                  hint: 'main_banner',
                  onSaved: (v) => _contentKey = v,
                  validator: (value) {
                    final key = value?.trim() ?? '';

                    if (key.isEmpty) {
                      return '콘텐츠 식별자를 입력해주세요.';
                    }

                    if (widget.existingKeys.contains(key)) {
                      return '이미 존재하는 콘텐츠입니다.';
                    }

                    return null;
                  },
                ),
                const Text(
                  'main_banner / classic / work / new_arrivals',
                ),
                const SizedBox(height: 16),
                _field(
                  label: '메인 문구',
                  initialValue: _mainText,
                  maxLength: 200,
                  onSaved: (v) => _mainText = v,
                ),
                _field(
                  label: '보조 문구',
                  initialValue: _subText,
                  maxLength: 200,
                  maxLines: 2,
                  onSaved: (v) => _subText = v,
                ),
                _field(
                  label: '버튼 문구',
                  initialValue: _buttonText,
                  maxLength: 50,
                  onSaved: (v) => _buttonText = v,
                ),
                _field(
                  label: '버튼 이동 경로',
                  initialValue: _buttonRoute,
                  maxLength: 200,
                  hint: '/products',
                  onSaved: (v) => _buttonRoute = v,
                  validator: (value) {
                    final route = value?.trim() ?? '';

                    if (route.isNotEmpty &&
                        (!route.startsWith('/') ||
                            route.startsWith('//'))) {
                      return '사이트 내부 경로를 입력해주세요.';
                    }

                    return null;
                  },
                ),
                _field(
                  label: '미디어 URL',
                  initialValue: _mediaUrl,
                  maxLength: 500,
                  hint: 'https://.../banner.mp4',
                  keyboardType: TextInputType.url,
                  onSaved: (v) => _mediaUrl = v,
                  validator: (value) {
                    final text = value?.trim() ?? '';

                    if (text.isEmpty) return null;

                    final uri = Uri.tryParse(text);

                    if (uri == null ||
                        uri.host.isEmpty ||
                        !const {'http', 'https'}
                            .contains(uri.scheme)) {
                      return 'HTTP(S) URL을 입력해주세요.';
                    }

                    return null;
                  },
                ),
                DropdownButtonFormField<String>(
                  value: _mediaType,
                  decoration: const InputDecoration(
                    labelText: '미디어 종류',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: '',
                      child: Text('없음'),
                    ),
                    DropdownMenuItem(
                      value: 'image',
                      child: Text('이미지'),
                    ),
                    DropdownMenuItem(
                      value: 'video',
                      child: Text('동영상'),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() => _mediaType = value ?? '');
                  },
                ),
                const SizedBox(height: 16),
                _field(
                  label: '노출 순서',
                  initialValue: _sortOrder,
                  keyboardType: TextInputType.number,
                  onSaved: (v) => _sortOrder = v,
                  validator: (value) {
                    final order = int.tryParse(value?.trim() ?? '');

                    if (order == null ||
                        order < 0 ||
                        order > 2147483647) {
                      return '올바른 노출 순서를 입력해주세요.';
                    }

                    return null;
                  },
                ),
                _field(
                  label: '연결 상품 ID',
                  initialValue: _productIds,
                  hint: '1, 2, 3',
                  onSaved: (v) => _productIds = v,
                  validator: (value) {
                    try {
                      final ids = _parseProductIds(value ?? '');

                      if (ids.any((id) => id <= 0)) {
                        return '양수 상품 ID를 입력해주세요.';
                      }

                      if (ids.toSet().length != ids.length) {
                        return '중복된 상품 ID가 있습니다.';
                      }

                      return null;
                    } catch (_) {
                      return '상품 ID를 쉼표로 구분해주세요.';
                    }
                  },
                ),
                DropdownButtonFormField<String>(
                  value: _publishStatus,
                  decoration: const InputDecoration(
                    labelText: '게시 상태',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'draft',
                      child: Text('임시저장'),
                    ),
                    DropdownMenuItem(
                      value: 'published',
                      child: Text('게시'),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _publishStatus = value ?? 'draft';
                    });
                  },
                ),
                const SizedBox(height: 12),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('홈페이지 노출'),
                  value: _visible,
                  onChanged: (value) {
                    setState(() => _visible = value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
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