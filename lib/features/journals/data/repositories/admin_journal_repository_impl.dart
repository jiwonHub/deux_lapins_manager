import 'package:deux_lapins_manager/core/network/admin_api_client.dart';
import 'package:deux_lapins_manager/features/journals/data/models/managed_journal_model.dart';
import 'package:deux_lapins_manager/features/journals/domain/models/managed_journal.dart';
import 'package:deux_lapins_manager/features/journals/domain/repositories/admin_journal_repository.dart';

import '../../domain/repositories/admin_journal_repository.dart';

class AdminJournalRepositoryImpl
    implements AdminJournalRepository {
  AdminJournalRepositoryImpl(this._client);

  final AdminApiClient _client;

  static const _path = '/admin/journals';

  @override
  Future<JournalPageData> fetchPage({
    required int page,
    required int size,
  }) async {
    final response = await _client.request(
      'GET',
      _path,
      query: {
        'page': '$page',
        'size': '$size',
      },
    );

    final data = response['data'];
    final meta = response['meta'];

    if (data is! List || meta is! Map) {
      throw const FormatException(
        '저널 목록 응답 형식이 올바르지 않습니다.',
      );
    }

    return (
    journals: data.map((item) {
      return ManagedJournalModel.fromJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList(),
    totalElements: meta['totalElements'] as int,
    totalPages: meta['totalPages'] as int,
    );
  }

  @override
  Future<ManagedJournal> fetchById(int id) async {
    final response = await _client.request(
      'GET',
      '$_path/$id',
    );

    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        '저널 상세 응답 형식이 올바르지 않습니다.',
      );
    }

    final journal = ManagedJournalModel.fromJson(data);

    if (journal.id != id) {
      throw const FormatException(
        '조회한 저널 ID가 일치하지 않습니다.',
      );
    }

    return journal;
  }

  @override
  Future<void> save(ManagedJournal journal) async {
    final id = journal.id;

    await _client.request(
      id == null ? 'POST' : 'PUT',
      id == null ? _path : '$_path/$id',
      body: ManagedJournalModel.toJson(journal),
    );
  }

  @override
  Future<void> delete(int id) async {
    await _client.request(
      'DELETE',
      '$_path/$id',
    );
  }
}