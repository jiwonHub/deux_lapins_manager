import 'package:deux_lapins_manager/app/di/providers.dart';
import 'package:deux_lapins_manager/features/auth/presentation/viewmodels/admin_auth_view_model.dart';
import 'package:deux_lapins_manager/features/home/domain/models/admin_home_content.dart';
import 'package:deux_lapins_manager/features/journals/domain/models/managed_journal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class JournalState {
  const JournalState({
    this.all = const [],
    this.query = '',
    this.category = 'ALL',
    this.publish = 'ALL',
    this.page = 1,
    this.pageSize = 20,
    this.total = 0,
    this.loaded = false,
    this.loading = false,
    this.saving = false,
    this.errorMessage,
  });

  final List<ManagedJournal> all;
  final String query;
  final String category;
  final String publish;

  final int page;
  final int pageSize;
  final int total;

  final bool loaded;
  final bool loading;
  final bool saving;
  final String? errorMessage;

  List<String> get categories {
    return all
        .map((journal) => journal.category)
        .whereType<String>()
        .where((category) => category.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
  }

  List<ManagedJournal> get visible {
    final normalized = query.trim().toLowerCase();

    return all.where((journal) {
      final queryOk = normalized.isEmpty ||
          journal.title.toLowerCase().contains(normalized) ||
          (journal.body ?? '').toLowerCase().contains(normalized);

      final categoryOk =
          category == 'ALL' || journal.category == category;

      final publishOk = publish == 'ALL' ||
          journal.publishStatus.label == publish;

      return queryOk && categoryOk && publishOk;
    }).toList();
  }

  JournalState copyWith({
    List<ManagedJournal>? all,
    String? query,
    String? category,
    String? publish,
    int? page,
    int? pageSize,
    int? total,
    bool? loaded,
    bool? loading,
    bool? saving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return JournalState(
      all: all ?? this.all,
      query: query ?? this.query,
      category: category ?? this.category,
      publish: publish ?? this.publish,
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
      total: total ?? this.total,
      loaded: loaded ?? this.loaded,
      loading: loading ?? this.loading,
      saving: saving ?? this.saving,
      errorMessage:
      clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

final journalViewModelProvider =
NotifierProvider<JournalViewModel, JournalState>(
  JournalViewModel.new,
);

class JournalViewModel extends Notifier<JournalState> {
  int _generation = 0;

  @override
  JournalState build() {
    ref.watch(
      adminAuthViewModelProvider.select(
            (state) => state.session,
      ),
    );

    _generation++;

    ref.onDispose(() {
      _generation++;
    });

    return const JournalState();
  }

  void _requireSession() {
    final session = ref.read(adminAuthViewModelProvider).session;

    if (session == null || session.isExpired) {
      throw StateError('관리자 로그인이 필요합니다.');
    }
  }

  void search(String value) {
    state = state.copyWith(query: value);
  }

  void selectCategory(String value) {
    state = state.copyWith(category: value);
  }

  void selectPublish(String value) {
    state = state.copyWith(publish: value);
  }

  Future<void> refresh({
    int? page,
    int? pageSize,
  }) async {
    if (state.loading || state.saving) return;

    final generation = _generation;
    final nextSize = pageSize ?? state.pageSize;
    var nextPage = page ?? state.page;

    state = state.copyWith(
      loading: true,
      clearError: true,
    );

    try {
      _requireSession();

      final repository = ref.read(adminJournalRepositoryProvider);

      var result = await repository.fetchPage(
        page: nextPage - 1,
        size: nextSize,
      );

      if (generation != _generation) return;

      final lastPage = result.totalPages > 0
          ? result.totalPages
          : 1;

      if (nextPage > lastPage) {
        nextPage = lastPage;

        result = await repository.fetchPage(
          page: nextPage - 1,
          size: nextSize,
        );
      }

      if (generation != _generation) return;

      state = state.copyWith(
        all: result.journals,
        page: nextPage,
        pageSize: nextSize,
        total: result.totalElements,
        category: 'ALL',
        loaded: true,
        loading: false,
      );
    } catch (error) {
      if (generation != _generation) return;

      state = state.copyWith(
        loading: false,
        errorMessage: '저널 조회 실패: $error',
      );
    }
  }

  Future<void> setPage(int value) {
    return refresh(page: value);
  }

  Future<void> setPageSize(int value) {
    return refresh(page: 1, pageSize: value);
  }

  Future<ManagedJournal> fetchById(String journalId) async {
    _requireSession();

    final id = int.tryParse(journalId);

    if (id == null || id <= 0) {
      throw const FormatException('올바르지 않은 저널 ID입니다.');
    }

    final generation = _generation;

    final journal = await ref
        .read(adminJournalRepositoryProvider)
        .fetchById(id);

    if (generation != _generation) {
      throw StateError('관리자 세션이 변경되었습니다.');
    }

    return journal;
  }

  Future<void> save(ManagedJournal journal) async {
    final title = journal.title.trim();

    if (title.isEmpty || title.length > 200) {
      throw const FormatException(
        '제목을 1~200자 이내로 입력해주세요.',
      );
    }

    if ((journal.category?.length ?? 0) > 30) {
      throw const FormatException(
        '카테고리는 30자 이내로 입력해주세요.',
      );
    }

    for (final image in journal.images) {
      final uri = Uri.tryParse(image.imageUrl);

      if (uri == null ||
          !const {'http', 'https'}.contains(uri.scheme) ||
          uri.host.isEmpty ||
          image.imageUrl.length > 500) {
        throw const FormatException(
          '올바르지 않은 이미지 URL입니다.',
        );
      }
    }

    await _mutate(() {
      return ref
          .read(adminJournalRepositoryProvider)
          .save(journal);
    });
  }

  Future<void> delete(int id) async {
    await _mutate(() {
      return ref
          .read(adminJournalRepositoryProvider)
          .delete(id);
    });
  }

  Future<void> _mutate(
      Future<void> Function() action,
      ) async {
    _requireSession();

    if (state.saving) {
      throw StateError('저널 저장 요청이 진행 중입니다.');
    }

    final generation = _generation;

    state = state.copyWith(
      saving: true,
      clearError: true,
    );

    try {
      await action();

      if (generation != _generation) {
        throw StateError('관리자 세션이 변경되었습니다.');
      }
    } finally {
      if (generation == _generation) {
        state = state.copyWith(saving: false);
      }
    }
  }
}