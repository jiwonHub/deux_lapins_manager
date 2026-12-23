import 'package:deux_lapins_manager/features/inquiries/domain/models/admin_inquiry.dart';

class AdminInquiryModel {
  const AdminInquiryModel._();

  static AdminInquiry fromJson(Map<String, dynamic> json) {
    final data = json['inquiry'];

    if (data is! Map<String, dynamic>) {
      throw const FormatException('문의 응답 형식이 올바르지 않습니다.');
    }

    final userId = (json['userId'] as int).toString();
    final productId = (data['productId'] as int?)?.toString();

    final type = switch (data['inquiryType']) {
      'product' => AdminInquiryType.product,
      'order' || 'delivery' || 'etc' => AdminInquiryType.oneToOne,
      _ => throw const FormatException('알 수 없는 문의 종류입니다.'),
    };

    final status = switch (data['status']) {
      'waiting' => AdminInquiryStatus.unanswered,
      'answered' => AdminInquiryStatus.answered,
      _ => throw const FormatException('알 수 없는 문의 상태입니다.'),
    };

    final answeredAt = data['answeredAt'] as String?;

    return AdminInquiry(
      id: (data['id'] as int).toString(),
      customerId: userId,
      customerName: json['authorName'] as String,
      type: type,
      title: data['title'] as String,
      isSecret: (data['isSecret'] ?? data['secret']) != false,
      question: data['question'] as String,
      status: status,
      createdAt: DateTime.parse(data['createdAt'] as String).toLocal(),
      productId: productId,
      productName: data['productName'] as String?,
      answer: data['answer'] as String? ?? '',
      answeredAt: answeredAt == null
          ? null
          : DateTime.parse(answeredAt).toLocal(),
    );
  }
}