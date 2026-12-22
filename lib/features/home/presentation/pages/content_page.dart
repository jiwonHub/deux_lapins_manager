import 'dart:typed_data';

import 'package:deux_lapins_manager/core/theme/admin_theme.dart';
import 'package:deux_lapins_manager/core/theme/admin_typography.dart';
import 'package:deux_lapins_manager/shared/widgets/page_heading.dart';
import 'package:deux_lapins_manager/features/home/domain/models/admin_home_section.dart';
import 'package:deux_lapins_manager/features/home/presentation/viewmodels/home_sections_view_model.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ContentPage extends ConsumerStatefulWidget {
  const ContentPage({super.key});

  @override
  ConsumerState<ContentPage> createState() => _ContentPageState();
}

class _ContentPageState extends ConsumerState<ContentPage> {
  final _mainText = TextEditingController();
  final _subText = TextEditingController();
  final _buttonText = TextEditingController();
  final _buttonRoute = TextEditingController();
  final _order = TextEditingController();

  final _heroMediaUrl = TextEditingController();
  final _classicMediaUrl = TextEditingController();
  final _workMediaUrl = TextEditingController();

  bool _loaded = false;
  bool _saving = false;
  double? _uploadProgress;

  bool _heroVisible = true;
  bool _classicVisible = true;
  bool _workVisible = true;

  Uint8List? _heroMedia;
  String _heroMediaName = '';
  bool _heroIsVideo = false;

  Uint8List? _classicImage;
  String _classicMediaName = '';

  Uint8List? _workImage;
  String _workMediaName = '';

  final Set<int> _newArrivalIds = {};

  @override
  void dispose() {
    _mainText.dispose();
    _subText.dispose();
    _buttonText.dispose();
    _buttonRoute.dispose();
    _order.dispose();
    _heroMediaUrl.dispose();
    _classicMediaUrl.dispose();
    _workMediaUrl.dispose();
    super.dispose();
  }

  AdminHomeSection? _find(
      List<AdminHomeSection> sections,
      String key,
      ) {
    for (final section in sections) {
      if (section.contentKey == key) {
        return section;
      }
    }

    return null;
  }

  void _load(List<AdminHomeSection> sections) {
    if (_loaded) return;

    _loaded = true;

    for (final key in [
      'main_banner',
      'classic',
      'work',
      'new_arrivals',
    ]) {
      _loadSection(key, _find(sections, key));
    }
  }

