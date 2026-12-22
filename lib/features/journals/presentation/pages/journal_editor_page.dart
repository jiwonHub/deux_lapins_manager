import 'package:deux_lapins_manager/app/app_routes.dart';
import 'package:deux_lapins_manager/core/theme/admin_theme.dart';
import 'package:deux_lapins_manager/core/theme/admin_typography.dart';
import 'package:deux_lapins_manager/features/home/domain/models/admin_home_content.dart';
import 'package:deux_lapins_manager/features/journals/domain/models/managed_journal.dart';
import 'package:deux_lapins_manager/features/home/presentation/viewmodels/home_sections_view_model.dart';
import 'package:deux_lapins_manager/features/journals/presentation/viewmodels/journal_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class JournalEditorPage extends ConsumerStatefulWidget {
  const JournalEditorPage({super.key, this.journalId});

  final String? journalId;
  bool get editing => journalId != null;

  @override
  ConsumerState<JournalEditorPage> createState() => _JournalEditorPageState();
}

class _JournalEditorPageState extends ConsumerState<JournalEditorPage> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _category = TextEditingController(text: 'JOURNAL');
  final _publishDate = TextEditingController();

  DateTime? _publishAt;

  final List<JournalImage> _images = [];
  final Set<int> _relatedProductIds = {};

  ManagedJournal? _editing;

  String? get _coverImageUrl {
    final covers = _images
        .where((image) => image.imageType == 'cover')
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return covers.isEmpty ? null : covers.first.imageUrl;
  }
  bool _saving = false;
  bool _loadingEditing = false;
  String? _editingError;

  @override
  void initState() {
    super.initState();

    if (widget.editing) {
      _loadingEditing = true;
      Future<void>.microtask(_loadEditingJournal);
    }
  }

  Future<void> _loadEditingJournal() async {
    try {
      final journal = await ref
          .read(journalViewModelProvider.notifier)
          .fetchById(widget.journalId!);

      if (!mounted) return;

      _editing = journal;

      _title.text = journal.title;
      _body.text = journal.body ?? '';
      _category.text = journal.category ?? '';

      _publishAt = journal.publishAt;

      _publishDate.text = _publishAt == null
          ? ''
          : _formatInputDate(_publishAt!);

      _relatedProductIds
        ..clear()
        ..addAll(journal.relatedProductIds);

      _images
        ..clear()
        ..addAll(journal.images);
    } catch (error) {
      if (!mounted) return;
      _editingError = '$error';
    } finally {
      if (mounted) {
        setState(() => _loadingEditing = false);
      }
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _category.dispose();
    _publishDate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(journalViewModelProvider);

    final productState = ref.watch(homeProductOptionsProvider);
    final products = productState.asData?.value ?? [];

    if (_loadingEditing) {
      return const Center(child: CircularProgressIndicator());
    }

    if (widget.editing && _editing == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '저널을 불러오지 못했습니다: ${_editingError ?? '알 수 없는 오류'}',
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  _editingError = null;
                  _loadingEditing = true;
                });
                _loadEditingJournal();
              },
              child: const Text('다시 시도'),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 34, 32, 70),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '콘텐츠 관리 / 콘텐츠 작성',
                      style: AdminTypography.label(fontSize: 9, color: AdminTheme.muted),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.editing ? '저널 수정' : '새 저널 작성',
                      style: AdminTypography.serif(fontSize: 48),
                    ),
                  ],
                ),
              ),
              OutlinedButton(
                onPressed: _saving
                    ? null
                    : () => context.go(AdminRoutePath.journal),
                child: const Text('목록으로'),
              ),
            ],
          ),
          const SizedBox(height: 28),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 1000;
              final form = Column(
                children: [
                  _section(
                    '01.',
                    '콘텐츠 정보',
                    Column(
                      children: [
                        TextField(
                          controller: _title,
                          decoration: const InputDecoration(labelText: '제목'),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _category,
                          enabled: !_saving,
                          maxLength: 30,
                          decoration: const InputDecoration(
                            labelText: '카테고리',
                            hintText: 'JOURNAL, PEOPLE, lookbook 등',
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _body,
                          minLines: 12,
                          maxLines: 24,
                          decoration: const InputDecoration(labelText: '본문'),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _publishDate,
                          readOnly: true,
                          enabled: !_saving,
                          onTap: _selectPublishDate,
                          decoration: InputDecoration(
                            labelText: '공개 날짜 및 시간',
                            hintText: '미지정 시 즉시 게시',
                            prefixIcon: const Icon(
                              Icons.calendar_today_outlined,
                              size: 17,
                            ),
                            suffixIcon: _publishAt == null
                                ? null
                                : IconButton(
                              onPressed: _saving
                                  ? null
                                  : () {
                                setState(() {
                                  _publishAt = null;
                                  _publishDate.clear();
                                });
                              },
                              icon: const Icon(Icons.close),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _section(
                    '02.',
                    '이미지',
                    _imageSection(),
                  ),
                  const SizedBox(height: 16),
                  _section(
                    '03.',
                    '관련 상품',
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (productState.isLoading && products.isEmpty)
                          const Text('상품 목록 조회 중...'),
                        if (productState.hasError) ...[
                          const Text(
                            '상품 목록 조회에 실패했습니다.',
                            style: TextStyle(color: AdminTheme.danger),
                          ),
                          TextButton(
                            onPressed: () => ref.invalidate(
                              homeProductOptionsProvider,
                            ),
                            child: const Text('다시 조회'),
                          ),
                        ],
                        if (!productState.isLoading &&
                            !productState.hasError &&
                            products.isEmpty)
                          const Text('등록된 상품이 없습니다.'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final product in products)
                              FilterChip(
                                label: Text(product.name),
                                selected: _relatedProductIds.contains(product.id),
                                showCheckmark: false,
                                shape: const RoundedRectangleBorder(),
                                side: const BorderSide(color: AdminTheme.line),
                                selectedColor: AdminTheme.soft,
                                onSelected: _saving
                                    ? null
                                    : (value) {
                                  setState(() {
                                    if (value) {
                                      _relatedProductIds.add(product.id);
                                    } else {
                                      _relatedProductIds.remove(product.id);
                                    }
                                  });
                                },
                              ),
                            for (final id in _relatedProductIds.where(
                                  (id) => !products.any(
                                    (product) => product.id == id,
                              ),
                            ))
                              InputChip(
                                label: Text('연결 상품 #$id'),
                                onDeleted: _saving
                                    ? null
                                    : () => setState(() {
                                  _relatedProductIds.remove(id);
                                }),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );

              final actions = Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AdminTheme.surface,
                  border: Border.all(color: AdminTheme.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      onPressed: _saving || state.saving
                          ? null : () => _save(AdminContentPublishStatus.published),
                      child: Text(_saving ? '처리 중...' : '게시'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _saving ? null : _preview,
                      child: const Text('미리보기'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _saving || state.saving
                          ? null : () => _save(AdminContentPublishStatus.draft),
                      child: const Text('임시저장'),
                    ),
                    if (widget.editing) ...[
                      const SizedBox(height: 20),
                      const Divider(),
                      OutlinedButton.icon(
                        onPressed: _saving || state.saving
                            ? null
                            : _delete,
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AdminTheme.danger,
                          size: 16,
                        ),
                        label: const Text(
                          '저널 삭제',
                          style: TextStyle(color: AdminTheme.danger),
                        ),
                      ),
                    ],
                  ],
                ),
              );

              if (!wide) {
                return Column(children: [form, const SizedBox(height: 16), actions]);
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: form),
                  const SizedBox(width: 20),
                  SizedBox(width: 300, child: actions),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _section(String index, String title, Widget child) {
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
          Text(index, style: AdminTypography.label(fontSize: 9, color: AdminTheme.muted)),
          const SizedBox(height: 6),
          Text(title, style: AdminTypography.serif(fontSize: 30)),
          const SizedBox(height: 20),
          const Divider(height: 1),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }

  Widget _imageSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '이미지 파일 업로드는 현재 지원하지 않습니다. '
              '이미지 URL을 등록해주세요.',
          style: TextStyle(
            fontSize: 12,
            color: AdminTheme.muted,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: _saving || _coverImageUrl != null
                  ? null
                  : () => _addImage('cover'),
              icon: const Icon(
                Icons.add_photo_alternate_outlined,
                size: 15,
              ),
              label: const Text('대표 이미지 URL'),
            ),
            OutlinedButton.icon(
              onPressed: _saving
                  ? null
                  : () => _addImage('additional'),
              icon: const Icon(Icons.add, size: 15),
              label: const Text('추가 이미지 URL'),
            ),
          ],
        ),
        if (_images.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text('등록된 이미지가 없습니다.'),
          ),
        for (var index = 0; index < _images.length; index++)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AdminTheme.line),
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 80,
                  height: 95,
                  child: Image.network(
                    _images[index].imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Center(
                      child: Icon(Icons.broken_image_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _images[index].imageType == 'cover'
                            ? '대표 이미지'
                            : '추가 이미지',
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _images[index].imageUrl,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AdminTypography.body(
                          fontSize: 11,
                          color: AdminTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _saving
                      ? null
                      : () => setState(() {
                    _images.removeAt(index);
                  }),
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _addImage(String imageType) async {
    if (_saving) return;

    var value = '';

    final url = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          imageType == 'cover'
              ? '대표 이미지 URL'
              : '추가 이미지 URL',
        ),
        content: SizedBox(
          width: 460,
          child: TextField(
            autofocus: true,
            onChanged: (text) => value = text.trim(),
            decoration: const InputDecoration(
              labelText: '이미지 URL',
              hintText: 'https://...',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              value,
            ),
            child: const Text('추가'),
          ),
        ],
      ),
    );

    if (!mounted || url == null || _saving) return;

    final uri = Uri.tryParse(url);

    if (uri == null ||
        !const {'http', 'https'}.contains(uri.scheme) ||
        uri.host.isEmpty ||
        url.length > 500) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('올바른 이미지 URL을 입력해주세요.'),
        ),
      );
      return;
    }

    if (imageType == 'cover' && _coverImageUrl != null) {
      return;
    }

    final nextOrder = _images.fold<int>(
      -1,
          (highest, image) => image.sortOrder > highest
          ? image.sortOrder
          : highest,
    ) + 1;

    setState(() {
      _images.add((
      imageUrl: url,
      storageKey: null,
      imageType: imageType,
      sortOrder: nextOrder,
      ));
    });
  }

  Future<void> _selectPublishDate() async {
    if (_saving) return;

    final current = _publishAt ?? DateTime.now();

    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200, 12, 31),
    );

    if (!mounted || date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );

    if (!mounted || time == null || _saving) return;

    setState(() {
      _publishAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );

      _publishDate.text = _formatInputDate(_publishAt!);
    });
  }

  String _formatInputDate(DateTime value) {
    String pad(int number) {
      return number.toString().padLeft(2, '0');
    }

    return '${value.year}-${pad(value.month)}-${pad(value.day)} '
        '${pad(value.hour)}:${pad(value.minute)}';
  }

  Future<void> _save(AdminContentPublishStatus status) async {
    if (_saving || _loadingEditing) return;

    if (widget.editing && _editing == null) return;

    if (_title.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('제목을 입력해주세요.')),
      );
      return;
    }

    setState(() => _saving = true);

    final category = _category.text.trim();
    final body = _body.text.trim();

    final journal = ManagedJournal(
      id: _editing?.id,
      title: _title.text.trim(),
      category: category.isEmpty ? null : category,
      body: body.isEmpty ? null : body,
      publishAt: _publishAt,
      publishStatus: status,
      images: List<JournalImage>.unmodifiable(_images),
      relatedProductIds: List<int>.unmodifiable(_relatedProductIds),
    );

    try {
      await ref.read(journalViewModelProvider.notifier).save(journal);

      if (!mounted) return;

      context.go(AdminRoutePath.journal);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('저널 저장 실패: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final id = _editing?.id;

    if (id == null || _saving) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('저널 삭제'),
        content: Text(
          '${_title.text} 저널을 삭제하시겠습니까?\n'
              '삭제한 콘텐츠는 복구할 수 없습니다.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true || _saving) return;

    setState(() => _saving = true);

    try {
      await ref.read(journalViewModelProvider.notifier).delete(id);

      if (!mounted) return;

      context.go(AdminRoutePath.journal);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('저널 삭제 실패: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _preview() {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860, maxHeight: 760),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _category.text,
                  style: AdminTypography.label(
                    fontSize: 9,
                    color: AdminTheme.muted,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _title.text.isEmpty ? '저널 제목' : _title.text,
                  style: AdminTypography.serif(fontSize: 48, height: 0.95),
                ),
                const SizedBox(height: 22),
                if (_coverImageUrl != null) ...[
                  AspectRatio(
                    aspectRatio: 1.7,
                    child: Image.network(
                      _coverImageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                ],
                Text(
                  _body.text,
                  style: AdminTypography.body(fontSize: 13, height: 1.8),
                ),
                for (final image in _images.where(
                      (image) => image.imageType == 'additional',
                )) ...[
                  const SizedBox(height: 20),
                  Image.network(
                    image.imageUrl,
                    width: double.infinity,
                    fit: BoxFit.fitWidth,
                    errorBuilder: (_, __, ___) => const Center(
                      child: Icon(Icons.broken_image_outlined),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}