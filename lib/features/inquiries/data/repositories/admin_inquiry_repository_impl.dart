import 'package:deux_lapins_manager/core/network/admin_api_client.dart';
import 'package:deux_lapins_manager/features/inquiries/data/models/admin_inquiry_model.dart';
import 'package:deux_lapins_manager/features/inquiries/domain/models/admin_inquiry.dart';
import 'package:deux_lapins_manager/features/inquiries/domain/repositories/admin_inquiry_repository.dart';

class AdminInquiryRepositoryImpl implements AdminInquiryRepository {
  AdminInquiryRepositoryImpl(this._client);

  final AdminApiClient _client;

  static const _path = '/admin/inquiries';
  static const _pageSize = 100;

  @override
  Future<List<AdminInquiry>> fetchAll() async {
    final inquiries = <AdminInquiry>[];
    final loadedIds = <String>{};

    for (var page = 0; ; page++) {
      final response = await _client.request(
        'GET',
        _path,
        query: {
          'page': '$page',
          'size': '$_pageSize',
        },
      );

      final data = response['data'];

      if (data is! List) {
        throw const FormatException('문의 목록 응답 형식이 올바르지 않습니다.');
      }

      for (final item in data) {
        final inquiry = AdminInquiryModel.fromJson(
          Map<String, dynamic>.from(item as Map),
        );

        if (!loadedIds.add(inquiry.id)) {
          throw const FormatException(
            '문의 목록에 중복 데이터가 있습니다. 다시 조회해주세요.',
          );
        }

        inquiries.add(inquiry);
      }

      final meta = response['meta'];
      final totalPages = meta is Map ? meta['totalPages'] : null;

      if (data.isEmpty ||
          (totalPages is int
              ? page + 1 >= totalPages
              : data.length < _pageSize)) {
        break;
      }
    }

    inquiries.sort(
          (a, b) => b.createdAt.compareTo(a.createdAt),
    );

    return inquiries;
  }

  @override
  Future<AdminInquiry> answer({
    required String inquiryId,
    required String answer,
  }) async {
    final id = int.tryParse(inquiryId);
    final text = answer.trim();

    if (id == null || id <= 0) {
      throw const FormatException('올바르지 않은 문의 ID입니다.');
    }

    if (text.isEmpty) {
      throw const FormatException('답변 내용을 입력해주세요.');
    }

    final response = await _client.request(
      'POST',
      '$_path/$id/answer',
      body: {
        'answer': text,
      },
    );

    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw const FormatException('문의 답변 응답 형식이 올바르지 않습니다.');
    }

    final updated = AdminInquiryModel.fromJson(data);

    if (updated.id != inquiryId) {
      throw const FormatException('답변한 문의 ID가 일치하지 않습니다.');
    }

    return updated;
  }
}