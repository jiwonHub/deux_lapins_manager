import 'package:deux_lapins_manager/app/app_routes.dart';
import 'package:deux_lapins_manager/core/theme/admin_theme.dart';
import 'package:deux_lapins_manager/core/theme/admin_typography.dart';
import 'package:deux_lapins_manager/shared/utils/formatters.dart';
import 'package:deux_lapins_manager/shared/widgets/admin_pagination.dart';
import 'package:deux_lapins_manager/shared/widgets/page_heading.dart';
import 'package:deux_lapins_manager/shared/widgets/admin_status_badges.dart';
import 'package:deux_lapins_manager/features/home/domain/models/admin_home_content.dart';
import 'package:deux_lapins_manager/features/journals/presentation/viewmodels/journal_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class JournalPage extends ConsumerStatefulWidget {
  const JournalPage({super.key});

  @override
  ConsumerState<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends ConsumerState<JournalPage> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final vm = ref.read(journalViewModelProvider.notifier);

      vm.search('');
      vm.selectCategory('ALL');
      vm.selectPublish('ALL');
      vm.refresh(page: 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(journalViewModelProvider);
    final vm = ref.read(journalViewModelProvider.notifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 34, 32, 70),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: '콘텐츠 관리 / 저널',
            title: '저널 관리',
            description: '저널과 피플 콘텐츠를 작성하고 게시합니다.',
            trailing: Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: state.loading || state.saving
                      ? null
                      : () => vm.refresh(),
                  icon: const Icon(Icons.refresh, size: 15),
                  label: const Text('새로고침'),
                ),
                FilledButton.icon(
                  onPressed: state.saving
                      ? null
                      : () => context.go(AdminRoutePath.journalCreate),
                  icon: const Icon(Icons.add, size: 15),
                  label: const Text('새 콘텐츠 작성'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              SizedBox(
                width: 320,
                child: TextField(
                  onChanged: vm.search,
                  decoration: const InputDecoration(
                    hintText: '현재 페이지 제목 / 본문 검색',
                    prefixIcon: Icon(Icons.search, size: 17),
                  ),
                ),
              ),
              _filter(
                '전체',
                state.category == 'ALL',
                () => vm.selectCategory('ALL'),
              ),
              for (final category in state.categories)
                _filter(
                  category,
                  state.category == category,
                  () => vm.selectCategory(category),
                ),
              _filter(
                '전체 게시상태',
                state.publish == 'ALL',
                () => vm.selectPublish('ALL'),
              ),
              _filter(
                '임시저장',
                state.publish == '임시저장',
                () => vm.selectPublish('임시저장'),
              ),
              _filter(
                '게시',
                state.publish == '게시',
                () => vm.selectPublish('게시'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (state.errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                state.errorMessage!,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          if (state.loaded &&
              !state.loading &&
              state.errorMessage == null &&
              state.visible.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('조건에 맞는 저널이 없습니다.'),
            ),
          if (!state.loaded && state.errorMessage == null)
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
              decoration: BoxDecoration(
                border: Border.all(color: AdminTheme.line),
              ),
              child: Column(
                children: [
                  ...state.visible.map((journal) {
                    return InkWell(
                      onTap: () => context.go(
                        AdminRoutePath.journalEdit(journal.id.toString()),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: AdminTheme.line),
                          ),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 90,
                              child: Text(
                                journal.category ?? '미분류',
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
                                  Text(
                                    journal.title,
                                    style: AdminTypography.serif(fontSize: 23),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    journal.publishAt == null
                                        ? '공개일 미지정'
                                        : '공개 ${formatDate(journal.publishAt!)}',
                                    style: AdminTypography.label(
                                      fontSize: 9,
                                      color: AdminTheme.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (journal.isScheduled)
                              const Text('예약 게시')
                            else
                              contentPublishStatusBadge(journal.publishStatus),
                            const SizedBox(width: 10),
                            const Icon(Icons.arrow_forward, size: 15),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                  if (state.loaded)
                    AdminPagination(
                      totalItems: state.total,
                      currentPage: state.page,
                      pageSize: state.pageSize,
                      onPageChanged: vm.setPage,
                      onPageSizeChanged: vm.setPageSize,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _filter(String text, bool selected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
        child: Text(
          text,
          style: AdminTypography.label(
            fontSize: 9,
            color: selected ? AdminTheme.text : AdminTheme.muted,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}