  void _loadSection(
      String key,
      AdminHomeSection? section,
      ) {
    switch (key) {
      case 'main_banner':
        _mainText.text = section?.mainText ?? '';
        _subText.text = section?.subText ?? '';
        _buttonText.text = section?.buttonText ?? '';
        _buttonRoute.text = section?.buttonRoute ?? '';
        _order.text = '${section?.sortOrder ?? 0}';
        _heroVisible = section?.visible ?? true;
        _heroMediaUrl.text = section?.mediaUrl ?? '';
        _heroIsVideo = section?.mediaType == 'video';
        _heroMedia = null;
        _heroMediaName = '';
        break;

      case 'classic':
        _classicVisible = section?.visible ?? true;
        _classicMediaUrl.text = section?.mediaUrl ?? '';
        _classicImage = null;
        break;

      case 'work':
        _workVisible = section?.visible ?? true;
        _workMediaUrl.text = section?.mediaUrl ?? '';
        _workImage = null;
        break;

      case 'new_arrivals':
        _newArrivalIds
          ..clear()
          ..addAll(section?.productIds ?? const <int>[]);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(homeSectionsViewModelProvider);
    final productState = ref.watch(homeProductOptionsProvider);

    final sections = state.asData?.value;
    final products = productState.asData?.value ?? [];

    if (sections == null) {
      if (state.isLoading || !state.hasError) {
        return const Center(child: CircularProgressIndicator());
      }

      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('홈 콘텐츠를 불러오지 못했습니다: ${state.error}'),
            TextButton(
              onPressed: () =>
                  ref.invalidate(homeSectionsViewModelProvider),
              child: const Text('다시 시도'),
            ),
          ],
        ),
      );
    }

    _load(sections);

    return AbsorbPointer(
        absorbing: _saving,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(32, 34, 32, 70),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: '콘텐츠 관리 / 홈페이지',
            title: '홈페이지 관리',
            description: '메인 배너, 클래식·워크 이미지와 신규 상품 노출 영역을 관리합니다.',
            trailing: Wrap(
              spacing: 8,
              children: [
                OutlinedButton(
                  onPressed: _preview,
                  child: const Text('미리보기'),
                ),
                OutlinedButton(
                  onPressed: _saving || state.isLoading
                      ? null
                      : _reload,
                  child: const Text('서버 데이터 다시 불러오기'),
                ),
              ],
            ),
          ),
          if (_uploadProgress != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      value: _uploadProgress,
                      strokeWidth: 2,
                      color: AdminTheme.text,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '미디어 업로드 중 ${(_uploadProgress! * 100).toStringAsFixed(0)}%',
                    style: AdminTypography.label(
                      color: AdminTheme.muted,
                    ),
                  ),
                ],
              ),
            )
          else if (_saving || state.isLoading)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                _saving ? '저장 중...' : '갱신 중...',
                style: AdminTypography.label(
                  color: AdminTheme.muted,
                ),
              ),
            ),
          const SizedBox(height: 30),
          _section(
            '01.',
            '메인 배너',
            '메인 첫 화면의 이미지/영상과 문구를 관리합니다.',
            Column(
              children: [
                InkWell(
                  onTap: _pickHeroMedia,
                  child: Container(
                    height: 260,
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: AdminTheme.soft,
                      border: Border.all(color: AdminTheme.line),
                    ),
                    child: _heroPreview(),
                  ),
                ),
                const SizedBox(height: 12),
                _mediaUrlField(
                  'main_banner',
                  _heroMediaUrl,
                  _heroMedia != null,
                ),
                if (_heroMedia != null ||
                    _heroMediaUrl.text.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _heroIsVideo ? '미디어 종류: 동영상' : '미디어 종류: 이미지',
                      style: AdminTypography.label(
                        color: AdminTheme.muted,
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
                _two(
                  TextField(
                    controller: _mainText,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: '메인 문구'),
                  ),
                  TextField(
                    controller: _subText,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: '서브 문구'),
                  ),
                ),
                const SizedBox(height: 18),
                _two(
                  TextField(
                    controller: _buttonText,
                    decoration: const InputDecoration(labelText: '버튼 문구'),
                  ),
                  TextField(
                    controller: _buttonRoute,
                    decoration: const InputDecoration(labelText: '버튼 연결 페이지'),
                  ),
                ),
                const SizedBox(height: 18),
                _two(
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: _heroVisible,
                    title: const Text('메인 배너 노출'),
                    onChanged: (value) => setState(() => _heroVisible = value),
                  ),
                  TextField(
                    controller: _order,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: '노출 순서'),
                  ),
                ),
                const SizedBox(height: 20),
                _sectionActions('main_banner'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _section(
            '02.',
            '클래식 / 워크',
            '각 라인의 메인 이미지와 노출 여부를 관리합니다.',
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 760;
                final classic = _lineMediaCard(
                  '클래식',
                  _classicImage,
                  _classicVisible,
                  _pickClassicImage,
                      (value) => setState(() => _classicVisible = value),
                  'classic',
                  _classicMediaUrl,
                );
                final work = _lineMediaCard(
                  '워크',
                  _workImage,
                  _workVisible,
                  _pickWorkImage,
                      (value) => setState(() => _workVisible = value),
                  'work',
                  _workMediaUrl,
                );
                if (!wide) {
                  return Column(children: [classic, const SizedBox(height: 16), work]);
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: classic),
                    const SizedBox(width: 18),
                    Expanded(child: work),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          _section(
            '03.',
            '신규 상품',
            '메인 신규 상품 영역에 노출할 상품을 직접 선택합니다.',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (productState.isLoading && products.isEmpty)
                  const SizedBox(
                    height: 100,
                    child: Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AdminTheme.text,
                      ),
                    ),
                  )
                else if (productState.hasError)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('상품 조회 실패: ${productState.error}'),
                      TextButton(
                        onPressed: () =>
                            ref.invalidate(homeProductOptionsProvider),
                        child: const Text('다시 시도'),
                      ),
                    ],
                  )
                else if (products.isEmpty)
                    const Text('등록된 상품이 없습니다.')
                  else
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: products.map((product) {
                        final selected =
                        _newArrivalIds.contains(product.id);

                        return FilterChip(
                          label: Text('${product.name} / ${product.sku}'),
                          selected: selected,
                          showCheckmark: false,
                          shape: const RoundedRectangleBorder(),
                          side: const BorderSide(color: AdminTheme.line),
                          selectedColor: AdminTheme.soft,
                          onSelected: _saving
                              ? null
                              : (value) {
                            setState(() {
                              if (value) {
                                _newArrivalIds.add(product.id);
                              } else {
                                _newArrivalIds.remove(product.id);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                for (final id in _newArrivalIds.where(
                      (id) => !products.any((product) => product.id == id),
                ).toList())
                  InputChip(
                    label: Text('기존 연결 상품 #$id'),
                    onDeleted: _saving
                        ? null
                        : () => setState(() => _newArrivalIds.remove(id)),
                  ),
                const SizedBox(height: 16),
                Text('선택 상품: ${_newArrivalIds.length}개'),
                const SizedBox(height: 16),
                _sectionActions(
                  'new_arrivals',
                  enabled: productState.asData != null,
                ),
              ],
            ),
          ),
        ],
      ),
        ),
    );
  }

  Widget _section(String index, String title, String caption, Widget child) {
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
          Text(title, style: AdminTypography.serif(fontSize: 31)),
          const SizedBox(height: 5),
          Text(
            caption,
            style: AdminTypography.body(fontSize: 11.5, color: AdminTheme.muted),
          ),
          const SizedBox(height: 22),
          const Divider(height: 1),
          const SizedBox(height: 22),
          child,
        ],
      ),
    );
  }

  Widget _two(Widget a, Widget b) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 680) {
          return Column(children: [a, const SizedBox(height: 16), b]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: a),
            const SizedBox(width: 20),
            Expanded(child: b),
          ],
        );
      },
    );
  }

  Widget _lineMediaCard(
      String label,
      Uint8List? bytes,
      bool visible,
      VoidCallback onPick,
      ValueChanged<bool> onVisible,
      String contentKey,
      TextEditingController mediaUrl,
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AdminTypography.label(fontSize: 10)),
        const SizedBox(height: 8),
        InkWell(
          onTap: onPick,
          child: AspectRatio(
            aspectRatio: 1.6,
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AdminTheme.soft,
                border: Border.all(color: AdminTheme.line),
              ),
              child: _imagePreview(
                bytes,
                mediaUrl.text,
                '$label 이미지 선택',
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _mediaUrlField(
          contentKey,
          mediaUrl,
          bytes != null,
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          value: visible,
          title: Text('$label 노출'),
          onChanged: onVisible,
        ),
        const SizedBox(height: 12),
        _sectionActions(contentKey),
      ],
    );
  }

  Widget _imagePreview(
      Uint8List? bytes,
      String url,
      String placeholder,
      ) {
    if (bytes != null) {
      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            _mediaPlaceholder('이미지를 표시할 수 없습니다.'),
      );
    }

    final uri = Uri.tryParse(url.trim());

    if (uri == null ||
        uri.host.isEmpty ||
        !const {'http', 'https'}.contains(uri.scheme)) {
      return _mediaPlaceholder(placeholder);
    }

    return Image.network(
      uri.toString(),
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) =>
          _mediaPlaceholder('이미지를 불러오지 못했습니다.'),
    );
  }

  Widget _heroPreview() {
    if (_heroMedia == null &&
        _heroMediaUrl.text.trim().isEmpty) {
      return _mediaPlaceholder('메인 이미지 또는 영상 선택');
    }

    if (_heroIsVideo) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.movie_outlined, size: 34),
            const SizedBox(height: 10),
            Text(
              _heroMediaName.isEmpty
                  ? '등록된 동영상'
                  : _heroMediaName,
            ),
          ],
        ),
      );
    }

    return _imagePreview(
      _heroMedia,
      _heroMediaUrl.text,
      '메인 이미지 또는 영상 선택',
    );
  }

  Widget _mediaUrlField(
      String key,
      TextEditingController controller,
      bool hasLocalFile,
      ) {
    if (!hasLocalFile) {
      return const SizedBox.shrink();
    }

    final fileName = switch (key) {
      'main_banner' => _heroMediaName,
      'classic' => _classicMediaName,
      'work' => _workMediaName,
      _ => '',
    };

    final uploaded = controller.text.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          fileName,
          style: AdminTypography.body(),
        ),
        const SizedBox(height: 6),
        Text(
          uploaded
              ? '파일 업로드 완료. 콘텐츠 저장이 필요합니다.'
              : '저장 또는 게시 시 파일이 자동으로 업로드됩니다.',
          style: const TextStyle(color: AdminTheme.muted),
        ),
        TextButton(
          onPressed: _saving
              ? null
              : () => _restoreMedia(key),
          child: const Text('파일 선택 취소'),
        ),
      ],
    );
  }

  void _restoreMedia(String key) {
    final sections =
        ref.read(homeSectionsViewModelProvider).asData?.value;

    if (sections == null) return;

    final section = _find(sections, key);

    setState(() {
      switch (key) {
        case 'main_banner':
          _heroMedia = null;
          _heroMediaName = '';
          _heroMediaUrl.text = section?.mediaUrl ?? '';
          _heroIsVideo = section?.mediaType == 'video';
          break;

        case 'classic':
          _classicImage = null;
          _classicMediaName = '';
          _classicMediaUrl.text = section?.mediaUrl ?? '';
          break;

        case 'work':
          _workImage = null;
          _workMediaName = '';
          _workMediaUrl.text = section?.mediaUrl ?? '';
          break;
      }
    });
  }

  Widget _mediaPlaceholder(String label) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.add_photo_alternate_outlined, size: 28),
        const SizedBox(height: 10),
        Text(label, style: AdminTypography.label(fontSize: 9.5)),
      ],
    );
  }

  Future<Uint8List?> _readFile(PlatformFile file, {int maxMb = 20}) async {
    final length = file.lengthSync() ?? await file.length();
    if (length == null || length > maxMb * 1024 * 1024) return null;
    try {
      final bytes = await file.readAsBytes();
      return bytes.isEmpty ? null : bytes;
    } catch (_) {
      return null;
    }
  }

  Future<void> _pickHeroMedia() async {
    if (_saving) return;

    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'mp4', 'mov', 'webm'],
    );

    if (file == null) return;

    final bytes = await _readFile(file, maxMb: 30);

    if (!mounted || _saving) return;

    if (bytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('파일을 읽을 수 없거나 30MB를 초과했습니다.'),
        ),
      );
      return;
    }

    final lower = file.name.toLowerCase();

    setState(() {
      _heroMedia = bytes;
      _heroMediaName = file.name;
      _heroMediaUrl.clear();
      _heroIsVideo = lower.endsWith('.mp4') ||
          lower.endsWith('.mov') ||
          lower.endsWith('.webm');
    });
  }

  Future<void> _pickClassicImage() async {
    if (_saving) return;

    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
    );

    if (file == null) return;

    final bytes = await _readFile(file);

    if (!mounted || _saving) return;

    if (bytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('파일을 읽을 수 없거나 20MB를 초과했습니다.'),
        ),
      );
      return;
    }

    setState(() {
      _classicImage = bytes;
      _classicMediaName = file.name;
      _classicMediaUrl.clear();
    });
  }

  Future<void> _pickWorkImage() async {
    if (_saving) return;

    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
    );

    if (file == null) return;

    final bytes = await _readFile(file);

    if (!mounted || _saving) return;

    if (bytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('파일을 읽을 수 없거나 20MB를 초과했습니다.'),
        ),
      );
      return;
    }

    setState(() {
      _workImage = bytes;
      _workMediaName = file.name;
      _workMediaUrl.clear();
    });
  }

  Widget _sectionActions(
      String key, {
        bool enabled = true,
      }) {
    final state = ref.watch(homeSectionsViewModelProvider);
    final current = _find(
      state.asData?.value ?? [],
      key,
    );

    final disabled =
        _saving || state.isLoading || !enabled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          current == null
              ? '미등록'
              : current.isPublished
              ? '현재 게시 중'
              : '현재 임시저장 상태',
          style: AdminTypography.label(
            color: AdminTheme.muted,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton(
              onPressed: disabled
                  ? null
                  : () => _save(key),
              child: const Text('저장'),
            ),
            FilledButton(
              onPressed: disabled
                  ? null
                  : () => _save(
                key,
                publishStatus: 'published',
              ),
              child: const Text('게시'),
            ),
            if (current?.isPublished == true)
              OutlinedButton(
                onPressed: disabled
                    ? null
                    : () => _save(
                  key,
                  publishStatus: 'draft',
                ),
                child: const Text('게시 중지'),
              ),
            if (current?.id != null)
              TextButton(
                onPressed: disabled
                    ? null
                    : () => _deleteSection(current!),
                child: const Text(
                  '삭제',
                  style: TextStyle(
                    color: AdminTheme.danger,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  String? _fieldValue(
      TextEditingController controller,
      String? previous,
      int maxLength,
      ) {
    if (controller.text == (previous ?? '')) {
      return previous;
    }

    final value = controller.text.trim();

    if (value.length > maxLength) {
      throw FormatException(
        '입력 문구는 $maxLength자 이하여야 합니다.',
      );
    }

    return value.isEmpty ? null : value;
  }

  Future<void> _save(
      String key, {
        String? publishStatus,
      }) async {
    if (_saving) return;

    final state = ref.read(homeSectionsViewModelProvider);
    final sections = state.asData?.value;

    if (state.isLoading || sections == null) {
      return;
    }

    final previous = _find(sections, key);
    final isHero = key == 'main_banner';

    try {
      var sortOrder = previous?.sortOrder ?? 0;

      if (isHero) {
        final order = int.tryParse(_order.text.trim());

        if (order == null ||
            order < 0 ||
            order > 2147483647) {
          throw const FormatException(
            '노출 순서는 올바른 0 이상의 정수로 입력해주세요.',
          );
        }

        sortOrder = order;
      }

      final mediaController = switch (key) {
        'main_banner' => _heroMediaUrl,
        'classic' => _classicMediaUrl,
        'work' => _workMediaUrl,
        _ => null,
      };

      final mediaBytes = switch (key) {
        'main_banner' => _heroMedia,
        'classic' => _classicImage,
        'work' => _workImage,
        _ => null,
      };

      final mediaFileName = switch (key) {
        'main_banner' => _heroMediaName,
        'classic' => _classicMediaName,
        'work' => _workMediaName,
        _ => '',
      };

      String? mediaUrl = previous?.mediaUrl;
      String? mediaType = previous?.mediaType;

      final cachedUploadUrl =
          mediaController?.text.trim() ?? '';

      if (mediaBytes != null && cachedUploadUrl.isNotEmpty) {
        mediaUrl = cachedUploadUrl;
        mediaType = isHero && _heroIsVideo
            ? 'video'
            : 'image';
      }

      var section = AdminHomeSection(
        id: previous?.id,
        contentKey: key,
        mainText: isHero
            ? _fieldValue(
          _mainText,
          previous?.mainText,
          200,
        )
            : previous?.mainText,
        subText: isHero
            ? _fieldValue(
          _subText,
          previous?.subText,
          200,
        )
            : previous?.subText,
        buttonText: isHero
            ? _fieldValue(
          _buttonText,
          previous?.buttonText,
          50,
        )
            : previous?.buttonText,
        buttonRoute: isHero
            ? _fieldValue(
          _buttonRoute,
          previous?.buttonRoute,
          200,
        )
            : previous?.buttonRoute,
        mediaUrl: mediaUrl,
        mediaType: mediaType,
        sortOrder: sortOrder,
        publishStatus: publishStatus ??
            previous?.publishStatus ??
            'draft',
        productIds: key == 'new_arrivals'
            ? _newArrivalIds.toList()
            : previous?.productIds ?? const <int>[],
        visible: switch (key) {
          'main_banner' => _heroVisible,
          'classic' => _classicVisible,
          'work' => _workVisible,
          _ => previous?.visible ?? true,
        },
      );

      FocusScope.of(context).unfocus();

      final requiresUpload =
          mediaBytes != null &&
              cachedUploadUrl.isEmpty;

      setState(() {
        _saving = true;
        _uploadProgress = requiresUpload ? 0.0 : null;
      });

      final viewModel =
      ref.read(homeSectionsViewModelProvider.notifier);

      if (mediaBytes != null && requiresUpload) {
        final uploaded = await viewModel.uploadMedia(
          bytes: mediaBytes,
          fileName: mediaFileName,
          onProgress: (progress) {
            if (!mounted) return;

            setState(() {
              _uploadProgress = progress;
            });
          },
        );

        if (!mounted) return;

        section = section.withMedia(
          mediaUrl: uploaded.imageUrl,
          mediaType: uploaded.mediaType,
        );

        setState(() {
          mediaController?.text = uploaded.imageUrl;
          _uploadProgress = null;
        });
      }

      await viewModel.save(section);

      if (!mounted) return;

      setState(() {
        switch (key) {
          case 'main_banner':
            _heroMedia = null;
            _heroMediaName = '';
            _heroMediaUrl.text = section.mediaUrl ?? '';
            _heroIsVideo = section.mediaType == 'video';
            break;

          case 'classic':
            _classicImage = null;
            _classicMediaName = '';
            _classicMediaUrl.text = section.mediaUrl ?? '';
            break;

          case 'work':
            _workImage = null;
            _workMediaName = '';
            _workMediaUrl.text = section.mediaUrl ?? '';
            break;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${section.label} 저장 완료'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('콘텐츠 저장 실패: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _uploadProgress = null;
        });
      }
    }
  }

  Future<void> _deleteSection(
      AdminHomeSection section,
      ) async {
    if (_saving || section.id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('콘텐츠 삭제'),
        content: Text(
          '${section.label} 콘텐츠를 삭제하시겠습니까?',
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

    if (!mounted || confirmed != true || _saving) {
      return;
    }

    setState(() => _saving = true);

    try {
      await ref
          .read(homeSectionsViewModelProvider.notifier)
          .delete(section.id!);

      if (!mounted) return;

      setState(() {
        _loadSection(section.contentKey, null);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${section.label} 삭제 완료'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('콘텐츠 삭제 실패: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _reload() async {
    if (_saving) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('서버 데이터 다시 불러오기'),
        content: const Text(
          '저장하지 않은 수정 내용은 사라집니다. 계속하시겠습니까?',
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
            child: const Text('불러오기'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true || _saving) {
      return;
    }

    setState(() => _loaded = false);

    ref.invalidate(homeSectionsViewModelProvider);
    ref.invalidate(homeProductOptionsProvider);
  }

  void _preview() {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000, maxHeight: 760),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 16 / 8,
                  child: Container(
                    color: AdminTheme.darkBrown,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (!_heroIsVideo &&
                            (_heroMedia != null ||
                                _heroMediaUrl.text.trim().isNotEmpty))
                          _imagePreview(
                            _heroMedia,
                            _heroMediaUrl.text,
                            '메인 배너 이미지',
                          ),
                        Container(color: Colors.black.withValues(alpha: 0.24)),
                        Padding(
                          padding: const EdgeInsets.all(42),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                _subText.text,
                                style: AdminTypography.label(
                                  fontSize: 9,
                                  color: AdminTheme.background,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _mainText.text,
                                style: AdminTypography.serif(
                                  fontSize: 48,
                                  height: 0.92,
                                  color: AdminTheme.background,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Text(
                                _buttonText.text,
                                style: AdminTypography.label(
                                  fontSize: 10,
                                  color: AdminTheme.background,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(26),
                  child: Text(
                    '신규 상품  /  ${_newArrivalIds.length}개 노출',
                    style: AdminTypography.label(fontSize: 10),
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
