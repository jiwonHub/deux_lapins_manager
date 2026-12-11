import 'package:deux_lapins_manager/features/journals/domain/models/managed_journal.dart';

abstract interface class AdminJournalRepository {
  Future<JournalPageData> fetchPage({
    required int page,
    required int size,
  });

  Future<ManagedJournal> fetchById(int id);

  Future<void> save(ManagedJournal journal);

  Future<void> delete(int id);
}