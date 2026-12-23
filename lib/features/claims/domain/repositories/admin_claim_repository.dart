import 'package:deux_lapins_manager/features/claims/domain/models/admin_claim.dart';

abstract interface class AdminClaimRepository {
  Future<List<AdminClaim>> fetchAll();

  Future<AdminClaim> update({
    required AdminClaim previous,
    required AdminClaim claim,
  });
}