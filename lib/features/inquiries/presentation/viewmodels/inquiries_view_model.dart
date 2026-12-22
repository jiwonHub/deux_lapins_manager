import 'package:deux_lapins_manager/app/di/providers.dart';
import 'package:deux_lapins_manager/features/auth/presentation/viewmodels/admin_auth_view_model.dart';
import 'package:deux_lapins_manager/features/inquiries/domain/models/admin_inquiry.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class InquiriesState {
  const InquiriesState({
    required this.all,
    this.query = '',
    this.type,
    this.status,
    this.loading = false,
    this.saving = false,
    this.errorMessage,
  });

  final bool loading;
  final bool saving;
  final String? errorMessage;
  final List<AdminInquiry> all;
  final String query;
  final AdminInquiryType? type;
  final AdminInquiryStatus? status;

  List<AdminInquiry> get visible {
    final normalized = query.trim().toLowerCase();
    return all.where((inquiry) {
      final queryOk = normalized.isEmpty ||
          inquiry.title.toLowerCase().contains(normalized) ||
          inquiry.customerName.toLowerCase().contains(normalized) ||
          inquiry.question.toLowerCase().contains(normalized);
      final typeOk = type == null || inquiry.type == type;
      final statusOk = status == null || inquiry.status == status;
      return queryOk && typeOk && statusOk;
    }).toList();
  }

  InquiriesState copyWith({
    List<AdminInquiry>? all,
    String? query,
    AdminInquiryType? type,
    bool clearType = false,
    AdminInquiryStatus? status,
    bool clearStatus = false,
    bool? loading,
    bool? saving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return InquiriesState(
      all: all ?? this.all,
      query: query ?? this.query,
      type: clearType ? null : type ?? this.type,
      status: clearStatus ? null : status ?? this.status,
      loading: loading ?? this.loading,
      saving: saving ?? this.saving,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

final inquiriesViewModelProvider =
    NotifierProvider<InquiriesViewModel, InquiriesState>(InquiriesViewModel.new);

class InquiriesViewModel extends Notifier<InquiriesState> {
  int _generation = 0;

  @override
  InquiriesState build() {
    final session = ref.watch(
      adminAuthViewModelProvider.select((state) => state.session),
    );

    final generation = ++_generation;

    ref.onDispose(() {
      _generation++;
    });

    if (session != null && !session.isExpired) {
      Future<void>.microtask(() async {
        if (generation != _generation) return;
        await refresh();
      });
    }

    return const InquiriesState(all: []);
  }

  void search(String value) => state = state.copyWith(query: value);
  void selectType(AdminInquiryType? type) => state = type == null
      ? state.copyWith(clearType: true)
      : state.copyWith(type: type);
  void selectStatus(AdminInquiryStatus? status) => state = status == null
      ? state.copyWith(clearStatus: true)
      : state.copyWith(status: status);

  Future<void> answer(String inquiryId, String answer) async {
    if (state.saving || state.loading) {
      throw StateError('다른 문의 요청이 진행 중입니다.');
    }

    final text = answer.trim();

    if (text.isEmpty) {
      throw const FormatException('답변 내용을 입력해주세요.');
    }

    final session = ref.read(adminAuthViewModelProvider).session;

    if (session == null || session.isExpired) {
      throw StateError('관리자 로그인이 필요합니다.');
    }

    final generation = _generation;

    state = state.copyWith(
      saving: true,
      clearError: true,
    );

    final repository = ref.read(adminInquiryRepositoryProvider);

    try {
      final updated = await repository.answer(
        inquiryId: inquiryId,
        answer: text,
      );

      if (generation != _generation) {
        throw StateError('관리자 세션이 변경되었습니다.');
      }

      state = state.copyWith(
        all: state.all.map((inquiry) {
          return inquiry.id == updated.id ? updated : inquiry;
        }).toList(),
        saving: false,
      );
    } catch (error) {
      if (generation == _generation) {
        state = state.copyWith(
          saving: false,
        );
      }

      rethrow;
    }
  }

  Future<void> refresh() async {
    if (state.saving || state.loading) return;

    final session = ref.read(adminAuthViewModelProvider).session;

    if (session == null || session.isExpired) return;

    final generation = _generation;

    state = state.copyWith(
      loading: true,
      clearError: true,
    );

    try {
      final inquiries = await ref
          .read(adminInquiryRepositoryProvider)
          .fetchAll();

      if (generation != _generation) return;

      state = state.copyWith(
        all: inquiries,
        loading: false,
      );
    } catch (error) {
      if (generation != _generation) return;

      state = state.copyWith(
        loading: false,
        errorMessage: '$error',
      );
    }
  }
}