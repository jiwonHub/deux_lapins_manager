import 'package:deux_lapins_manager/features/inquiries/domain/models/admin_inquiry.dart';

abstract interface class AdminInquiryRepository {
  Future<List<AdminInquiry>> fetchAll();

  Future<AdminInquiry> answer({
    required String inquiryId,
    required String answer,
  });
}