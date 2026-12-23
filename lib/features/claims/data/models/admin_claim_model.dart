import 'package:deux_lapins_manager/features/claims/domain/models/admin_claim.dart';

abstract final class AdminClaimModel {
  static AdminClaim fromJson(Map<String, dynamic> json) {
    final claim = Map<String, dynamic>.from(json['claim'] as Map);

    return AdminClaim(
      id: '${claim['id'] as int}',
      orderId: '${json['orderId'] as int}',
      customerName: json['customerName'] as String? ?? '',
      type: switch (claim['claimType']) {
        'cancel' => AdminClaimType.cancel,
        'exchange' => AdminClaimType.exchange,
        'return' => AdminClaimType.returnItem,
        _ => throw const FormatException('알 수 없는 클레임 유형입니다.'),
      },
      reason: claim['reason'] as String,
      requestedAt: DateTime.parse(
        claim['requestedAt'] as String,
      ).toLocal(),
      pickupStatus: switch (claim['pickupStatus']) {
        null => AdminPickupStatus.notRequired,
        'requested' => AdminPickupStatus.requested,
        'picked_up' => AdminPickupStatus.collected,
        'completed' => AdminPickupStatus.completed,
        _ => throw const FormatException('알 수 없는 회수 상태입니다.'),
      },
      processStatus: switch (claim['processStatus']) {
        'requested' => AdminClaimProcessStatus.requested,
        'approved' => AdminClaimProcessStatus.approved,
        'rejected' => AdminClaimProcessStatus.rejected,
        'completed' => AdminClaimProcessStatus.completed,
        _ => throw const FormatException('알 수 없는 처리 상태입니다.'),
      },
      refundStatus: switch (claim['refundStatus']) {
        null => AdminRefundStatus.none,
        'pending' => AdminRefundStatus.waiting,
        'completed' => AdminRefundStatus.completed,
        _ => throw const FormatException('알 수 없는 환불 상태입니다.'),
      },
      adminMemo: json['adminMemo'] as String? ?? '',
    );
  }

  static Map<String, dynamic> toUpdateJson({
    required AdminClaim previous,
    required AdminClaim claim,
  }) {
    return {
      if (previous.processStatus != claim.processStatus)
        'processStatus': claim.processStatus.name,
      if (previous.pickupStatus != claim.pickupStatus)
        'pickupStatus': switch (claim.pickupStatus) {
          AdminPickupStatus.notRequired => null,
          AdminPickupStatus.requested => 'requested',
          AdminPickupStatus.collected => 'picked_up',
          AdminPickupStatus.completed => 'completed',
        },
      if (previous.refundStatus != claim.refundStatus)
        'refundStatus': switch (claim.refundStatus) {
          AdminRefundStatus.none => null,
          AdminRefundStatus.waiting => 'pending',
          AdminRefundStatus.completed => 'completed',
        },
      if (previous.adminMemo != claim.adminMemo)
        'adminMemo': claim.adminMemo,
    };
  }
}