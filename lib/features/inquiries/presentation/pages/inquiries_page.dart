import 'package:deux_lapins_manager/core/theme/admin_theme.dart';
import 'package:deux_lapins_manager/core/theme/admin_typography.dart';
import 'package:deux_lapins_manager/shared/utils/formatters.dart';
import 'package:deux_lapins_manager/shared/widgets/page_heading.dart';
import 'package:deux_lapins_manager/shared/widgets/admin_status_badges.dart';
import 'package:deux_lapins_manager/features/inquiries/domain/models/admin_inquiry.dart';
import 'package:deux_lapins_manager/features/inquiries/presentation/viewmodels/inquiries_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class InquiriesPage extends ConsumerWidget {
  const InquiriesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(inquiriesViewModelProvider);
    final vm = ref.read(inquiriesViewModelProvider.notifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 34, 32, 70),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHeading(
            eyebrow: '고객 관리 / 문의',
            title: '문의 관리',
            description: '상품 문의와 1:1 문의를 확인하고 관리자에서 바로 답변합니다.',
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: vm.search,
                  decoration: InputDecoration(
                    hintText: '제목 / 고객 / 문의내용 검색',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    filled: true,
                    fillColor: AdminTheme.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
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
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: state.loading || state.saving ? null : vm.refresh,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('새로고침'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _filterGroup(
            '문의 유형',
            [
              _filter(
                '전체',
                state.type == null,
                    () => vm.selectType(null),
              ),
              ...AdminInquiryType.values.map(
                    (type) => _filter(
                  type.label,
                  state.type == type,
                      () => vm.selectType(type),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _filterGroup(
            '답변 상태',
            [
              _filter(
                '전체',
                state.status == null,
                    () => vm.selectStatus(null),
              ),
              ...AdminInquiryStatus.values.map(
                    (status) => _filter(
                  status.label,
                  state.status == status,
                      () => vm.selectStatus(status),
                ),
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
          if (state.loading && state.all.isEmpty)
            const SizedBox(
              height: 220,
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AdminTheme.text,
                ),
              ),
            )
          else
            Container(
              decoration: BoxDecoration(border: Border.all(color: AdminTheme.line)),
              child: Column(
              children: state.visible.isEmpty &&
                  !state.loading &&
                  state.errorMessage == null
                  ? [
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: Text('조회된 문의가 없습니다.'),
                  ),
                ),
              ]
                  : state.visible.map((inquiry) {
                return InkWell(
                  onTap: state.saving || state.loading
                      ? null : () => _open(context, inquiry, vm),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: AdminTheme.line)),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 100,
                          child: Text(
                            inquiry.type.label,
                            style: AdminTypography.label(
                              fontSize: 9,
                              color: AdminTheme.muted,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (inquiry.isSecret) ...[
                                    const Icon(
                                      Icons.lock_outline,
                                      size: 15,
                                      color: AdminTheme.muted,
                                    ),
                                    const SizedBox(width: 7),
                                  ],
                                  Expanded(
                                    child: Text(
                                      inquiry.title,
                                      style: AdminTypography.serif(
                                        fontSize: 21,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${inquiry.customerName}  /  ${formatDate(inquiry.createdAt)}',
                                style: AdminTypography.label(
                                  fontSize: 9,
                                  color: AdminTheme.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        inquiryStatusBadge(inquiry.status),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterGroup(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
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
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: children,
          ),
        ],
      ),
    );
  }

  Widget _filter(String text, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(text),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
      backgroundColor: AdminTheme.surface,
      selectedColor: AdminTheme.text,
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 8,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
      ),
      side: BorderSide(
        color: selected ? AdminTheme.text : AdminTheme.line,
      ),
      labelStyle: AdminTypography.label(
        fontSize: 12,
        color: selected ? AdminTheme.background : AdminTheme.text,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
      ),
    );
  }

  void _open(
      BuildContext context,
      AdminInquiry inquiry,
      InquiriesViewModel vm,
      ) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _InquiryAnswerDialog(
        inquiry: inquiry,
        vm: vm,
      ),
    );
  }
}

class _InquiryAnswerDialog extends StatefulWidget {
  const _InquiryAnswerDialog({
    required this.inquiry,
    required this.vm,
  });

  final AdminInquiry inquiry;
  final InquiriesViewModel vm;

  @override
  State<_InquiryAnswerDialog> createState() =>
      _InquiryAnswerDialogState();
}

class _InquiryAnswerDialogState
    extends State<_InquiryAnswerDialog> {
  late final TextEditingController _answer;
  final FocusNode _answerFocus = FocusNode();

  bool _submitting = false;
  String? _validationError;
  String? _requestError;

  @override
  void initState() {
    super.initState();
    _answer = TextEditingController(
      text: widget.inquiry.answer,
    );
  }

  @override
  void dispose() {
    _answer.dispose();
    _answerFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;

    final text = _answer.text.trim();

    if (text.isEmpty) {
      setState(() {
        _validationError = '답변 내용을 입력해주세요.';
        _requestError = null;
      });

      _answerFocus.requestFocus();
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _submitting = true;
      _validationError = null;
      _requestError = null;
    });

    try {
      await widget.vm.answer(
        widget.inquiry.id,
        text,
      );

      if (!mounted) return;

      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _submitting = false;
        _requestError = '답변 저장에 실패했습니다: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final inquiry = widget.inquiry;

    final isAnswered =
        inquiry.status == AdminInquiryStatus.answered;

    return PopScope(
      canPop: !_submitting,
      child: Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  inquiry.title,
                  style: AdminTypography.serif(fontSize: 34),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    inquiryStatusBadge(inquiry.status),
                    Text(
                      '${inquiry.type.label}'
                          '${inquiry.isSecret ? ' / 비밀 문의' : ''}'
                          '  /  ${inquiry.customerName}',
                      style: AdminTypography.label(
                        fontSize: 11,
                        color: AdminTheme.muted,
                      ),
                    ),
                  ],
                ),
                if (inquiry.productName != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    inquiry.productName!,
                    style: AdminTypography.label(fontSize: 11),
                  ),
                ],
                const SizedBox(height: 24),
                Text(
                  '문의 내용',
                  style: AdminTypography.label(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AdminTheme.surface,
                    border: Border.all(color: AdminTheme.line),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    inquiry.question,
                    style: AdminTypography.body(fontSize: 13),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  '관리자 답변',
                  style: AdminTypography.label(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _answer,
                  focusNode: _answerFocus,
                  enabled: !_submitting,
                  minLines: 6,
                  maxLines: 10,
                  style: AdminTypography.body(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: '답변을 입력하세요.',
                    filled: true,
                    fillColor: AdminTheme.surface,
                    contentPadding: const EdgeInsets.all(16),
                    errorText: _validationError,
                    errorMaxLines: 3,
                    errorStyle: const TextStyle(
                      color: Colors.red,
                      fontSize: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: const BorderSide(
                        color: AdminTheme.line,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: const BorderSide(
                        color: AdminTheme.line,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: const BorderSide(
                        color: AdminTheme.text,
                        width: 1.5,
                      ),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: const BorderSide(
                        color: Colors.red,
                      ),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: const BorderSide(
                        color: Colors.red,
                        width: 1.5,
                      ),
                    ),
                  ),
                  onChanged: (value) {
                    if (_validationError != null &&
                        value.trim().isNotEmpty) {
                      setState(() {
                        _validationError = null;
                      });
                    }
                  },
                ),
                if (_requestError != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.05),
                      border: Border.all(color: Colors.red),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _requestError!,
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: _submitting
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text('닫기'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _submitting ? null : _submit,
                      child: _submitting
                          ? const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AdminTheme.background,
                            ),
                          ),
                          SizedBox(width: 8),
                          Text('저장 중'),
                        ],
                      )
                          : Text(
                        isAnswered ? '답변 수정' : '답변 등록',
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

